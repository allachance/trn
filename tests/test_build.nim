import std/[algorithm, os, sequtils, strutils]
import tar
import runner, sample

let dir = samplePkg()
doAssert "built" in ok("build", dir)
let pkg = dir / "dist" / "demo-1.2.3-x64.trnpkg"
doAssert fileExists(pkg)

let entries = tar("-tf", pkg).splitLines
for e in ["trn.toml", "UserLib/ReleaseDLLs/demo.dll", "UserLib/DebugDLLs/demo.dll",
          "Studio/Proformas/Cat (X)/Sub/Type1.tmf", "Studio/Proformas/Cat (X)/Sub/Type1.bmp",
          "trn/demo/LICENSE", "trn/demo/README.md"]:
  doAssert e in entries, e & " missing from " & $entries
# execCmdEx appends a newline to the last line of output
doAssert tar("-xOf", pkg, "UserLib/ReleaseDLLs/demo.dll").strip == "rel"
doAssert tar("-xOf", pkg, "UserLib/DebugDLLs/demo.dll").strip == "dbg"
doAssert tar("-xOf", pkg, "trn.toml").startsWith("arch = \"x64\""), "install checks the arch"
doAssert not dirExists(getTempDir() / "trn-build"), "staging folder should be cleaned up"

# the [x86] table is its own package, with the shared files but none of [x64]'s
let pkg86 = dir / "dist" / "demo-1.2.3-x86.trnpkg"
let entries86 = tar("-tf", pkg86).splitLines.filterIt(not it.endsWith("/") and it != "")
doAssert entries86.sorted == @["UserLib/ReleaseDLLs/demo.dll", "trn.toml", "trn/demo/LICENSE",
                               "trn/demo/README.md"], $entries86
doAssert tar("-xOf", pkg86, "UserLib/ReleaseDLLs/demo.dll").strip == "x86"
doAssert tar("-xOf", pkg86, "trn.toml").startsWith("arch = \"x86\"")

# mistakes in trn.toml
let toml = readFile(dir / "trn.toml")
const Types = "types = [\"3830\"]"
for (expected, good, bad) in [
    ("set types", Types, ""),
    ("types must be an array", Types, "types = \"3830\""),
    ("unknown key debug_dll in [x64]", "debug-dll", "debug_dll"),
    ("unknown key release-dll in [package]", "[x64]\n", ""),
    ("unknown table or key x32", "[x86]", "[x32]"),
    ("[x86] has nothing to install", "release-dll = \"out/x86/demo.dll\"", "")]:
  doAssert good in toml
  writeFile(dir / "trn.toml", toml.replace(good, bad))
  fails(expected, "build", dir)
writeFile(dir / "trn.toml", "[package]\nname = \"demo\"\nversion = \"1.2.3\"\nreadme = \"docs/README.md\"\n")
fails("nothing to install", "build", dir)

writeFile(dir / "trn.toml", toml.replace("\"demo\"", "\"my-demo\"").replace("1.2.3", "1.2.3-rc1"))
discard ok("build", dir)
doAssert fileExists(dir / "dist" / "my_demo-1.2.3_rc1-x64.trnpkg")
doAssert fileExists(dir / "dist" / "my_demo-1.2.3_rc1-x86.trnpkg")

writeFile(dir / "trn.toml", toml)
removeFile(dir / "out" / "rel" / "demo.dll")
fails("file not found", "build", dir)

echo "test_build ok"
