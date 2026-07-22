@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%01_NARZEDZIA" set "ROOT=%~dp0.."
start "CubeForge" "%ROOT%\01_NARZEDZIA\CubeForge\CubeForge.exe"
