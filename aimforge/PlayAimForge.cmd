@echo off
setlocal
set "PROJECT=%~dp0"
if "%PROJECT:~-1%"=="\" set "PROJECT=%PROJECT:~0,-1%"
set "GODOT="

rem Prefer the Godot install beside the project, then a bundled tools folder,
rem and finally a Godot on PATH.
if exist "%PROJECT%\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  where godot.exe >nul 2>&1
  if not errorlevel 1 set "GODOT=godot.exe"
)

if not defined GODOT (
  echo.
  echo   AIMFORGE could not find Godot 4.7.2.
  echo   Place it in a tools\godot-4.7.2 folder beside the project,
  echo   or add godot.exe to PATH.
  echo.
  pause
  exit /b 1
)

if not exist "%PROJECT%\project.godot" (
  echo AIMFORGE project not found: %PROJECT%
  pause
  exit /b 1
)

start "" "%GODOT%" --path "%PROJECT%"
exit /b 0
