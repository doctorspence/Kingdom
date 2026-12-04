@echo off
rem Double-click to open the KINGDOM team dashboard (http://localhost:8765). Close this window to stop it.
title KINGDOM dashboard
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1"
pause
