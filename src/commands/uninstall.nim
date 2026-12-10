## Implements `trn uninstall`.

import std/[json, os, sequtils, strformat, strutils, winlean]
import ../[constant, record]

const ErrorSharingViolation = OSErrorCode(32)

proc isLocked(path: string): bool =
  ## Returns whether another program has `path` open, like TRNSYS with a DLL it loaded.
  let handle = createFileW(
    newWideCString(path), GENERIC_WRITE, 0, nil, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0
  )
  if handle == INVALID_HANDLE_VALUE:
    result = osLastError() == ErrorSharingViolation
  else:
    result = false
    discard closeHandle(handle)

proc uninstall*(name: string) =
  ## Removes package `name`'s files, then its record; quits first if any of them is in use.
  let record = recordPath(name)
  if not fileExists(record):
    quit &"{name} is not installed"

  let files = parseFile(record)["files"].getElems.mapIt(trnRoot / it.getStr.replace('/', DirSep))
  for path in files:
    if isLocked(path):
      quit &"can't remove {path}, close TRNSYS and try again"

  let proformasRoot = trnRoot / "Studio" / "Proformas"
  let docsDir = trnRoot / "trn" / name # License and readme.
  for path in files:
    removeFile(path)
    # Remove the docs folder and proforma folders left empty, never above Studio/Proformas.
    var dir = path.parentDir
    while (dir.startsWith(proformasRoot & DirSep) or dir == docsDir) and dirExists(dir) and
        toSeq(walkDir(dir)).len == 0:
      removeDir(dir)
      dir = dir.parentDir
  removeFile(record)
  echo &"uninstalled {name}"
