@echo off
setlocal
set "ROOT=%~dp0..\.."
echo AI Bridge v2: sesja 2h. Commit/push sa wlaczone tylko w tym launcherze.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\ai_bridge_v2.ps1" -Mode TimedSession -DurationMinutes 120 -RunAgent -CommitOnFinish -PushOnFinish -CommitMessage "AI Bridge v2 timed session"
pause
