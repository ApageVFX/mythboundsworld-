@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%02_Game_Builds" set "ROOT=%~dp0.."
call "%ROOT%\02_Game_Builds\Current\Mythbounds_Coop_0.36\START_MYTHBOUNDS.cmd"
