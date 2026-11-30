#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    throw 'Start PSRunner with powershell.exe -STA -File src\PSRunner.ps1.'
}
[Windows.Forms.Application]::EnableVisualStyles()
foreach ($file in @('Core/Configuration.ps1','Core/EngineDiscovery.ps1','Core/OutputCapture.ps1','Core/ScriptValidator.ps1','Core/ScriptExecutor.ps1','UI/ResultsWindow.ps1','UI/MainWindow.ps1')) {
    . (Join-Path $PSScriptRoot $file)
}
$runnerIcon = $null
$iconPath = Join-Path $PSScriptRoot 'assets\PSRunner.ico'
if (Test-Path -LiteralPath $iconPath -PathType Leaf) {
    $runnerIcon = [Drawing.Icon]::new($iconPath)
}
try { Show-MainWindow } finally { if ($runnerIcon) { $runnerIcon.Dispose() } }
