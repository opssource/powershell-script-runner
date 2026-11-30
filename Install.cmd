@echo off
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0deployment\Install-Release.ps1" %*
set "result=%errorlevel%"
if not "%result%"=="0" echo Installation failed.
pause
exit /b %result%
