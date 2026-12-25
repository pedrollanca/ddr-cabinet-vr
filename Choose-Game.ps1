function Get-InstalledDdrGames {
    param([string]$Mame)
    $base = Split-Path -Parent $Mame
    Push-Location -LiteralPath $base
    try {
        $config = & $Mame -showconfig
        if ($LASTEXITCODE -ne 0) { throw 'MAME could not read its configuration.' }
        $romLine = $config | Where-Object { $_ -match '^rompath\s+' } | Select-Object -First 1
        $romPaths = if ($romLine) { ($romLine -replace '^rompath\s+', '').Trim().Trim('"') } else { 'roms' }
        $installed = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $romPaths.Split(';')) {
            $folder = [Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"'))
            if (!$folder -or !(Test-Path -LiteralPath $folder -PathType Container)) { continue }
            foreach ($item in Get-ChildItem -LiteralPath $folder) {
                if ($item.PSIsContainer -or $item.Extension -in '.zip', '.7z') {
                    $name = if ($item.PSIsContainer) { $item.Name } else { $item.BaseName }
                    $null = $installed.Add($name)
                }
            }
        }
        $catalog = & $Mame -listfull
        if ($LASTEXITCODE -ne 0) { throw 'MAME could not list its supported games.' }
        foreach ($line in $catalog) {
            if ($line -match '^([a-z0-9_]+)\s+"((?:Dance Dance Revolution|Dancing Stage|DDRMAX)[^"]*)"' -and
                $installed.Contains($Matches[1])) {
                [pscustomobject]@{ Set = $Matches[1]; Label = "$($Matches[2]) [$($Matches[1])]" }
            }
        }
    }
    finally { Pop-Location }
}

function Show-DdrLauncher {
    param([string]$Mame, [string]$Godot, [switch]$Desktop, [int]$Msaa = 4, [string]$Environment = "empty")
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    [Windows.Forms.Application]::EnableVisualStyles()
    $form = New-Object Windows.Forms.Form
    $form.Text = 'DDR Cabinet VR'
    $form.ClientSize = New-Object Drawing.Size(590, 265)
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    $form.StartPosition = 'CenterScreen'
    $form.Font = New-Object Drawing.Font('Segoe UI', 10)
    function New-Control($type, $caption, $x, $y, $width, $height) {
        $control = New-Object "Windows.Forms.$type"
        $control.Text = $caption
        $control.SetBounds($x, $y, $width, $height)
        $form.Controls.Add($control)
        $control
    }
    $null = New-Control Label 'MAME' 16 18 72 23
    $mameBox = New-Control TextBox $Mame 88 15 389 27
    $browseMame = New-Control Button 'Browse...' 486 14 87 28
    $null = New-Control Label 'Godot' 16 56 72 23
    $godotBox = New-Control TextBox $Godot 88 53 389 27
    $browseGodot = New-Control Button 'Browse...' 486 52 87 28
    $null = New-Control Label 'Game' 16 94 72 23
    $games = New-Control ComboBox '' 88 91 389 27
    $games.DropDownStyle = 'DropDownList'
    $games.DisplayMember = 'Label'
    $refresh = New-Control Button 'Rescan' 486 90 87 28
    $null = New-Control Label 'Room' 16 132 72 23
    $rooms = New-Control ComboBox '' 88 129 389 27
    $rooms.DropDownStyle = 'DropDownList'
    $roomIds = @('empty', 'bedroom', 'arcade', 'space')
    $null = $rooms.Items.AddRange(@('Empty (original)', 'Gamer bedroom', 'Arcade lounge', 'Outer space'))
    $rooms.SelectedIndex = [Math]::Max(0, [Array]::IndexOf($roomIds, $Environment))
    $status = New-Control Label '' 88 165 485 36
    $desktopBox = New-Control CheckBox 'Desktop mode' 88 209 165 28
    $desktopBox.Checked = $Desktop.IsPresent
    $lowMsaa = New-Control CheckBox '2x MSAA' 253 209 118 28
    $lowMsaa.Checked = $Msaa -eq 2
    $cancel = New-Control Button 'Cancel' 390 208 87 32
    $cancel.DialogResult = 'Cancel'
    $launch = New-Control Button 'Launch' 486 208 87 32
    $form.CancelButton = $cancel
    $form.AcceptButton = $launch
    $form.Tag = $null

    $scan = {
        $launch.Enabled = $false
        $games.Items.Clear()
        $status.Text = 'Scanning installed DDR sets.'
        $status.Refresh()
        try {
            $exe = (Resolve-Path -LiteralPath $mameBox.Text.Trim()).Path
            $entries = @(Get-InstalledDdrGames $exe | Sort-Object Label)
            foreach ($entry in $entries) { $null = $games.Items.Add($entry) }
            if ($entries.Count) {
                $games.SelectedIndex = 0
                $status.Text = "Found $($entries.Count) installed DDR sets."
                $launch.Enabled = $true
            } else { $status.Text = 'No DDR sets found in the configured MAME ROM folders.' }
        }
        catch { $status.Text = $_.Exception.Message }
    }
    $browse = {
        param($field)
        $file = New-Object Windows.Forms.OpenFileDialog
        try {
            $file.Filter = 'Windows executables (*.exe)|*.exe'
            if ($file.ShowDialog($form) -eq 'OK') { $field.Text = $file.FileName }
        } finally { $file.Dispose() }
    }
    $browseMame.Add_Click({ & $browse $mameBox; & $scan })
    $browseGodot.Add_Click({ & $browse $godotBox })
    $refresh.Add_Click({ & $scan })
    $mameBox.Add_TextChanged({
        $launch.Enabled = $false
        $status.Text = 'Select Rescan after changing the MAME path.'
    })
    $form.Add_Shown($scan)
    $launch.Add_Click({
        try {
            $exe = (Get-Command $godotBox.Text.Trim() -CommandType Application -ErrorAction Stop).Source
            $form.Tag = [pscustomobject]@{
                Mame = (Resolve-Path -LiteralPath $mameBox.Text.Trim()).Path
                Godot = $exe
                Game = $games.SelectedItem.Set
                Environment = $roomIds[$rooms.SelectedIndex]
                Desktop = $desktopBox.Checked
                Msaa = if ($lowMsaa.Checked) { 2 } else { 4 }
            }
            $form.DialogResult = 'OK'
            $form.Close()
        }
        catch { $status.Text = $_.Exception.Message }
    })
    try {
        if ($form.ShowDialog() -eq 'OK') { $form.Tag }
    }
    finally { $form.Dispose() }
}
