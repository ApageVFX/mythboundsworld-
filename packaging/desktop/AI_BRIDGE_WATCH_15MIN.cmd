@echo off
setlocal
set "ROOT=%~dp0"
if exist "%ROOT%03_Source_Code\CubeForge\scripts\ai_bridge.ps1" set "SCRIPT=%ROOT%03_Source_Code\CubeForge\scripts\ai_bridge.ps1"
if not defined SCRIPT if exist "%ROOT%scripts\ai_bridge.ps1" set "SCRIPT=%ROOT%scripts\ai_bridge.ps1"
if not defined SCRIPT if exist "%ROOT%..\..\scripts\ai_bridge.ps1" set "SCRIPT=%ROOT%..\..\scripts\ai_bridge.ps1"
if not defined SCRIPT (
  echo Nie znaleziono scripts\ai_bridge.ps1.
  pause
  exit /b 1
)
echo AI Bridge watch dziala co 15 minut. Zamknij okno, zeby zatrzymac.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Mode Watch -IntervalMinutes 15
pause
