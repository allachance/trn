## Settings shared across trn.

import std/[json, os, sequtils, strformat]

const Latest* = "" ## Tag meaning "the newest release"; also how a record says it isn't pinned.

const Targets* = ["trnsys18", "trnsys18-32", "trnsys17"]
  ## The TRNSYS installs trn can manage, each one a `--<target>` flag and a config key.

const rootOverride {.strdefine: "trnRoot".} = ""
  ## Set by the tests with `-d:trnRoot`, so they never touch the real TRNSYS folder.

var chosenTarget {.threadvar.}: string ## Set by a `--<target>` flag; empty for the default.

template configFile*: string =
  ## Holds the TRNSYS folders saved by `trn init`, next to trn.exe. Not a global `let`: that isn't GC-safe.
  ## Local, not getConfigDir()'s Roaming: TRNSYS folders belong to one machine.
  getEnv("LOCALAPPDATA") / "trn" / "config.json"

proc readConfig*(): JsonNode =
  ## Returns the config file's object, empty if there is none; quits if it is invalid.
  result = newJObject()
  if fileExists(configFile):
    try:
      result = parseFile(configFile)
    except JsonParsingError as e:
      quit &"{e.msg}\nfix {configFile} or delete it, or run: trn init"
    if result.kind != JObject:
      quit &"{configFile} is not a JSON object, fix it or delete it, or run: trn init"

proc useTarget*(target: string) =
  ## Makes trn act on `target`, one of `Targets`, instead of the default one.
  chosenTarget = target

proc currentTarget*(): string =
  ## Returns the TRNSYS install to act on: the `--<target>` flag's, else the default one.
  if chosenTarget != "": return chosenTarget
  if rootOverride != "": return Targets[0] # The tests never read the user's config.
  return readConfig(){"default"}.getStr(Targets[0])

func archOf*(target: string): string =
  ## Returns the DLL architecture of `target`: TRNSYS 18 32-bit and 17 share the x86 packages.
  return if target == "trnsys18": "x64" else: "x86"

proc readRoot(): string =
  ## Returns the current target's TRNSYS folder; quits if `trn init` didn't set it.
  let target = currentTarget()
  let config = readConfig()
  result = config{target}.getStr
  if result == "":
    if not Targets.anyIt(it in config): # First run: the target is only the fallback default.
      quit "trn doesn't know where TRNSYS is installed yet, run: trn init"
    quit &"{target} has no TRNSYS folder set, run: trn init"

template trnRoot*: string =
  ## TRNSYS installation folder. Read on use, not at startup: `trn init` must run on a bad config.
  (if rootOverride != "": rootOverride else: readRoot())
