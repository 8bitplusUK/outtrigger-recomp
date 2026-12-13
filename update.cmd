@echo off
rem Outtrigger updater: installs the latest release and rebuilds the game. See README.md.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update.ps1" %*
