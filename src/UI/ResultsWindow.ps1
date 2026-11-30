function Show-ResultsWindow([string]$Report, [Windows.Forms.Form]$Owner, [string]$Heading, $Settings) {
    $form = New-Object Windows.Forms.Form
    if ($runnerIcon) { $form.Icon = $runnerIcon }
    $form.Text = 'PSRunner - Results'
    $form.Size = [Drawing.Size]::new([Math]::Max(600,[int]$Settings.ResultsWidth),[Math]::Max(400,[int]$Settings.ResultsHeight))
    $form.MinimumSize = [Drawing.Size]::new(760,400)
    $form.StartPosition = 'CenterParent'
    $header = New-Object Windows.Forms.Label
    $header.Text = '  PSRunner | ' + $Heading
    $header.Dock = 'Top'; $header.Height = 65
    $header.BackColor = [Drawing.Color]::FromArgb(30,41,59)
    $header.ForeColor = [Drawing.Color]::White
    $header.Font = [Drawing.Font]::new('Segoe UI',16,[Drawing.FontStyle]::Bold)
    $header.TextAlign = 'MiddleLeft'
    $text = New-Object Windows.Forms.TextBox
    $text.Multiline = $true; $text.ReadOnly = $true; $text.WordWrap = [bool]$Settings.Wrap
    $text.ScrollBars = 'Both'; $text.Dock = 'Fill'
    $text.BackColor = [Drawing.Color]::White; $text.Font = [Drawing.Font]::new('Consolas',[Math]::Max(8,[Math]::Min(24,[int]$Settings.FontSize)))
    $text.Text = $Report
    $footer = New-Object Windows.Forms.FlowLayoutPanel
    $footer.Dock = 'Bottom'; $footer.Height = 60; $footer.Padding = [Windows.Forms.Padding]::new(10)
    $copy = New-Object Windows.Forms.Button
    $copy.Text = 'Copy Results'; $copy.Size = [Drawing.Size]::new(150,35)
    $copy.BackColor = [Drawing.Color]::FromArgb(37,99,235); $copy.ForeColor = [Drawing.Color]::White; $copy.FlatStyle = 'Flat'
    $copy.Add_Click({ try { [Windows.Forms.Clipboard]::SetText($text.Text); $copy.Text = 'Copied!' } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } })
    $save = New-Object Windows.Forms.Button
    $save.Text = 'Save Report'; $save.Size = [Drawing.Size]::new(130,35)
    $save.Add_Click({ $dialog = New-Object Windows.Forms.SaveFileDialog; $dialog.Filter = 'Text files (*.txt)|*.txt'; $dialog.FileName = 'PSRunner-Results.txt'; try { if ($dialog.ShowDialog($form) -eq 'OK') { [IO.File]::WriteAllText($dialog.FileName,$text.Text) } } catch { [void][Windows.Forms.MessageBox]::Show($_.Exception.Message) } finally { $dialog.Dispose() } })
    $close = New-Object Windows.Forms.Button
    $close.Text = 'Close'; $close.Size = [Drawing.Size]::new(100,35)
    $close.Add_Click({ $form.Close() })
    $wrap = New-Object Windows.Forms.CheckBox
    $wrap.Text = 'Wrap'; $wrap.AutoSize = $true; $wrap.Checked = $text.WordWrap; $wrap.Margin = [Windows.Forms.Padding]::new(8,10,0,0)
    $wrap.Add_CheckedChanged({ $text.WordWrap = $wrap.Checked })
    $font = New-Object Windows.Forms.NumericUpDown
    $font.Minimum = 8; $font.Maximum = 24; $font.Value = [decimal]$text.Font.Size; $font.Width = 52
    $font.Margin = [Windows.Forms.Padding]::new(8,8,0,0)
    $font.Add_ValueChanged({ $oldFont = $text.Font; $text.Font = [Drawing.Font]::new('Consolas',[float]$font.Value); $oldFont.Dispose() })
    $fontLabel = New-Object Windows.Forms.Label
    $fontLabel.Text = 'Font size:'; $fontLabel.AutoSize = $true; $fontLabel.Margin = [Windows.Forms.Padding]::new(8,10,0,0)
    $body = New-Object Windows.Forms.Panel
    $body.Dock = 'Fill'; $body.Padding = [Windows.Forms.Padding]::new(10); $body.BackColor = [Drawing.Color]::White
    $body.Controls.Add($text)
    $footer.WrapContents = $false
    $footer.Controls.AddRange(@($copy,$save,$close,$wrap,$fontLabel,$font))
    $form.Add_Shown({ $form.ActiveControl = $copy; $text.Select(0,0) })
    $form.Add_FormClosed({
        $Settings.Wrap = $wrap.Checked; $Settings.FontSize = [int]$font.Value
        $Settings.ResultsWidth = $form.RestoreBounds.Width; $Settings.ResultsHeight = $form.RestoreBounds.Height
        Save-RunnerSettings $Settings
    })
    $form.Controls.Add($body); $form.Controls.Add($footer); $form.Controls.Add($header)
    try { [void]$form.ShowDialog($Owner) } finally { $form.Dispose() }
}
