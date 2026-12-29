#!/bin/bash
# gd.sh <args>: Godot in this work's worktree, with its own saves
export APPDATA='F:\Kingdom-Martial-source\human_dec29\appdata'
G="/c/Users/reals/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
cd /f/Kingdom-Martial-Human && "$G" --path . "$@"
