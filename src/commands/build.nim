## Implements `trn build`.
##
## Packs the files listed in trn.toml into `<name>-<version>-x64.trnpkg`, a zip whose
## paths mirror the TRNSYS root, plus the trn.toml itself.

import std/[json, os, sequtils, strformat, strutils]
import ../[manifest, tar]

const
  StringKeys = [
    "name", "version", "description", "author", "license", "repository", "readme",
    "release-dll", "debug-dll", "proformas",
  ]
  ArrayKeys = ["license-files", "types"]

proc checkKeys(package: JsonNode) =
  ## Quits on an unknown key or a value of the wrong kind, which would silently leave files out.
  for key, value in package:
    if key notin StringKeys and key notin ArrayKeys:
      quit &"trn.toml: unknown key {key}"
    if key in StringKeys and value.kind != JString:
      quit &"trn.toml: {key} must be a \"string\""
    if key in ArrayKeys and value.kind != JArray:
      quit &"trn.toml: {key} must be an array, like [\"...\"]"

proc packageFiles(dir: string, package: JsonNode): seq[(string, string)] =
  ## Returns the `(source, destination)` pairs to pack, destinations relative to the TRNSYS root.
  let name = package["name"].getStr
  result = @[(dir / "trn.toml", "trn.toml")]

  let releaseDll = package{"release-dll"}.getStr
  if releaseDll != "":
    result.add (dir / releaseDll, "UserLib/ReleaseDLLs/" & releaseDll.extractFilename)
  let debugDll = package{"debug-dll"}.getStr
  if debugDll != "":
    result.add (dir / debugDll, "UserLib/DebugDLLs/" & debugDll.extractFilename)

  for license in package{"license-files"}.getElems:
    result.add (dir / license.getStr, "trn/" & name & "/" & license.getStr.extractFilename)
  let readme = package{"readme"}.getStr
  if readme != "":
    result.add (dir / readme, "trn/" & name & "/" & readme.extractFilename)

  let proformas = package{"proformas"}.getStr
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

proc build*(dir: string) =
  ## Builds the package described by `dir`/trn.toml into `dir`/dist; quits on missing files.
  let package = parseManifest(readFile(dir / "trn.toml"))
  checkKeys(package)
  if ["release-dll", "debug-dll", "proformas"].allIt(package{it}.getStr == ""):
    quit "trn.toml: nothing to install, set release-dll, debug-dll or proformas"
  if "types" notin package and ("release-dll" in package or "debug-dll" in package):
    quit "trn.toml: set types to the Type numbers in the DLL, like types = [\"3830\"]"

  let stage = getTempDir() / "trn-build"
  removeDir(stage)
  stageFiles(stage, packageFiles(dir, package))

  createDir(dir / "dist")
  # Like a Python wheel: "-" only separates the parts of the file name.
  let name = package["name"].getStr.replace('-', '_')
  let version = package["version"].getStr.replace('-', '_')
  let output = absolutePath(dir / "dist" / name & "-" & version & "-x64.trnpkg")
  # Top-level entries only: listing every file could exceed Windows' command line limit.
  let entries = toSeq(walkDir(stage, relative = true)).mapIt(it.path)
  discard tar(@["-c", "--format", "zip", "-f", output, "-C", stage] & entries)
  removeDir(stage)
  echo "built ", output
