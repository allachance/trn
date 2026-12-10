import std/[json, os, strutils]
import runner, sample

# the config file's TRNSYS folder is the one used
let (exe, config) = configurableTrn()
discard installSample()
createDir(config.parentDir)
writeFile(config, $(%*{"root": trnRoot}))
doAssert "demo 1.2.3" in run(exe, "list").output

writeFile(config, "{\"root\": ") # badly hand-edited
let invalid = run(exe, "list")
doAssert invalid.exitCode != 0 and "or delete it" in invalid.output and "Error: unhandled" notin invalid.output, invalid.output

removeDir(trnRoot)
echo "test_constant ok"
