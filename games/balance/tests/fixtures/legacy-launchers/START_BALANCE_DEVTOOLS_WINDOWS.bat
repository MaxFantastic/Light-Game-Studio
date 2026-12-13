@echo off
setlocal
cd /d "%~dp0"
if errorlevel 1 goto BAD_FOLDER
if not exist "devtools.html" goto BAD_FOLDER

echo.
echo ==================================================
echo  BALANCE v1.4.1 - Developer Save Editor
echo  MaxFantastic Game Studio
 echo ==================================================
echo.
echo Local editor: http://127.0.0.1:8131/devtools.html
echo Keep this CMD window open while editing.
echo If port 8131 is already in use, close old BALANCE windows.
echo.
where node >nul 2>nul
if not errorlevel 1 goto NODE
where py >nul 2>nul
if errorlevel 1 goto PYTHON_CHECK
py -3 --version >nul 2>nul
if not errorlevel 1 goto PY
:PYTHON_CHECK
where python >nul 2>nul
if errorlevel 1 goto NO_RUNTIME
python --version >nul 2>nul
if not errorlevel 1 goto PYTHON
:NO_RUNTIME
echo ERROR: Developer editor needs Node.js or Python 3 to run local server.
echo Please install either one. No data has been modified.
goto DONE_ERROR
:NODE
node "scripts\server.mjs" --editor
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK
:PY
py -3 "scripts\serve.py" --editor
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK
:PYTHON
python "scripts\serve.py" --editor
if errorlevel 1 goto SERVER_ERROR
goto DONE_OK
:SERVER_ERROR
echo ERROR: Server failed to start. Close any old BALANCE CMD windows.
goto DONE_ERROR
:BAD_FOLDER
echo ERROR: The launch script must be in the project root beside devtools.html.
goto DONE_ERROR
:DONE_ERROR
echo.
pause
endlocal
exit /b 1
:DONE_OK
endlocal
