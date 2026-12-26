@echo off
cd /d "%~dp0"
title Globe backend - keep this window open
globe-backend.exe serve
pause
