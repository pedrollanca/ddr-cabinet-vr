$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. "$root/Choose-Game.ps1"

$fixture = Join-Path ([IO.Path]::GetTempPath()) ('ddr-launcher-test-' + [guid]::NewGuid().ToString('N'))
$roms = Join-Path $fixture 'test roms'
New-Item -ItemType Directory -Path $roms -Force | Out-Null
New-Item -ItemType File -Path (Join-Path $roms 'ddr_alpha.zip'),(Join-Path $roms 'unrelated.zip') | Out-Null
New-Item -ItemType Directory -Path (Join-Path $roms 'ddr_beta') | Out-Null
$mame = Join-Path $fixture 'fake-mame.cmd'
@'
@echo off
if "%~1"=="-showconfig" (
  echo rompath "test roms"
  exit /b 0
)
if "%~1"=="-listfull" (
  echo ddr_alpha "Dance Dance Revolution Alpha"
  echo ddr_beta "Dancing Stage Beta"
  echo ddr_missing "DDRMAX Missing"
  echo unrelated "Unrelated Game"
  exit /b 0
)
exit /b 1
'@ | Set-Content -LiteralPath $mame -Encoding Ascii
try {
    $found = @(Get-InstalledDdrGames $mame | Sort-Object Set)
    if ($found.Count -ne 2 -or $found[0].Set -cne 'ddr_alpha' -or $found[1].Set -cne 'ddr_beta') {
        throw 'The launcher should show installed DDR ZIPs and directories only.'
    }
    if ($found[0].Label -notmatch '\[ddr_alpha\]$') { throw 'Game labels must identify the set.' }
    if (!(Test-Path -LiteralPath "$root/Launch DDR Cabinet VR.cmd")) { throw 'The Windows launcher is missing.' }
    Write-Output 'Windows game discovery and launcher checks passed.'
}
finally {
    Remove-Item -LiteralPath $mame,(Join-Path $roms 'ddr_alpha.zip'),(Join-Path $roms 'unrelated.zip')
    Remove-Item -LiteralPath (Join-Path $roms 'ddr_beta')
    Remove-Item -LiteralPath $roms
    Remove-Item -LiteralPath $fixture
}
