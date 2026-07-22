@echo off
setlocal
set "ROOT=%~dp0"
"%ROOT%Mythbounds.exe" --path "%ROOT%."
if errorlevel 1 pause
