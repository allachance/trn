## Reads and validates trn.toml's `[package]` table.

import std/[json, strformat, strutils]
import ./toml

const
  NameChars = Letters + Digits + {'-', '_'}
  VersionChars = NameChars + {'.', '+'}

proc parseManifest*(text: string): JsonNode =
  ## Returns trn.toml's `[package]` table; raises `ValueError` if it is missing or invalid.
  # Name and version become file names, so they must not hold path separators.
  result = parseToml(text){"package"}
  let name = result{"name"}.getStr
  if name == "" or not name.allCharsInSet(NameChars):
    raise newException(ValueError,
      "trn.toml: [package] needs a name made of letters, digits, - and _")
  let version = result{"version"}.getStr
  if version == "" or not version.allCharsInSet(VersionChars):
    raise newException(ValueError, "trn.toml: [package] needs a version like \"1.2.0\"")
  for entry in result{"types"}.getElems:
    let number = entry.getStr
    # No leading zero: "056" and "56" would not be seen as the same Type.
    if number == "" or not number.allCharsInSet(Digits) or number[0] == '0':
      raise newException(ValueError,
        &"trn.toml: types must be Type numbers like \"3830\", not {entry}")
