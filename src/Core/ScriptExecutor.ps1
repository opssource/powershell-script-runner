function New-ScriptWorkspace([string]$Text) {
    $directory = Join-Path ([IO.Path]::GetTempPath()) ('PSRunner-' + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($directory)
    $path = Join-Path $directory 'script.ps1'
    # Windows PowerShell needs a BOM for UTF-8 scripts containing non-ASCII text.
    [IO.File]::WriteAllText($path, $Text, [Text.UTF8Encoding]::new($true))
    [pscustomobject]@{ Directory = $directory; Path = $path }
}
function Remove-ScriptWorkspace($Workspace) {
    if ($Workspace) { Remove-Item -LiteralPath $Workspace.Directory -Recurse -Force -ErrorAction SilentlyContinue }
}
