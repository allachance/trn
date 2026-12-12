## Implements `trn install`, and the steps it shares with `trn update`.

import std/[json, os, osproc, sequtils, strformat, strutils, uri]
import ../[config, manifest, record, tar, toml]
import ../hosts/[github, gitlab]
import ./uninstall

template stage: string =
  ## Where a package is unpacked before touching TRNSYS.
  getTempDir() / "trn-install"

proc readPackage*(source, tag: string): JsonNode =
  ## Unpacks `source` (a `.trnpkg` or GitHub or GitLab repo URL) into `stage`; returns its install record.
  let isLocal = fileExists(source)
  if not isLocal and source.endsWith(".trnpkg"):
    quit &"file not found: {source}"
  if isLocal and tag != "":
    quit &"{source} is a local file, a release tag only works with a GitHub or GitLab URL"
  let host = parseUri(source).hostname
  if not isLocal and host == "":
    quit &"can't install \"{source}\": not a .trnpkg file or a repository URL. Examples:\n" &
      "  trn install package.trnpkg\n" &
      "  trn install https://github.com/owner/repo\n" &
      "  trn install https://gitlab.com/group/project"
  let target = currentTarget()
  let arch = archOf(target)
  let (packageFile, release) =
    if isLocal: (file: source, tag: "")
    elif host == "github.com": github.downloadRelease(source, &"-{arch}.trnpkg", tag)
    elif host == "gitlab.com": gitlab.downloadRelease(source, &"-{arch}.trnpkg", tag)
    # shortcut: self-hosted GitLab is rejected too, so a typo'd host can't serve a package; allow listed hosts if asked.
    else: quit &"can't install from {host}: only github.com and gitlab.com are supported"
  if packageFile == "":
    let release = if tag == Latest: "the latest release" else: "release " & tag
    let users = if arch == "x64": "TRNSYS 18 64-bit" else: "TRNSYS 18 32-bit / 17"
    quit &"{release} of {source} has no {arch} package (for {users})"
  removeDir(stage)
  createDir(stage)
  discard tar("-xf", packageFile, "-C", stage)

  let text = readFile(stage / "trn.toml")
  result = parseManifest(text)
  let files = toSeq(walkDirRec(stage, relative = true))
    .mapIt(it.replace('\\', '/'))
    .filterIt(it != "trn.toml")
  # Uninstall deletes whatever the record lists, so a package must not overwrite the records.
  let allowed = ["UserLib/", "Studio/Proformas/", "trn/" & result["name"].getStr & "/"]
  for file in files:
    if not allowed.anyIt(file.startsWith(it)):
      quit &"{packageFile}: {file} is outside the folders a package may install into: " &
        allowed.join(", ")
  let built = parseToml(text){"arch"}.getStr # Written by `trn build`.
  if built != arch:
    quit &"{packageFile} is built for {built}, {target} needs an {arch} package"
  # Absolute, so `trn update` finds it from any folder.
  result["source"] = %(if isLocal: absolutePath(source) else: source)
  result["tag"] = %tag # Pins the package: `trn update` without a name skips it.
  result["release"] = %release # The release's actual tag, even when unpinned; empty for a local file.
  result["files"] = %files

proc checkConflicts(package: JsonNode, owned = newJArray()) =
  ## Quits if `package` would replace a Type or a file not in `owned`.
  let name = package["name"].getStr
  for file in package["files"]:
    if file notin owned and fileExists(trnRoot / file.getStr):
      quit &"{name}: {file.getStr} already exists in {trnRoot}, not overwriting it"
  for record in walkFiles(trnRoot / "trn" / "*.json"):
    let other = parseFile(record)
    if other["name"] != package["name"]:
      for number in package{"types"}.getElems:
        if number in other{"types"}.getElems:
          quit &"{name}: Type {number.getStr} is already provided by {other[\"name\"].getStr}"

