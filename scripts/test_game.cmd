@echo off
set MODE=%~1
if "%MODE%"=="" set MODE=Quick
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0test_game.ps1" -Mode "%MODE%"
pause
