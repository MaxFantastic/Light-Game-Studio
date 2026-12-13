@echo off
setlocal
cd /d "%~dp0"
if errorlevel 1 goto BAD_FOLDER
if not exist "index.html" goto BAD_FOLDER

echo.
echo ==================================================
echo  BALANCE v1.4.8 - MaxFantastic Game Studio
echo  Chapter II + Tabbed UI
echo ==================================================
echo.
echo Starting current version (not v1.3.0)...
echo.

where node >nul 2>nul
if not errorlevel 1 goto NODE

where py >nul 2>nul
if errorlevel 1 goto PYTHON_CHECK
py -3 --version >nul 2>nul
if not errorlevel 1 goto PY

:PYTHON_CHECK
where python >nul 2>nul
if errorlevel 1 goto OFFLINE
python --version >nul 2>nul
if not errorlevel 1 goto PYTHON

:OFFLINE
echo Node and Python 3 are not available.
echo Launching OFFLINE v1.4.8 with news, tasks and transition.
if not exist "release\BALANCE_v1.4.8_Standalone.html" goto NO_OFFLINE
start "" "release\BALANCE_v1.4.8_Standalone.html"
goto DONE_OK

:NODE
echo Node.js detected.
echo URL: http://127.0.0.1:8131/?version=1.4.8
echo.
node "scripts\server.mjs" --open
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK

:PY
echo Python launcher detected.
echo URL: http://127.0.0.1:8131/?version=1.4.8
echo.
py -3 "scripts\serve.py"
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK

:PYTHON
echo Python 3 detected.
echo URL: http://127.0.0.1:8131/?version=1.4.8
echo.
python "scripts\serve.py"
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK

:BAD_FOLDER
echo ERROR: BAT is not in the project root (next to index.html).
goto DONE_ERROR

:NO_OFFLINE
echo ERROR: v1.4.8 offline edition is missing. Please extract the entire ZIP.
goto DONE_ERROR

:SERVER_ERROR
echo ERROR: v1.4.8 server could not start.
echo Close any running BALANCE terminal windows and retry.
echo Or open release\BALANCE_v1.4.8_Standalone.html manually.
goto DONE_ERROR

:DONE_ERROR
echo.
pause
endlocal
exit /b 1

:DONE_OK
echo.
if "%BALANCE_KEEP_WINDOW%"=="1" pause
endlocal
