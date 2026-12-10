## Implements `trn set`.

import std/[json, os, strformat]
import ../constant

proc saveRoot(dir: string) =
  ## Saves `dir` as the TRNSYS folder trn installs into; quits if it isn't one.
  let root = absolutePath(dir)
  if not dirExists(root / "UserLib"):
    quit &"{root} is not a TRNSYS folder, it has no UserLib folder"
  createDir(configFile.parentDir)
  writeFile(configFile, pretty(%*{"root": root}))
  echo &"TRNSYS folder set to {root}"

proc setRoot*(dir = "") =
  ## Implements `trn set`: saves `dir` as the TRNSYS folder, or prints the current one if empty.
  if dir == "": echo trnRoot
  else: saveRoot(dir)
