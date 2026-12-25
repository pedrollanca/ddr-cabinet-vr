param([Parameter(Mandatory)][string]$Godot, [string]$Ref)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$engine = (Get-Command $Godot -CommandType Application).Source
$config = Get-Content -LiteralPath "$root/project.godot" -Raw
if ($config -notmatch '(?m)^config/version="(\d+\.\d+\.\d+)"\s*$') { throw 'Invalid project version.' }
$tag = 'v' + $Matches[1]
if ($Ref -like 'refs/tags/*' -and $Ref -cne "refs/tags/$tag") {
    throw 'Release tag differs from the Godot project version.'
}
$dist = Join-Path $root 'dist'
$staging = Join-Path $dist ('package-' + [guid]::NewGuid().ToString('N'))
$folder = Join-Path $staging 'DDR-Cabinet-VR'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$files = git -C $root ls-files
if ($LASTEXITCODE -ne 0) { throw 'Could not enumerate tracked files.' }
foreach ($name in $files) {
    if ($name -match '^[\w .-]+\.(gd|gdshader|godot|tscn|svg|lua|ps1|cmd|md)$' -or $name -eq 'LICENSE') {
        if ($name -in 'Verify.gd','VerifyMame.lua','Test-Mame.ps1','CONTRIBUTING.md','SECURITY.md') { continue }
        Copy-Item -LiteralPath (Join-Path $root $name) -Destination $folder
    }
}
foreach ($required in 'Launch DDR Cabinet VR.cmd','Run-Arcade.ps1','project.godot','MameBridge.lua','Marquee.svg','SpaceSky.gdshader','LICENSE') {
    if (!(Test-Path -LiteralPath (Join-Path $folder $required))) { throw "Package is missing $required." }
}
$zip = "DDR-Cabinet-VR-$tag-Windows.zip"
$archive = Join-Path $dist $zip
Compress-Archive -LiteralPath $folder -DestinationPath $archive -Force
$unpacked = Join-Path $staging 'unpacked'
Expand-Archive -LiteralPath $archive -DestinationPath $unpacked
$project = Join-Path $unpacked 'DDR-Cabinet-VR'
foreach ($room in 'empty','bedroom','arcade','space') {
    $log = & $engine --headless --xr-mode off --path $project --quit-after 20 -- --preview "--room=$room" 2>&1
    $log
    if ($LASTEXITCODE -ne 0 -or ($log -join "`n") -match 'ERROR:') { throw "Packaged preview failed in room $room." }
}
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText((Join-Path $dist 'SHA256SUMS.txt'), "$hash  $zip`n")
Write-Output "Verified $zip and recorded its SHA-256 checksum."
