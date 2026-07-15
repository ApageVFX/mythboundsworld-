@echo off
setlocal
set "ROOT=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%ROOT%Projekt\scripts\run_test_build.ps1" -Mode Playground
if errorlevel 1 pause
