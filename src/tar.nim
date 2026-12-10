## Runs Windows' own tar, which reads and writes the zip files `.trnpkg` are.

import std/[os, osproc]

proc tar*(args: varargs[string]): string =
  ## Runs tar.exe with `args` and returns its output; quits on failure.
  let tarExe = getEnv("SystemRoot", r"C:\Windows") / "System32" / "tar.exe"
  let (output, exitCode) = execCmdEx(quoteShellCommand(tarExe & @args))
  if exitCode != 0:
    quit "tar failed: " & output
  result = output
