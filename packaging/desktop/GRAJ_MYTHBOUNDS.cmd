@echo off
setlocal
set "ROOT=%~dp0"
if not exist "%ROOT%02_GRA_MYTHBOUNDS" set "ROOT=%~dp0.."
call "%ROOT%\02_GRA_MYTHBOUNDS\Aktualna\Mythbounds_Coop_0.36\START_MYTHBOUNDS.cmd"
