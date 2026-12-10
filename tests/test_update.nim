import std/[json, os, strutils]
import runner, sample

removeDir(trnRoot)
fails("not installed", "update", "demo")

let pkg = installSample()
let dir = pkg.parentDir.parentDir
fails("only works with a GitHub or GitLab URL", "update", "demo", "v1.2.3")
doAssert "demo 1.2.3 is up to date" in ok("update", "demo")

# the same source now holds 1.3.0, without the debug DLL and with a new proforma
let toml = readFile(dir / "trn.toml")
writeFile(dir / "trn.toml", toml.replace("1.2.3", "1.3.0").replace("debug-dll = \"out/dbg/demo.dll\"\n", ""))
writeFile(dir / "out" / "rel" / "demo.dll", "rel 1.3.0")
writeFile(dir / "pf" / "Cat (X)" / "Sub" / "Type2.tmf", "tmf2")
discard ok("build", dir)
removeFile(pkg)
fails("file not found", "update", "demo")
copyFile(dir / "dist" / "demo-1.3.0-trnsys18-x64.trnpkg", pkg)
let dll = trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll"
let debugDll = trnRoot / "UserLib" / "DebugDLLs" / "demo.dll"
let newProforma = trnRoot / "Studio" / "Proformas" / "Cat (X)" / "Sub" / "Type2.tmf"

writeFile(newProforma, "someone else's")
fails("already exists", "update", "demo")
doAssert readFile(dll) == "rel" and readFile(newProforma) == "someone else's"
removeFile(newProforma)

let locked = open(dll) # like TRNSYS running: Windows refuses to delete an open file
fails("can't remove", "update", "demo")
locked.close()
doAssert fileExists(debugDll), "removed although another file is locked"
doAssert "demo 1.2.3" in ok("list"), "a failed update keeps the old version"

doAssert "updated demo 1.2.3 -> 1.3.0" in ok("update", "demo")
doAssert "demo 1.3.0" in ok("list")
doAssert readFile(dll) == "rel 1.3.0" and readFile(newProforma) == "tmf2"
doAssert not fileExists(debugDll), "dropped files are removed"
doAssert "demo 1.3.0 is up to date" in ok("update", "demo")
removeFile(dll) # as if an update had failed halfway
doAssert "updated demo 1.3.0 -> 1.3.0" in ok("update", "demo")
doAssert readFile(dll) == "rel 1.3.0"

# without a name, every package: one that fails doesn't stop the others
let other = getTempDir() / "trn-test-other"
for (name, number) in {"aaa": "1", "zzz": "2"}:
  removeDir(other) # so zzz's turn deletes aaa's .trnpkg
  createDir(other)
  writeFile(other / name & ".dll", name)
  writeFile(other / "trn.toml", "[package]\nname = \"" & name & "\"\nversion = \"1\"\n" &
    "release-dll = \"" & name & ".dll\"\ntypes = [\"" & number & "\"]\n")
  discard ok("build", other)
  discard ok("install", other / "dist" / name & "-1-trnsys18-x64.trnpkg")
removeFile(dll)
fails("not updated: aaa", "update")
doAssert readFile(dll) == "rel 1.3.0"
discard ok("uninstall", "aaa")
doAssert "zzz 1 is up to date" in ok("update")

# a pinned package is only updated by name, which unpins it
# the tag is written by hand: only a GitHub or GitLab install can set it
let record = trnRoot / "trn" / "demo.json"
let pinned = parseFile(record)
pinned["tag"] = %"v1.3.0"
writeFile(record, $pinned)
let output = ok("update")
doAssert "demo is pinned to v1.3.0, skipped" in output and "zzz 1 is up to date" in output
discard ok("update", "demo")
doAssert "demo 1.3.0 is up to date" in ok("update"), "no longer pinned"
removeDir(other)

removeDir(trnRoot)
doAssert ok("update") == "", "nothing installed, nothing to update"
echo "test_update ok"
