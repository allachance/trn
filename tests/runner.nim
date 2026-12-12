## Shared: runs the trn executable, to test what it prints and the errors it quits on.

import std/[os, osproc, strutils]
import sample

proc compileTrn(exe, root: string) =
  ## Compiles trn to `exe`, with `root` as its TRNSYS folder, or the `trn init` config's if empty.
  let src = currentSourcePath.parentDir / ".." / "src" / "trn.nim"
  let (msg, code) = execCmdEx(quoteShellCommand(
    ["nim", "c", "--hints:off", "-d:trnRoot=" & root, "-o:" & exe, src]))
  doAssert code == 0, msg

let testExe = getTempDir() / "trn-test.exe"
compileTrn(testExe, trnRoot)

proc run*(exe: string, args: varargs[string]): tuple[output: string, exitCode: int] =
  ## Runs `exe` with `args` and returns its output and exit code.
  return execCmdEx(quoteShellCommand(@[exe] & @args))

proc ok*(args: varargs[string]): string =
  ## Runs trn with `args` and returns its output; fails the test if trn does.
  let (output, code) = run(testExe, args)
  doAssert code == 0, output
  return output

proc fails*(expected: string, args: varargs[string]) =
  ## Checks that trn with `args` fails with `expected` in its output.
  let (output, code) = run(testExe, args)
  doAssert code != 0 and expected in output, output

proc installSample*(): string =
  ## Installs the sample package into an empty TRNSYS folder and returns its .trnpkg.
  removeDir(trnRoot)
  createDir(trnRoot)
  let dir = samplePkg()
  discard ok("build", dir)
  result = dir / "dist" / "demo-1.2.3-x64.trnpkg"
  discard ok("install", result)

proc configurableTrn*(): tuple[exe, config: string] =
  ## Returns a trn that reads its TRNSYS folder from `config`, a scratch file that doesn't exist yet.
  let exe = getTempDir() / "trn-test-noroot.exe"
  compileTrn(exe, "")
  # after compiling, which needs the real one: the tests must not touch the user's own config
  let appData = getTempDir() / "trn-test-appdata"
  removeDir(appData)
  putEnv("LOCALAPPDATA", appData)
  return (exe, appData / "trn" / "config.json")
