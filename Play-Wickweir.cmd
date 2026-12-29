@echo off
setlocal
cd /d "%~dp0"
for /f "delims=" %%G in ('where Godot*console.exe 2^>nul') do (
    if not exist ".godot\global_script_class_cache.cfg" (
        echo Preparing Kingdom for first play...
        "%%G" --headless --path . --import
        if errorlevel 1 goto failed
    )
    "%%G" --path . --script res://tests/run.gd -- wickweir_play %1
    if errorlevel 1 goto failed
    exit /b
)
echo Godot 4.7.2 console executable was not found on PATH.
:failed
pause
exit /b 1
