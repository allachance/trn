import std/[json, os, strutils]
import runner, sample

let (exe, config) = configurableTrn()
removeDir(trnRoot)
createDir(trnRoot / "UserLib")

doAssert run(exe, "set", trnRoot / "missing").exitCode != 0
doAssert run(exe, "set", trnRoot / "UserLib").exitCode != 0, "a folder without UserLib isn't TRNSYS"
doAssert not fileExists(config), "a refused folder isn't saved"

doAssert run(exe, "set", trnRoot).exitCode == 0
doAssert parseFile(config) == %*{"root": trnRoot}
doAssert run(exe, "set").output.strip == trnRoot, "no folder shows the current one"

writeFile(config, "{\"root\": ") # badly hand-edited
doAssert run(exe, "set", trnRoot).exitCode == 0, "trn set repairs an invalid config"
doAssert parseFile(config) == %*{"root": trnRoot}

removeDir(trnRoot)
echo "test_set ok"
