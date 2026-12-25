param(
    [string]$Godot,
    [string]$Mame = "D:\DDR MAME 246\mame.exe",
    [string]$Game,
    [switch]$Desktop,
    [switch]$Preview,
    [ValidateSet(2, 4)][int]$Msaa = 4,
    [ValidateSet('empty', 'bedroom', 'arcade', 'space')][string]$Environment = 'empty'
)
$ErrorActionPreference = 'Stop'
if (!$Godot) {
    $download = Join-Path $env:LOCALAPPDATA 'Temp\ddr-vr-tools\Godot_v4.5.1-stable_win64.exe'
    $Godot = if (Test-Path -LiteralPath $download) { $download } else { 'godot' }
}
if (!$Game -and !$Preview) {
    . (Join-Path $PSScriptRoot 'Choose-Game.ps1')
    $selection = Show-DdrLauncher -Mame $Mame -Godot $Godot -Desktop:$Desktop -Msaa $Msaa -Environment $Environment
    if (!$selection) { return }
    $Mame = $selection.Mame
    $Godot = $selection.Godot
    $Game = $selection.Game
    $Environment = $selection.Environment
    $Desktop = $selection.Desktop
    $Msaa = $selection.Msaa
}
$godotExe = (Get-Command $Godot -CommandType Application).Source
if (!$Preview) {
    if ($Game -cnotmatch '^[a-z0-9_]+$') { throw 'Supply a valid MAME set short name with -Game.' }
    $Mame = (Resolve-Path -LiteralPath $Mame).Path
}
$session = Join-Path $PSScriptRoot ('.runtime\' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $session | Out-Null
$previous = $env:DDR_VR_SESSION
$env:DDR_VR_SESSION = $session
$mameProcess = $null
try {
    if (!$Preview) {
        $scriptPath = Join-Path $PSScriptRoot 'MameBridge.lua'
        $mameArgs = @($Game, '-window', '-nomaximize', '-skip_gameinfo', '-nowriteconfig',
            '-autoboot_delay', '0', '-autoboot_script', ('"' + $scriptPath + '"'))
        $mameProcess = Start-Process -FilePath $Mame -ArgumentList $mameArgs -PassThru `
            -WorkingDirectory (Split-Path -Parent $Mame) `
            -RedirectStandardOutput (Join-Path $session 'mame.log') `
            -RedirectStandardError (Join-Path $session 'mame-error.log')
    }
    $xrMode = if ($Desktop) { 'off' } else { 'on' }
    $godotArgs = @('--path', ('"' + $PSScriptRoot + '"'), '--xr-mode', $xrMode, '--', "--msaa=$Msaa", "--room=$Environment")
    if ($Preview) { $godotArgs += '--preview' }
    $client = Start-Process -FilePath $godotExe -ArgumentList $godotArgs -PassThru
    if ($mameProcess -and !$Desktop) {
        # Wait until Godot has drawn its first XR frame before handing foreground back to MAME.
        $readyFile = Join-Path $session 'xr-ready.txt'
        $deadline = [DateTime]::UtcNow.AddSeconds(45)
        $shell = $null
        try {
            $shell = New-Object -ComObject WScript.Shell
            while (!$client.HasExited -and !$mameProcess.HasExited -and [DateTime]::UtcNow -lt $deadline) {
                if ((Test-Path -LiteralPath $readyFile) -and $shell.AppActivate($mameProcess.Id)) {
                    Write-Host 'MAME window activated for VR audio.'
                    break
                }
                Start-Sleep -Milliseconds 200
            }
            if ((Test-Path -LiteralPath $readyFile) -and [DateTime]::UtcNow -ge $deadline) {
                Write-Warning 'Windows did not activate MAME. Click the MAME window once to give it focus.'
            }
        }
        catch { Write-Warning 'Could not activate MAME automatically. Click the MAME window once to give it focus.' }
        finally {
            if ($shell) { $null = [Runtime.InteropServices.Marshal]::ReleaseComObject($shell) }
        }
    }
    $client.WaitForExit()
    if ($client.ExitCode -ne 0) { throw "Godot exited with code $($client.ExitCode)." }
}
finally {
    if ($mameProcess -and !$mameProcess.HasExited) {
        $null = $mameProcess.CloseMainWindow()
        if (!$mameProcess.WaitForExit(2000)) { $mameProcess.Kill(); $mameProcess.WaitForExit() }
    }
    $env:DDR_VR_SESSION = $previous
    Get-ChildItem -LiteralPath $session -File | Where-Object Extension -In '.bin', '.txt' |
        Remove-Item
    if (!$Preview) { Write-Host "MAME logs are in $session" }
}
