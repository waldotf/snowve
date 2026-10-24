# Malros Mod Installer

Players download `Malros-Mod-Installer.zip`, unpack it and double-click `Install Malros Mod.cmd`. It starts
`MalrosInstaller.ps1` (Windows PowerShell 5.1 with a Windows Forms window, no Python needed), which

1. finds Civilization V through Steam (registry, `libraryfolders.vdf`, the uninstall entry of app 8930) or lets the player browse,
2. reads the list of builds (`versions.json`) from the GitLab package registry and shows each build's notes,
3. downloads the chosen zip next to `Assets` (`MalrosTmp`), checks size and SHA-256 and unpacks it there,
4. moves every folder in `Assets\DLC` whose `.Civ5Pkg` has the Malros GUID `{b5932ae4-0f4f-498f-9333-e2d31b20e095}` to `MalrosBackup` next to `Assets` (the previous backup is deleted), and moves the new folder into `Assets\DLC`,
5. clears `Documents\My Games\Sid Meier's Civilization 5\cache` and runs the installed `UpdateRatings.ps1` (both can be switched off).

Other mod packs (`MPModsPack.Civ5Pkg` with another GUID, such as LEKMOD) are only listed. The installer warns when the longest path of the build (`longest_path` in the list) would pass 259 characters. The folder picked last is saved in `%APPDATA%\MalrosInstaller.txt`, the log of the last run in `%TEMP%\MalrosInstaller.log`.

This is our own code. The LEKMOD installer (`EnormousApplePie/Lekmod`, folder `LekmodInstaller`) works the same way, but its license forbids passing on its code or altered copies without written permission, so nothing of it is used here.

## Publishing a build

Everything lives in the generic package registry of the public GitLab project `FevziVila/snowve-bingusslopification` (project ID 87808505), so no branch has to be pushed:

- builds: `malros-mod/<version>/<zip name>`
- the list of builds: `malros-mod-index/index/versions.json` (uploaded again on every publish; the registry serves the newest copy)
- the installer: `malros-installer/<installer version>/Malros-Mod-Installer.zip`

Create a personal access token with the `api` scope (GitLab > Preferences > Access tokens), then:

```sh
export GITLAB_TOKEN=glpat-...
python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip"           # a build
python3 tools/installer/publish.py --installer                                     # the installer
python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip" --dry-run # only show the entry
```

The version comes from the zip's top folder, the notes from its `TEST-BUILD.txt` up to the "Install" section (or `--version`, `--notes-file`). The newest publish comes first in the list. Commit `tools/installer/versions.json` afterwards; it is the copy of what the registry serves.

After a change to `MalrosInstaller.ps1`, raise `$InstallerVersion` and publish with `--installer`: older installers then show a link to the new one.

The installer downloads without a token. If `publish.py` warns that the list cannot be downloaded anonymously, set Settings > General > Visibility > Package registry to "Everyone with access". The free GitLab plan has 10 GiB of storage per namespace; delete old builds under Deploy > Package registry when it fills up (and remove them from `versions.json`).
