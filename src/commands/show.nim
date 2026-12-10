## Implements `trn show`.

import std/[os, strformat]
import ../record

proc show*(name: string) =
  ## Prints package `name`'s install record; quits if not installed.
  let record = recordPath(name)
  if not fileExists(record):
    quit &"{name} is not installed"
  echo readFile(record)
