# Guest progress check: a host and a guest (own throw-away save folders), twice: the guest
# leaves, then the host closes the game. Run one network check at a time (port 31499).
#   powershell -ExecutionPolicy Bypass -File tests\run_guest_save_check.ps1
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$project = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $env:TEMP "kingdom_guest_save_check"
New-Item -ItemType Directory -Force $outDir | Out-Null
foreach ($mode in 'leave', 'drop') {
    $procs = @()
    foreach ($role in 'host', 'guest') {
        $a = @('--headless', '--path', "`"$project`"", '--script', 'res://tests/run.gd', '--', 'guest_save_check', $role, $mode)
        $procs += Start-Process -FilePath $godot -ArgumentList $a -RedirectStandardOutput "$outDir\$mode-$role.txt" -RedirectStandardError "$outDir\$mode-$role.err" -PassThru -NoNewWindow
        Start-Sleep -Seconds 5
    }
    foreach ($p in $procs) { if (-not $p.WaitForExit(120000)) { $p.Kill(); Write-Output "A test copy timed out and was stopped." } }
    foreach ($role in 'host', 'guest') { Get-Content "$outDir\$mode-$role.txt" | Where-Object { $_ -like 'RESULT*' } | ForEach-Object { "[$mode] $_" } }
}
