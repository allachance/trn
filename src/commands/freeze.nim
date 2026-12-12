## Implements `trn freeze`.

import std/[json, os, uri]
import ../config

proc freeze*() =
  ## Prints each installed package as `trn install` arguments: its source and the release installed.
  for record in walkFiles(trnRoot / "trn" / "*.json"):
    let entry = parseFile(record)
    let source = entry["source"].getStr
    let release = entry{"release"}.getStr
    let name = entry["name"].getStr
    # Warnings on stderr, so `trn freeze > file` stays installable.
    if release == "" and parseUri(source).hostname != "":
      stderr.writeLine "warning: no release recorded for ", name,
        ", it would install the latest; run: trn update ", name
    elif release == "" and not fileExists(source):
      stderr.writeLine "warning: source file missing for ", name, ": ", source
    echo (if release == "": source else: source & "==" & release)
