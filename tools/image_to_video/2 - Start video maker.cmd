@echo off
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
  echo Run "1 - Install.cmd" first.
  pause & exit /b 1
)
echo Starting... your browser will open. Keep this window open while you use it.
".venv\Scripts\python.exe" app.py
pause
