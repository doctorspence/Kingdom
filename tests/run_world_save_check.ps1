# Host world save check: leave to the menu, and window close. Throw-away save folder only.
#   powershell -ExecutionPolicy Bypass -File tests\run_world_save_check.ps1
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
$project = Split-Path -Parent $PSScriptRoot
foreach ($mode in 'leave', 'close') {
    foreach ($step in 'play', 'verify') {
        & $godot --headless --path $project --script res://tests/run.gd -- world_save_check $step $mode | Where-Object { $_ -like 'RESULT*' }
    }
}
