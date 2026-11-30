# Changelog

## [0.2.0] - 2026-12-01

Initial public release.

### Added

- Windows Forms script editor and execution interface.
- Clipboard paste and replace functionality.
- Script opening and saving.
- PowerShell engine discovery and selection.
- PowerShell syntax validation.
- Configurable script working directory.
- Optional execution confirmation.
- Separate process execution and output capture.
- Standard output, standard error and exit code reporting.
- Copyable and saveable execution reports.
- Persistent application preferences.
- Official OPSTOOLS branding and application icon.
- Dynamic application version information.
- Standalone per-user Windows installer.
- Desktop and Start menu shortcuts.
- Windows Installed Apps registration.
- Versioned application installation and stable launcher.
- Package manifests and SHA-256 integrity verification.
- Duplicate installation protection.
- Cross-version upgrades and previous version retention.
- Uninstallation with user preference preservation.

### Fixed

- Removal of empty installation directories during uninstallation.
- Atomic active version replacement during upgrades.

### Validation

- Application smoke tests passed using Windows PowerShell 5.1.
- Clean installation and reinstallation tested on Windows 11.
- Application registration and shortcut creation verified.
- Complete uninstallation and user file preservation verified.
- Upgrade from version 0.1.0 tested.
- Recovery from a handled upgrade failure verified.

### Known limitations

- The release is not digitally signed.
- Automatic updates are not implemented.
- A user-facing rollback interface is not available.
- Script execution is not sandboxed.
- PowerShell 7 runtime compatibility has not been independently tested.
