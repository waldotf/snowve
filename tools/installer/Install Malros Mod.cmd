@echo off
rem Starts the Malros Mod installer (MalrosInstaller.ps1 next to this file). It downloads and installs a build of the mod.
rem Opened straight from the zip, Windows unpacks only this file, so the installer is missing next to it.
if exist "%~dp0MalrosInstaller.ps1" goto start
echo.
echo   The installer files were not found next to this file.
echo.
echo   Unpack the zip first: right-click Malros-Mod-Installer.zip, choose
echo   "Extract All...", then double-click "Install Malros Mod.cmd" in the
echo   unpacked folder.
echo.
pause
exit /b 1
:start
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0MalrosInstaller.ps1"
