@echo off
setlocal
set "PROJECT=%~dp0"
if "%PROJECT:~-1%"=="\" set "PROJECT=%PROJECT:~0,-1%"

rem GODOT can point directly at a Godot 4.7.2 executable.
if defined GODOT goto :find_project

rem Otherwise look beside the project, in the repo tools folder, and in the
rem parent workspace, then fall back to PATH.
if exist "%PROJECT%\..\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\..\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT if exist "%PROJECT%\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe" set "GODOT=%PROJECT%\tools\godot-4.7.2\Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  where godot.exe >nul 2>&1
  if not errorlevel 1 set "GODOT=godot.exe"
)

:find_project
if not defined GODOT (
  echo.
  echo   BLOCKFALL could not find Godot 4.7.2.
  echo   Set GODOT to the full path of a Godot 4.7.2 executable,
  echo   place it in a tools\godot-4.7.2 folder near the project,
  echo   or add godot.exe to PATH.
  echo.
  pause
  exit /b 1
)

if not exist "%PROJECT%\project.godot" (
  echo BLOCKFALL project not found: %PROJECT%
  pause
  exit /b 1
)

start "" "%GODOT%" --path "%PROJECT%" %*
exit /b 0
