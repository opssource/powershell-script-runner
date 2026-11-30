#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$InstallRoot,

    [switch]$Preview
)

$ErrorActionPreference = 'Stop'

try {
    $root = (Resolve-Path -LiteralPath $InstallRoot).ProviderPath

    $launcher = Join-Path $root 'Launch.ps1'
    $icon = Join-Path $root 'PSRunner.ico'

    $engine = Join-Path $env:SystemRoot `
        'System32\WindowsPowerShell\v1.0\powershell.exe'

    foreach ($path in @($launcher, $icon, $engine)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Required file missing: $path"
        }
    }

    $name = 'PowerShell Script Runner'
    $group = 'OPSTOOLS'

    if ($Preview) {
        $name += ' (Preview)'
        $group += ' Preview'
    }

    $desktop = [Environment]::GetFolderPath('DesktopDirectory')
    $programs = [Environment]::GetFolderPath('Programs')

    $startMenu = Join-Path $programs $group

    New-Item -ItemType Directory -Path $startMenu -Force |
        Out-Null

    $paths = @(
        (Join-Path $desktop "$name.lnk")
        (Join-Path $startMenu "$name.lnk")
    )

    $arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$launcher`""

    $shell = New-Object -ComObject WScript.Shell

    foreach ($path in $paths) {
        $shortcut = $shell.CreateShortcut($path)
        $shortcut.TargetPath = $engine
        $shortcut.Arguments = $arguments
        $shortcut.WorkingDirectory = $root
        $shortcut.Description = 'OPSTOOLS PowerShell Script Runner'
        $shortcut.IconLocation = "$icon,0"
        $shortcut.Save()

        $saved = $shell.CreateShortcut($path)

        if ($saved.TargetPath -ne $engine -or
            $saved.Arguments -ne $arguments -or
            $saved.WorkingDirectory -ne $root -or
            $saved.IconLocation -ne "$icon,0") {
            throw "Shortcut validation failed: $path"
        }

        Write-Output "PASS | $path"
    }

    Write-Output 'PASS | Windows shortcuts registered'
}
catch {
    Write-Output "FAIL | $($_.Exception.Message)"
    exit 1
}

exit 0
