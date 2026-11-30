#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Commit = 'HEAD',
    [string]$OutputDirectory = (Join-Path $env:LOCALAPPDATA 'OPSTOOLS\PSRunnerBuilds')
)
$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$stage = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
$archive = "$stage.zip"
$pending = $null
function Invoke-Git {
    $ErrorActionPreference = 'Continue'
    $result = & git.exe -C $repo @args 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($result -join "`n") }
    $result | ForEach-Object { [string]$_ }
}
try {
    $revision = Invoke-Git rev-parse --verify "$Commit^{commit}"
    if ($revision -notmatch '^[a-f0-9]{40}$') { throw 'Invalid commit reference.' }
    $versionData = (Invoke-Git show "${revision}:version.json" | Out-String) | ConvertFrom-Json
    $version = [string]$versionData.version
    if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid package version.' }
    Write-Output "Source commit: $revision"
    Write-Output "Version: $version"
    # Export the committed tree so local edits cannot enter a release.
    Invoke-Git archive --format=zip "--output=$archive" $revision src version.json README.md CHANGELOG.md
    Expand-Archive -LiteralPath $archive -DestinationPath $stage
    Get-ChildItem -LiteralPath $stage -Filter '.gitkeep' -Recurse -File | Remove-Item -Force
    $entry = Join-Path $stage 'src\PSRunner.ps1'
    if (-not (Test-Path -LiteralPath $entry -PathType Leaf)) { throw 'Application entry point missing.' }
    $scripts = @(Get-ChildItem -LiteralPath (Join-Path $stage 'src') -Filter '*.ps1' -Recurse -File)
    foreach ($script in $scripts) {
        $tokens = $null; $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($script.FullName,[ref]$tokens,[ref]$errors)
        if ($errors.Count) { throw "Syntax errors in $($script.Name): $($errors.Message -join '; ')" }
        Write-Output "PASS | Syntax: $($script.Name)"
    }
    $files = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Sort-Object FullName | ForEach-Object {
        [ordered]@{
            path = $_.FullName.Substring($stage.Length + 1).Replace('\','/')
            sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            size = $_.Length
        }
    })
    $manifest = [ordered]@{ product = 'PowerShell Script Runner'; publisher = 'OPSTOOLS'; version = $version; commit = $revision; kind = 'application-preview'; files = $files }
    $manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $stage 'manifest.json') -Encoding UTF8
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $target = Join-Path $OutputDirectory "PSRunner-$version-preview-$($revision.Substring(0,7)).zip"
    if ((Test-Path -LiteralPath $target) -or (Test-Path -LiteralPath "$target.sha256")) { throw 'Package already exists; choose another output directory.' }
    $pending = Join-Path $OutputDirectory "$([guid]::NewGuid().ToString('N')).zip"
    Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $pending
    $verify = Join-Path $stage 'verification'
    Expand-Archive -LiteralPath $pending -DestinationPath $verify
    foreach ($file in $files) {
        $path = Join-Path $verify $file.path
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $file.sha256) { throw "Package integrity check failed: $($file.path)" }
    }
    Write-Output "PASS | Verified $($files.Count) packaged files"
    $hash = (Get-FileHash -LiteralPath $pending -Algorithm SHA256).Hash.ToLowerInvariant()
    Move-Item -LiteralPath $pending -Destination $target -ErrorAction Stop
    "$hash  $([IO.Path]::GetFileName($target))" | Set-Content -LiteralPath "$target.sha256" -Encoding ASCII
    Write-Output "Package: $target"
    Write-Output "SHA256: $hash"
    Write-Output "Checksum: $target.sha256"
    Write-Output 'PASS | Preview package built and verified'
    Write-Output 'Installed application unchanged. No Git commits or pushes performed.'
} catch {
    Write-Output "FAIL | $($_.Exception.Message)"
    exit 1
} finally {
    foreach ($path in @($stage,$archive,$pending)) {
        if ($path -and (Test-Path -LiteralPath $path)) { Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
exit 0
