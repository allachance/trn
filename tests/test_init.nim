import std/[json, os, osproc, strutils]
import runner, sample

let (exe, config) = configurableTrn()
let trn17 = trnRoot / "trnsys17"
removeDir(trnRoot)
createDir(trnRoot / "UserLib")
createDir(trn17 / "UserLib")

proc answer(input: string, args: varargs[string]): tuple[output: string, exitCode: int] =
  ## Runs trn with `args`, typing `input` into its questions.
  return execCmdEx(quoteShellCommand(@[exe] & @args), input = input)

# nothing typed: nothing saved
doAssert answer("", "init").exitCode != 0
doAssert answer("\n\n\n", "init").output.contains("no TRNSYS folder entered, nothing saved")
doAssert not fileExists(config)

# a folder without UserLib is asked again, Enter skips, quotes are dropped, then the default is asked
let (output, code) = answer(
  trnRoot / "missing" & "\n\"" & trnRoot & "\"\n\n" & trn17 & "\n0\n2\n", "init")
doAssert code == 0 and "has no UserLib folder" in output, output
doAssert parseFile(config) == %*{"trnsys18": trnRoot, "trnsys17": trn17, "default": "trnsys17"}

# the default TRNSYS is the one acted on, its arch the one installed
let dir = samplePkg()
discard run(exe, "build", dir)
let pkg = dir / "dist" / "demo-1.2.3-x64.trnpkg"
doAssert "trnsys17 needs an x86 package" in run(exe, "install", pkg).output
doAssert run(exe, "install", pkg.replace("-x64", "-x86")).exitCode == 0
doAssert readFile(trn17 / "UserLib" / "ReleaseDLLs" / "demo.dll") == "x86"
doAssert "demo    | 1.2.3" in run(exe, "list").output
doAssert run(exe, "list", "--trnsys18").output == "", "TRNSYS 18 has its own packages"
doAssert "demo 1.2.3 is up to date" in run(exe, "update").output, "update passes the TRNSYS on"
doAssert "trnsys18-32 has no TRNSYS folder set" in run(exe, "list", "--trnsys18-32").output

# trn default
doAssert run(exe, "default", "trnsys18").exitCode == 0
doAssert parseFile(config)["default"].getStr == "trnsys18"
doAssert "unknown TRNSYS" in run(exe, "default", "bogus").output
doAssert "trnsys18-32 has no TRNSYS folder set" in run(exe, "default", "trnsys18-32").output
let chosen = answer("2\n", "default")
doAssert chosen.exitCode == 0 and "* 1) trnsys18" in chosen.output, chosen.output
doAssert parseFile(config)["default"].getStr == "trnsys17"

# trn init again: Enter keeps the folders already set
let again = answer("\n\n\n1\n", "init")
doAssert again.exitCode == 0 and ("[" & trn17 & "], - to remove") in again.output, again.output
doAssert parseFile(config) == %*{"trnsys18": trnRoot, "trnsys17": trn17, "default": "trnsys18"}

# - removes a folder; the only one left becomes the default
let removed = answer("-\n\n\n", "init")
doAssert removed.exitCode == 0, removed.output
doAssert parseFile(config) == %*{"trnsys17": trn17, "default": "trnsys17"}

# removing the last folder deletes the config
let emptied = answer("\n\n-\n", "init")
doAssert emptied.exitCode == 0 and not fileExists(config), emptied.output
doAssert "doesn't know where TRNSYS is installed" in run(exe, "list").output, "first run names no TRNSYS"
doAssert "doesn't know where TRNSYS is installed" in run(exe, "default").output

writeFile(config, "{\"root\": ") # badly hand-edited
doAssert "or delete it" in run(exe, "default").output
doAssert answer(trnRoot & "\n\n\n", "init").exitCode == 0, "trn init repairs an invalid config"
doAssert parseFile(config) == %*{"trnsys18": trnRoot, "default": "trnsys18"}

removeDir(trnRoot)
echo "test_init ok"
