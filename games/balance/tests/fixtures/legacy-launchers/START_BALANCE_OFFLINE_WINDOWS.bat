@echo off
setlocal
cd /d "%~dp0"
if not exist "START_BALANCE_FULLSCREEN.vbs" goto MISSING
start "" wscript.exe "%~dp0START_BALANCE_FULLSCREEN.vbs"
exit /b 0
:MISSING
echo Missing launcher.
pause
exit /b 1
