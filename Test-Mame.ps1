param([string]$Mame = "D:\DDR MAME 246\mame.exe", [string]$Game = "ddrextrm")
$ErrorActionPreference = 'Stop'
if ($Game -cnotmatch '^[a-z0-9_]+$') { throw 'Invalid MAME set name.' }
$exe = (Resolve-Path -LiteralPath $Mame).Path
$session = Join-Path $PSScriptRoot ('.runtime\test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $session | Out-Null
$oldSession = $env:DDR_VR_SESSION
$oldProject = $env:DDR_VR_PROJECT
$env:DDR_VR_SESSION = $session
$env:DDR_VR_PROJECT = $PSScriptRoot
try {
    $scriptPath = Join-Path $PSScriptRoot 'VerifyMame.lua'
    $argsForMame = @($Game, '-video', 'none', '-sound', 'none', '-skip_gameinfo',
        '-nowriteconfig', '-noautosave', '-nvram_directory', ('"' + $session + '"'),
        '-seconds_to_run', '8', '-autoboot_delay', '0', '-autoboot_script', ('"' + $scriptPath + '"'))
    $proc = Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe) `
        -ArgumentList $argsForMame -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput "$session/mame.log" -RedirectStandardError "$session/error.log"
    if (!$proc.WaitForExit(30000)) { $proc.Kill(); throw 'MAME integration test timed out.' }
    if ($proc.ExitCode -ne 0 -or !(Select-String -Quiet -Path "$session/mame.log" -Pattern 'DDR VR MAME INPUT PASS')) {
        Get-Content "$session/mame.log","$session/error.log"
        throw 'MAME input probe did not pass.'
    }
    $bytes = [IO.File]::ReadAllBytes("$session/frame0.bin")
    $id = [BitConverter]::ToUInt32($bytes, 4)
    $width = [BitConverter]::ToUInt32($bytes, 8)
    $height = [BitConverter]::ToUInt32($bytes, 12)
    $lampsLength = [BitConverter]::ToUInt32($bytes, 16)
    if ($id -lt 125 -or $width -eq 0 -or $height -eq 0 -or
        $bytes.Length -ne (24 + $lampsLength + 4 * $width * $height) -or
        [BitConverter]::ToUInt32($bytes, $bytes.Length - 4) -ne $id) { throw 'Invalid MAME frame.' }
    $lamps = [Text.Encoding]::UTF8.GetString($bytes, 20, $lampsLength)
    foreach ($direction in 'up', 'down', 'left', 'right') {
        if ($lamps -notmatch "foot 1p $direction") { throw "Missing pad output: $direction" }
    }
    Write-Host "MAME video (${width}x${height}), lamp outputs, all eight inputs and timeout release passed."
}
finally {
    $env:DDR_VR_SESSION = $oldSession
    $env:DDR_VR_PROJECT = $oldProject
}
