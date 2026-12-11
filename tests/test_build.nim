import std/[os, strutils]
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
doAssert not dirExists(getTempDir() / "trn-build"), "staging folder should be cleaned up"

# mistakes in trn.toml
let toml = readFile(dir / "trn.toml")
const Types = "types = [\"3830\"]"
for (expected, good, bad) in [
    ("set types", Types, ""),
    ("types must be an array", Types, "types = \"3830\""),
    ("unknown key debug_dll", "debug-dll", "debug_dll")]:
  doAssert good in toml
  writeFile(dir / "trn.toml", toml.replace(good, bad))
  fails(expected, "build", dir)
writeFile(dir / "trn.toml", "[package]\nname = \"demo\"\nversion = \"1.2.3\"\nreadme = \"docs/README.md\"\n")
fails("nothing to install", "build", dir)

writeFile(dir / "trn.toml", toml.replace("\"demo\"", "\"my-demo\"").replace("1.2.3", "1.2.3-rc1"))
discard ok("build", dir)
doAssert fileExists(dir / "dist" / "my_demo-1.2.3_rc1-x64.trnpkg")

writeFile(dir / "trn.toml", toml)
removeFile(dir / "out" / "rel" / "demo.dll")
fails("file not found", "build", dir)

echo "test_build ok"
