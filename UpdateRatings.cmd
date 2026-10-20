@echo off
rem Downloads the match archive for the lobby ratings. Start or restart Civilization V afterwards.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0UpdateRatings.ps1"
pause
