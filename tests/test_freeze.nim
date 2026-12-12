import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
doAssert ok("freeze") == ""
let pkg = installSample()
doAssert ok("freeze").strip == absolutePath(pkg), "a local package is its path, without a release"

writeFile(trnRoot / "trn" / "remote.json",
  """{"name": "remote", "source": "https://github.com/a/remote", "tag": "", "release": "v1.0.0"}""")
doAssert "\nhttps://github.com/a/remote==v1.0.0" in ok("freeze"), "a remote package has its release"

writeFile(trnRoot / "trn" / "old.json", """{"name": "old", "source": "https://github.com/a/old"}""")
let frozen = ok("freeze")
doAssert "\nhttps://github.com/a/old\n" in frozen, "a record from before releases were saved"
doAssert "no release recorded for old" in frozen, "and a warning to update it"

writeFile(trnRoot / "trn" / "gone.json", """{"name": "gone", "source": "C:/nowhere/gone.trnpkg"}""")
let missing = ok("freeze")
doAssert "source file missing for gone: C:/nowhere/gone.trnpkg" in missing, "a local file that's gone"
doAssert "no release recorded for gone" notin missing, "isn't told to update"

# install -r reinstalls what freeze printed, and goes on past a line that fails
let list = getTempDir() / "trn-test-packages.txt"
removeDir(trnRoot)
createDir(trnRoot)
writeFile(list, "\xEF\xBB\xBF# comment\n\nmissing.trnpkg\r\n" & absolutePath(pkg) & "\r\n")
fails("not installed:\n  missing.trnpkg", "install", "-r", list)
doAssert ok("freeze").strip == absolutePath(pkg), "the line after a failed one is installed"

# so does install with several sources
removeDir(trnRoot)
createDir(trnRoot)
fails("expected <source>==<tag>, got: b==", "install", pkg, "b==")
doAssert ok("freeze") == "", "a bad tag stops before anything is installed"
fails("not installed:\n  missing.trnpkg", "install", "missing.trnpkg", pkg)
doAssert ok("freeze").strip == absolutePath(pkg), "the source after a failed one is installed"
writeFile(list, "\xFF\xFEx\x00")
fails("is UTF-16, save it as UTF-8", "install", "-r", list)
fails("file not found", "install", "-r", "missing.txt")
removeFile(list)

removeDir(trnRoot)
echo "test_freeze ok"
