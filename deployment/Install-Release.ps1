#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Test)
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:LOCALAPPDATA 'OPSTOOLS'
$name = 'PowerShell Script Runner'
$folder = 'PSRunner'
if ($Test) { $name += ' (Release Candidate)'; $folder = 'PSRunnerReleaseTest' }
$root = Join-Path $base $folder
$bundle = Split-Path -Parent $PSScriptRoot
$stage = Join-Path $env:TEMP ('PSRunner-' + [guid]::NewGuid().ToString('N'))
$pending = $null; $destination = $null; $published = $false; $success = $false
$backups = @{}; $registryTouched = $false; $oldRegistry = $null
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\OPSTOOLS-$folder"
$engine = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
function Save-Original([string]$Path) {
    if (-not $backups.ContainsKey($Path)) {
        $backups[$Path] = if (Test-Path -LiteralPath $Path -PathType Leaf) { ,([IO.File]::ReadAllBytes($Path)) } else { $null }
    }
}
try {
    New-Item -ItemType Directory -Path $stage | Out-Null
    $package = Join-Path $stage 'payload.zip'
    Copy-Item -LiteralPath (Join-Path $bundle 'payload.zip') -Destination $package
    Copy-Item -LiteralPath (Join-Path $bundle 'payload.zip.sha256') -Destination "$package.sha256"
    & (Join-Path $PSScriptRoot 'Test-Package.ps1') -Package $package
    if ($LASTEXITCODE -ne 0) { throw 'Package validation failed.' }
    $payload = Join-Path $stage 'payload'
    Expand-Archive -LiteralPath $package -DestinationPath $payload
    $manifest = Get-Content -LiteralPath (Join-Path $payload 'manifest.json') -Raw | ConvertFrom-Json
    $version = [string]$manifest.version
    $versions = Join-Path $root 'versions'
    $destination = Join-Path $versions $version
    if (Test-Path -LiteralPath $destination) { throw "Version $version is already installed." }
    $current = Join-Path $root 'current.json'
    if (Test-Path -LiteralPath $current) {
        $old = Get-Content -LiteralPath $current -Raw | ConvertFrom-Json
        if ([version]$old.version -ge [version]$version) { throw 'Install a newer version or use rollback.' }
    }
    New-Item -ItemType Directory -Path $versions -Force | Out-Null
    $pending = Join-Path $versions ('.pending-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $pending | Out-Null
    Get-ChildItem -LiteralPath $payload -Force | Copy-Item -Destination $pending -Recurse
    foreach ($record in $manifest.files) {
        $path = Join-Path $pending $record.path
        if ((Get-Item -LiteralPath $path).Length -ne $record.size -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $record.sha256) { throw "Staged file mismatch: $($record.path)" }
    }
    [IO.Directory]::Move($pending,$destination); $published = $true
    foreach ($file in @('Launch.ps1','Uninstall.ps1')) {
        $target = Join-Path $root $file
        Save-Original $target
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $target -Force
    }
    $icon = Join-Path $root 'PSRunner.ico'
    Save-Original $icon
    Copy-Item -LiteralPath (Join-Path $destination 'src\assets\PSRunner.ico') -Destination $icon -Force
    $previous = Join-Path $root 'previous.json'
    Save-Original $previous
    Save-Original $current
    if (Test-Path -LiteralPath $current) { Copy-Item -LiteralPath $current -Destination $previous -Force }
    $record = [ordered]@{ version=$version; commit=$manifest.commit; packageSha256=(Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash; activatedAt=(Get-Date).ToString('o') }
    $pointer = Join-Path $root ('.current-' + [guid]::NewGuid().ToString('N'))
    $activationBackup = Join-Path $root ('.activation-backup-' + [guid]::NewGuid().ToString('N'))
    [IO.File]::WriteAllText($pointer, (($record | ConvertTo-Json) + "`n"))
    if (Test-Path -LiteralPath $current) { [IO.File]::Replace($pointer,$current,$activationBackup) } else { [IO.File]::Move($pointer,$current) }
    $launcher = Join-Path $root 'Launch.ps1'
    & $launcher -CheckOnly
    if ($LASTEXITCODE -ne 0) { throw 'Installed launcher validation failed.' }
    $group = if ($Test) { 'OPSTOOLS Release Candidate' } else { 'OPSTOOLS' }
    $programs = Join-Path ([Environment]::GetFolderPath('Programs')) $group
    New-Item -ItemType Directory -Path $programs -Force | Out-Null
    $paths = @((Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) "$name.lnk"),(Join-Path $programs "$name.lnk"))
    $shell = New-Object -ComObject WScript.Shell
    foreach ($path in $paths) {
        Save-Original $path
        $link = $shell.CreateShortcut($path)
        $link.TargetPath = $engine
        $link.Arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$launcher`""
        $link.WorkingDirectory = $root; $link.IconLocation = "$icon,0"; $link.Description = $name
        $link.Save()
        Write-Output "PASS | Shortcut: $path"
    }
    if (Test-Path -LiteralPath $key) { $oldRegistry = Get-ItemProperty -LiteralPath $key }
    $registryTouched = $true
    New-Item -Path $key -Force | Out-Null
    $uninstall = Join-Path $root 'Uninstall.ps1'
    $switch = if ($Test) { ' -Test' } else { '' }
    $values = @{DisplayName=$name; DisplayVersion=$version; Publisher='OPSTOOLS'; URLInfoAbout='https://www.opstools.online'; InstallLocation=$root; DisplayIcon=$icon; UninstallString="`"$engine`" -NoProfile -ExecutionPolicy Bypass -File `"$uninstall`"$switch"}
    foreach ($item in $values.GetEnumerator()) { New-ItemProperty -LiteralPath $key -Name $item.Key -Value $item.Value -PropertyType String -Force | Out-Null }
    foreach ($item in @('NoModify','NoRepair')) { New-ItemProperty -LiteralPath $key -Name $item -Value 1 -PropertyType DWord -Force | Out-Null }
    $success = $true
    Write-Output "PASS | Installed $name $version"
    Write-Output "Installation: $root"
} catch {
    Write-Output "FAIL | $($_.Exception.Message)"
    foreach ($path in $backups.Keys) {
        try { if ($null -eq $backups[$path]) { if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force } } else { [IO.File]::WriteAllBytes($path,[byte[]]$backups[$path]) } } catch { Write-Output "WARN | Could not restore $path" }
    }
    if ($registryTouched) {
        try {
            Remove-Item -LiteralPath $key -Force -ErrorAction SilentlyContinue
            if ($oldRegistry) {
                New-Item -Path $key -Force | Out-Null
                foreach ($prop in $oldRegistry.PSObject.Properties | Where-Object Name -notmatch '^PS(Path|ParentPath|ChildName|Drive|Provider)$') {
                    New-ItemProperty -LiteralPath $key -Name $prop.Name -Value $prop.Value -Force | Out-Null
                }
            }
        } catch { Write-Output 'WARN | Registry restoration failed.' }
    }
} finally {
    foreach ($path in @($stage,$pending,$pointer,$activationBackup)) { if ($path -and (Test-Path -LiteralPath $path)) { Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue } }
    if ($published -and -not $success) { Remove-Item -LiteralPath $destination -Recurse -Force -ErrorAction SilentlyContinue }
}
if ($success) { exit 0 }; exit 1
