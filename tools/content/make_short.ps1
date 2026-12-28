# Records vertical (1080x1920) footage for YouTube Shorts / Reels / TikTok with tests/content_short.gd.
# The game renders straight into a portrait frame (no blurry crop of a wide picture): for the recording
# only, an override.cfg in the project folder sets a 1080x1920 viewport in a small 540x960 window.
# It is removed again when the recording ends, even if it fails. (A game started from this folder
# while it records would open portrait too.)
#
#   powershell -ExecutionPolicy Bypass -File tools/content/make_short.ps1 -Mode scout -GameArgs "time=0.7 0,60,1.7,0,40,1,road"
#       stills only, no video: %APPDATA%\Godot\app_userdata\Kingdom\shots\short_<name>.png
#   powershell -ExecutionPolicy Bypass -File tools/content/make_short.ps1 -Mode intro
#   powershell -ExecutionPolicy Bypass -File tools/content/make_short.ps1 -Mode brawl [-GameArgs "time=0.75 rain=1"]
#       each shot the game marks (SHOT_START/SHOT_END) becomes <WorkDir>\<Mode>_<shot>.mp4, sound included.
#   powershell -ExecutionPolicy Bypass -File tools/content/make_short.ps1 -Mode sweep -Label before -Project <old checkout> -GameArgs "shots=C:/.../list.txt"
#       matched camera moves for a before/after Short (the old checkout needs this version of tests/content_short.gd).
# tools/content/edit_short.ps1 then cuts those shots into the finished Short.
param(
    [ValidateSet("scout", "intro", "brawl", "sweep")][string]$Mode = "scout",
    [string]$GameArgs = "",  # passed on to the game, separated by spaces
    [int]$Fps = 30,
    [string]$WorkDir = $(if (Test-Path "F:\") { "F:\KingdomCapture\short_work" } else { Join-Path $env:TEMP "kingdom_short_work" }),
    [string]$Label = "",  # put in front of the file names (before / after)
    [string]$Project = "",  # another checkout of the game to film (an older version, for a before/after)
    [int]$Height = 1920,  # 960 films one half of a split-screen Short
    [switch]$KeepRaw
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if ($Project) { $root = $Project }
Set-Location $root
$godot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$ffmpeg = Get-ChildItem (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages") -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not (Test-Path $godot)) { throw "Godot not found at $godot" }
if (-not $ffmpeg) { throw "ffmpeg not found (winget install Gyan.FFmpeg)" }
New-Item -ItemType Directory -Force $WorkDir | Out-Null

$override = Join-Path $root "override.cfg"
if (Test-Path $override) { throw "override.cfg already exists in the project folder; not touching it. Move it away first." }
$portrait = @"
[display]

window/size/viewport_width=1080
window/size/viewport_height=$Height
window/size/window_width_override=540
window/size/window_height_override=$([int]($Height / 2))
window/stretch/mode="viewport"
window/stretch/aspect="keep"
"@

$Tag = if ($Label) { "${Label}_$Mode" } else { $Mode }
$raw = Join-Path $WorkDir "raw_$Tag.avi"
$log = "$raw.log"
$runArgs = @("content_short", $Mode) + @($GameArgs -split "\s+" | Where-Object { $_ -ne "" })
$old = $ErrorActionPreference
try {
    [IO.File]::WriteAllText($override, $portrait, (New-Object Text.UTF8Encoding $false))
    Write-Host "Recording $Mode ... (a small portrait game window opens; loading the world takes a minute or two)"
    $ErrorActionPreference = "Continue"
    if ($Mode -eq "scout") {
        $lines = & $godot --path . --script res://tests/run.gd -- @runArgs 2>&1 | ForEach-Object { "$_" }
    } else {
        $lines = & $godot --path . --fixed-fps $Fps --write-movie $raw --script res://tests/run.gd -- @runArgs 2>&1 | ForEach-Object { "$_" }
    }
    $ErrorActionPreference = $old
} finally {
    Remove-Item $override -Force -ErrorAction SilentlyContinue
}
$lines | Set-Content $log -Encoding UTF8

if ($Mode -eq "scout") {
    $lines | Select-String "^SCOUT " | ForEach-Object { Write-Host $_ }
    Write-Host "Stills in $env:APPDATA\Godot\app_userdata\Kingdom\shots (short_*.png)"
    exit 0
}

$starts = @{}
foreach ($m in ($lines | Select-String "^SHOT_START (\S+) (\d+)")) { $starts[$m.Matches[0].Groups[1].Value] = [double]$m.Matches[0].Groups[2].Value }
$ends = @{}
foreach ($m in ($lines | Select-String "^SHOT_END (\S+) (\d+)")) { $ends[$m.Matches[0].Groups[1].Value] = [double]$m.Matches[0].Groups[2].Value }
if ($starts.Count -eq 0 -or -not (Test-Path $raw)) {
    $lines | Select-Object -Last 30 | ForEach-Object { Write-Host $_ }
    throw "No shots were recorded (see the lines above)."
}
$inv = [Globalization.CultureInfo]::InvariantCulture
$ErrorActionPreference = "Continue"
foreach ($shot in $starts.Keys) {
    if (-not $ends.ContainsKey($shot)) { Write-Host "  $shot never ended; skipped"; continue }
    $from = $starts[$shot] / $Fps
    $len = $ends[$shot] / $Fps - $from
    $out = Join-Path $WorkDir "${Tag}_$shot.mp4"
    & $ffmpeg -y -loglevel error -ss $from.ToString($inv) -t $len.ToString($inv) -i $raw -c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k $out
    Write-Host ("  {0}  ({1:N1} s)" -f $out, $len)
}
$ErrorActionPreference = $old
if (-not $KeepRaw) { Remove-Item $raw -Force -ErrorAction SilentlyContinue }
