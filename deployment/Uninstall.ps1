#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Test, [switch]$ConfirmRemoval)
$ErrorActionPreference = 'Stop'
$folder = 'PSRunner'; $name = 'PowerShell Script Runner'; $group = 'OPSTOOLS'
if ($Test) { $folder = 'PSRunnerReleaseTest'; $name += ' (Release Candidate)'; $group += ' Release Candidate' }
$root = Join-Path $env:LOCALAPPDATA "OPSTOOLS\$folder"
try {
    if ($PSScriptRoot -ne $root) { throw 'Run the installed uninstaller.' }
    if (-not $ConfirmRemoval) {
        Add-Type -AssemblyName System.Windows.Forms
        if ([Windows.Forms.MessageBox]::Show("Remove $name? Preferences will be retained.",'Uninstall','YesNo','Question') -ne 'Yes') { exit 0 }
    }
    $running = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -and $_.CommandLine.IndexOf($root,[StringComparison]::OrdinalIgnoreCase) -ge 0 })
    if ($running.Count) { throw 'Close the installed application before uninstalling.' }
    $paths = @((Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) "$name.lnk"),(Join-Path ([Environment]::GetFolderPath('Programs')) "$group\$name.lnk"))
    foreach ($path in $paths) { if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force } }
    $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\OPSTOOLS-$folder"
    if (Test-Path -LiteralPath $key) { Remove-Item -LiteralPath $key -Force }
    foreach ($relative in @('versions','current.json','previous.json','Launch.ps1','PSRunner.ico','Uninstall.ps1')) {
        $path = Join-Path $root $relative
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
    }
    # Remove the installation directory only when no user files remain.
    $remaining = @(Get-ChildItem -LiteralPath $root -Force)

    if ($remaining.Count -eq 0) {
        Set-Location -LiteralPath ([IO.Path]::GetTempPath())
        Remove-Item -LiteralPath $root -Force

        if (Test-Path -LiteralPath $root) {
            throw 'Empty installation directory could not be removed.'
        }

        Write-Output 'PASS | Application and empty installation directory removed.'
    }
    else {
        Write-Output 'PASS | Application removed; remaining user files retained.'
    }
    exit 0
} catch { Write-Output "FAIL | $($_.Exception.Message)"; exit 1 }
