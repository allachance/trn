## Implements `trn set`.

import std/[json, os, strformat]
import ../constant

proc setRoot*(dir: string) =
  ## Saves `dir` as the TRNSYS folder trn installs into; quits if it isn't one.
  ## Prints the current folder instead if `dir` is empty.
  if dir == "":
    echo trnRoot
    return
  let root = absolutePath(dir)
  if not dirExists(root / "UserLib"):
    quit &"{root} is not a TRNSYS folder, it has no UserLib folder"
  createDir(configFile.parentDir)
  writeFile(configFile, pretty(%*{"root": root}))
  echo &"TRNSYS folder set to {root}"
