## Implements `trn update`.

import std/[json, os, osproc, sequtils, strformat, strutils]
import ../[config, record]
import ./install

proc updateOne(name, tag: string) =
  ## Replaces package `name` with release `tag` (the latest if empty) of its source.
  let record = recordPath(name)
  if not fileExists(record):
    quit &"{name} is not installed"

  let installed = parseFile(record)
  let package = readPackage(installed["source"].getStr, tag)
  # A renamed package could overwrite another one's record.
  if package["name"] != installed["name"]:
    quit &"{name} is now named {package[\"name\"].getStr}, uninstall it and install the new one"
  let (oldVersion, version) = (installed["version"].getStr, package["version"].getStr)
  # A different tag must be saved, to pin or unpin. Records from before pinning have none.
  let sameTag = package["tag"].getStr == installed{"tag"}.getStr
  # Files are missing if an earlier update failed halfway.
  if version == oldVersion and sameTag and
      installed["files"].getElems.allIt(fileExists(trnRoot / it.getStr)):
    echo &"{name} {version} is up to date"
  else:
    replace(installed, package)

proc updateAll() =
  ## Updates every installed package to its source's latest release, except the ones pinned to a tag;
  ## quits at the end if any failed.
  var failed: seq[string] = @[]
  for record in toSeq(walkFiles(trnRoot / "trn" / "*.json")): # Listed first: updating rewrites them.
    let name = record.splitFile.name
    let tag = parseFile(record){"tag"}.getStr
    if tag != "":
      echo &"{name} is pinned to {tag}, skipped"
      continue
    # In its own process, so a package that quits doesn't stop the others.
    let process = startProcess(getAppFilename(), args = ["update", name, "--" & currentTarget()],
      options = {poParentStreams})
    if process.waitForExit != 0:
      failed.add name
    process.close()
  if failed.len > 0:
    quit "not updated: " & failed.join(", ")

proc update*(name = "", tag = Latest) =
  ## Implements `trn update`: package `name`, or every unpinned one if `name` is empty.
  if name == "": updateAll()
  else: updateOne(name, tag)