proc placeFiles(package: JsonNode) =
  ## Writes `package`'s install record and copies its files from `stage` into the TRNSYS root.
  # Record first, so a failed copy can still be cleaned up with uninstall or update.
  let record = recordPath(package["name"].getStr)
  createDir(record.parentDir)
  writeFile(record, pretty(package))
  for file in package["files"]:
    let target = trnRoot / file.getStr
    createDir(target.parentDir)
    copyFile(stage / file.getStr, target) # Not moved: it would keep %TEMP%'s private permissions.
  removeDir(stage)

proc replace*(installed, package: JsonNode) =
  ## Replaces the package of install record `installed` with `package`, unpacked by `readPackage`.
  # Before uninstalling, so a refused update leaves the old version in place.
  checkConflicts(package, owned = installed["files"])
  let name = installed["name"].getStr
  uninstall(name)
  placeFiles(package)
  echo &"updated {name} {installed[\"version\"].getStr} -> {package[\"version\"].getStr}"

proc installNew(package: JsonNode) =
  ## Installs `package`, unpacked by `readPackage`, which isn't installed yet.
  checkConflicts(package)
  placeFiles(package)
  echo &"installed {package[\"name\"].getStr} {package[\"version\"].getStr}"

proc splitTag*(word: string): tuple[target, tag: string] =
  ## Splits pip-style `<source or name>==<tag>`, the tag `Latest` if there's no `==`; quits if
  ## either side is empty. A URL or a package name never holds "==".
  let at = word.find("==")
  if at < 0:
    return (word, Latest)
  result = (word[0 ..< at], word[at + 2 .. ^1])
  if result.target == "" or result.tag == "":
    quit &"expected <source>==<tag>, got: {word}"

proc installOne(source, tag: string) =
  ## Installs a local `.trnpkg`, or release `tag` (the latest if empty) of a GitHub or
  ## GitLab repo URL.
  ## Replaces the package if it is already installed, even at the same version.
  if not dirExists(trnRoot):
    quit &"TRNSYS folder not found: {trnRoot}, set it with: trn init"
  let package = readPackage(source, tag)
  let record = recordPath(package["name"].getStr)
  if fileExists(record): replace(parseFile(record), package)
  else: installNew(package)

proc runTrn*(args: varargs[string]): bool =
  ## Runs trn with `args` on the current TRNSYS; returns whether it succeeded.
  ## In its own process, so a package that quits doesn't stop the caller.
  let process = startProcess(getAppFilename(), args = @args & ("--" & currentTarget()),
    options = {poParentStreams})
  result = process.waitForExit == 0
  process.close()

proc installEach(sources: openArray[string]) =
  ## Installs each of `sources`, written `<source>[==tag]`; one that fails doesn't stop the others.
  ## Quits at the end if any failed.
  for source in sources: # All of them first, so a typo stops before anything is installed.
    discard splitTag(source)
  if sources.len == 1:
    let (source, tag) = splitTag(sources[0])
    installOne(source, tag)
    return
  var failed: seq[string] = @[]
  for source in sources:
    if not runTrn("install", source):
      failed.add source
  if failed.len > 0:
    quit "not installed:\n  " & failed.join("\n  ")

proc readList(file: string): seq[string] =
  ## Returns the packages listed in `file`, one per line as `trn freeze` prints them, skipping
  ## blank and `#` lines.
  if not fileExists(file):
    quit &"file not found: {file}"
  var text = readFile(file)
  if text.startsWith("\xFF\xFE"): # What `>` writes in Windows PowerShell 5.
    quit &"{file} is UTF-16, save it as UTF-8, such as with: trn freeze | Out-File -Encoding utf8 {file}"
  text.removePrefix("\xEF\xBB\xBF")
  return text.splitLines.mapIt(it.strip).filterIt(it != "" and not it.startsWith('#'))

proc install*(sources: openArray[string], fromList = false) =
  ## Implements `trn install`: each of `sources`, written `<source>[==tag]`, or with `fromList`,
  ## each package listed in file `sources[0]`.
  if fromList: installEach(readList(sources[0]))
  else: installEach(sources)
