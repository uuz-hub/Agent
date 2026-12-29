@echo off
setlocal
cd /d "%~dp0"
set "PYTHONUTF8=1"

set "PY="
call :try_python "%CONDA_PREFIX%\python.exe"
if not defined PY call :try_python "C:\ProgramData\anaconda3\envs\agent\python.exe"
if not defined PY for /f "delims=" %%P in ('python -c "import sys; print(sys.executable)" 2^>nul') do call :try_python "%%P"
if not defined PY (
    echo [dev-backend] Python with langgraph_cli not found. Activate the project conda environment first.
    exit /b 1
)

for %%I in ("%PY%") do set "PYDIR=%%~dpI"
set "RUNTIME=%PYDIR%agentrt.exe"
if not exist "%RUNTIME%" copy /Y "%PY%" "%RUNTIME%" >nul

echo [dev-backend] starting with %RUNTIME%
"%RUNTIME%" -c "from langgraph_cli.cli import cli; cli()" dev --no-reload %*
exit /b %ERRORLEVEL%

:try_python
if defined PY exit /b 0
if not exist "%~1" exit /b 0
"%~1" -c "import langgraph_cli" >nul 2>&1
if not errorlevel 1 set "PY=%~1"
exit /b 0
