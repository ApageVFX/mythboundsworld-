@echo off
setlocal
set "ROOT=%~dp0"
"%ROOT%Runtime\Godot.exe" --path "%ROOT%Game"
if errorlevel 1 pause
