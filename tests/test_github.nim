## Needs internet access. Uses GitHub CLI's releases, which always ship a *checksums.txt asset.

import std/[os, strutils]
import github
import runner, sample

createDir(trnRoot)
for url in ["foo", "https://gitlab.com/cli/cli", "https://github.com/cli", "https://github.com/cli/cli/releases"]:
  fails("not a .trnpkg file or https://github.com", "install", url)
fails("octocat/Hello-World doesn't have a release,", "install", "https://github.com/octocat/Hello-World")
fails("cli/cli doesn't have release v0.0.0,", "install", "https://github.com/cli/cli", "v0.0.0")
removeDir(trnRoot)

# trailing ".git/" must be stripped from the repo URL
let f = downloadRelease("https://github.com/cli/cli.git/", "checksums.txt")
doAssert f.startsWith(getTempDir())
doAssert f.endsWith("checksums.txt")
doAssert readFile(f).len > 0
removeFile(f)

# pinned tag
let g = downloadRelease("https://github.com/cli/cli", "checksums.txt", "v2.40.0")
doAssert g.endsWith("gh_2.40.0_checksums.txt")
removeFile(g)

echo "test_github ok"
