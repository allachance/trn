## Install records: each installed package is recorded in `<TRNSYS>/trn/<name>.json`,
## its trn.toml `[package]` table plus its source and the list of files it extracted.

import std/os
import ./constant

proc recordPath*(name: string): string =
  ## Returns the path of the install record for package `name`.
  return trnRoot / "trn" / name & ".json"
