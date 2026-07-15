@echo off
setlocal
set "ROOT=%~dp0"
"%ROOT%Runtime\Godot.exe" --path "%ROOT%Game" -- --coop-menu
if errorlevel 1 pause
