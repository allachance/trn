## Implements `trn list`.

import std/[json, os, sequtils, strutils]
import ../constant

proc list*() =
  ## Prints each installed package with its version and DLLs.
  for record in walkFiles(trnRoot / "trn" / "*.json"):
    let entry = parseFile(record)
    let dlls = entry["files"].getElems
      .mapIt(it.getStr.extractFilename)
      .filterIt(it.toLowerAscii.endsWith(".dll"))
      .deduplicate
    echo entry["name"].getStr, " ", entry["version"].getStr, "  ", dlls.join(", ")
