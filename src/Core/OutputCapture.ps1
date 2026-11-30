function New-ExecutionProcess([string]$Engine, [string]$ScriptPath, [string]$WorkingDirectory) {
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $Engine
    $info.Arguments = '-NoLogo -NoProfile -NonInteractive -STA -File "' + $ScriptPath + '"'
    $info.WorkingDirectory = $WorkingDirectory
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.RedirectStandardInput = $true
    $process = New-Object Diagnostics.Process
    $process.StartInfo = $info
    try {
        [void]$process.Start()
        $process.StandardInput.Close()
        # Drain both pipes concurrently to avoid blocking on large output.
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        [pscustomobject]@{ Process = $process; Stdout = $stdout; Stderr = $stderr; Started = Get-Date; Path = $ScriptPath }
    } catch { $process.Dispose(); throw }
}
