@echo off
cd /d "%~dp0"
if not exist game\Globe.exe (
  echo Put the Windows game files in the "game" folder first. It must contain Globe.exe.
  pause
  exit /b 1
)
set /p VERSION=Version number, for example 0.1.0: 
set /p NOTES=What changed, in one line: 
globe-backend.exe release --platform windows --version "%VERSION%" --exe Globe.exe --dir game --notes "%NOTES%"
pause
