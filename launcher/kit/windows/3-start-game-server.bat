@echo off
cd /d "%~dp0"
if not exist globe-data\main-server.key (
  echo Start the backend first with 1-start-backend.bat.
  pause
  exit /b 1
)
if not exist game\Globe.console.exe (
  echo Put the Windows game files in the "game" folder first.
  pause
  exit /b 1
)
for /f "usebackq delims=" %%k in ("globe-data\main-server.key") do set "GLOBE_SERVER_KEY=%%k"
set GLOBE_BACKEND_URL=http://127.0.0.1:8787
title Globe game server - keep this window open
echo Type help for commands, stop to save and close.
game\Globe.console.exe --headless -- --server --stdin --data "%~dp0server-data"
pause
