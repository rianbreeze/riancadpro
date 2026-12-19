@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0test.ps1"
set "rc=%errorlevel%"
pause
exit /b %rc%
