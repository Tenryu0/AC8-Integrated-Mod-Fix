@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0release.ps1" -Menu
set "result=%errorlevel%"
pause
exit /b %result%
