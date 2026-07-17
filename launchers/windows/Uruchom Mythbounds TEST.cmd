@echo off
setlocal
set "ROOT=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%..\..\scripts\run_test_build.ps1" -Mode Test
if errorlevel 1 pause
