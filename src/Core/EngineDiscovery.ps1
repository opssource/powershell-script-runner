function Get-PowerShellEngine {
    $paths = @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe")
    $paths += @(Get-Command pwsh.exe -All -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if ($root) { $paths += @(Get-ChildItem (Join-Path $root 'PowerShell') -Filter pwsh.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName) }
    }
    foreach ($key in @('HKLM:\SOFTWARE\Microsoft\PowerShellCore\InstalledVersions','HKCU:\SOFTWARE\Microsoft\PowerShellCore\InstalledVersions','HKLM:\SOFTWARE\WOW6432Node\Microsoft\PowerShellCore\InstalledVersions')) {
        foreach ($entry in @(Get-ChildItem $key -ErrorAction SilentlyContinue)) {
            $location = (Get-ItemProperty $entry.PSPath -ErrorAction SilentlyContinue).InstallLocation
            if ($location) { $paths += Join-Path $location 'pwsh.exe' }
        }
    }
    $paths | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -Unique
}
