# Malros Mod Installer

Players download `Malros-Mod-Installer.zip`, unpack it and double-click `Install Malros Mod.cmd`. It starts
`MalrosInstaller.ps1` (Windows PowerShell 5.1 with a Windows Forms window, no Python needed), which

1. finds Civilization V through Steam (registry, `libraryfolders.vdf`, the uninstall entry of app 8930) or lets the player browse,
2. lists the builds through the GitLab API (generic packages named `malros-mod`) and shows each build's notes from its `info.json`,
3. downloads the chosen zip next to `Assets` (`MalrosTmp`), checks size and SHA-256 and unpacks it there,
4. moves every folder in `Assets\DLC` whose `.Civ5Pkg` has the Malros GUID `{b5932ae4-0f4f-498f-9333-e2d31b20e095}` to `MalrosBackup` next to `Assets` (the previous backup is deleted), and moves the new folder into `Assets\DLC`,
5. clears `Documents\My Games\Sid Meier's Civilization 5\cache` and runs the installed `UpdateRatings.ps1` (both can be switched off).

Other mod packs (`MPModsPack.Civ5Pkg` with another GUID, such as LEKMOD) are only listed. The installer warns when the longest path of the build (`longest_path` in `info.json`) would pass 259 characters. The folder picked last is saved in `%APPDATA%\MalrosInstaller.txt`, the log of the last run in `%TEMP%\MalrosInstaller.log`.

This is our own code. The LEKMOD installer (`EnormousApplePie/Lekmod`, folder `LekmodInstaller`) works the same way, but its license forbids passing on its code or altered copies without written permission, so nothing of it is used here.

## Publishing a build

Everything lives in the generic package registry of the public GitLab project `FevziVila/snowve-bingusslopification` (project ID 87808505), so no branch has to be pushed:

- builds: `malros-mod/<version>/<zip name>` and `malros-mod/<version>/info.json` (version, date, folder, size, SHA-256, longest path, notes)
- the installer: `malros-installer/<installer version>/Malros-Mod-Installer.zip`

There is no list of builds to keep: the installer asks the API for the packages (newest first) and reads their `info.json`. A build without `info.json` is skipped; `publish.py` uploads it after the zip. To take a build out of the installer, delete its package under Deploy > Package registry. That also frees storage: the free GitLab plan has 10 GiB per namespace.

Normally a tag publishes a build. Commit the version bump, then push an annotated tag whose message lists what is new:

```sh
git tag -a 8.5.3-B3.3 -m "New since 8.5.3-B3.2
- ..."
git push fevzi skirm 8.5.3-B3.3
```

GitLab CI (`.gitlab-ci.yml`, only in this project) then runs `publish.py --tag`. It zips the tagged tree with the top folder `Malros Mod <tag>`, leaving out `tools/`, `Map Pack/`, `.gitignore` and `.gitlab-ci.yml`. It adds a `TEST-BUILD.txt` from the tag message and `INSTALL.txt`, uploads the zip and `info.json` with the job token, publishes the installer if its version is not in the registry yet, and creates a release with the notes and links to both. These links always give the newest release's files, so they can be shared once:

- installer: https://gitlab.com/FevziVila/snowve-bingusslopification/-/releases/permalink/latest/downloads/Malros-Mod-Installer.zip
- build: https://gitlab.com/FevziVila/snowve-bingusslopification/-/releases/permalink/latest/downloads/Malros-Mod.zip

Nobody needs a token, and the build shows up in the installer once the job is done (CI/CD > Pipelines). Jobs need the GitLab instance runners; on a free account GitLab may first ask to verify the account.

By hand, for a zip built elsewhere, uploads use a deploy token, not a personal access token: it belongs to this one project and can only write its package registry, so it reaches no other project of the account. Create it under Settings > Repository > Deploy tokens with the scope `write_package_registry`, then:

```sh
export GITLAB_DEPLOY_USER=gitlab+deploy-token-...   # the username GitLab shows with the token
export GITLAB_DEPLOY_TOKEN=gldt-...
python3 tools/installer/publish.py ~/Downloads/"Malros Mod 8.5.3-B3.zip"           # a build
python3 tools/installer/publish.py --installer                                     # the installer
python3 tools/installer/publish.py --tag 8.5.3-B3.3 --dry-run                      # only zip the tag and show info.json
```

The version comes from the zip's top folder (or the tag), the notes from its `TEST-BUILD.txt` up to the "Install" section (or `--version`, `--notes-file`). Publishing the same version again replaces its files.

After a change to `MalrosInstaller.ps1`, raise `$InstallerVersion`, commit and push a tag `installer-<version>` (the job stops if it does not match `$InstallerVersion`):

```sh
git tag -a installer-1.1 -m "What changed in the installer"
git push fevzi skirm installer-1.1
```

CI publishes only the installer and creates the release "Malros Mod Installer 1.1". Like a build's release it links the newest installer and the newest build, so the permalinks above keep giving both. Older installers then show a link to the new one. A build tag publishes the installer too when its version is new, and `--installer` does it by hand, but neither updates the permalink until the next release.

The installer downloads without a token. If `publish.py` warns that a file cannot be downloaded anonymously, set Settings > General > Visibility > Package registry to "Everyone with access".
