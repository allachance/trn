import std/[os, strutils]
import runner, sample

fails("trn --help")
fails("trn --help", "bogus")
doAssert "Usage:" in ok("--help")
discard ok("--version")

removeDir(trnRoot)
createDir(trnRoot)
fails("error: ", "build", trnRoot) # no trn.toml there: a message, not a stack trace

removeDir(trnRoot)
echo "test_trn ok"
