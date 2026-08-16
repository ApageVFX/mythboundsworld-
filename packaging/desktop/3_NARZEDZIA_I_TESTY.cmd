@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%03_Source_Code\CubeForge\scripts\project_tools_menu.ps1" set "ROOT=%~dp0..\..\"
set "ACTION=Menu"
if /i "%~1"=="--check" set "ACTION=List"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%03_Source_Code\CubeForge\scripts\project_tools_menu.ps1" -Action %ACTION%
if errorlevel 1 pause
