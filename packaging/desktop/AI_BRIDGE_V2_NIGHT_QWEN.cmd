@echo off
setlocal
set "ROOT=%~dp0"
if exist "%ROOT%03_Source_Code\CubeForge\scripts\ai_bridge_v2.ps1" set "SCRIPT=%ROOT%03_Source_Code\CubeForge\scripts\ai_bridge_v2.ps1"
if not defined SCRIPT if exist "%ROOT%scripts\ai_bridge_v2.ps1" set "SCRIPT=%ROOT%scripts\ai_bridge_v2.ps1"
if not defined SCRIPT if exist "%ROOT%..\..\scripts\ai_bridge_v2.ps1" set "SCRIPT=%ROOT%..\..\scripts\ai_bridge_v2.ps1"
if not defined SCRIPT (
  echo Nie znaleziono scripts\ai_bridge_v2.ps1.
  pause
  exit /b 1
)
echo AI Bridge v2 NightWatch: Qwen pracuje tylko w oknie nocnym z configu.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Mode NightWatch -RunAgent -IntervalMinutes 15
pause
