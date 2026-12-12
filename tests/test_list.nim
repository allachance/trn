import std/[os, strutils]
import runner, sample

removeDir(trnRoot)
doAssert ok("list").strip == ""
discard installSample()
doAssert ok("list").strip == "Package | Version | DLLs\n--------+---------+---------\ndemo    | 1.2.3   | demo.dll"
writeFile(trnRoot / "trn" / "logic-gates.json",
  """{"name": "logic-gates", "version": "0.10.0", "files": ["UserLib/ReleaseDLLs/a.dll", "x.tmf"]}""")
doAssert ok("list").strip ==
  "Package     | Version | DLLs\n------------+---------+---------\ndemo        | 1.2.3   | demo.dll\nlogic-gates | 0.10.0  | a.dll",
  "columns line up"

removeDir(trnRoot)
echo "test_list ok"
