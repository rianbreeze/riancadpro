@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0setup.ps1" -Mode FIX-CONFIG
set "rc=%errorlevel%"
pause
exit /b %rc%
