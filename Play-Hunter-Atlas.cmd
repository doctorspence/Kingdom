@echo off
rem Independent Witch-Hunter survey walk. No saved character needed.
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0." res://levels/hunter_atlas/world.tscn
