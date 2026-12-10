import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
fails("not installed", "show", "demo")
discard installSample()
doAssert "\"readme\": \"docs/README.md\"" in ok("show", "demo")

removeDir(trnRoot)
echo "test_show ok"
