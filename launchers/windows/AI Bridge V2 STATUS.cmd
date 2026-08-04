@echo off
setlocal
set "ROOT=%~dp0..\.."
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\ai_bridge_v2.ps1" -Mode Doctor
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\ai_bridge_v2.ps1" -Mode Status
pause
