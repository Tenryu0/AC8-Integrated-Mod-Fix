@echo off
setlocal DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
python -B -X utf8 -m tools.compatibility --menu "%~1"
set "result=%errorlevel%"
popd
pause
exit /b %result%
