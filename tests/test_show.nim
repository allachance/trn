import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
fails("not installed", "show", "demo")
discard installSample()
let shown = ok("show", "demo")
doAssert "\nreadme:        docs/README.md\n" in shown, shown
doAssert "\ntypes:         3830\n" in shown, "arrays print inline"
doAssert "\nfiles:\n  UserLib/ReleaseDLLs/demo.dll\n" in shown, "files print one per line"
doAssert "tag:" notin shown, "empty fields are skipped"

removeDir(trnRoot)
echo "test_show ok"
