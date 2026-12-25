param(
    [string]$Godot = "godot",
    [string]$Mame = "D:\DDR MAME 246\mame.exe",
    [string]$Game,
    [switch]$Desktop,
    [switch]$Preview
)
$ErrorActionPreference = 'Stop'
$godotExe = (Get-Command $Godot -CommandType Application).Source
if (!$Preview) {
    if ($Game -cnotmatch '^[a-z0-9_]+$') { throw 'Supply your MAME set short name with -Game.' }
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
    $godotArgs = @('--path', ('"' + $PSScriptRoot + '"'), '--xr-mode', $xrMode)
    if ($Preview) { $godotArgs += @('--', '--preview') }
    $client = Start-Process -FilePath $godotExe -ArgumentList $godotArgs -PassThru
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
