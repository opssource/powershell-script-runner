# PowerShell Script Runner

PSRunner is a lightweight Windows desktop utility from OPSTOOLS for editing, validating and executing PowerShell scripts, with integrated output capture and reporting.

## Project status

Early development. Version 0.1.0 is planned; no application release is available yet.

## Planned capabilities

- Paste scripts from the clipboard or open existing PowerShell files.
- Validate scripts before execution.
- Select Windows PowerShell 5.1 or an installed PowerShell 7 engine.
- Execute scripts in a separate process and capture output and errors.
- Display results in a scrollable report window with copy and save controls.
- Retain reports locally, independently of the source repository.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for development and validation conventions.

## Security

Scripts run locally with the permissions of the selected execution process. Syntax validation is not a security check or sandbox. Review scripts before running them. PSRunner does not require cloud services or telemetry.

## Publisher

[OPSTOOLS](https://www.opstools.online)
