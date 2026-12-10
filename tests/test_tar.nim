import std/[os, strutils]
import tar

let dir = getTempDir() / "trn-test-tar"
removeDir(dir)
createDir(dir)
writeFile(dir / "a.txt", "hello")
let zip = dir / "x.zip"

discard tar("-c", "--format", "zip", "-f", zip, "-C", dir, "a.txt")
doAssert tar("-tf", zip).strip == "a.txt"
doAssert tar("-xOf", zip, "a.txt").strip == "hello" # execCmdEx appends a newline

removeDir(dir)
echo "test_tar ok"
