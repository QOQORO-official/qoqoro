@echo off
rem nginx in front of the QOQORO that runs on this computer (Desktop + Server).
title nginx for QOQORO
net session >nul 2>&1
if %errorlevel% neq 0 (
  powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -Verb RunAs -FilePath $env:ComSpec -ArgumentList ('/c \"\"' + '%~f0' + '\"\"')"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-server.ps1" -OnlyNginx
echo.
pause
