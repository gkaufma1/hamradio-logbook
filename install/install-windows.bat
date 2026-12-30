@echo off
rem Runs install-windows.ps1. See the notes at the top of that file.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-windows.ps1" %*
pause
