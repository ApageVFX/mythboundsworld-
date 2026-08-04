@echo off
setlocal
set "ROOT=%~dp0"
if exist "%ROOT%03_Source_Code\CubeForge\tools\ai-bridge-dashboard\server.py" set "SCRIPT=%ROOT%03_Source_Code\CubeForge\tools\ai-bridge-dashboard\server.py"
if not defined SCRIPT if exist "%ROOT%tools\ai-bridge-dashboard\server.py" set "SCRIPT=%ROOT%tools\ai-bridge-dashboard\server.py"
if not defined SCRIPT if exist "%ROOT%..\..\tools\ai-bridge-dashboard\server.py" set "SCRIPT=%ROOT%..\..\tools\ai-bridge-dashboard\server.py"
if not defined SCRIPT (
  echo Nie znaleziono tools\ai-bridge-dashboard\server.py.
  pause
  exit /b 1
)
set "PYTHON="
where python.exe >nul 2>nul && set "PYTHON=python.exe"
if not defined PYTHON if exist "%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe" set "PYTHON=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not defined PYTHON (
  echo Nie znaleziono Pythona. Uruchom przez Codex albo zainstaluj Python.
  pause
  exit /b 1
)
start "" "http://127.0.0.1:8787/"
"%PYTHON%" "%SCRIPT%" --port 8787
pause
