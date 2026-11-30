# Architecture

## Application components

- `src/PSRunner.ps1`: application entry point.
- `src/UI`: editor and results windows.
- `src/Core`: engine discovery, syntax validation, process execution and output capture.
- `src/assets`: application branding and icon resources.
- `tests`: automated validation and regression tests.
- `deployment`: installer, launcher, package validation and uninstaller.

The editor and report window are hosted locally in Windows Forms.

Script execution is delegated to a separate PowerShell process so scripts
can terminate without closing the application.

The execution process is not a sandbox and retains the privileges of its
launching account.

## Local storage

The per-user installation root is `%LOCALAPPDATA%\OPSTOOLS\PSRunner`.

Application preferences are retained independently of the Git working tree.

## Deployment

Application versions are installed into version-specific directories.

A stable launcher reads active version metadata from `current.json`.

Previous version metadata and application files are retained during upgrades.

Installation packages contain a manifest with file integrity information.
The installer validates packages before activating an application version.

## Repository

The source repository is maintained by OPSTOOLS.

Development tools and repository checkout locations are independent of
the installed application.
