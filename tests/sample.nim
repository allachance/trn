## Shared fixture: a small package folder ready for `trn build`.

import std/os

const trnRoot* {.strdefine.} = ""
doAssert trnRoot != "" and trnRoot != r"C:\TRNSYS18", "tests must run with tests/config.nims"

proc samplePkg*(): string =
  ## fresh folder with a trn.toml, two DLLs, a proforma, license and readme; builds to dist/demo-1.2.3-trnsys18-x64.trnpkg
  result = getTempDir() / "trn-test-pkg"
  removeDir(result)
  for (path, content) in {
      "trn.toml": "[package]\nname = \"demo\"\nversion = \"1.2.3\"\n" &
        "types = [\"3830\"]\nreadme = \"docs/README.md\"\nlicense-files = [\"LICENSE\"]\n" &
        "release-dll = \"out/rel/demo.dll\"\ndebug-dll = \"out/dbg/demo.dll\"\nproformas = \"pf\"\n",
      "out/rel/demo.dll": "rel",
      "out/dbg/demo.dll": "dbg",
      "LICENSE": "lic",
      "docs/README.md": "readme",
      "pf/Cat (X)/Sub/Type1.tmf": "tmf",
      "pf/Cat (X)/Sub/Type1.bmp": "bmp"}:
    createDir((result / path).parentDir)
    writeFile(result / path, content)
