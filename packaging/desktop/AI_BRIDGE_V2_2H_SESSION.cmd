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
echo AI Bridge v2: sesja 2h. Commit/push sa wlaczone tylko w tym launcherze.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Mode TimedSession -DurationMinutes 120 -RunAgent -CommitOnFinish -PushOnFinish -CommitMessage "AI Bridge v2 timed session"
pause
