## Implements `trn init` and `trn default`, which write the config file.

import std/[json, os, sequtils, strformat, strutils]
import ../config

const Names = ["TRNSYS 18 (64-bit)", "TRNSYS 18 32-bit", "TRNSYS 17"] ## One per `Targets`.

proc ask(question: string): string =
  ## Prints `question` and returns the stripped answer; quits at the end of input.
  stdout.write question
  stdout.flushFile
  var answer = ""
  if not stdin.readLine(answer):
    quit "\nno answer, nothing saved"
  return answer.strip

proc chooseDefault(config: JsonNode) =
  ## Sets `config`'s default to one of its TRNSYS folders, asking which if it has several.
  let targets = Targets.filterIt(it in config)
  if targets.len == 0:
    quit "trn doesn't know where TRNSYS is installed yet, run: trn init"
  var choice = targets[0]
  if targets.len > 1:
    for i, target in targets:
      let mark = if config{"default"}.getStr == target: "*" else: " "
      echo &"{mark} {i + 1}) {target}  {config[target].getStr}"
    var number = 0
    while number notin 1 .. targets.len:
      let answer = ask(&"default TRNSYS [1-{targets.len}]: ")
      number = try: parseInt(answer) except ValueError: 0
    choice = targets[number - 1]
  config["default"] = %choice

proc saveConfig(config: JsonNode) =
  ## Writes `config` to the config file.
  createDir(configFile.parentDir)
  writeFile(configFile, pretty(config))
  echo &"default TRNSYS is {config[\"default\"].getStr}, saved to {configFile}"

proc init*() =
  ## Implements `trn init`: asks for each TRNSYS folder, then the default one, and saves them.
  ## Enter keeps a folder already set, `-` removes it.
  # Not `readConfig`, which quits on an invalid config: init must be able to replace it.
  var config = try: parseFile(configFile) except CatchableError: newJObject()
  if config.kind != JObject:
    config = newJObject()
  var removed = false
  for i, target in Targets:
    let current = config{target}.getStr
    # [current] is the usual "Enter keeps this" hint.
    let hint = if current == "": ", Enter to skip" else: &" [{current}], - to remove"
    while true:
      # "Copy as path" in Explorer wraps the path in quotes.
      let dir = ask(&"{Names[i]} folder{hint}: ").strip(chars = {'"'})
      if dir == "":
        break
      if dir == "-":
        config.delete(target)
        removed = true
        break
      let root = absolutePath(dir)
      if dirExists(root / "UserLib"):
        config[target] = %root
        break
      echo &"{root} is not a TRNSYS folder, it has no UserLib folder"
  if not Targets.anyIt(it in config):
    if removed:
      removeFile(configFile)
      quit(&"all TRNSYS folders removed, deleted {configFile}", QuitSuccess)
    quit "no TRNSYS folder entered, nothing saved"
  chooseDefault(config)
  saveConfig(config)

proc setDefault*(target = "") =
  ## Implements `trn default`: makes `target` the default TRNSYS, or asks which if empty.
  let config = readConfig()
  if target == "":
    chooseDefault(config)
  elif target notin Targets:
    quit &"unknown TRNSYS {target}, use one of: " & Targets.join(", ")
  elif target notin config:
    quit &"{target} has no TRNSYS folder set, run: trn init"
  else:
    config["default"] = %target
  saveConfig(config)
