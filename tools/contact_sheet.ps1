# Turns a set of screenshots into web-sized JPGs and one labelled contact sheet (no Python needed).
#   powershell -ExecutionPolicy Bypass -File tools\contact_sheet.ps1 -Source "$env:APPDATA\Godot\app_userdata\Kingdom\shots" `
#       -Pattern "keep_*.png" -StripPrefix "keep_" -OutDir docs\highcrown\keep_overhaul\before `
#       -Sheet docs\highcrown\keep_overhaul\contact_sheet_before.jpg -Title "The Keep - before"
# -Order "a,b,c" puts the pictures in that order (names without prefix and extension); otherwise by name.
# Each picture is saved as <OutDir>\<name>.jpg, Width px wide (default 960). The sheet has -Columns columns
# of -Thumb px wide thumbnails with the name under each.
# -PairSource <folder>: before/after mode. Each cell shows the Source picture (left, 'before') and the picture of the
#   same name and extension in PairSource (right, 'after') side by side; -Labels sets the two captions.
#   Several folders, comma-separated ("round1,round2"), put one picture per folder after the Source picture, left to
#   right; -Labels then needs one caption per picture ("before,round 1,round 2"). A missing picture shows "(none)".
param(
	[Parameter(Mandatory = $true)][string]$Source,
	[string]$Pattern = "*.png",
	[string]$StripPrefix = "",
	[string]$OutDir = "",
	[Parameter(Mandatory = $true)][string]$Sheet,
	[string]$Title = "",
	[string]$Order = "",
	[int]$Width = 960,
	[int]$Columns = 5,
	[int]$Thumb = 384,
	[int]$Quality = 88,
	[string]$PairSource = "",
	[string]$Labels = "before,after"
)
Add-Type -AssemblyName System.Drawing

function Get-JpegCodec {
	[System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
}

function Save-Jpeg([System.Drawing.Image]$img, [string]$path, [int]$q) {
	$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
	$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]$q)
	$img.Save($path, (Get-JpegCodec), $ep)
}

function New-Scaled([System.Drawing.Image]$img, [int]$w) {
	$h = [int][Math]::Round($img.Height * $w / $img.Width)
	$bmp = New-Object System.Drawing.Bitmap $w, $h
	$g = [System.Drawing.Graphics]::FromImage($bmp)
	$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
	$g.DrawImage($img, 0, 0, $w, $h)
	$g.Dispose()
	return $bmp
}

$files = @(Get-ChildItem -Path $Source -Filter $Pattern | Sort-Object Name)
if ($Order -ne "") {
	$byName = @{}
	foreach ($f in $files) { $byName[$f.BaseName.Substring($StripPrefix.Length)] = $f }
	$files = @(foreach ($n in $Order.Split(",")) { if ($byName.ContainsKey($n.Trim())) { $byName[$n.Trim()] } })
}
if ($files.Count -eq 0) { Write-Error "No pictures match $Pattern in $Source"; exit 1 }
if ($OutDir -ne "") { New-Item -ItemType Directory -Force $OutDir | Out-Null }

$rows = [Math]::Ceiling($files.Count / $Columns)
$first = [System.Drawing.Image]::FromFile($files[0].FullName)
$th = [int][Math]::Round($first.Height * $Thumb / $first.Width)
$first.Dispose()
$label = 22
$pad = 6
$top = if ($Title -ne "") { 40 } else { 0 }
$pair = $PairSource -ne ""
$pairDirs = @()
if ($pair) { $pairDirs = @($PairSource.Split(",") | ForEach-Object { $_.Trim() }) }   # @() kept: one folder must stay an array, not a string
$cw = (1 + $pairDirs.Count) * $Thumb + 4 * $pairDirs.Count
$sw = $Columns * ($cw + $pad) + $pad
$sh = $top + $rows * ($th + $label + $pad) + $pad
$sheetBmp = New-Object System.Drawing.Bitmap $sw, $sh
$sg = [System.Drawing.Graphics]::FromImage($sheetBmp)
$sg.Clear([System.Drawing.Color]::FromArgb(26, 24, 22))
$sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$sg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAlias
$font = New-Object System.Drawing.Font "Segoe UI", 10
$tfont = New-Object System.Drawing.Font "Segoe UI", 16, ([System.Drawing.FontStyle]::Bold)
$brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(230, 222, 205))
if ($Title -ne "") { $sg.DrawString($Title, $tfont, $brush, $pad, 6) }

for ($i = 0; $i -lt $files.Count; $i++) {
	$f = $files[$i]
	$name = $f.BaseName.Substring($StripPrefix.Length)
	$img = [System.Drawing.Image]::FromFile($f.FullName)
	if ($OutDir -ne "") {
		$web = New-Scaled $img $Width
		Save-Jpeg $web (Join-Path (Resolve-Path $OutDir) "$name.jpg") $Quality
		$web.Dispose()
	}
	$x = $pad + ($i % $Columns) * ($cw + $pad)
	$y = $top + $pad + [Math]::Floor($i / $Columns) * ($th + $label + $pad)
	$sg.DrawImage($img, $x, $y, $Thumb, $th)
	$sg.DrawString("$($i + 1). $name", $font, $brush, $x, $y + $th + 2)
	if ($pair) {
		$cap = $Labels.Split(",")
		$sg.DrawString($cap[0], $font, $brush, $x + 4, $y + 2)
		for ($k = 0; $k -lt $pairDirs.Count; $k++) {
			$px = $x + ($k + 1) * ($Thumb + 4)
			$pf = Join-Path $pairDirs[$k] ($f.BaseName + $f.Extension)
			if (Test-Path $pf) {
				$pimg = [System.Drawing.Image]::FromFile((Resolve-Path $pf).Path)
				$sg.DrawImage($pimg, $px, $y, $Thumb, $th)
				$pimg.Dispose()
			} else {
				$sg.DrawString("(none)",$font, $brush, $px + 8, $y + 24)
			}
			if ($cap.Count -gt $k + 1) { $sg.DrawString($cap[$k + 1], $font, $brush, $px + 4, $y + 2) }
		}
	}
	$img.Dispose()
}
$sg.Dispose()
$sheetDir = Split-Path -Parent $Sheet
if ($sheetDir -ne "") { New-Item -ItemType Directory -Force $sheetDir | Out-Null }
$sheetPath = if ([System.IO.Path]::IsPathRooted($Sheet)) { $Sheet } else { Join-Path (Get-Location) $Sheet }
Save-Jpeg $sheetBmp ([System.IO.Path]::GetFullPath($sheetPath)) $Quality
$sheetBmp.Dispose()
Write-Output "$($files.Count) pictures; sheet $Sheet"
