## Settings shared across trn.

import std/[json, os, strformat]

const Latest* = "" ## Tag meaning "the newest release"; also how a record says it isn't pinned.

const rootOverride {.strdefine: "trnRoot".} = ""
  ## Set by the tests with `-d:trnRoot`, so they never touch the real TRNSYS folder.

template configFile*: string =
  ## Holds the TRNSYS folder chosen with `trn set`. Not a global `let`: that isn't GC-safe.
  getConfigDir() / "trn" / "config.json"

proc readRoot(): string =
  ## Returns the config file's `root`, or the default folder if it isn't set; quits on invalid JSON.
  result = r"C:\TRNSYS18"
  if fileExists(configFile):
    try:
      result = parseFile(configFile){"root"}.getStr(result)
    except JsonParsingError as e:
      quit &"{e.msg}\nfix {configFile} or delete it, or run: trn set <trnsys-folder>"

template trnRoot*: string =
  ## TRNSYS installation folder. Read on use, not at startup: `trn set` must run on a bad config.
  (if rootOverride != "": rootOverride else: readRoot())
