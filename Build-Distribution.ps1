#Requires -Version 5.1
[CmdletBinding()]
param([string]$Commit = 'HEAD', [string]$OutputDirectory = (Join-Path $env:LOCALAPPDATA 'OPSTOOLS\PSRunnerBuilds'))
$ErrorActionPreference = 'Stop'
$stage = Join-Path $env:TEMP ('PSRunnerDistribution-' + [guid]::NewGuid().ToString('N'))
try {
    $revision = & git.exe -C $PSScriptRoot rev-parse --verify "$Commit^{commit}"
    if ($LASTEXITCODE -ne 0) { throw 'Invalid source revision.' }
    $meta = (& git.exe -C $PSScriptRoot show "${revision}:version.json" | Out-String) | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0 -or $meta.version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid version metadata.' }
    New-Item -ItemType Directory -Path $stage | Out-Null
    $archive = Join-Path $stage 'deployment.zip'
    & git.exe -C $PSScriptRoot archive --format=zip "--output=$archive" $revision deployment Install.cmd README-install.txt LICENSE
    if ($LASTEXITCODE -ne 0) { throw 'Cannot export deployment files.' }
    $bundle = Join-Path $stage 'bundle'
    Expand-Archive -LiteralPath $archive -DestinationPath $bundle
    & (Join-Path $PSScriptRoot 'Build.ps1') -Commit $revision -OutputDirectory $stage
    if ($LASTEXITCODE -ne 0) { throw 'Payload build failed.' }
    $payload = Join-Path $stage "PSRunner-$($meta.version)-preview-$($revision.Substring(0,7)).zip"
    Copy-Item -LiteralPath $payload -Destination (Join-Path $bundle 'payload.zip')
    Copy-Item -LiteralPath "$payload.sha256" -Destination (Join-Path $bundle 'payload.zip.sha256')
    & (Join-Path $bundle 'deployment\Test-Package.ps1') -Package (Join-Path $bundle 'payload.zip')
    if ($LASTEXITCODE -ne 0) { throw 'Payload verification failed.' }
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    if ($meta.status -eq 'release') {
        $target = Join-Path $OutputDirectory "PSRunner-$($meta.version)-Setup.zip"
    }
    else {
        $target = Join-Path $OutputDirectory "PSRunner-$($meta.version)-rc-$($revision.Substring(0,7))-Setup.zip"
    }
    if ((Test-Path -LiteralPath $target) -or (Test-Path -LiteralPath "$target.sha256")) { throw 'Distribution already exists.' }
    Compress-Archive -Path (Join-Path $bundle '*') -DestinationPath $target
    $hash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $([IO.Path]::GetFileName($target))" | Set-Content -LiteralPath "$target.sha256" -Encoding ASCII
    Write-Output "PASS | Distribution: $target"
    Write-Output "SHA256: $hash"
    exit 0
} catch { Write-Output "FAIL | $($_.Exception.Message)"; exit 1 }
finally { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue } }
