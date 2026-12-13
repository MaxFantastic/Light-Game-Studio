@echo off
setlocal
cd /d "%~dp0"
if not exist "devtools.html" goto MISSING
if not exist "index.html" goto MISSING

echo ==================================================
echo  BALANCE v1.4.1 - DEVELOPER SAVE EDITOR
 echo ==================================================
echo.
echo Make sure START_BALANCE_WINDOWS.bat is already running.
echo Game and editor must use the SAME URL and port 8131.
echo.
start "" "http://127.0.0.1:8131/devtools.html"
echo Opening developer editor at:
echo http://127.0.0.1:8131/devtools.html
endlocal
exit /b 0

:MISSING
echo ERROR: Place this BAT next to index.html and devtools.html.
pause
endlocal
exit /b 1
