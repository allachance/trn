import std/json
import manifest

# name and version become file names, so path characters must not get through
const Head = "[package]\nname = 'a-b_1'\nversion = '1.2.0-rc.1+x'\n"
doAssert parseManifest(Head & "types = ['3830', '56']")["types"].len == 2
for bad in ["", "package = 'x'", "[package]", "[package]\nname = 'a'", "[package]\nname = '../a'\nversion = '1'",
            "[package]\nname = 'a'\nversion = '../1'", "[package]\nname = ['a']\nversion = '1'",
            Head & "types = ['Type56']", Head & "types = ['056']", Head & "types = ['']"]:
  doAssertRaises(ValueError): discard parseManifest(bad)

echo "test_manifest ok"
