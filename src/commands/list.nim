## Implements `trn list`.

import std/[json, os, sequtils, strutils]
import ../config

proc list*() =
  ## Prints each installed package with its version and DLLs, in aligned columns.
  var rows: seq[(string, string, string)] = @[]
  for record in walkFiles(trnRoot / "trn" / "*.json"):
    let entry = parseFile(record)
    let dlls = entry["files"].getElems
      .mapIt(it.getStr.extractFilename)
      .filterIt(it.toLowerAscii.endsWith(".dll"))
      .deduplicate
    rows.add (entry["name"].getStr, entry["version"].getStr, dlls.join(", "))
  if rows.len == 0:
    return
  rows.insert(("Package", "Version", "DLLs"), 0)
  let nameWidth = rows.mapIt(it[0].len).foldl(max(a, b), 0)
  let versionWidth = rows.mapIt(it[1].len).foldl(max(a, b), 0)
  let dllsWidth = rows.mapIt(it[2].len).foldl(max(a, b), 0)
  for i, (name, version, dlls) in rows:
    echo name.alignLeft(nameWidth), " | ", version.alignLeft(versionWidth), " | ", dlls
    if i == 0:
      echo "-".repeat(nameWidth + 1), "+", "-".repeat(versionWidth + 2), "+", "-".repeat(dllsWidth + 1)
