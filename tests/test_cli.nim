import cli

proc parsed(args: varargs[string]): (CliAction, string, string) =
  ## Returns what trn would do with `args`: the action, its target and its tag.
  let command = parseCommandLine(args)
  return (command.action, command.target, command.tag)

doAssert parsed("build") == (caBuild, ".", "")
doAssert parsed("build", "dir") == (caBuild, "dir", "")
doAssert parsed("install", r"C:\a b\x.trnpkg") == (caInstall, r"C:\a b\x.trnpkg", "")
doAssert parsed("install", "https://github.com/a/b", "v1") == (caInstall, "https://github.com/a/b", "v1")
doAssert parsed("update", "demo", "v1") == (caUpdate, "demo", "v1")
doAssert parsed("update") == (caUpdate, "", "")
doAssert parsed("uninstall", "demo") == (caUninstall, "demo", "")
doAssert parsed("show", "demo") == (caShow, "demo", "")
doAssert parsed("list") == (caList, "", "")
doAssert parsed("init") == (caInit, "", "")
doAssert parsed("default") == (caDefault, "", "")
doAssert parsed("default", "trnsys17") == (caDefault, "trnsys17", "")
doAssert parseCommandLine(["list"]).trnsys == ""
doAssert parseCommandLine(["install", "--trnsys18-32", "x.trnpkg"]).trnsys == "trnsys18-32"
doAssert parseCommandLine(["update", "--trnsys17"]).trnsys == "trnsys17"
doAssert parsed("-h") == (caHelp, "", "")
doAssert parsed("install", "--help") == (caHelp, "", "")
doAssert parsed("--version") == (caVersion, "", "")

let none: seq[string] = @[]
for bad in [none, @["bogus"], @["Build"], @["--bogus"], @["list", "-x"], @["install"], @["show"],
            @["build", "a", "b"], @["list", "a"], @["show", "a", "b"], @["update", "a", "b", "c"],
            @["--trnsys17"], @["list", "--trnsys18", "--trnsys17"], @["build", "--trnsys17"],
            @["init", "--trnsys18"], @["default", "--trnsys17"], @["init", "a"], @["list", "--trnsys32"]]:
  doAssertRaises(ValueError): discard parseCommandLine(bad)

echo "test_cli ok"
