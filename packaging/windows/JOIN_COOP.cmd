@echo off
setlocal
set "ROOT=%~dp0"
set /p HOST_IP=Host IP address: 
if "%HOST_IP%"=="" goto missing_ip
set /p PLAYER_NAME=Your player name [Guest]: 
if "%PLAYER_NAME%"=="" set "PLAYER_NAME=Guest"
"%ROOT%Runtime\Godot.exe" --path "%ROOT%Game" -- "--coop-join=%HOST_IP%" "--player-name=%PLAYER_NAME%"
if errorlevel 1 pause
goto end
:missing_ip
echo Host IP cannot be empty.
pause
:end
