## trn - minimal package manager for TRNSYS 18 and 17 types.
##
## A .trnpkg is a zip whose paths mirror the TRNSYS root (UserLib/..., Studio/Proformas/...)
## plus the trn.toml it was built from. Installing = copying its files into the TRNSYS folder.

import std/os
import ./[cli, config]
import ./commands/[build, freeze, init, install, list, show, uninstall, update]

const NimblePkgVersion {.strdefine.} = "unknown"

when isMainModule:
  try:
    let command = parseCommandLine(commandLineParams())
    if command.trnsys != "":
      useTarget(command.trnsys)
    case command.action
    of caBuild: build(command.target)
    of caInstall: install(command.sources, command.fromList)
    of caUpdate: update(command.target)
    of caUninstall: uninstall(command.target)
    of caShow: show(command.target)
    of caList: list()
    of caFreeze: freeze()
    of caInit: init()
    of caDefault: setDefault(command.target)
    of caHelp: echo HelpText
    of caVersion: echo NimblePkgVersion
  except CatchableError as e:
    quit "error: " & e.msg
