@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0tools\verify.ps1" -Play
if errorlevel 1 (
  pause
  exit /b 1
)
