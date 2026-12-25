param([Parameter(Mandatory)][string]$Godot)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$engine = (Get-Command $Godot -CommandType Application).Source
$files = @(Get-ChildItem -LiteralPath $root -Filter '*.ps1') +
    @(Get-ChildItem -LiteralPath "$root/scripts","$root/tests" -Filter '*.ps1')
foreach ($file in $files) {
    $parseErrors = $null
    $tokens = $null
    $null = [Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count) { throw ($parseErrors -join "`n") }
}
& "$root/tests/Test-Launcher.ps1"
$log = & $engine --headless --xr-mode off --path $root --quit-after 240 --script Verify.gd 2>&1
$log
if ($LASTEXITCODE -ne 0 -or ($log -join "`n") -match 'ERROR:' -or
    ($log -join "`n") -notmatch 'VR protocol, monitor, lamps and controls passed') {
    throw 'Godot verification failed.'
}
