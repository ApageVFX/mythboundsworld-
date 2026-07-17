@echo off
setlocal
set "ROOT=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%..\..\scripts\test_game.ps1" -Mode Quick
pause
