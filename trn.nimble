import std/strutils

# Package
version = "0.2.1"
author = "Alex Lachance"
description = "minimal package manager for TRNSYS components (Types)"
license = "MIT"
srcDir = "src"
bin = @["trn"]

# Dependencies
requires "nim >= 2.2.12"

# Build configuration
const
  exeName = "trn"
  buildDir = "build"
  cacheDir = buildDir & "/nimcache"
  distDir = "dist"
  target = "x86_64-windows-gnu"
  zigcc = "scripts/zigcc.bat"
  installScript = "scripts/install.ps1"

# Build
proc compileExe() =
  let
    output = buildDir & "/" & exeName & ".exe"
    source = srcDir & "/trn.nim"

  if not fileExists(zigcc):
    quit("Missing zig cc wrapper: " & zigcc)

  mkDir buildDir

  var args: seq[string]
  args.add "nim c"
  args.add "--verbosity:3"
  args.add "--cc:clang"
  args.add "--clang.exe:" & zigcc
  args.add "--clang.linkerexe:" & zigcc
  args.add "--passC:--target=" & target
  args.add "--passL:--target=" & target
  args.add "--passL:-s"
  args.add "-d:NimblePkgVersion=" & version
  args.add "--nimcache:" & cacheDir
  args.add "--out:" & output
  args.add "--os:windows"
  args.add "--cpu:amd64"
  args.add "-d:release"
  args.add "--opt:speed"
  args.add source

  exec args.join(" ")

# Distribution
proc assembleDistribution() =
  let
    packageName = exeName & "-v" & version & "-win_amd64"
    packageDir = distDir & "/" & packageName
    builtExe = buildDir & "/" & exeName & ".exe"

  if not fileExists(builtExe):
    quit("Missing built executable: " & builtExe)

  if dirExists(distDir):
    rmDir distDir

  mkDir packageDir

  cpFile(builtExe, packageDir & "/" & exeName & ".exe")
  cpFile("README.md", packageDir & "/README.md")
  cpFile("LICENSE", packageDir & "/LICENSE")
  cpFile(installScript, packageDir & "/install.ps1")

  # Windows tar (bsdtar): -a picks zip from the extension.
  exec "tar -a -c -f " & packageDir & ".zip -C " & distDir & " " & packageName

# Deploy
proc deployExe() =
  exec "powershell -NoProfile -ExecutionPolicy Bypass -File " & installScript & " " & buildDir & "/" & exeName & ".exe"

# Tasks
task bin, "Build the release executable":
  compileExe()

task dist, "Build and assemble the distribution":
  compileExe()
  assembleDistribution()

task deploy, "Build, assemble the distribution and install trn for the current user":
  compileExe()
  assembleDistribution()
  deployExe()
