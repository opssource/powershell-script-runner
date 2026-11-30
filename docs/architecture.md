# Architecture

## Application components

- `src/PSRunner.ps1`: application entry point (planned).
- `src/UI`: editor and results windows.
- `src/Core`: engine discovery, syntax validation, process execution and output capture.
- `tests`: automated validation and regression tests.
- `assets`: application resources.

The editor and report window are hosted locally in Windows Forms. Execution is delegated to a separate PowerShell process so that scripts can terminate without closing the application. The execution process is not a sandbox and retains the privileges of its launching account.

## Local storage

The proposed per-user installation root is `%LOCALAPPDATA%\OPSTools\PSRunner`. Configuration and reports are stored outside the Git working tree. Script history, automatic retention and update handling will be designed separately.

## Repository

The source repository is owned by `opssource`. Local development is performed using the `aukiman` Git identity under `C:\aukiman\github\powershell-script-runner`.
