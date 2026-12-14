@echo off
rem Opens KINGDOM straight into the Witch-Hunter world test (nothing is saved).
rem Keys in the world: M map, F8 rain on/off, F10 time of day, Page Down landmarks.
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0." res://levels/witch_hunter/witch_hunter_walk.tscn
