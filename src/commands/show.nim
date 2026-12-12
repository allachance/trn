## Implements `trn show`.

import std/[json, os, sequtils, strformat, strutils]
import ../record

proc text(node: JsonNode): string =
  ## Returns `node` as plain text: strings unquoted, arrays comma-separated.
  case node.kind
  of JString: return node.getStr
  of JArray: return node.getElems.mapIt(text(it)).join(", ")
  else: return $node

proc show*(name: string) =
  ## Prints package `name`'s install record as aligned fields; quits if not installed.
  let record = recordPath(name)
  if not fileExists(record):
    quit &"{name} is not installed"
  let entry = parseFile(record)
  let width = toSeq(entry.keys).mapIt(it.len).foldl(max(a, b), 0) + 1
  for key, value in entry:
    if key == "files":
      echo "files:"
      for file in value: echo "  ", file.getStr
    elif value.text != "":
      echo (key & ":").alignLeft(width), " ", value.text
