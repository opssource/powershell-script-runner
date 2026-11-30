#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$src = Join-Path (Split-Path $PSScriptRoot -Parent) 'src'
foreach ($file in Get-ChildItem $src -Recurse -Filter '*.ps1') {
    $tokens = $null; $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
    if ($errors.Count) { throw "$($file.Name): $($errors[0].Message)" }
    Write-Output "PASS | Syntax: $($file.Name)"
}
foreach ($name in @('EngineDiscovery','OutputCapture','ScriptValidator','ScriptExecutor')) { . (Join-Path $src "Core/$name.ps1") }
$engine = @(Get-PowerShellEngine)[0]
if (-not $engine) { throw 'No engine found.' }
function Test-Execution([string]$Code,[int]$ExpectedExit,[string]$ExpectedOut,[string]$ExpectedErr,[bool]$Validate = $false) {
    $workspace = New-ScriptWorkspace $Code
    $job = $null
    try {
        $path = if ($Validate) { New-ValidationScript $workspace.Path $workspace.Directory } else { $workspace.Path }
        $job = New-ExecutionProcess $engine $path $workspace.Directory
        if (-not $job.Process.WaitForExit(30000)) { $job.Process.Kill(); throw 'Smoke test timed out.' }
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($job.Stdout,$job.Stderr),30000)) { throw 'Output capture timed out.' }
        $out = $job.Stdout.Result; $err = $job.Stderr.Result
        if ($job.Process.ExitCode -ne $ExpectedExit -or -not $out.Contains($ExpectedOut) -or -not $err.Contains($ExpectedErr)) { throw "Unexpected result: exit $($job.Process.ExitCode); stdout $out; stderr $err" }
        Write-Output "PASS | Exit $ExpectedExit; validation=$Validate"
    } finally { if ($job) { $job.Process.Dispose() }; Remove-ScriptWorkspace $workspace }
}
Test-Execution 'Write-Output "hello"' 0 'hello' ''
Test-Execution '[Console]::Error.WriteLine("native stderr"); exit 0' 0 '' 'native stderr'
Test-Execution 'exit 7' 7 '' ''
Test-Execution 'if (' 1 'Line' '' $true
Test-Execution 'Write-Output 1' 0 'Syntax validation passed' '' $true
Write-Output 'PASS | Smoke tests completed'
