## Downloads files over HTTPS through Windows' built-in WinHTTP.
##
## Avoids bundling OpenSSL: WinHTTP uses the system TLS stack and certificate
## store, and follows GitHub's redirect to its download host by itself.

import std/[os, strformat, uri]

type HINTERNET = pointer

# Win32 API
proc winHttpOpen(
  agent: WideCString, accessType: int32, proxy, bypass: WideCString, flags: int32,
): HINTERNET {.importc: "WinHttpOpen", dynlib: "winhttp.dll", stdcall.}
  ## Opens a WinHTTP session; returns nil on failure.

proc winHttpConnect(
  session: HINTERNET, host: WideCString, port: uint16, reserved: int32,
): HINTERNET {.importc: "WinHttpConnect", dynlib: "winhttp.dll", stdcall.}
  ## Opens a connection to `host`; returns nil on failure.

proc winHttpOpenRequest(
  connection: HINTERNET, verb, path, version, referrer: WideCString, accept: pointer,
  flags: int32,
): HINTERNET {.importc: "WinHttpOpenRequest", dynlib: "winhttp.dll", stdcall.}
  ## Creates a request handle; returns nil on failure.

proc winHttpSendRequest(
  request: HINTERNET, headers: WideCString, headersLen: int32, optional: pointer,
  optionalLen, totalLen: int32, context: uint,
): int32 {.importc: "WinHttpSendRequest", dynlib: "winhttp.dll", stdcall.}
  ## Sends the request; returns 0 on failure.

proc winHttpReceiveResponse(
  request: HINTERNET, reserved: pointer
): int32 {.importc: "WinHttpReceiveResponse", dynlib: "winhttp.dll", stdcall.}
  ## Waits for the response headers; returns 0 on failure.

proc winHttpQueryHeaders(
  request: HINTERNET, infoLevel: int32, name: WideCString, buffer: pointer,
  bufferLen: var int32, index: pointer,
): int32 {.importc: "WinHttpQueryHeaders", dynlib: "winhttp.dll", stdcall.}
  ## Reads one response header into `buffer`; returns 0 on failure.

proc winHttpReadData(
  request: HINTERNET, buffer: pointer, toRead: int32, bytesRead: var int32
): int32 {.importc: "WinHttpReadData", dynlib: "winhttp.dll", stdcall.}
  ## Reads the next body chunk; `bytesRead` is 0 at the end. Returns 0 on failure.

proc winHttpCloseHandle(
  handle: HINTERNET
): int32 {.importc: "WinHttpCloseHandle", dynlib: "winhttp.dll", stdcall.}
  ## Closes any WinHTTP handle; nil is accepted.

const
  WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY = 4'i32
  WINHTTP_FLAG_SECURE = 0x00800000'i32
  WINHTTP_QUERY_STATUS_CODE = 19'i32
  WINHTTP_QUERY_FLAG_NUMBER = 0x20000000'i32
  HttpsPort = 443'u16
  ReadChunkSize = 65536

proc fail(url: string) {.noreturn.} =
  ## Quits with the last WinHTTP error code (12xxx, see winhttp.h).
  let code = osLastError().int # read before anything else can overwrite it
  quit &"download failed (WinHTTP error {code}): {url}"

# Public API
proc splitUrl*(url: string): tuple[host, path: string] =
  ## Splits an `https://` URL into its host and its path plus query; quits on anything else.
  let uri = parseUri(url)
  if uri.scheme != "https" or uri.hostname == "" or uri.port != "":
    quit &"unsupported URL: {url}"
  result = (uri.hostname, if uri.path == "": "/" else: uri.path)
  if uri.query != "":
    result.path.add "?" & uri.query

proc get*(url: string, notFound = ""): string =
  ## Returns the body of an `https://` URL; quits on any failure or non-200 status,
  ## with the message `notFound`, if given, when that status is 404.
  let (host, path) = splitUrl(url)
  let session = winHttpOpen(
    newWideCString("trn"), WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY, nil, nil, 0
  )
  let connection = winHttpConnect(session, newWideCString(host), HttpsPort, 0)
  let request = winHttpOpenRequest(
    connection, newWideCString("GET"), newWideCString(path), nil, nil, nil,
    WINHTTP_FLAG_SECURE,
  )
  defer:
    discard winHttpCloseHandle(request)
    discard winHttpCloseHandle(connection)
    discard winHttpCloseHandle(session)
  if request == nil or winHttpSendRequest(request, nil, 0, nil, 0, 0, 0) == 0 or
      winHttpReceiveResponse(request, nil) == 0:
    fail(url)

  var status = 0'i32
  var statusSize = int32(sizeof(status))
  discard winHttpQueryHeaders(
    request, WINHTTP_QUERY_STATUS_CODE or WINHTTP_QUERY_FLAG_NUMBER, nil, addr status,
    statusSize, nil,
  )
  if status == 404 and notFound != "":
    quit notFound
  if status != 200:
    quit &"HTTP {status}: {url}"

  result = ""
  var bytesRead = 0'i32
  while true:
    let start = result.len
    result.setLen(start + ReadChunkSize)
    if winHttpReadData(request, addr result[start], ReadChunkSize, bytesRead) == 0:
      fail(url)
    result.setLen(start + bytesRead)
    if bytesRead == 0:
      break
