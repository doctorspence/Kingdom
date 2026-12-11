# Game report for ChatGPT (see CHATGPT_BRIDGE.md).
# Runs the game on this PC, takes screenshots, runs checks, and writes reports/LATEST.md
# with small JPG screenshots in reports/shots/, so ChatGPT can "see" the game on GitHub.
# It does not commit or push; the caller does that.
#
# Examples (from the project folder):
#   powershell -ExecutionPolicy Bypass -File tools/game_report.ps1 -Note "Default look at zone 1"
#   (after writing the report, the new screenshots are also posted to Discord; see -Sender and -NoDiscord below)
#   powershell -ExecutionPolicy Bypass -File tools/game_report.ps1 -Spots "0,-380,0,highcrown_gate" -Checks combat,zone -Note "Gate fix"
#   ... -Scene res://levels/highcrown/highcrown.tscn -Spots "150,100,180,gorge" -NoEnv
#
# -Spots   "x,z,yaw,name" camera spots in the open world (tests/visual_spots.gd). Yaw 0 = north, 90 = west, -90 = east, 180 = south.
# -Scene   use one zone scene for -Spots instead of the open world.
# -Checks  check names for tests/run.gd (combat, zone, enemy ...). Run one at a time.
# -NoEnv   skip the 7 standard Tithelands shots (tests/visual_env.gd).
# -Request the inbox entry this report answers (title), shown at the top.
# -Sender  who made this report (kept for old commands; no longer shown: the owner wants no "Claude" in Discord posts).
# -NoDiscord  don't post the screenshots to Discord (it is skipped on its own if the webhook isn't set up).
param(
    [string]$Note = "",
    [string]$Request = "",
    [string[]]$Spots = @(),
    [string]$Scene = "",
    [string[]]$Checks = @(),
    [switch]$NoEnv,
    [string]$Sender = "claude",
    [switch]$NoDiscord
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$godot = Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$git = "C:\Program Files\Git\cmd\git.exe"
if (-not (Test-Path $godot)) { throw "Godot not found at $godot" }

$shotsIn = Join-Path $env:APPDATA "Godot\app_userdata\Kingdom\shots"
$outDir = Join-Path $root "reports"
$shotsOut = Join-Path $outDir "shots"
New-Item -ItemType Directory -Force $shotsOut | Out-Null
Get-ChildItem $shotsOut -Filter *.jpg -ErrorAction SilentlyContinue | Remove-Item -Force
$started = Get-Date
$fpsLines = New-Object System.Collections.Generic.List[string]
$problems = New-Object System.Collections.Generic.List[string]

function Invoke-Godot([string[]]$godotArgs) {
    # Returns the console output lines; never throws on a non-zero exit.
    $old = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $out = & $godot @godotArgs 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $ErrorActionPreference = $old
    return @{ Lines = @($out); Code = $code }
}

# 1. Screenshots (windowed: they need the graphics card)
if (-not $NoEnv) {
    $r = Invoke-Godot @("--path", ".", "--resolution", "1280x720", "--script", "res://tests/run.gd", "--", "visual_env")
    $r.Lines | Where-Object { $_ -match "^FPS " } | ForEach-Object { $fpsLines.Add($_) }
    if ($r.Code -ne 0) { $problems.Add("visual_env exited with code $($r.Code)") }
}
if ($Spots.Count -gt 0) {
    $spotArgs = @("--path", ".", "--resolution", "1280x720", "--script", "res://tests/run.gd", "--", "visual_spots")
    if ($Scene) { $spotArgs += "scene:$Scene" }
    $spotArgs += $Spots
    $r = Invoke-Godot $spotArgs
    if ($r.Code -ne 0) { $problems.Add("visual_spots exited with code $($r.Code)") }
}

# 2. Shrink every new screenshot to a small JPG
Add-Type -AssemblyName System.Drawing
$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
$encParams = New-Object System.Drawing.Imaging.EncoderParameters 1
$encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 72L
$shots = @()
# Only the names this run asked for: other sessions write to the same folder.
$wanted = @()
if (-not $NoEnv) { $wanted += @("env_bandit_camp", "env_bandit_camp_in", "env_ford_camp", "env_raider_camp", "env_camp_hearth", "env_road_crossroads", "env_river_bank") }
foreach ($s in $Spots) { $bits = $s.Split(","); if ($bits.Count -ge 4) { $wanted += "spot_" + $bits[3] } }
if (Test-Path $shotsIn) {
    $shots = Get-ChildItem $shotsIn -Filter *.png | Where-Object { $_.LastWriteTime -ge $started -and $wanted -contains $_.BaseName } | Sort-Object Name
}
foreach ($png in $shots) {
    $img = [System.Drawing.Image]::FromFile($png.FullName)
    $w = [Math]::Min(960, $img.Width)
    $h = [int]($img.Height * $w / $img.Width)
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($img, 0, 0, $w, $h)
    $bmp.Save((Join-Path $shotsOut ($png.BaseName + ".jpg")), $jpegCodec, $encParams)
    $g.Dispose(); $bmp.Dispose(); $img.Dispose()
}
$missing = $wanted | Where-Object { -not ($shots.BaseName -contains $_) }
if ($missing) { $problems.Add("screenshots not produced: " + ($missing -join ", ")) }

# 3. Checks (one at a time, headless, port 31499)
$checkRows = New-Object System.Collections.Generic.List[string]
foreach ($c in $Checks) {
    # Short names work too: "combat" runs tests/combat_check.gd.
    if (-not (Test-Path "tests/$c.gd") -and (Test-Path "tests/${c}_check.gd")) { $c = "${c}_check" }
    $r = Invoke-Godot @("--headless", "--path", ".", "--script", "res://tests/run.gd", "--", $c)
    $summary = ($r.Lines | Where-Object { $_ -match "^(PASS|FAIL)" } | Select-Object -Last 1)
    if (-not $summary) { $summary = "no PASS/FAIL line (exit code $($r.Code))" }
    $fails = ($r.Lines | Where-Object { $_ -match "^FAIL " } | Select-Object -First 5) -join "; "
    $checkRows.Add("| ``$c`` | $summary | $fails |")
}

# 4. Write reports/LATEST.md
$head = (& $git log -1 --format="%h %s").Trim()
$branch = "$(& $git branch --show-current)".Trim()
if ($branch -eq "") { $branch = "detached (bridge folder at GitHub main)" }
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("# KINGDOM game report (latest)")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("*Made by ``tools/game_report.ps1`` on the owner's PC, $($started.ToString('yyyy-MM-dd HH:mm')). Rules: ``CHATGPT_BRIDGE.md``. Earlier reports are in this file's git history.*")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("- **Branch / last commit:** ``$branch`` / $head")
if ($Request) { [void]$sb.AppendLine("- **Answers inbox entry:** $Request") }
if ($Note) { [void]$sb.AppendLine("- **What changed / why this report:** $Note") }
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## Checks")
if ($checkRows.Count -gt 0) {
    [void]$sb.AppendLine("| Check | Result | First failures |")
    [void]$sb.AppendLine("|---|---|---|")
    $checkRows | ForEach-Object { [void]$sb.AppendLine($_) }
} else { [void]$sb.AppendLine("None run for this report.") }
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## Frame rate at the standard spots")
if ($fpsLines.Count -gt 0) { $fpsLines | ForEach-Object { [void]$sb.AppendLine("- $_") } } else { [void]$sb.AppendLine("Not measured for this report.") }
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## Screenshots")
[void]$sb.AppendLine("Midday unless the note says otherwise. ``env_*`` are the standard Tithelands spots; ``spot_*`` are requested spots.")
[void]$sb.AppendLine("")
foreach ($png in $shots) {
    $n = $png.BaseName
    [void]$sb.AppendLine("### $n")
    [void]$sb.AppendLine("![$n](shots/$n.jpg)")
    [void]$sb.AppendLine("")
}
if ($problems.Count -gt 0) {
    [void]$sb.AppendLine("## Problems making this report")
    $problems | ForEach-Object { [void]$sb.AppendLine("- $_") }
}
[System.IO.File]::WriteAllText((Join-Path $outDir "LATEST.md"), $sb.ToString(), (New-Object System.Text.UTF8Encoding $false))
Write-Output "Report written: reports/LATEST.md ($($shots.Count) screenshots, $($Checks.Count) checks, $($problems.Count) problems)"

# 5. Post the screenshots to Discord (optional; a failure here never breaks the report).
# Uses the Bridge's sender and the webhook the owner saved (data\discord-webhook.secret in the Bridge folder).
if (-not $NoDiscord -and $shots.Count -gt 0) {
    try {
        $sender = Join-Path $env:USERPROFILE "Documents\KINGDOM-AI-BRIDGE\discord\Send-DiscordScreenshots.ps1"
        $secret = Join-Path $env:USERPROFILE "Documents\KINGDOM-AI-BRIDGE\data\discord-webhook.secret"
        if ((Test-Path $sender) -and (Test-Path $secret)) {
            $caption = "Game report"
            if ($Note) { $caption += ": $Note" }
            if ($problems.Count -gt 0) { $caption += " ($($problems.Count) problem(s), see reports/LATEST.md)" }
            if ($caption.Length -gt 1800) { $caption = $caption.Substring(0, 1800) }
            $files = @($shots | ForEach-Object { Join-Path $shotsOut ($_.BaseName + ".jpg") } | Where-Object { Test-Path $_ })
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $sender -Caption $caption @files | ForEach-Object { Write-Output "Discord: $_" }
        } else { Write-Output "Discord: skipped (webhook not set up)." }
    } catch { Write-Output "Discord: skipped ($($_.Exception.Message))" }
}
