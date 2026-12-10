## Needs internet access.

import std/json
import http

doAssert splitUrl("https://api.github.com/repos/a/b?x=1") == ("api.github.com", "/repos/a/b?x=1")
doAssert splitUrl("https://api.github.com") == ("api.github.com", "/")

doAssert parseJson(get("https://api.github.com/repos/nim-lang/Nim"))["full_name"].getStr == "nim-lang/Nim"

echo "test_http ok"
