## Implements `trn build`.
##
## Packs the files listed in trn.toml into one `<name>-<version>-<arch>.trnpkg` per `[x64]` or
## `[x86]` table, a zip whose paths mirror the TRNSYS root, plus the trn.toml itself.

import std/[json, os, sequtils, strformat, strutils]
import ../[manifest, tar, toml]

const
  Archs = ["x64", "x86"] ## x64 is TRNSYS 18 (64-bit), x86 is TRNSYS 18 32-bit and TRNSYS 17.
  PackageKeys = ["name", "version", "description", "author", "license", "repository", "readme"]
  ArrayKeys = ["license-files", "types"]
  ArchKeys = ["release-dll", "debug-dll", "proformas"]

proc checkKeys(manifest: JsonNode) =
  ## Quits on an unknown table or key or a value of the wrong kind, which would silently leave files out.
  for table, keys in manifest:
    if (table != "package" and table notin Archs) or keys.kind != JObject:
      quit &"trn.toml: unknown table or key {table}, the tables are [package], [x64] and [x86]"
    for key, value in keys:
      let known = if table == "package": key in PackageKeys or key in ArrayKeys else: key in ArchKeys
      if not known:
        quit &"trn.toml: unknown key {key} in [{table}]"
      if key in ArrayKeys and value.kind != JArray:
        quit &"trn.toml: {key} must be an array, like [\"...\"]"
      if key notin ArrayKeys and value.kind != JString:
        quit &"trn.toml: {key} must be a \"string\""

proc packageFiles(dir: string, package, files: JsonNode): seq[(string, string)] =
  ## Returns the `(source, destination)` pairs to pack for the `files` of one arch table,
  ## destinations relative to the TRNSYS root.
  let name = package["name"].getStr
  result = @[]

  let releaseDll = files{"release-dll"}.getStr
  if releaseDll != "":
    result.add (dir / releaseDll, "UserLib/ReleaseDLLs/" & releaseDll.extractFilename)
  let debugDll = files{"debug-dll"}.getStr
  if debugDll != "":
    result.add (dir / debugDll, "UserLib/DebugDLLs/" & debugDll.extractFilename)

  for license in package{"license-files"}.getElems:
    result.add (dir / license.getStr, "trn/" & name & "/" & license.getStr.extractFilename)
  let readme = package{"readme"}.getStr
  if readme != "":
    result.add (dir / readme, "trn/" & name & "/" & readme.extractFilename)

  let proformas = files{"proformas"}.getStr
  if proformas != "":
    # The folder mirrors Studio/Proformas: its subfolders are the categories shown in Studio.
    let proformaDir = dir / proformas
    if not dirExists(proformaDir):
      quit &"proformas folder not found: {proformaDir}"
    for proformaPath in walkDirRec(proformaDir, relative = true):
      result.add (
        proformaDir / proformaPath, "Studio/Proformas/" & proformaPath.replace('\\', '/')
      )

proc stageFiles(stage: string, files: seq[(string, string)]) =
  ## Copies each `source` to `stage`/`destination`; quits on a missing source.
  for (source, destination) in files:
    if not fileExists(source):
      quit &"file not found: {source}"
    createDir(stage / destination.parentDir)
    copyFile(source, stage / destination)

proc pack(dir, text, arch: string, package, files: JsonNode) =
  ## Builds `dir`/dist/<name>-<version>-`arch`.trnpkg from trn.toml `text` and its `arch` table `files`.
  let stage = getTempDir() / "trn-build"
  removeDir(stage)
  stageFiles(stage, packageFiles(dir, package, files))
  # Install reads it to refuse a package built for another arch.
  writeFile(stage / "trn.toml", &"arch = \"{arch}\" # added by trn build\n" & text)

  createDir(dir / "dist")
  # Like a Python wheel: "-" only separates the parts of the file name.
  let name = package["name"].getStr.replace('-', '_')
  let version = package["version"].getStr.replace('-', '_')
  let output = absolutePath(dir / "dist" / &"{name}-{version}-{arch}.trnpkg")
  # Top-level entries only: listing every file could exceed Windows' command line limit.
  let entries = toSeq(walkDir(stage, relative = true)).mapIt(it.path)
  discard tar(@["-c", "--format", "zip", "-f", output, "-C", stage] & entries)
  removeDir(stage)
  echo "built ", output

proc build*(dir: string) =
  ## Builds a package per arch table of `dir`/trn.toml into `dir`/dist; quits on missing files.
  let text = readFile(dir / "trn.toml")
  let package = parseManifest(text)
  let manifest = parseToml(text)
  checkKeys(manifest)
  let archs = Archs.filterIt(it in manifest)
  if archs.len == 0:
    quit "trn.toml: nothing to install, add an [x64] or [x86] table"
  # Every table is checked before building any, so a mistake doesn't leave half the packages built.
  for arch in archs:
    let files = manifest[arch]
    if ArchKeys.allIt(files{it}.getStr == ""):
      quit &"trn.toml: [{arch}] has nothing to install, set release-dll, debug-dll or proformas"
    if "types" notin package and ("release-dll" in files or "debug-dll" in files):
      quit "trn.toml: set types to the Type numbers in the DLL, like types = [\"3830\"]"
  for arch in archs:
    pack(dir, text, arch, package, manifest[arch])
