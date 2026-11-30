function Show-MainWindow {
    $settings = Get-RunnerSettings
    $form = New-Object Windows.Forms.Form
    if ($runnerIcon) { $form.Icon = $runnerIcon }
    $form.Text = 'PowerShell Script Runner'
    $form.Size = [Drawing.Size]::new(1100,750)
    $form.MinimumSize = [Drawing.Size]::new(900,600)
    $form.StartPosition = 'CenterScreen'
    $form.Font = [Drawing.Font]::new('Segoe UI',10)
    $header = New-Object Windows.Forms.Panel
    $header.Dock = 'Top'; $header.Height = 75
    $header.BackColor = [Drawing.Color]::FromArgb(30,41,59)
    $brand = New-Object Windows.Forms.PictureBox
    $brand.Location = [Drawing.Point]::new(14,10)
    $brand.Size = [Drawing.Size]::new(55,55)
    $brand.SizeMode = 'Zoom'
    $brandPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\OPSTools-O.png'
    $brandImage = $null
    if (Test-Path -LiteralPath $brandPath -PathType Leaf) {
        $brandImage = [Drawing.Image]::FromFile($brandPath)
        $brand.Image = $brandImage
    }
    $titleLabel = New-Object Windows.Forms.Label
    $titleLabel.Text = 'OPSTOOLS PowerShell Script Runner'
    $titleLabel.Location = [Drawing.Point]::new(83,10)
    $titleLabel.AutoSize = $true
    $titleLabel.ForeColor = [Drawing.Color]::White
    $titleLabel.Font = [Drawing.Font]::new('Segoe UI',15,[Drawing.FontStyle]::Bold)
    $versionLabel = New-Object Windows.Forms.Label
    $versionPath = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'version.json'
    $release = Get-Content -LiteralPath $versionPath -Raw | ConvertFrom-Json
    $versionLabel.Text = "v$($release.version)"
    if ($release.status -ne 'release') {
        $versionLabel.Text += " $($release.status)"
    }
    $versionLabel.Location = [Drawing.Point]::new(85,43)
    $versionLabel.AutoSize = $true
    $versionLabel.ForeColor = [Drawing.Color]::FromArgb(203,213,225)
    $versionLabel.Font = [Drawing.Font]::new('Segoe UI',10)
    $header.Controls.AddRange(@($brand,$titleLabel,$versionLabel))
    $toolbar = New-Object Windows.Forms.FlowLayoutPanel
    $toolbar.Dock = 'Top'; $toolbar.Height = 45; $toolbar.Padding = [Windows.Forms.Padding]::new(6)
    $engineBar = New-Object Windows.Forms.FlowLayoutPanel
    $engineBar.Dock = 'Top'; $engineBar.Height = 45; $engineBar.Padding = [Windows.Forms.Padding]::new(6)
    $engine = New-Object Windows.Forms.ComboBox
    $engine.Width = 540; $engine.DropDownStyle = 'DropDownList'
    foreach ($path in @(Get-PowerShellEngine)) { [void]$engine.Items.Add($path) }
    if ($engine.Items.Count) { $engine.SelectedIndex = 0 }
    $engineLabel = New-Object Windows.Forms.Label
    $engineLabel.Text = 'Engine:'; $engineLabel.AutoSize = $true; $engineLabel.Margin = [Windows.Forms.Padding]::new(3,7,3,0)
    $editor = New-Object Windows.Forms.TextBox
    $editor.Multiline = $true; $editor.AcceptsTab = $true; $editor.AcceptsReturn = $true
    $editor.WordWrap = $false; $editor.ScrollBars = 'Both'; $editor.Dock = 'Fill'
    $editor.Font = [Drawing.Font]::new('Consolas',11); $editor.MaxLength = 0
    $footer = New-Object Windows.Forms.FlowLayoutPanel
    $footer.Dock = 'Bottom'; $footer.Height = 52; $footer.Padding = [Windows.Forms.Padding]::new(6)
    $status = New-Object Windows.Forms.Label
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $level = if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { 'Elevated' } else { 'Standard user' }
    $status.Text = "Ready | $level"; $status.AutoSize = $true; $status.Margin = [Windows.Forms.Padding]::new(10,10,0,0)
    $state = @{ Job = $null; Workspace = $null; Mode = ''; Engine = ''; Directory = $settings.Directory; Busy = $false }
    $timer = New-Object Windows.Forms.Timer
    $timer.Interval = 150
    function New-ToolButton([string]$Label, [int]$Width) {
        $button = New-Object Windows.Forms.Button
        $button.Text = $Label; $button.Size = [Drawing.Size]::new($Width,32)
        $button
    }
    $paste = New-ToolButton 'Paste && Replace' 145
    $open = New-ToolButton 'Open Script' 110
    $save = New-ToolButton 'Save Script' 110
    $clear = New-ToolButton 'Clear' 80
    $browse = New-ToolButton 'Browse...' 90
    $validate = New-ToolButton 'Validate Script' 130
    $run = New-ToolButton 'Run Script' 130
    $run.BackColor = [Drawing.Color]::FromArgb(37,99,235); $run.ForeColor = [Drawing.Color]::White; $run.FlatStyle = 'Flat'
    $paste.Add_Click({ try { if ([Windows.Forms.Clipboard]::ContainsText()) { $editor.Text = [Windows.Forms.Clipboard]::GetText() } } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } })
    $clear.Add_Click({ if ([Windows.Forms.MessageBox]::Show($form,'Clear the editor?','PSRunner','YesNo','Question') -eq 'Yes') { $editor.Clear() } })
    $open.Add_Click({ $dialog = New-Object Windows.Forms.OpenFileDialog; $dialog.Filter = 'PowerShell scripts (*.ps1)|*.ps1|Text files (*.txt)|*.txt'; try { if ($dialog.ShowDialog($form) -eq 'OK') { $editor.Text = [IO.File]::ReadAllText($dialog.FileName); $directoryBox.Text = [IO.Path]::GetDirectoryName($dialog.FileName) } } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } finally { $dialog.Dispose() } })
    $save.Add_Click({ $dialog = New-Object Windows.Forms.SaveFileDialog; $dialog.Filter = 'PowerShell scripts (*.ps1)|*.ps1'; try { if ($dialog.ShowDialog($form) -eq 'OK') { [IO.File]::WriteAllText($dialog.FileName,$editor.Text,[Text.UTF8Encoding]::new($true)); $directoryBox.Text = [IO.Path]::GetDirectoryName($dialog.FileName) } } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } finally { $dialog.Dispose() } })
    $browse.Add_Click({ $dialog = New-Object Windows.Forms.OpenFileDialog; $dialog.Filter = 'PowerShell executables (powershell.exe;pwsh.exe)|powershell.exe;pwsh.exe'; try { if ($dialog.ShowDialog($form) -eq 'OK') { if ([IO.Path]::GetFileName($dialog.FileName) -notin @('powershell.exe','pwsh.exe')) { throw 'Select powershell.exe or pwsh.exe.' }; if (-not $engine.Items.Contains($dialog.FileName)) { [void]$engine.Items.Add($dialog.FileName) }; $engine.SelectedItem = $dialog.FileName } } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } finally { $dialog.Dispose() } })
    $directoryBar = New-Object Windows.Forms.FlowLayoutPanel
    $directoryBar.Dock = 'Top'; $directoryBar.Height = 45; $directoryBar.Padding = [Windows.Forms.Padding]::new(6)
    $directoryLabel = New-Object Windows.Forms.Label
    $directoryLabel.Text = 'Working directory:'; $directoryLabel.AutoSize = $true; $directoryLabel.Margin = [Windows.Forms.Padding]::new(3,8,3,0)
    $directoryBox = New-Object Windows.Forms.TextBox
    $directoryBox.Width = 540; $directoryBox.Text = $settings.Directory
    $directoryBrowse = New-ToolButton 'Browse...' 90
    $confirm = New-Object Windows.Forms.CheckBox
    $confirm.Text = 'Confirm before running'; $confirm.AutoSize = $true; $confirm.Checked = [bool]$settings.ConfirmRun
    $confirm.Margin = [Windows.Forms.Padding]::new(8,8,0,0)
    $confirm.Add_CheckedChanged({ $settings.ConfirmRun = $confirm.Checked; Save-RunnerSettings $settings })
    $directoryBrowse.Add_Click({
        $dialog = New-Object Windows.Forms.FolderBrowserDialog
        try { if (Test-Path -LiteralPath $directoryBox.Text -PathType Container) { $dialog.SelectedPath = $directoryBox.Text }; if ($dialog.ShowDialog($form) -eq 'OK') { $directoryBox.Text = $dialog.SelectedPath } } finally { $dialog.Dispose() }
    })
    $feedback = New-Object Windows.Forms.TextBox
    $feedback.Multiline = $true; $feedback.ReadOnly = $true; $feedback.ScrollBars = 'Vertical'
    $feedback.Dock = 'Bottom'; $feedback.Height = 100; $feedback.BackColor = [Drawing.Color]::White
    $feedback.Font = [Drawing.Font]::new('Consolas',10); $feedback.Visible = $false
    $engine.Add_SelectedIndexChanged({ if (-not $state.Busy) { $feedback.Visible = $false; $status.Text = "Ready | $level"; $status.ForeColor = [Drawing.Color]::FromArgb(30,41,59) } })
    $editor.Add_TextChanged({ if (-not $state.Busy) { $feedback.Visible = $false; $status.Text = "Ready | $level"; $status.ForeColor = [Drawing.Color]::FromArgb(30,41,59) } })
    $controls = @($paste,$open,$save,$clear,$browse,$engine,$validate,$run,$editor,$directoryBox,$directoryBrowse,$confirm)
    function Set-RunnerBusy([bool]$Busy) {
        $state.Busy = $Busy
        foreach ($control in $controls) { $control.Enabled = -not $Busy }
    }
    function Complete-RunnerJob([string]$Report, [bool]$ShowReport = $true, [string]$Heading = 'Execution results') {
        $timer.Stop()
        if ($state.Job) { $state.Job.Process.Dispose() }
        Remove-ScriptWorkspace $state.Workspace
        $state.Job = $null; $state.Workspace = $null
        Set-RunnerBusy $false
        $status.Text = "Ready | $level"
        if ($ShowReport) { Show-ResultsWindow $Report $form $Heading $settings }
    }
    function Start-RunnerJob([string]$Mode) {
        if ($state.Busy) { return }
        if ([string]::IsNullOrWhiteSpace($editor.Text) -or -not $engine.SelectedItem) { [void][Windows.Forms.MessageBox]::Show($form,'Enter a script and select a PowerShell engine.'); return }
        try {
            if (-not (Test-Path -LiteralPath $directoryBox.Text -PathType Container)) { throw 'Select an existing working directory.' }
            $state.Directory = (Get-Item -LiteralPath $directoryBox.Text).FullName
            $settings.Directory = $state.Directory; Save-RunnerSettings $settings
            $feedback.Visible = $false; $status.ForeColor = [Drawing.Color]::FromArgb(30,41,59)
            $state.Mode = $Mode; $state.Engine = [string]$engine.SelectedItem
            $state.Workspace = New-ScriptWorkspace $editor.Text
            $validator = New-ValidationScript $state.Workspace.Path $state.Workspace.Directory
            $state.Job = New-ExecutionProcess $state.Engine $validator $state.Directory
            $state.Phase = 'Validation'
            Set-RunnerBusy $true; $status.Text = 'Validating script...'; $timer.Start()
        } catch { Complete-RunnerJob ('Unable to start: ' + $_.Exception.Message) }
    }
    $validate.Add_Click({ Start-RunnerJob 'Validate' })
    $run.Add_Click({ if (-not $confirm.Checked -or [Windows.Forms.MessageBox]::Show($form,"Run this script with your current Windows permissions?`r`nOnly run scripts you trust.",'Run Script','YesNo','Warning') -eq 'Yes') { Start-RunnerJob 'Run' } })
    $timer.Add_Tick({
        try {
            $job = $state.Job
            if (-not $job.Process.HasExited -or -not $job.Stdout.IsCompleted -or -not $job.Stderr.IsCompleted) { return }
            $exitCode = $job.Process.ExitCode
            $stdout = $job.Stdout.GetAwaiter().GetResult(); $stderr = $job.Stderr.GetAwaiter().GetResult()
            $elapsed = (Get-Date) - $job.Started
            if ($state.Phase -eq 'Validation' -and $state.Mode -eq 'Run' -and $exitCode -eq 0) {
                $job.Process.Dispose(); $state.Job = $null
                $state.Job = New-ExecutionProcess $state.Engine $state.Workspace.Path $state.Directory
                $state.Phase = 'Execution'; $status.Text = 'Running script...'; return
            }
            if ($state.Phase -eq 'Validation') {
                Complete-RunnerJob '' $false
                if ($exitCode -eq 0) {
                    $status.Text = 'Syntax validation passed ({0:F2} sec)' -f $elapsed.TotalSeconds
                    $status.ForeColor = [Drawing.Color]::DarkGreen
                } else {
                    $status.Text = 'Validation failed - script not executed'
                    $status.ForeColor = [Drawing.Color]::DarkRed
                    $feedback.Text = ($stdout + "`r`n" + $stderr).Trim()
                    $feedback.Visible = $true
                }
                return
            }
            $report = @('===== BEGIN COPYABLE RESULTS =====',('PSRunner - ' + $state.Phase),"Computer: $env:COMPUTERNAME","Collected: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')","Engine: $($state.Engine)","Working directory: $($state.Directory)","Duration: $($elapsed.TotalSeconds.ToString('F2')) seconds","Exit code: $exitCode",'', '--- STANDARD OUTPUT ---', $stdout)
            if (-not [string]::IsNullOrWhiteSpace($stderr)) { $report += @('--- STANDARD ERROR ---', $stderr) }
            $report += '===== END OF COPYABLE RESULTS ====='
            $report = $report -join "`r`n"
            Complete-RunnerJob $report $true "Execution results | Exit code $exitCode"
        } catch { Complete-RunnerJob ('Execution error: ' + $_.Exception.Message) }
    })
    $form.Add_FormClosing({ param($sender,$eventArgs) if ($state.Busy) { $eventArgs.Cancel = $true; [void][Windows.Forms.MessageBox]::Show($form,'A script is still running. Close the application after it finishes.') } })
    $form.KeyPreview = $true
    $form.Add_KeyDown({ param($sender,$eventArgs)
        if ($state.Busy) { return }
        if ($eventArgs.KeyCode -eq 'F5') { $eventArgs.SuppressKeyPress = $true; $run.PerformClick() }
        elseif ($eventArgs.Control -and $eventArgs.Shift -and $eventArgs.KeyCode -eq 'V') { $eventArgs.SuppressKeyPress = $true; $paste.PerformClick() }
        elseif ($eventArgs.Control -and $eventArgs.KeyCode -eq 'S') { $eventArgs.SuppressKeyPress = $true; $save.PerformClick() }
    })
    $directoryBar.Controls.AddRange(@($directoryLabel,$directoryBox,$directoryBrowse))
    $toolbar.Controls.AddRange(@($paste,$open,$save,$clear,$confirm))
    $engineBar.Controls.AddRange(@($engineLabel,$engine,$browse))
    $footer.Controls.AddRange(@($validate,$run,$status))
    $form.Controls.Add($editor); $form.Controls.Add($feedback); $form.Controls.Add($footer); $form.Controls.Add($directoryBar); $form.Controls.Add($engineBar); $form.Controls.Add($toolbar); $form.Controls.Add($header)
    try { [void]$form.ShowDialog() } finally { $timer.Dispose(); $form.Dispose(); if ($brandImage) { $brandImage.Dispose() }; $identity.Dispose() }
}
