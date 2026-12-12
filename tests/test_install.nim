import std/[json, os, strutils]
import tar
import runner, sample

removeDir(trnRoot)
fails("TRNSYS folder not found", "install", "missing.trnpkg")
createDir(trnRoot)
fails("file not found", "install", "missing.trnpkg")
for source in ["foo", "github.com/owner/repo", r"C:\foo"]:
  fails("not a .trnpkg file or a repository URL", "install", source)
fails("can't install from githb.com: only github.com and gitlab.com", "install", "https://githb.com/owner/repo")
for word in ["a==", "==v1"]:
  fails("expected <source>==<tag>, got: " & word, "install", word)
  fails("expected <source>==<tag>, got: " & word, "update", word)

let pkg = installSample()
let proformas = trnRoot / "Studio" / "Proformas"
doAssert readFile(trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll") == "rel"
doAssert readFile(trnRoot / "UserLib" / "DebugDLLs" / "demo.dll") == "dbg"
doAssert readFile(proformas / "Cat (X)" / "Sub" / "Type1.tmf") == "tmf"
doAssert readFile(proformas / "Cat (X)" / "Sub" / "Type1.bmp") == "bmp"
doAssert readFile(trnRoot / "trn" / "demo" / "LICENSE") == "lic"
doAssert readFile(trnRoot / "trn" / "demo" / "README.md") == "readme"
doAssert not fileExists(trnRoot / "trn.toml")
let record = trnRoot / "trn" / "demo.json"
let rec = parseFile(record)
doAssert rec["version"].getStr == "1.2.3"
doAssert rec["source"].getStr == pkg
doAssert rec["readme"].getStr == "docs/README.md", "the whole [package] table is kept"
doAssert rec["files"].len == 6

fails("only works with a GitHub or GitLab URL", "install", pkg & "==v1.2.3")

# installing over an installed package replaces it, even at the same version
let demo = pkg.parentDir.parentDir
writeFile(demo / "out" / "rel" / "demo.dll", "rebuilt")
discard ok("build", demo)
doAssert "updated demo 1.2.3 -> 1.2.3" in ok("install", pkg)
doAssert readFile(trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll") == "rebuilt"

# a newer file becomes the source `trn update` reads
let toml = readFile(demo / "trn.toml")
writeFile(demo / "trn.toml", toml.replace("1.2.3", "1.3.0"))
discard ok("build", demo)
let newer = demo / "dist" / "demo-1.3.0-x64.trnpkg"
doAssert "updated demo 1.2.3 -> 1.3.0" in ok("install", newer)
doAssert parseFile(record)["source"].getStr == newer
doAssert ok("list").strip == "Package | Version | DLLs\n--------+---------+---------\ndemo    | 1.3.0   | demo.dll"

# another package with the same Type number, under another DLL name
let other = getTempDir() / "trn-test-other"
removeDir(other)
createDir(other / "trn")
writeFile(other / "other.dll", "other")
writeFile(other / "trn.toml", "[package]\nname = \"other\"\nversion = \"1\"\n" &
  "types = [\"99\", \"3830\"]\n[x64]\nrelease-dll = \"other.dll\"\n")
discard ok("build", other)
fails("Type 3830 is already provided by demo", "install", other / "dist" / "other-1-x64.trnpkg")
doAssert not fileExists(trnRoot / "UserLib" / "ReleaseDLLs" / "other.dll")

# a hand-made package can't plant its own install record, whose files uninstall would delete
writeFile(other / "trn" / "other.json", "{}")
discard tar("-c", "--format", "zip", "-f", other / "evil.trnpkg", "-C", other, "trn.toml", "trn/other.json")
fails("outside the folders", "install", other / "evil.trnpkg")
doAssert not fileExists(trnRoot / "trn" / "other.json")
removeDir(other)

# a file trn didn't install is never overwritten
removeDir(trnRoot)
let clash = trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll"
createDir(clash.parentDir)
writeFile(clash, "someone else's")
fails("already exists", "install", pkg)
doAssert readFile(clash) == "someone else's"
doAssert not fileExists(record), "a refused install leaves no record"
removeFile(clash)
doAssert "installed demo 1.2.3" in ok("install", pkg)

# an x86 package is for TRNSYS 18 32-bit or 17, not the default TRNSYS 18 (64-bit)
let pkg86 = pkg.replace("-x64", "-x86")
fails("is built for x86, trnsys18 needs an x64 package", "install", pkg86)
fails("is built for x64, trnsys17 needs an x86 package", "install", pkg, "--trnsys17")
doAssert "updated demo" in ok("install", pkg86, "--trnsys17")
doAssert readFile(trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll") == "x86"

removeDir(trnRoot)
echo "test_install ok"
