# Development conventions

## Source code

- Use approved PowerShell verbs and descriptive names for functions and variables.
- Keep user interface code separate from execution, validation and reporting logic.
- Use comments to explain non-obvious behaviour, constraints and design decisions.
- Avoid redundant comments, decorative banners and unnecessary dependencies.
- Use Australian English in user-facing documentation and comments; retain conventional API identifiers.
- Preserve existing behaviour unless a change is intentional and documented.

## Execution and security

- Support Windows PowerShell 5.1 and PowerShell 7 where practical.
- Discover installed engines and allow an explicit executable path.
- Validate syntax using the selected engine before execution.
- Require an explicit action to run a script; never execute clipboard contents automatically.
- Run scripts in a separate process. This is process isolation, not a security sandbox.
- Capture stdout and stderr, warnings and errors. Do not infer failure from stderr alone; report the process exit code separately.
- Do not elevate automatically or permanently change execution policy.
- Keep scripts, reports, history, settings and credentials out of the repository.
- Do not transmit local execution data or introduce telemetry.

## Results interface

Use a dark slate header, a white scrollable results area in Consolas, a blue Copy Results button, and Save Report and Close controls. Confirm successful clipboard operations. Include computer name, timestamp, engine, execution duration and exit code. Use clear BEGIN COPYABLE RESULTS and END OF COPYABLE RESULTS markers.

## Validation and release

- Check syntax in both supported engines.
- Test execution success, failure, native stderr, large output and cancellation when implemented.
- Test the Windows Forms interface interactively on Windows.
- Record the tests performed and their actual outcomes.
- Use descriptive commits and update the changelog for user-visible changes.
- Keep unreleased features under the Unreleased changelog heading.


## Exit codes

Standalone build and deployment scripts must return an explicit exit code.

- Return `0` when the operation completes successfully.
- Return `1` for general failures.
- Document any additional operation-specific exit codes.
- Check the exit code of child scripts and native executables immediately.
- Do not treat standard error output alone as evidence of failure.
