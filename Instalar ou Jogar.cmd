@echo off
powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy RemoteSigned -File "%~dp0Instalar-PTBR.ps1"
if errorlevel 1 pause
