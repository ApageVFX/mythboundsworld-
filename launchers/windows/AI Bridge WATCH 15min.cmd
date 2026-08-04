@echo off
setlocal
set "ROOT=%~dp0..\.."
echo AI Bridge watch dziala co 15 minut. Zamknij okno, zeby zatrzymac.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\ai_bridge.ps1" -Mode Watch -IntervalMinutes 15
pause
