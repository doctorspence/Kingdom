# Two-player boss phase check: a host and one joining friend, both on this PC, headless.
#   powershell -ExecutionPolicy Bypass -File tests\run_net_boss_phase_check.ps1
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$project = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $env:TEMP "kingdom_net_check"
New-Item -ItemType Directory -Force $outDir | Out-Null
$procs = @()
foreach ($role in 'host', 'guest') {
    $list = @('--headless', '--path', "`"$project`"", '--script', 'res://tests/run.gd', '--', 'net_boss_phase_check', $role)
    $procs += Start-Process -FilePath $godot -ArgumentList $list -RedirectStandardOutput "$outDir\bp_$role.txt" -RedirectStandardError "$outDir\bp_$role.err" -PassThru -NoNewWindow
    Start-Sleep -Seconds 2
}
foreach ($p in $procs) {
    if (-not $p.WaitForExit(90000)) { $p.Kill(); Write-Output "A test copy timed out and was stopped." }
}
foreach ($role in 'host', 'guest') {
    Get-Content "$outDir\bp_$role.txt" | Where-Object { $_ -match '^  (ok|FAIL)|^NET BOSS' }
    Get-Content "$outDir\bp_$role.err" | Where-Object { $_ -match 'SCRIPT ERROR' } | Select-Object -First 10 | ForEach-Object { "[$role] $_" }
}
