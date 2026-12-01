@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\build-installer.ps1" %*
set "result=%ERRORLEVEL%"
if not "%result%"=="0" echo Build failed. Exit code %result%.
if "%~1"=="" pause
exit /b %result%
