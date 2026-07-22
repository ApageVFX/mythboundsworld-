@echo off
setlocal
set "ROOT=%~dp0"
set /p PLAYER_NAME=Your player name [Host]: 
if "%PLAYER_NAME%"=="" set "PLAYER_NAME=Host"
"%ROOT%Mythbounds.exe" --path "%ROOT%." -- --coop-host "--player-name=%PLAYER_NAME%"
if errorlevel 1 pause
