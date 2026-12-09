# One-command publish to itch.io.
#   powershell -ExecutionPolicy Bypass -File tools\publish.ps1            # stable channel
#   powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Channel dev
#   add -SkipChecks to skip the automated checks, -Version 0.2.0 to set the version by hand
#
# One-time setup: see docs/ITCH_SETUP.md (itch account, game page, butler login, ItchTarget below).
param(
    [string]$Channel = "windows",     # "windows" = what players get; "windows-dev" = experimental
    [string]$Version = "",
    [switch]$SkipChecks
)
$ErrorActionPreference = "Continue"   # Godot writes harmless warnings to stderr; failures are checked explicitly below
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

# ---- settings (edit ItchTarget once: your-itch-username/game-page-name) ----
$ItchTarget = (Get-Content "$root\tools\itch_target.txt" -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $ItchTarget) { throw "Put 'username/game-name' in tools\itch_target.txt (see docs\ITCH_SETUP.md)." }
if ($Channel -eq "dev") { $Channel = "windows-dev" }

$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$butler = (Get-Command butler -ErrorAction SilentlyContinue).Source
if (-not $butler) { $butler = "$root\tools\butler\butler.exe" }
if (-not (Test-Path $butler)) { throw "butler not found. See docs\ITCH_SETUP.md." }

# ---- version: auto-increments build number in VERSION (e.g. 0.1.37) ----
$vfile = "$root\VERSION"
if (-not $Version) {
    $cur = if (Test-Path $vfile) { (Get-Content $vfile | Select-Object -First 1).Trim() } else { "0.1.0" }
    $p = $cur.Split(".")
    $Version = "$($p[0]).$($p[1]).$([int]$p[2] + 1)"
}
Set-Content $vfile $Version
Write-Host "Publishing Kingdom $Version to $ItchTarget ($Channel)" -ForegroundColor Cyan

# ---- checks ----
if (-not $SkipChecks) {
    foreach ($c in @("combat_check", "movement_check", "zone_check")) {
        Write-Host "Check: $c"
        $out = & $godot --headless --path . --script res://tests/run.gd -- $c 2>&1 | Out-String
        if ($out -notmatch "PASS") { Write-Host $out; throw "$c did not PASS. Fix it or use -SkipChecks." }
    }
}

# ---- export ----
$outDir = "$root\build\windows"
New-Item -ItemType Directory -Force $outDir | Out-Null
Write-Host "Exporting..."
& $godot --headless --path . --export-release "Windows" "$outDir\Kingdom.exe" 2>&1 | Select-Object -Last 5
if (-not (Test-Path "$outDir\Kingdom.exe")) { throw "Export failed." }
Set-Content "$outDir\VERSION.txt" "Kingdom build $Version"

# ---- push (butler sends only what changed) ----
& $butler push $outDir "${ItchTarget}:$Channel" --userversion $Version
if ($LASTEXITCODE -ne 0) { throw "butler push failed (are you logged in? run: butler login)" }
Write-Host "Done: Kingdom $Version is live on the '$Channel' channel." -ForegroundColor Green
