@echo off
chcp 65001 >nul
title Lenovo ISG QA - Davy AI LAN Presentation Server
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-LAN-Server.ps1" %*
if errorlevel 1 (
  echo.
  echo [Error] Server exited with code %errorlevel%. Press any key to close...
  pause >nul
)
