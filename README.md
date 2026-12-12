# trn - a minimal package manager for TRNSYS

-----------------

<p align="left">
  <a href="https://github.com/allachance/trn/actions/workflows/build.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/allachance/trn/build.yml?label=CI"></a>
  <a href="https://www.trnsys.com/"><img alt="TRNSYS 18 | 17" src="https://img.shields.io/badge/TRNSYS-18%20%7C%2017-yellow"></a>
  <img alt="Platform - Windows x64" src="https://img.shields.io/badge/platform-Windows%20x64-lightgrey">
  <a href="LICENSE"><img alt="License - MIT" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
</p>

trn installs, updates, and removes TRNSYS components (Types) with a single command. It bundles
their DLLs and proformas into a single `.trnpkg` file, installable from disk or straight
from a GitHub or GitLab release.

## Requirements

- TRNSYS 17 or 18
- Windows x64

## Installation

Each method below adds the folder of `trn.exe` to your user PATH; open a new terminal to use
it.

### Installation script

Download the zip from the latest [release](https://github.com/allachance/trn/releases), extract
it, then run from that folder:

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

### Manually

Download the zip from the latest [release](https://github.com/allachance/trn/releases), copy
`trn.exe` into a folder of your choice (recommended: `%LOCALAPPDATA%\trn`), then paste in
PowerShell opened in that folder:

```powershell
[Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path', 'User') + ";$PWD", 'User')
```

### winget

> [!NOTE]
> TODO: not published yet.

## Usage

Run once to set your TRNSYS folders and the default one:

```powershell
trn init
```

Then manage packages:

```powershell
trn install https://github.com/example/example-type
trn list
trn update
trn uninstall example-type
```

Commands act on the default TRNSYS; add `--trnsys18`, `--trnsys18-32`, or `--trnsys17` to act
on another. `trn -h` shows the help, `trn -v` the version.

### Commands

- [`trn init`](#trn-init): Set the folder of each TRNSYS you have, and the default one
- [`trn default`](#trn-default): Choose the default TRNSYS
- [`trn install`](#trn-install): Install packages
- [`trn update`](#trn-update): Update packages
- [`trn uninstall`](#trn-uninstall): Remove a package
- [`trn list`](#trn-list): List installed packages
- [`trn freeze`](#trn-freeze): Print installed packages as `trn install` arguments
- [`trn show`](#trn-show): Show an installed package's info, source, and files
- [`trn build`](#trn-build): Build `.trnpkg` files from a `trn.toml`

## trn init

Set the folder of each TRNSYS you have, and the default one.

Asks for the folder of each TRNSYS (TRNSYS 18 64-bit, TRNSYS 18 32-bit, TRNSYS 17), then which
one is the default. Run it once before installing anything.

Run it again to add or fix one: Enter keeps a folder already set, `-` removes it.

```
trn init
```

## trn default

Choose the default TRNSYS.

Commands that act on a TRNSYS use the default one unless given `--trnsys18`, `--trnsys18-32`,
or `--trnsys17`.

```
trn default [TRNSYS]
```

### Arguments

- `TRNSYS`

  The TRNSYS to make the default.

  If omitted, lists the TRNSYS set by `trn init` to pick from.

  Possible values:

  - `trnsys18`: TRNSYS 18 (64-bit)
  - `trnsys18-32`: TRNSYS 18 32-bit
  - `trnsys17`: TRNSYS 17

## trn install

Install packages.

Installs or replaces each package from a `.trnpkg` file, or from the release of a public
GitHub or GitLab repository. One that fails doesn't stop the others.

Installing with a tag pins the package to that release; `trn update` then skips it.

```
trn install [OPTIONS] <SOURCE>...
trn install [OPTIONS] -r <FILE>
```

### Arguments

- `SOURCE`

  A path to a `.trnpkg` file, or a GitHub or GitLab repository URL.

  Append `==<tag>` to a URL to install that release instead of the latest.

### Options

- `-r <FILE>`

  Install each package listed in `FILE`, as printed by `trn freeze`, pinned to its listed
  release.

  Blank lines and lines starting with `#` are skipped.

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

### Examples

```powershell
trn install path/to/example-type.trnpkg
trn install https://github.com/example/example-type
trn install https://github.com/example/example-type==v1.2.0
trn install https://gitlab.com/group/example-type --trnsys17
trn install -r packages.txt
```

## trn update

Update packages.

Replaces each package with its source's latest release.

> [!NOTE]
> Close TRNSYS before updating.

```
trn update [OPTIONS] [NAME]
```

### Arguments

- `NAME`

  The package to update.

  If omitted, updates every package not pinned to a release.

  Append `==<tag>` to update to that release and pin the package to it. Updating a pinned
  package by name without a tag unpins it.

### Options

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

### Examples

```powershell
trn update
trn update example-type
trn update example-type==v1.2.0
```

## trn uninstall

Remove a package.

> [!NOTE]
> Close TRNSYS before uninstalling.

```
trn uninstall [OPTIONS] <NAME>
```

### Arguments

- `NAME`

  The package to remove.

### Options

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

## trn list

List installed packages.

```
trn list [OPTIONS]
```

### Options

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

## trn freeze

Print installed packages as `trn install` arguments.

Prints each installed package's source and installed release, one per line. Save the output
to a file to reinstall the same packages elsewhere with `trn install -r`.

```
trn freeze [OPTIONS]
```

### Options

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

### Examples

```powershell
trn freeze > packages.txt
```

## trn show

Show an installed package's info, source, and files.

```
trn show [OPTIONS] <NAME>
```

### Arguments

- `NAME`

  The package to show.

### Options

- `--trnsys18`, `--trnsys18-32`, `--trnsys17`

  Act on this TRNSYS instead of the default.

## trn build

Build `.trnpkg` files from a `trn.toml`.

Builds one `.trnpkg` per [`[x64]` and `[x86]`](#x64-and-x86) table of `DIR/trn.toml` into
`DIR/dist/`:

- `<name>-<version>-x64.trnpkg` for TRNSYS 18 (64-bit)
- `<name>-<version>-x86.trnpkg` for TRNSYS 18 32-bit and TRNSYS 17

`trn install` picks the one matching the TRNSYS it acts on.

To publish on GitHub, attach the `.trnpkg` files to a release; anyone can then install them
from the repository's URL. On GitLab, upload each `.trnpkg` to the project's generic package
registry, then add its `/api/v4/.../packages/generic/...` URL to a release as a link.

```
trn build [DIR]
```

### Arguments

- `DIR`

  The folder holding the `trn.toml`.

  Defaults to the current folder.

## trn.toml

Paths are relative to the `trn.toml`. `[package]` holds what both architectures share; an
`[x64]` and/or `[x86]` table holds the files of each, at least one of `release-dll`,
`debug-dll`, or `proformas`.

### `[package]`

- `name` (required)

  Package name, made of letters, digits, `-`, and `_`.

- `version` (required)

  Package version.

- `description`

  Short description of the package.

- `author`

  Package author.

- `license`

  Package license.

- `repository`

  URL of the package's repository.

- `types` (list, required with a DLL)

  Every Type number in the DLL.

- `readme`

  File installed into `trn\<name>\`.

- `license-files` (list)

  Files installed into `trn\<name>\`.

### `[x64]` and `[x86]`

- `release-dll`

  DLL installed into `UserLib\ReleaseDLLs\`.

- `debug-dll`

  DLL installed into `UserLib\DebugDLLs\`.

- `proformas`

  Folder mirrored into `Studio\Proformas\`.

### Example

```toml
[package]
name = "example-type"
version = "1.2.0"
description = "Example Types for TRNSYS"
author = "John Doe"
license = "MIT"
repository = "https://github.com/example/example-type"
types = ["3830", "3831"]
readme = "path/to/README.md"
license-files = ["path/to/LICENSE", "path/to/NOTICE"]

[x64]
release-dll = "path/to/x64/release/example-type.dll"
debug-dll = "path/to/x64/debug/example-type.dll"
proformas = "path/to/x64/proformas"

[x86]
release-dll = "path/to/x86/release/example-type.dll"
debug-dll = "path/to/x86/debug/example-type.dll"
proformas = "path/to/x86/proformas"
```
