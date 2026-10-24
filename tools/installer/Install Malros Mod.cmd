@echo off
rem Starts the Malros Mod installer (MalrosInstaller.ps1 next to this file). It downloads and installs a build of the mod.
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0MalrosInstaller.ps1"
