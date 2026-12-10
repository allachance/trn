## Parses examples/trn.toml, so the documented example is guaranteed to be readable by trn.

import std/[json, os]
import toml

let cfg = parseToml(readFile(currentSourcePath.parentDir / ".." / "examples" / "trn.toml"))

doAssert cfg["package"]["name"].getStr == "example-type"
doAssert cfg["package"]["version"].getStr == "0.11.0"
doAssert cfg["package"]["author"].getStr == "John Doe"
doAssert cfg["package"]["release-dll"].getStr == "path/to/release/example-type.dll"
doAssert cfg["package"]["debug-dll"].getStr == "path/to/debug/example-type.dll"
doAssert cfg["package"]["readme"].getStr == "path/to/README.md"
doAssert cfg["package"]["license-files"][0].getStr == "path/to/LICENSE"
doAssert cfg["package"]["types"][0].getStr == "3830"
doAssert cfg["package"]["proformas"].getStr == "path/to/proformas"

# unsupported TOML is an error, not silently misread
doAssertRaises(ValueError): discard parseToml("version = 1")
doAssertRaises(ValueError): discard parseToml("[[target]]")
doAssertRaises(ValueError): discard parseToml("""proformas = { from = "a" }""")

# truncated input is a ValueError, not an IndexDefect
for bad in ["key =", "key = \"abc", "key = \"abc\\", "key = 'abc", "key = [\"a\"", "key = [", "[table", "key"]:
  doAssertRaises(ValueError): discard parseToml(bad)

# escapes: only \\ and \" are allowed, so a Windows path in "double quotes" can't be silently mangled
doAssert parseToml("p = \"a\\\\b\\\"c\"")["p"].getStr == "a\\b\"c"
doAssert parseToml("p = 'C:\\TRNSYS18'")["p"].getStr == "C:\\TRNSYS18"
doAssertRaises(ValueError): discard parseToml("p = \"C:\\TRNSYS18\"")

# duplicates and missing commas are errors, not silent overwrites or merges
for bad in ["a = 'x'\na = 'y'", "[p]\n[p]", "p = 'x'\n[p]", "a = ['x' 'y']"]:
  doAssertRaises(ValueError): discard parseToml(bad)
doAssert parseToml("a = ['x', 'y',]")["a"].len == 2

echo "test_toml ok"
