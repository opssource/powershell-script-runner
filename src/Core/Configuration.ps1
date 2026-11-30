function Get-RunnerSettings {
    $settings = @{ ConfirmRun = $false; Directory = [Environment]::GetFolderPath('MyDocuments'); Wrap = $false; FontSize = 10; ResultsWidth = 1050; ResultsHeight = 720 }
    $path = Join-Path $env:LOCALAPPDATA 'OPSTOOLS\PSRunner\settings.json'
    if (Test-Path -LiteralPath $path) {
        try {
            $saved = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            foreach ($key in @($settings.Keys)) {
                if ($null -ne $saved.PSObject.Properties[$key]) { $settings[$key] = $saved.$key }
            }
        } catch { Write-Warning 'Unable to read PSRunner settings. Defaults will be used.' }
    }
    if (-not (Test-Path -LiteralPath $settings.Directory -PathType Container)) { $settings.Directory = [Environment]::GetFolderPath('MyDocuments') }
    $settings
}
function Save-RunnerSettings($Settings) {
    $path = Join-Path $env:LOCALAPPDATA 'OPSTOOLS\PSRunner\settings.json'
    try {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
        [IO.File]::WriteAllText($path, ($Settings | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
    } catch { [void][Windows.Forms.MessageBox]::Show('Unable to save preferences: ' + $_.Exception.Message) }
}
