import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
doAssert ok("list").strip == ""
discard installSample()
doAssert ok("list").strip == "demo 1.2.3  demo.dll"

removeDir(trnRoot)
echo "test_list ok"
