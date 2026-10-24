Malros Mod Installer
====================

1. Close Civilization V.
2. Double-click "Install Malros Mod.cmd". If Windows warns about a file from the
   internet, click "More info" and "Run anyway".
3. Check the Civilization V folder (the installer looks for it in Steam; use
   Browse... if it is somewhere else), pick a build and click Install.

The installer downloads the build, moves older Malros Mod builds out of
Assets\DLC into the folder MalrosBackup next to Assets (only the latest backup
is kept), installs the new one, clears the game cache and downloads the lobby
ratings. Other mod packs such as LEKMOD stay where they are; the installer only
lists them, because the game would load them together with this mod.

A log of the last run is in %TEMP%\MalrosInstaller.log.
