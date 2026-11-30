# OPSTOOLS PowerShell Script Runner

PSRunner is a lightweight Windows desktop application for editing, validating
and executing PowerShell scripts, with integrated output capture and reporting.

It provides a convenient graphical environment for administrators, developers
and anyone who regularly runs PowerShell scripts.

## Features

- Paste and replace scripts directly from the clipboard.
- Open, edit and save PowerShell script files.
- Validate PowerShell syntax before execution.
- Select Windows PowerShell 5.1 or an available PowerShell 7 engine.
- Configure the script working directory.
- Optionally confirm before executing scripts.
- Execute scripts in a separate PowerShell process.
- Capture standard output, standard error and process exit codes.
- Display execution results in a dedicated report window.
- Copy or save execution reports.
- Retain application preferences between sessions.
- Install and uninstall without administrator privileges.

## Download

Download the latest setup archive from the
[GitHub Releases page](https://github.com/opssource/powershell-script-runner/releases).

## System requirements

- Windows 10 or Windows 11.
- Windows PowerShell 5.1.
- PowerShell 7 is optional.
- No Git installation is required to use PSRunner.

The initial release has been tested on Windows 11 using Windows PowerShell 5.1.
Other supported configurations have not been independently verified.

## Installation

1. Download PSRunner-0.2.0-Setup.zip.
2. Verify its SHA-256 checksum against the published checksum.
3. Extract the entire archive to a local directory.
4. Double-click Install.cmd.
5. Launch PowerShell Script Runner from the desktop or Start menu.

PSRunner is installed for the current Windows user and does not require
administrator privileges.

Close PSRunner before installing a newer version.

## Uninstallation

Open Windows Settings, select Apps, then Installed apps, and locate
PowerShell Script Runner.

Select Uninstall and follow the prompts.

Application preferences are retained.

## Security

PSRunner executes scripts locally with the permissions of the current user.

Syntax validation is not a security check or sandbox. Only execute scripts
that you understand and trust.

This release is not digitally signed. Windows or organisational security
policies may restrict execution. Do not disable organisational security
controls to install or run the application.

Published SHA-256 checksums allow verification of distribution integrity
when obtained from a trusted release source.

PSRunner does not require cloud services or telemetry.

## Development

The application is implemented using PowerShell and Windows Forms.

See CONTRIBUTING.md for development conventions and docs/architecture.md
for architectural information.

## Licence

PSRunner is distributed under the MIT licence. See LICENSE.

## Publisher

[OPSTOOLS](https://www.opstools.online)
