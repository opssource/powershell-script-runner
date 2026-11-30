function New-ValidationScript([string]$SourcePath, [string]$Directory) {
    $path = Join-Path $Directory 'validate.ps1'
    $quoted = $SourcePath.Replace("'", "''")
    $code = @'
$tokens = $null
$errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile('__SOURCE__', [ref]$tokens, [ref]$errors)
if ($errors.Count) {
    foreach ($item in $errors) { Write-Output ('Line {0}, column {1}: {2}' -f $item.Extent.StartLineNumber, $item.Extent.StartColumnNumber, $item.Message) }
    exit 1
}
Write-Output 'Syntax validation passed.'
exit 0
'@
    [IO.File]::WriteAllText($path, $code.Replace('__SOURCE__', $quoted), [Text.UTF8Encoding]::new($true))
    $path
}
