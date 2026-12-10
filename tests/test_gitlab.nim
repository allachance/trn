## Needs internet access. Uses GitLab CLI's releases, which always ship a checksums.txt asset.

import std/[os, strutils]
import hosts/gitlab
import runner, sample

createDir(trnRoot)
for url in ["https://gitlab.com/cli", "http://gitlab.com/cli/cli", "https://gitlab.com/cli/cli/-/releases"]:
  fails("not a .trnpkg file or https://gitlab.com", "install", url)
fails("doesn't have a release,", "install", "https://gitlab.com/gitlab-org/trn-no-such-project")
fails("doesn't have release v0.0.0,", "install", "https://gitlab.com/gitlab-org/cli", "v0.0.0")
fails("no .trnpkg in release v", "install", "https://gitlab.com/gitlab-org/cli")

# trailing ".git/" must be stripped from the project URL
let f = downloadRelease("https://gitlab.com/gitlab-org/cli.git/", "checksums.txt")
doAssert f.startsWith(getTempDir())
doAssert "glab_" in readFile(f)

# pinned tag
let g = downloadRelease("https://gitlab.com/gitlab-org/cli", "checksums.txt", "v1.50.0")
doAssert "glab_1.50.0_" in readFile(g)
removeFile(g)

removeDir(trnRoot)
echo "test_gitlab ok"
