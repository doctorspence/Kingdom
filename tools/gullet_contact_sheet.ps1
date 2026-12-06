# Before/after contact sheet for the Gullet art overhaul (docs/gullet_overhaul/).
# One row per viewpoint: the "before" picture on the left, the "after" on the right, labelled.
#   powershell -ExecutionPolicy Bypass -File tools/gullet_contact_sheet.ps1 -Out docs/gullet_overhaul/contact_sheet_area0.jpg `
#     -Rows "a0_1_lane_weir|docs/gullet_overhaul/before/a0_1_lane_weir.jpg|<shots>/go_a0_1_lane_weir.png" ...
# Each row is "label|before path|after path" (either path may be missing: the cell is left grey).
# From bash, pass all rows as one string separated by ";".
param(
	[Parameter(Mandatory = $true)][string]$Out,
	[Parameter(Mandatory = $true)][string[]]$Rows,
	[int]$CellW = 640,
	[int]$CellH = 360
)
Add-Type -AssemblyName System.Drawing
if ($Rows.Count -eq 1) { $Rows = $Rows[0].Split(";") }
$pad = 6
$head = 26
$w = $CellW * 2 + $pad * 3
$h = $head + ($CellH + $pad) * $Rows.Count + $pad
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.Clear([System.Drawing.Color]::FromArgb(24, 24, 24))
$font = New-Object System.Drawing.Font "Segoe UI", 11, ([System.Drawing.FontStyle]::Bold)
$white = [System.Drawing.Brushes]::White
$shade = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(160, 0, 0, 0))
$grey = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, 60, 60))
$g.DrawString("BEFORE", $font, $white, $pad + 4, 4)
$g.DrawString("AFTER", $font, $white, $pad * 2 + $CellW + 4, 4)
$y = $head
foreach ($row in $Rows) {
	$parts = $row.Split("|")
	$label = $parts[0]
	for ($c = 0; $c -lt 2; $c++) {
		$x = $pad + $c * ($CellW + $pad)
		$p = $parts[$c + 1]
		if ($p -and (Test-Path $p)) {
			$img = [System.Drawing.Image]::FromFile((Resolve-Path $p).Path)
			$g.DrawImage($img, $x, $y, $CellW, $CellH)
			$img.Dispose()
		} else {
			$g.FillRectangle($grey, $x, $y, $CellW, $CellH)
		}
		$sz = $g.MeasureString($label, $font)
		$g.FillRectangle($shade, $x, $y, $sz.Width + 8, $sz.Height + 4)
		$g.DrawString($label, $font, $white, $x + 4, $y + 2)
	}
	$y += $CellH + $pad
}
$enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 85L
$bmp.Save($Out, $enc, $ep)
$g.Dispose()
$bmp.Dispose()
Write-Output "Saved $Out ($w x $h)"
