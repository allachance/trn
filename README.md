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

## Installation

Requires Windows 10 or later (x64), and TRNSYS 18 (64-bit or 32-bit) or TRNSYS 17.

Download the zip from the latest [release](https://github.com/allachance/trn/releases), extract
it, then run from that folder:

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

It installs `trn.exe` into `%LOCALAPPDATA%\trn`, where trn also keeps its `config.json`, and adds that folder to your user PATH; open a
new terminal to use it. From source, `nimble deploy` does the same.

## Set up

- _`trn init`_

  Asks for the folder of each TRNSYS you have (TRNSYS 18 64-bit, TRNSYS 18 32-bit,
  TRNSYS 17), then which one is the default. Run it once before installing; run it again to
  add or fix one: Enter keeps a folder already set, `-` removes it.

  ```powershell
  trn init
  ```

- _`trn default [trnsys]`_

  Chooses the default TRNSYS: `trnsys18`, `trnsys18-32` or `trnsys17`. Without one, lists
  them to pick from.

  ```powershell
  trn default
  trn default trnsys17
  ```

## Manage packages

Each command acts on the default TRNSYS, or on the one given by `--trnsys18`,
`--trnsys18-32` or `--trnsys17`.

- _`trn install <source>[==tag]...`_ (default tag: latest release)

  Installs or replaces packages from `.trnpkg` files, or public GitHub or GitLab
  repositories. One that fails doesn't stop the others.

  ```powershell
  trn install path/to/example-type.trnpkg
  trn install https://github.com/example/example-type
  trn install https://github.com/example/example-type==v1.2.0
  trn install https://gitlab.com/group/example-type
  trn install https://github.com/example/example-type --trnsys17
  trn install path/to/a.trnpkg https://github.com/example/example-type==v1.2.0
  ```

- _`trn install -r <file>`_

  Installs each package listed in a file made by `trn freeze`, pinned to its listed
  release. Blank lines and lines starting with `#` are skipped.

  ```powershell
  trn install -r packages.txt
  ```

- _`trn update [name[==tag]]`_ (default: every unpinned package)

  Updates packages to their latest release. Installing or updating with a tag pins a
  package to that release; updating it by name without a tag unpins it.

  ```powershell
  trn update
  trn update example-type
  trn update example-type==v1.2.0
  ```

- _`trn uninstall <name>`_

  Removes a package.

  ```powershell
  trn uninstall example-type
  ```

- _`trn list`_

  Lists installed packages.

  ```powershell
  trn list
  ```

- _`trn freeze`_

  Prints each installed package's source and installed release, one per line, as
  `trn install` arguments.

  ```powershell
  trn freeze > packages.txt
  ```

- _`trn show <name>`_

  Shows a package's info, source, and files.

  ```powershell
  trn show example-type
  ```

- _`trn --help`_

  Shows the help.

  ```powershell
  trn --help
  ```

- _`trn --version`_

  Shows the version.

  ```powershell
  trn --version
  ```

> [!NOTE]
> Close TRNSYS before updating or uninstalling.

## Make packages

Write a `trn.toml`, run `trn build`, then attach the `.trnpkg` files from `dist/` to a
GitHub release. Anyone can now install it from the repository's URL.

On GitLab, upload each `.trnpkg` to the project's generic package registry, then add its
`/api/v4/.../packages/generic/...` URL to a release as a link.

- _`trn build [dir]`_ (default: `.`)

  Builds one `.trnpkg` per `[x64]` and `[x86]` table into `dir/dist/`:
  `<name>-<version>-x64.trnpkg` for TRNSYS 18 (64-bit), and `<name>-<version>-x86.trnpkg`
  for TRNSYS 18 32-bit and TRNSYS 17. trn installs the one matching the TRNSYS it acts on.

  ```powershell
  trn build
  trn build path/to/example-type
  ```

### `trn.toml` keys

Paths are relative to the `trn.toml`. `[package]` holds what both architectures share; an
`[x64]` and/or `[x86]` table holds the files of each, at least one of `release-dll`,
`debug-dll`, or `proformas`.

#### `[package]`

- _`name`_ (required)

  Package name, made of letters, digits, `-`, and `_`.

- _`version`_ (required)

  Package version.

- _`description`_ (optional)

  Short description of the package.

- _`author`_ (optional)

  Package author.

- _`license`_ (optional)

  Package license.

- _`repository`_ (optional)

  URL of the package's repository.

- _`types`_ (list, required with a DLL)

  Every Type number in the DLL.

- _`readme`_ (optional)

  File installed into `trn\<name>\`.

- _`license-files`_ (list, optional)

  Files installed into `trn\<name>\`.

#### `[x64]` and `[x86]`

- _`release-dll`_

  DLL installed into `UserLib\ReleaseDLLs\`.

- _`debug-dll`_

  DLL installed into `UserLib\DebugDLLs\`.

- _`proformas`_

  Folder mirrored into `Studio\Proformas\`.

### `trn.toml` example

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
