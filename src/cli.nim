## Defines and parses the trn command line.
##
## Owns the command vocabulary: the accepted commands and how many arguments each
## takes. Adding a command means touching this module and its `HelpText`, and the
## dispatch in `trn`.

import std/[parseopt, strformat]
import ./config

const HelpText* = """
trn - minimal package manager for TRNSYS 18 and 17 types

Usage:
  trn <command> [arguments] [--trnsys18 | --trnsys18-32 | --trnsys17]

Commands:
  build [dir]             Pack dir/trn.toml into dir/dist/<name>-<version>-<x64|x86>.trnpkg (default: .)
  install <source>[==tag]...
                          Install or replace with a .trnpkg file, or a GitHub or GitLab repo URL's release (default: latest)
  install -r <file>       Install each package listed in a file made by freeze, pinned to its listed release
  update [name[==tag]]    Replace a package with its source's release (default: all but pinned ones, latest)
  uninstall <name>        Remove a package
  show <name>             Show an installed package's info, source and files
  list                    List the installed packages
  freeze                  Print each installed package's source and release, one per line
  init                    Set the folder of each TRNSYS you have, and the default one
  default [trnsys]        Choose the default TRNSYS: trnsys18, trnsys18-32 or trnsys17

Options:
  --trnsys18              Act on TRNSYS 18 (64-bit) instead of the default
  --trnsys18-32           Act on TRNSYS 18 32-bit instead of the default
  --trnsys17              Act on TRNSYS 17 instead of the default
  -h, --help              Show this help and exit
  -v, --version           Show version and exit"""

type
  CliAction* = enum
    caBuild
    caInstall
    caUpdate
    caUninstall
    caShow
    caList
    caFreeze
    caInit
    caDefault
    caHelp ## Show `HelpText` and exit.
    caVersion ## Show the version and exit.

  CliCommand* = object
    ## What the command line asks trn to do.
    action*: CliAction
    target*: string ## The folder or package name to act on, as typed; empty if none was given.
    sources*: seq[string] ## `caInstall`'s arguments, as typed.
    fromList*: bool ## `install -r`: `sources` is one file listing packages, as `trn freeze` prints them.
    trnsys*: string ## TRNSYS chosen with a `--<target>` flag; empty for the default.

func usageError(message: string): ref ValueError =
  ## Returns an error made of `message` followed by a pointer to the help.
  return newException(ValueError, message & "\nRun 'trn --help' for usage.")

proc parseCommandLine*(args: openArray[string]): CliCommand =
  ## Parses trn's arguments, such as `commandLineParams()`; `ValueError` if one is invalid.
  if args.len == 0: # `initOptParser` would parse the process's own command line instead.
    raise usageError("missing command")
  var words: seq[string] = @[]
  var trnsys = ""
  var fromList = false
  var parser = initOptParser(@args)
  for kind, key, _ in parser.getopt():
    case kind
    of cmdShortOption, cmdLongOption:
      case key
      of "help", "h":
        return CliCommand(action: caHelp)
      of "version", "v":
        return CliCommand(action: caVersion)
      of Targets:
        if trnsys != "":
          raise usageError(&"choose one TRNSYS, not --{trnsys} and --{key}")
        trnsys = key
      of "r":
        fromList = true
      else:
        let dashes = if kind == cmdShortOption: "-" else: "--"
        raise usageError("unknown option: " & dashes & key)
    of cmdArgument:
      words.add key
    of cmdEnd:
      discard
  if words.len == 0: # Only flags, such as `trn --trnsys17`.
    raise usageError("missing command")

  let (action, minArgs, maxArgs) =
    case words[0]
    of "build": (caBuild, 0, 1)
    of "install": (caInstall, 1, (if fromList: 1 else: int.high))
    of "update": (caUpdate, 0, 1)
    of "uninstall": (caUninstall, 1, 1)
    of "show": (caShow, 1, 1)
    of "list": (caList, 0, 0)
    of "freeze": (caFreeze, 0, 0)
    of "init": (caInit, 0, 0)
    of "default": (caDefault, 0, 1)
    else: raise usageError("unknown command: " & words[0])
  if words.len - 1 < minArgs:
    raise usageError("missing argument for " & words[0])
  if words.len - 1 > maxArgs:
    raise usageError("unexpected argument: " & words[maxArgs + 1])
  if trnsys != "" and action in {caBuild, caInit, caDefault}:
    raise usageError(&"--{trnsys} doesn't apply to {words[0]}")
  if fromList and action != caInstall:
    raise usageError(&"-r doesn't apply to {words[0]}")

  result = CliCommand(action: action, trnsys: trnsys, fromList: fromList)
  if words.len > 1:
    result.target = words[1]
  elif action == caBuild:
    result.target = "."
  if action == caInstall:
    result.sources = words[1 .. ^1]
