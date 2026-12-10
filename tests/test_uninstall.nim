import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
fails("not installed", "uninstall", "demo")

discard installSample()
let proformas = trnRoot / "Studio" / "Proformas"
createDir(proformas / "Other")
writeFile(proformas / "Other" / "keep.tmf", "not ours")

let releaseDll = trnRoot / "UserLib" / "ReleaseDLLs" / "demo.dll"
let debugDll = trnRoot / "UserLib" / "DebugDLLs" / "demo.dll"
let record = trnRoot / "trn" / "demo.json"

let locked = open(releaseDll) # like TRNSYS running: Windows refuses to delete an open file
fails("can't remove", "uninstall", "demo")
locked.close()
for file in [proformas / "Cat (X)" / "Sub" / "Type1.tmf", debugDll, releaseDll]:
  doAssert fileExists(file), file & " removed although another file is locked"
doAssert fileExists(record), "a failed removal keeps the record"

doAssert "uninstalled demo" in ok("uninstall", "demo")
doAssert not fileExists(releaseDll)
doAssert not fileExists(debugDll)
doAssert not dirExists(proformas / "Cat (X)"), "empty proforma folders should be removed"
doAssert dirExists(proformas), "never remove Studio/Proformas itself"
doAssert fileExists(proformas / "Other" / "keep.tmf"), "other packages' files stay"
doAssert not dirExists(trnRoot / "trn" / "demo"), "docs folder should be removed"
doAssert not fileExists(record)

removeDir(trnRoot)
echo "test_uninstall ok"
