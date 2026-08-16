@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%03_Source_Code\CubeForge\scripts\start_latest_game_build.ps1" set "ROOT=%~dp0..\..\"
set "CHECK="
if /i "%~1"=="--check" set "CHECK=-ListOnly"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%03_Source_Code\CubeForge\scripts\start_latest_game_build.ps1" %CHECK%
if errorlevel 1 pause
