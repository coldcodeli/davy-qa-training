@echo off
chcp 65001 >nul
title Lenovo PA - Davy Desktop Live Demo Recorder
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Record-DavyDemo.ps1"
echo.
pause
