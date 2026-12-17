# Records a clip from the live game for social media (CONTENT_PLAN.md) and makes:
#   <name>_16x9.mp4   1920x1080, for YouTube / X / Reddit
#   <name>_9x16.mp4   1080x1920, for Shorts / Reels / TikTok (a centre crop that fills the phone screen;
#                     -Vertical blur instead puts the whole picture on a blurred copy of itself)
#   <name>_thumb.jpg  a frame from the middle
#   <name>.srt        the cinematic's subtitles as a caption file (YouTube/TikTok accept it on upload)
# The game's own subtitles are hidden while recording and drawn again for each shape, so long lines
# wrap in the narrow vertical frame instead of being cut off.
# No AI involved. Godot's movie writer renders every frame on a fixed clock, so the clip is smooth
# even if the PC can't run the game at full speed. A game window opens while it records.
#
# Examples (from the project folder):
#   powershell -ExecutionPolicy Bypass -File tools/content/capture_clip.ps1 -Mode intro -Name opening
#   powershell -ExecutionPolicy Bypass -File tools/content/capture_clip.ps1 -Mode pass -Name greenwood -Seconds 12 -Keys "0,120,3,180,-4 0,60,6,180,-8" -Time 0.3
#
# -Keys   camera keys for -Mode pass, separated by spaces: "x,z,height,yaw,pitch ..." (world metres; yaw 0 = north, 90 = west).
# -Time   time of day for -Mode pass (0 = midnight, 0.5 = noon).
# -OutDir where the videos go (default: Videos\Kingdom content). Kept out of the repo: videos are big.
# -KeepRaw keeps the raw recording in %TEMP%; -Reuse cuts that kept recording again without re-recording.
param(
    [ValidateSet("intro", "pass")][string]$Mode = "intro",
    [string]$Name = "",
    [double]$Seconds = 12,
    [string]$Keys = "",
    [double]$Time = -1,
    [int]$Fps = 30,
    [string]$OutDir = (Join-Path ([Environment]::GetFolderPath("MyVideos")) "Kingdom content"),
    [string]$Project = "",
    [ValidateSet("crop", "blur")][string]$Vertical = "crop",
    [switch]$KeepRaw,
    [switch]$Reuse
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
# -Project records another checkout of the game (for example one on the main branch) with this recorder.
if ($Project -ne "") {
    $test = Join-Path $Project "tests\content_capture.gd"
    if (-not (Test-Path $test)) { Copy-Item (Join-Path $root "tests\content_capture.gd") $test; $copiedTest = $test }
    $root = $Project
}
Set-Location $root
$godot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$ffmpeg = Get-ChildItem (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages") -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not (Test-Path $godot)) { throw "Godot not found at $godot" }
if (-not $ffmpeg) { throw "ffmpeg not found (winget install Gyan.FFmpeg)" }
if ($Name -eq "") { $Name = "$Mode-" + (Get-Date -Format "yyyyMMdd-HHmm") }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$raw = Join-Path $env:TEMP "kingdom_capture_$Name.avi"

$gameArgs = @("content_capture", $Mode)
if ($Mode -eq "pass") {
    $keyList = @($Keys -split "\s+" | Where-Object { $_ -ne "" })
    if ($keyList.Count -lt 2) { throw "-Mode pass needs at least two -Keys" }
    $gameArgs += "$Seconds"
    $gameArgs += $keyList
    if ($Time -ge 0) { $gameArgs += "time=$Time" }
}

$log = "$raw.log"
$old = $ErrorActionPreference
if ($Reuse -and (Test-Path $raw) -and (Test-Path $log)) {
    Write-Host "Re-cutting the kept recording of $Name ..."
    $lines = Get-Content $log -Encoding UTF8
} else {
    Write-Host "Recording $Mode ... (a game window opens; loading the world takes a minute)"
    $ErrorActionPreference = "Continue"
    $lines = & $godot --path . --resolution 1920x1080 --fixed-fps $Fps --write-movie $raw --script res://tests/run.gd -- @gameArgs 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = $old
    $lines | Set-Content $log -Encoding UTF8
}

$start = ($lines | Select-String "^CAPTURE_START (\d+)" | Select-Object -Last 1)
$end = ($lines | Select-String "^CAPTURE_END (\d+)" | Select-Object -Last 1)
if (-not $start -or -not $end -or -not (Test-Path $raw)) {
    $lines | Select-Object -Last 30 | ForEach-Object { Write-Host $_ }
    if ($copiedTest) { Remove-Item "$copiedTest*" -Force -ErrorAction SilentlyContinue }
    throw "The recording didn't finish (see the lines above)."
}
$from = [double]$start.Matches[0].Groups[1].Value / $Fps
$len = ([double]$end.Matches[0].Groups[1].Value / $Fps) - $from
$ss = $from.ToString([Globalization.CultureInfo]::InvariantCulture)
$tt = $len.ToString([Globalization.CultureInfo]::InvariantCulture)
$mid = ($from + $len / 2).ToString([Globalization.CultureInfo]::InvariantCulture)

# Subtitles: frame numbers from the game -> an .srt timed from the clip's start.
$inv = [Globalization.CultureInfo]::InvariantCulture
function Format-SrtTime([double]$t) { $ts = [TimeSpan]::FromSeconds([math]::Max([double]0, $t)); "{0:00}:{1:00}:{2:00},{3:000}" -f [int][math]::Floor($ts.TotalHours), $ts.Minutes, $ts.Seconds, $ts.Milliseconds }
$srt = Join-Path $OutDir "$Name.srt"
$cues = New-Object System.Collections.Generic.List[string]
$open = $null
foreach ($m in ($lines | Select-String "^CAPTURE_SUB (\d+) ?(.*)$")) {
    $at = [double]$m.Matches[0].Groups[1].Value / $Fps - $from
    $text = $m.Matches[0].Groups[2].Value.Trim()
    if ($open) { $cues.Add("$($cues.Count + 1)`n$(Format-SrtTime $open.At) --> $(Format-SrtTime $at)`n$($open.Text)`n"); $open = $null }
    if ($text -ne "") { $open = @{ At = $at; Text = $text } }
}
if ($cues.Count -gt 0) { [IO.File]::WriteAllText($srt, ($cues -join "`n"), (New-Object Text.UTF8Encoding $false)) } else { Remove-Item $srt -ErrorAction SilentlyContinue }
# libass sizes are on a 288-line-high grid: FontSize 9 is about 34 px on 1080 and 60 px on 1920.
# Colours are &HAABBGGRR: the game's parchment white with a black outline.
$look = "FontName=Georgia,PrimaryColour=&H00C7E0EB,OutlineColour=&H00000000,BorderStyle=1,Outline=1.6,Shadow=0"
$subWide = if ($cues.Count -gt 0) { ",subtitles=$Name.srt:force_style='$look,FontSize=9,MarginV=42'" } else { "" }
$subTall = if ($cues.Count -gt 0) { ",subtitles=$Name.srt:force_style='$look,FontSize=9,MarginV=12,MarginL=14,MarginR=14'" } else { "" }

$wide = Join-Path $OutDir "${Name}_16x9.mp4"
$tall = Join-Path $OutDir "${Name}_9x16.mp4"
$thumb = Join-Path $OutDir "${Name}_thumb.jpg"
$enc = @("-c:v", "libx264", "-preset", "slow", "-crf", "19", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart")

Write-Host "Cutting $([math]::Round($len,1)) s ..."
$ErrorActionPreference = "Continue"
Push-Location $OutDir  # the subtitles filter is given the .srt by plain name (Windows paths break filter syntax)
$tallVideo = if ($Vertical -eq "crop") {
    "[0:v]crop=ih*9/16:ih,scale=1080:1920:flags=lanczos$subTall"
} else {
    "[0:v]scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=24:2,eq=brightness=-0.12[bg];[0:v]scale=1080:-2[fg];[bg][fg]overlay=(W-w)/2:(H-h)/2$subTall"
}
& $ffmpeg -y -loglevel error -ss $ss -t $tt -i $raw -vf "null$subWide" @enc $wide
& $ffmpeg -y -loglevel error -ss $ss -t $tt -i $raw -filter_complex $tallVideo @enc $tall
& $ffmpeg -y -loglevel error -ss $mid -i $raw -frames:v 1 -q:v 2 $thumb
Pop-Location
$ErrorActionPreference = $old
if (-not $KeepRaw) { Remove-Item $raw, $log -Force -ErrorAction SilentlyContinue }
if ($copiedTest) { Remove-Item "$copiedTest*" -Force -ErrorAction SilentlyContinue }  # the test and its .uid

foreach ($f in @($wide, $tall, $thumb) + $(if ($cues.Count -gt 0) { @($srt) } else { @() })) {
    if (Test-Path $f) { Write-Host ("  {0}  ({1:N1} MB)" -f $f, ((Get-Item $f).Length / 1MB)) } else { Write-Host "  MISSING: $f" }
}
