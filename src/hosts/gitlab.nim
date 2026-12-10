## Finds and downloads a release asset from a GitLab project, on gitlab.com or self-hosted.

import std/[json, os, strformat, strutils, uri]
import ../[constant, http]

proc splitProject(projectUrl: string): tuple[host, project: string] =
  ## Splits a `https://host/group/project` URL, whose groups can be nested; quits on anything else.
  let uri = parseUri(projectUrl)
  result = (uri.hostname, uri.path.strip(chars = {'/'}))
  result.project.removeSuffix(".git")
  let parts = result.project.split('/')
  # A "-" part starts a project's pages, such as /-/releases.
  if uri.scheme != "https" or parts.len < 2 or "" in parts or "-" in parts:
    quit &"not a .trnpkg file or https://{uri.hostname}/group/project URL: {projectUrl}"

proc downloadRelease*(projectUrl, suffix: string, tag = Latest): string =
  ## Downloads release `tag`'s first asset ending in `suffix` into %TEMP% and returns its path.
  let (host, project) = splitProject(projectUrl)
  let which = if tag == Latest: "permalink/latest" else: encodeUrl(tag, usePlus = false)
  let wanted = if tag == Latest: "a release" else: "release " & tag
  # GitLab answers 404 in all three cases.
  let notFound = &"https://{host}/{project} doesn't have {wanted}, or is private or misspelled"
  let api = &"https://{host}/api/v4/projects/{encodeUrl(project, usePlus = false)}/releases/{which}"
  let release = parseJson(get(api, notFound))
  for link in release["assets"]["links"]:
    let url = link["url"].getStr
    # The name is a free-form label, so it can't be trusted as a file name either.
    if link["name"].getStr.endsWith(suffix) or decodeUrl(url, decodePlus = false).endsWith(suffix):
      result = getTempDir() / "trn-download-" & suffix
      writeFile(result, get(url))
      return result
  quit &"no {suffix} in release {release[\"tag_name\"].getStr} of https://{host}/{project}"
