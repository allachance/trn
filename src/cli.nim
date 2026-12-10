## Defines and parses the trn command line.
##
## Owns the command vocabulary: the accepted commands and how many arguments each
## takes. Adding a command means touching this module and its `HelpText`, and the
## dispatch in `trn`.

import std/parseopt

const HelpText* = """
trn - minimal package manager for TRNSYS 18 types

Usage:
  trn <command> [arguments]

Commands:
  build [dir]             Pack dir/trn.toml into dir/dist/<name>-<version>-trnsys18-x64.trnpkg (default: .)
  install <source> [tag]  Install or replace with a .trnpkg file, or a GitHub or GitLab repo URL's release (default: latest)
  update [name] [tag]     Replace a package with its source's release (default: all but pinned ones, latest)
  uninstall <name>        Remove a package
  show <name>             Show an installed package's info, source and files
  list                    List the installed packages
  set [trnsys-folder]     Choose the TRNSYS folder to install into, or show the current one

Options:
  -h, --help              Show this help and exit
  -v, --version           Show version and exit

Exit codes: 0 done  1 error"""

type
  CliAction* = enum
    caBuild
    caInstall
    caUpdate
    caUninstall
    caShow
    caList
    caSet
    caHelp ## Show `HelpText` and exit.
    caVersion ## Show the version and exit.

  CliCommand* = object
    ## What the command line asks trn to do.
    action*: CliAction
    target*: string ## The folder, source or package name to act on; empty if none was given.
    tag*: string ## Release for `caInstall` and `caUpdate`, empty for the latest.

func usageError(message: string): ref ValueError =
  ## Returns an error made of `message` followed by the help.
  return newException(ValueError, message & "\n\n" & HelpText)

proc parseCommandLine*(args: openArray[string]): CliCommand =
  ## Parses trn's arguments, such as `commandLineParams()`; `ValueError` if one is invalid.
  if args.len == 0: # `initOptParser` would parse the process's own command line instead.
    raise usageError("missing command")
  var words: seq[string] = @[]
  var parser = initOptParser(@args)
  for kind, key, _ in parser.getopt():
    case kind
    of cmdShortOption, cmdLongOption:
      case key
      of "help", "h":
        return CliCommand(action: caHelp)
      of "version", "v":
        return CliCommand(action: caVersion)
      else:
        let dashes = if kind == cmdShortOption: "-" else: "--"
        raise usageError("unknown option: " & dashes & key)
    of cmdArgument:
      words.add key
    of cmdEnd:
      discard

  let (action, minArgs, maxArgs) =
    case words[0]
    of "build": (caBuild, 0, 1)
    of "install": (caInstall, 1, 2)
    of "update": (caUpdate, 0, 2)
    of "uninstall": (caUninstall, 1, 1)
    of "show": (caShow, 1, 1)
    of "list": (caList, 0, 0)
    of "set": (caSet, 0, 1)
    else: raise usageError("unknown command: " & words[0])
  if words.len - 1 < minArgs:
    raise usageError("missing argument for " & words[0])
  if words.len - 1 > maxArgs:
    raise usageError("unexpected argument: " & words[maxArgs + 1])

  result = CliCommand(action: action)
  if words.len > 1:
    result.target = words[1]
  elif action == caBuild:
    result.target = "."
  if words.len > 2:
    result.tag = words[2]
