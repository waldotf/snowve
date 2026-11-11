Malros Mod Installer
====================

1. Unpack this zip (right-click, "Extract All...") and close Civilization V.
2. Double-click "Install Malros Mod.cmd". If Windows warns about a file from the
   internet, click "More info" and "Run anyway".
3. The installer finds Civilization V in Steam (use Browse... if it is somewhere
   else) and selects the newest build. Click the big button (Install, Update or
   Reinstall). When it is done, it offers to start the game.

The installer downloads the build, moves older Malros Mod builds out of
Assets\DLC into the folder MalrosBackup next to Assets (only the latest backup
is kept) and installs the new one. The Defiance maps come with the build; the
installer copies the folder "Defiance Map Pack v2.0.2-test" to Assets\Maps,
where the game lists them. In multiplayer everyone needs the maps in this
folder; with another folder name the map shows in red in the lobby. If the
current maps are there already, it leaves them as they are. Other copies of the
map pack (in Assets\Maps or in Documents\My Games\Sid Meier's Civilization 5\Maps)
go to MalrosMapsBackup next to the Documents Maps folder, so the game cannot
use their scripts.
Then it clears the game cache and downloads the lobby ratings; both can be
switched off under Options.

Other mod packs such as LEKMOD stay where they are; the installer only lists
them, because the game would load them together with this mod.

"Show details" shows what the installer did. A log of the last run is in
%TEMP%\MalrosInstaller.log.
