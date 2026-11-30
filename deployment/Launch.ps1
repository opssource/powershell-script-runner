#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

try {
    $root = $PSScriptRoot
    $currentPath = Join-Path $root 'current.json'

    if (-not (Test-Path -LiteralPath $currentPath -PathType Leaf)) {
        throw 'Active version record not found.'
    }

    $current = Get-Content -LiteralPath $currentPath -Raw |
        ConvertFrom-Json

    $version = [string]$current.version
    $commit = [string]$current.commit

    if ($version -notmatch '^\d+\.\d+\.\d+$') {
        throw 'Invalid active version identifier.'
    }

    if ($commit -notmatch '^[a-fA-F0-9]{40}$') {
        throw 'Invalid active source revision.'
    }

    $directory = Join-Path $root "versions\$version"
    $manifestPath = Join-Path $directory 'manifest.json'
    $entryPoint = Join-Path $directory 'src\PSRunner.ps1'

    foreach ($path in @($manifestPath, $entryPoint)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Active installation file missing: $path"
        }
    }

    $manifest = Get-Content -LiteralPath $manifestPath -Raw |
        ConvertFrom-Json

    if ($manifest.product -ne 'PowerShell Script Runner' -or
        $manifest.publisher -ne 'OPSTOOLS' -or
        $manifest.version -ne $version -or
        $manifest.commit -ne $commit) {
        throw 'Active version does not match installation metadata.'
    }

    $record = @(
        $manifest.files |
            Where-Object path -eq 'src/PSRunner.ps1'
    )

    if ($record.Count -ne 1) {
        throw 'Application entry point missing from manifest.'
    }

    $hash = (Get-FileHash -LiteralPath $entryPoint `
        -Algorithm SHA256).Hash

    if ($hash -ne $record[0].sha256) {
        throw 'Application entry point integrity check failed.'
    }

    $engine = Join-Path $env:SystemRoot `
        'System32\WindowsPowerShell\v1.0\powershell.exe'

    if (-not (Test-Path -LiteralPath $engine -PathType Leaf)) {
        throw 'Windows PowerShell executable not found.'
    }

    if ($CheckOnly) {
        Write-Output "Active version: $version"
        Write-Output "Source commit: $commit"
        Write-Output "Entry point: $entryPoint"
        Write-Output 'PASS | Active installation validated'
        exit 0
    }

    $arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$entryPoint`""

    Start-Process -FilePath $engine `
        -ArgumentList $arguments `
        -WorkingDirectory $directory `
        -WindowStyle Hidden

    exit 0
}
catch {
    $message = $_.Exception.Message

    if ($CheckOnly) {
        Write-Output "FAIL | $message"
    }
    else {
        Add-Type -AssemblyName System.Windows.Forms

        [void][System.Windows.Forms.MessageBox]::Show(
            $message,
            'PowerShell Script Runner',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        )
    }

    exit 1
}
