#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Package,
    [string]$ExpectedSha256
)

$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'OPSTOOLS\PSRunnerInstallerTest'
$validator = Join-Path $PSScriptRoot 'deployment\Test-Package.ps1'
$stage = $null
$destination = $null
$published = $false
$activated = $false

try {
    if (-not (Test-Path -LiteralPath $validator -PathType Leaf)) {
        throw 'Package validator not found.'
    }
    $packagePath = (Resolve-Path -LiteralPath $Package).ProviderPath
    if (-not $ExpectedSha256) {
        $checksum = Get-Content -LiteralPath "$packagePath.sha256" -Raw
        if ($checksum -notmatch '^\s*([a-fA-F0-9]{64})(?:\s|$)') {
            throw 'Invalid checksum file.'
        }
        $ExpectedSha256 = $Matches[1]
    }
    if ($ExpectedSha256 -notmatch '^[a-fA-F0-9]{64}$') {
        throw 'Invalid expected SHA-256 hash.'
    }

    # Keep preview installations separate from the active desktop application.
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('PSRunnerInstall-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    $snapshot = Join-Path $stage 'package.zip'
    Copy-Item -LiteralPath $packagePath -Destination $snapshot

    Write-Output '--- PACKAGE VALIDATION ---'
    & $validator -Package $snapshot -ExpectedSha256 $ExpectedSha256
    if ($LASTEXITCODE -ne 0) { throw 'Package validation failed.' }

    $payload = Join-Path $stage 'payload'
    Expand-Archive -LiteralPath $snapshot -DestinationPath $payload
    $manifest = Get-Content -LiteralPath (Join-Path $payload 'manifest.json') -Raw | ConvertFrom-Json
    $version = [string]$manifest.version
    $revision = [string]$manifest.commit
    if ($version -notmatch '^\d+\.\d+\.\d+$' -or $revision -notmatch '^[a-fA-F0-9]{40}$') {
        throw 'Invalid version or revision.'
    }

    Write-Output "`n--- INSTALLATION STAGING ---"
    $versions = Join-Path $root 'versions'
    $destination = Join-Path $versions $version
    $current = Join-Path $root 'current.json'
    if ((Test-Path -LiteralPath $destination) -or (Test-Path -LiteralPath $current)) {
        throw 'An isolated preview is already installed. No files replaced.'
    }
    New-Item -ItemType Directory -Path $versions -Force | Out-Null
    # Stage on the destination volume so activation is a directory rename.
    $pending = Join-Path $versions ('.pending-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $pending | Out-Null
    Get-ChildItem -LiteralPath $payload -Force | Copy-Item -Destination $pending -Recurse -Force
    foreach ($record in $manifest.files) {
        $path = Join-Path $pending $record.path
        $file = Get-Item -LiteralPath $path
        if ($file.Length -ne $record.size -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $record.sha256) {
            throw "Staged file integrity check failed: $($record.path)"
        }
    }
    Write-Output "PASS | Verified $($manifest.files.Count) staged files"
    [IO.Directory]::Move($pending, $destination)
    $published = $true

    Write-Output "`n--- PREVIEW ACTIVATION ---"
    $record = [ordered]@{
        version = $version
        commit = $revision
        packageSha256 = $ExpectedSha256.ToLowerInvariant()
        activatedAt = (Get-Date).ToString('o')
    }
    $pointer = Join-Path $root ('.current-' + [guid]::NewGuid().ToString('N') + '.json')
    [IO.File]::WriteAllText($pointer, (($record | ConvertTo-Json) + "`n"), [Text.UTF8Encoding]::new($false))
    [IO.File]::Move($pointer, $current)
    $activated = $true
    Write-Output "PASS | Installed preview: $destination"
    Write-Output "PASS | Active version record: $current"
    Write-Output "Version: $version"
    Write-Output "Source commit: $revision"
    Write-Output 'PASS | Isolated preview installation completed'
    Write-Output 'Desktop shortcuts and existing application settings unchanged.'
} catch {
    Write-Output "FAIL | $($_.Exception.Message)"
    if ($published -and -not $activated) {
        Remove-Item -LiteralPath $destination -Recurse -Force -ErrorAction SilentlyContinue
    }
    exit 1
} finally {
    foreach ($path in @($stage, $pending, $pointer)) {
        if ($path -and (Test-Path -LiteralPath $path)) {
            Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}
exit 0
