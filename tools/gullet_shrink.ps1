# Copies go_<name>.png shots into docs/gullet_overhaul/after/<name>.jpg at 960x540 (Gullet art overhaul).
#   powershell -ExecutionPolicy Bypass -File tools/gullet_shrink.ps1 -Prefix a3_
param([string]$Prefix = "a", [string]$OutDir = "docs/gullet_overhaul/after")
Add-Type -AssemblyName System.Drawing
$shots = Join-Path $env:APPDATA "Godot\app_userdata\Kingdom\shots"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 85L
Get-ChildItem $shots -Filter "go_$Prefix*.png" | Where-Object { $_.Name -notmatch "_t0" } | ForEach-Object {
	$n = $_.BaseName.Substring(3)
	$i = [System.Drawing.Image]::FromFile($_.FullName)
	$b = New-Object System.Drawing.Bitmap $i, 960, 540
	$b.Save((Join-Path (Resolve-Path $OutDir) "$n.jpg"), $enc, $ep)
	$b.Dispose(); $i.Dispose()
}
