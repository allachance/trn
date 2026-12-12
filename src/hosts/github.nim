## Finds and downloads a release asset from a GitHub repository.

import std/[json, os, strformat, strutils, uri]
import ../[config, http]

proc splitRepo(repoUrl: string): string =
  ## Returns the `owner/repo` of a `https://github.com/owner/repo` URL; quits on anything else.
  let uri = parseUri(repoUrl)
  result = uri.path.strip(chars = {'/'})
  result.removeSuffix(".git")
  let parts = result.split('/')
  if uri.scheme != "https" or uri.hostname != "github.com" or parts.len != 2 or "" in parts:
    quit &"not a .trnpkg file or https://github.com/owner/repo URL: {repoUrl}"

proc downloadRelease*(repoUrl, suffix: string, tag = Latest): tuple[file, tag: string] =
  ## Downloads release `tag`'s first asset ending in `suffix` into %TEMP%; returns its path,
  ## or "" if it has none, and the release's actual tag.
  let repo = splitRepo(repoUrl)
  let which = if tag == Latest: "latest" else: "tags/" & tag
  let wanted = if tag == Latest: "a release" else: "release " & tag
  # GitHub answers 404 in all three cases.
  let notFound = &"https://github.com/{repo} doesn't have {wanted}, or is private or misspelled"
  let release = parseJson(get(&"https://api.github.com/repos/{repo}/releases/{which}", notFound))
  let actual = release["tag_name"].getStr
  for asset in release["assets"]:
    if asset["name"].getStr.endsWith(suffix):
      let path = getTempDir() / asset["name"].getStr
      writeFile(path, get(asset["browser_download_url"].getStr))
      return (path, actual)
  return ("", actual)
