# trn - a minimal package manager for TRNSYS

-----------------

<p align="left">
  <a href="https://github.com/allachance/trn/actions/workflows/build.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/allachance/trn/build.yml?label=CI"></a>
  <a href="https://www.trnsys.com/"><img alt="TRNSYS 18" src="https://img.shields.io/badge/TRNSYS-18-yellow"></a>
  <img alt="Platform - Windows x64" src="https://img.shields.io/badge/platform-Windows%20x64-lightgrey">
  <a href="LICENSE"><img alt="License - MIT" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
</p>

trn installs, updates, and removes TRNSYS components (Types) with a single command. It bundles
their DLLs and proformas into a single `.trnpkg` file, installable from disk or straight
from a GitHub or GitLab release.

## Installation

Requires Windows 10 or later (x64) and TRNSYS 18.

```powershell
winget install allachance.trn (TODO)
```

## Manage packages

- _`trn install <source> [tag]`_ (default tag: latest release)

  Installs or replaces a package from a `.trnpkg` file, or a public GitHub or GitLab
  repository.

  ```powershell
  trn install path/to/example-type.trnpkg
  trn install https://github.com/example/example-type
  trn install https://github.com/example/example-type v1.2.0
  trn install https://gitlab.example.com/group/example-type
  ```

- _`trn update [name] [tag]`_ (default: every unpinned package)

  Updates packages to their latest release. Installing or updating with a tag pins a
  package to that release; updating it by name without a tag unpins it.

  ```powershell
  trn update
  trn update example-type
  trn update example-type v1.2.0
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

- _`trn show <name>`_

  Shows a package's info, source, and files.

  ```powershell
  trn show example-type
  ```

- _`trn set [trnsys-folder]`_

  Sets or shows the TRNSYS folder (default: `C:\TRNSYS18`).

  ```powershell
  trn set
  trn set path/to/trnsys18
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

Write a `trn.toml`, run `trn build`, then attach the `.trnpkg` from `dist/` to a
GitHub release. Anyone can now install it from the repository's URL.

On GitLab, upload the `.trnpkg` to the project's generic package registry, then add its
`/api/v4/.../packages/generic/...` URL to a release as a link.

- _`trn build [dir]`_ (default: `.`)

  Builds a `.trnpkg` into `dir/dist/`.

  ```powershell
  trn build
  trn build path/to/example-type
  ```

### `trn.toml` keys

All keys go under `[package]`, and paths are relative to the `trn.toml`.

At least one of `release-dll`, `debug-dll`, or `proformas` is required.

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

- _`release-dll`_

  DLL installed into `UserLib\ReleaseDLLs\`.

- _`debug-dll`_

  DLL installed into `UserLib\DebugDLLs\`.

- _`types`_ (list, required with a DLL)

  Every Type number in the DLL.

- _`proformas`_

  Folder mirrored into `Studio\Proformas\`.

- _`readme`_ (optional)

  File installed into `trn\<name>\`.

- _`license-files`_ (list, optional)

  Files installed into `trn\<name>\`.

### `trn.toml` example

```toml
[package]
name = "example-type"
version = "1.2.0"
description = "Example Types for TRNSYS"
author = "John Doe"
license = "MIT"
repository = "https://github.com/example/example-type"
release-dll = "path/to/release/example-type.dll"
debug-dll = "path/to/debug/example-type.dll"
types = ["3830", "3831"]
proformas = "path/to/proformas"
readme = "path/to/README.md"
license-files = ["path/to/LICENSE", "path/to/NOTICE"]
```
