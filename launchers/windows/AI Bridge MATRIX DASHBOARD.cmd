@echo off
setlocal
set "ROOT=%~dp0..\.."
set "PYTHON="
where python.exe >nul 2>nul && set "PYTHON=python.exe"
if not defined PYTHON if exist "%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe" set "PYTHON=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not defined PYTHON (
  echo Nie znaleziono Pythona. Uruchom przez Codex albo zainstaluj Python.
  pause
  exit /b 1
)
start "" "http://127.0.0.1:8787/"
"%PYTHON%" "%ROOT%\tools\ai-bridge-dashboard\server.py" --port 8787
pause
