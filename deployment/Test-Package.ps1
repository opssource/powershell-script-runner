#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Package,
    [string]$ExpectedSha256
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$stage = Join-Path ([IO.Path]::GetTempPath()) ('PSRunner-' + [guid]::NewGuid().ToString('N'))
$zip = $null

try {
    $packagePath = (Resolve-Path -LiteralPath $Package).ProviderPath
    if (-not $ExpectedSha256) {
        $checksum = Get-Content -LiteralPath "$packagePath.sha256" -Raw
        if ($checksum -notmatch '^\s*([a-fA-F0-9]{64})(?:\s|$)') {
            throw 'Invalid checksum file.'
        }
        $ExpectedSha256 = $Matches[1]
    }
    if ($ExpectedSha256 -notmatch '^[a-fA-F0-9]{64}$') { throw 'Invalid expected SHA-256 hash.' }
    $actualHash = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash
    if ($actualHash -ne $ExpectedSha256) { throw 'Archive checksum mismatch.' }
    Write-Output 'PASS | Archive SHA-256'

    # Validate entry names before extracting anything from the archive.
    $zip = [IO.Compression.ZipFile]::OpenRead($packagePath)
    $names = @{}
    $total = 0L
    foreach ($entry in $zip.Entries) {
        $name = $entry.FullName.Replace('\','/')
        $parts = $name.TrimEnd('/').Split('/')
        foreach ($part in $parts) {
            if ($part -notmatch '^[A-Za-z0-9_.-]+$' -or $part -in @('.', '..') -or $part.EndsWith('.') -or $part -match '^(CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])(?:\.|$)') {
                throw "Unsafe archive entry: $name"
            }
        }
        if ($names.ContainsKey($name.TrimEnd('/'))) { throw "Duplicate archive entry: $name" }
        $names[$name.TrimEnd('/')] = $true
        $total += $entry.Length
        if ($total -gt 50MB -or $names.Count -gt 500) { throw 'Package exceeds extraction limits.' }
    }
    $zip.Dispose(); $zip = $null
    Expand-Archive -LiteralPath $packagePath -DestinationPath $stage
    Write-Output 'PASS | Archive paths and extraction'

    $manifest = Get-Content -LiteralPath (Join-Path $stage 'manifest.json') -Raw | ConvertFrom-Json
    if ($manifest.product -ne 'PowerShell Script Runner' -or $manifest.publisher -ne 'OPSTOOLS' -or $manifest.kind -ne 'application-preview') { throw 'Unexpected package identity or kind.' }
    if ($manifest.version -notmatch '^\d+\.\d+\.\d+$' -or $manifest.commit -notmatch '^[a-fA-F0-9]{40}$') { throw 'Invalid version or source revision.' }
    $version = Get-Content -LiteralPath (Join-Path $stage 'version.json') -Raw | ConvertFrom-Json
    if ($version.version -ne $manifest.version) { throw 'Version metadata mismatch.' }
    Write-Output "PASS | Package identity: $($manifest.version)"
    Write-Output "Source commit: $($manifest.commit)"

    $actual = @{}
    Get-ChildItem -LiteralPath $stage -Recurse -Force -File | ForEach-Object {
        $relative = $_.FullName.Substring($stage.Length + 1).Replace('\','/')
        if ($relative -ne 'manifest.json') { $actual[$relative] = $_ }
    }
    $seen = @{}
    foreach ($record in $manifest.files) {
        $name = [string]$record.path
        if ($seen.ContainsKey($name) -or -not $actual.ContainsKey($name)) { throw "Unexpected or duplicate manifest path: $name" }
        $seen[$name] = $true
        $file = $actual[$name]
        if ($record.sha256 -notmatch '^[a-fA-F0-9]{64}$' -or $file.Length -ne $record.size -or (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne $record.sha256) { throw "File integrity check failed: $name" }
    }
    if ($seen.Count -ne $actual.Count) { throw 'Unlisted package files detected.' }
    Write-Output "PASS | Verified $($seen.Count) manifest files"
    foreach ($required in @('src/PSRunner.ps1','src/Core/Configuration.ps1','src/Core/EngineDiscovery.ps1','src/Core/OutputCapture.ps1','src/Core/ScriptExecutor.ps1','src/Core/ScriptValidator.ps1','src/UI/MainWindow.ps1','src/UI/ResultsWindow.ps1','version.json')) {
        if (-not $seen.ContainsKey($required)) { throw "Required package file missing: $required" }
    }
    foreach ($file in $actual.Values | Where-Object Extension -eq '.ps1' | Sort-Object FullName) {
        $tokens = $null; $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
        if ($errors.Count) { throw "Syntax errors: $($file.Name)" }
        Write-Output "PASS | Syntax: $($file.Name)"
    }
    Write-Output 'PASS | Package validation completed'
    Write-Output 'Installed application and settings unchanged.'
} catch {
    Write-Output "FAIL | $($_.Exception.Message)"
    exit 1
} finally {
    if ($zip) { $zip.Dispose() }
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
}

exit 0
