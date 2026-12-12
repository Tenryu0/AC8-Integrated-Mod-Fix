@echo off
setlocal
call "%AC8_RELEASE_VC%" 10.0.26100.0 -vcvars_ver=14.44
if errorlevel 1 exit /b 1
cd /d "%~dp0..\native" || exit /b 1
call test.cmd
if errorlevel 1 exit /b 1
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "..\tests\Test-NativeBinary.ps1" -Dll "build\ac8_mouse_aim_010.dll" -Runtime "%AC8_RELEASE_RUNTIME%" -ReportDirectory "%AC8_RELEASE_REPORT%"
if errorlevel 1 exit /b 1
call launcher\build.cmd
exit /b %errorlevel%
