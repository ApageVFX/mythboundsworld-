@echo off
setlocal
set "ROOT=%~dp0..\.."
echo AI Bridge v2 NightWatch: Qwen pracuje tylko w oknie nocnym z configu.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\ai_bridge_v2.ps1" -Mode NightWatch -RunAgent -IntervalMinutes 15
pause
