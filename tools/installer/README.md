# Malros Mod Installer

Players download `Malros-Mod-Installer.zip`, unpack it and double-click `Install Malros Mod.cmd`. It starts
`MalrosInstaller.ps1` (Windows PowerShell 5.1 with a Windows Forms window, no Python needed), which

1. finds Civilization V through Steam (registry, `libraryfolders.vdf`, the uninstall entry of app 8930) or lets the player browse,
2. lists the releases of the project through the GitLab API, newest first, and shows each one's text as the build's notes (size, SHA-256 and longest path come from the build's `info.json`),
3. downloads the chosen zip next to `Assets` (`MalrosTmp`), checks size and SHA-256 and unpacks it there,
4. moves every folder in `Assets\DLC` whose `.Civ5Pkg` has the Malros GUID `{b5932ae4-0f4f-498f-9333-e2d31b20e095}` to `MalrosBackup` next to `Assets` (the previous backup is deleted), and moves the new folder into `Assets\DLC`,
5. installs the Defiance maps like a downloaded map pack. It looks for copies of the build's map scripts (`.lua` files with the names of those in the build's `Maps` folder) in `Assets\Maps` and `Documents\My Games\Sid Meier's Civilization 5\Maps`, grouped by the folder right below `Maps`. A copy in `Assets\Maps\<folder in the build>` that has each script once with the same text (line endings aside) is current and stays as it is. The files of every other copy, whatever its version, go to `MalrosMapsBackup` next to `Documents\...\Maps` (the previous backup is deleted; a pack folder left with only text files goes there too): the scripts include each other by file name, so another copy could be loaded instead. If the current copy is missing, the folders in the build's `Maps` folder (`Defiance Map Pack v2.0.3`) are copied to `Assets\Maps`, replacing a folder of the same name,
6. clears `Documents\My Games\Sid Meier's Civilization 5\cache` (can be switched off under Options).

The Defiance maps are part of the build, in `Maps\Defiance Map Pack v2.0.3` (laid out like the downloaded pack, with the `skirm` subfolder), so every player with the same build has the same maps. The folder name carries the version of the pack: in multiplayer the game finds a map script by its folder, and a player with the maps in another folder sees the map in red in the lobby. So the folder name only changes with a new version of the pack, and everyone has to update then (v2.0.3 added the Defiance Lanes map; before, the folder was `Defiance Map Pack v2.0.2-test`, the name of the test pack most players had installed by hand). The game does not list them from there: 8.5.3-B3.8 declared the folder with `<MapDirectory>Maps</MapDirectory>` in `MPModsPack.Civ5Pkg`, like the game's own map packs (`Assets\DLC\DLC_SP_Maps`), and the maps were missing from the list. They have to be in `Assets\Maps` (or `Documents\...\Maps`), which is why the installer copies them. Since the build after 8.5.3-B4.0 the DLL also copies them there itself when the game starts (`MalrosSyncMapScripts`, `CvDllDatabaseUtility.cpp`) and the front end reloads the game data once per launch, before the license screen, when the maps changed since the map list was last updated (`MALROS_MAPS_HASH`) or a map folder isn't listed (`UI/Main Menu/SkirmMapSync.lua`, ported from Snowve's `SnowveRescanMapsIfStale`), so a build unpacked by hand gets the maps too; the installer's map step stays because it also moves old copies out of the way. The window guides through three steps (folder, build, options); the main button says Install, Update to or Reinstall depending on the installed build. A download can be cancelled; if the game is running, the installer asks to close it and retry. When it is done, it offers to start the game (`steam://rungameid/8930`). "Show details" shows the log.

If `Install Malros Mod.cmd` is opened straight from the zip, Windows unpacks only that file; the script then asks to unpack the zip first.

Other mod packs (`MPModsPack.Civ5Pkg` with another GUID, such as LEKMOD) are only listed. The installer warns when the longest path of the build (`longest_path` in `info.json`) would pass 259 characters. The folder picked last is saved in `%APPDATA%\MalrosInstaller.txt`, the log of the last run in `%TEMP%\MalrosInstaller.log`.

This is our own code. The LEKMOD installer (`EnormousApplePie/Lekmod`, folder `LekmodInstaller`) works the same way, but its license forbids passing on its code or altered copies without written permission, so nothing of it is used here.

## Publishing a build

A tag publishes a build. `tools/set-version.sh` sets the version everywhere it is shown (`MPModsPack.Civ5Pkg`, `Override/CIV5Units_Mongol.xml`, `UI/InGame/InGame.lua`, `UI/Main Menu/SkirmPatchNotes.lua`), turns `## Unreleased` in `CHANGELOG.md` into the version and commits "Version <version>". It then commits the build's files on the local `skirm` branch as "Update skirm to <version>": the files of that commit without what `publish.py` leaves out (`EXCLUDED`: `tools/`, `tests/`, `.gitignore`, `.gitlab-ci.yml`), so `skirm` holds one snapshot per release. It uses a temporary index, so nothing is checked out. Then tag the "Version" commit (the snapshot has no `.gitlab-ci.yml` for CI to run) with an annotated tag whose message lists what is new, and push both branches and the tag (the script prints the commands):

```sh
tools/set-version.sh 8.5.3-B3.4
git tag -a 8.5.3-B3.4 -m "New since 8.5.3-B3.3
- ..."
git push fevzi skirm-dev skirm 8.5.3-B3.4
```

In this fork the development branch is itself called `skirm`, so the snapshots go to another local branch, `release-skirm`, which tracks `skirm` of megawac1/snowve (the `upstream` remote). Set it up once per clone:

```sh
git branch --track release-skirm upstream/skirm
git config skirm.releaseBranch release-skirm
```

The script then commits the snapshot on `release-skirm`, warns if `upstream/skirm` has commits it lacks, and prints `git push upstream release-skirm:skirm` as a separate push (`SKIRM_RELEASE_BRANCH=<branch>` overrides the setting for one run).

GitLab CI (`.gitlab-ci.yml`, only in this project) then runs `publish.py --tag`. It stops unless `MPModsPack.Civ5Pkg` of the tagged commit names the tag's version, so a tag on the wrong commit publishes nothing. It zips the tagged tree with the top folder `Malros Mod <tag>`, leaving out `tools/`, `.gitignore` and `.gitlab-ci.yml`, and adds a `TEST-BUILD.txt` from the tag message and `INSTALL.txt`. With the job token it uploads to the generic package registry of the public project `FevziVila/snowve-bingusslopification` (ID 87808505):

- the build: `malros-mod/<version>/<zip name>` and `malros-mod/<version>/info.json` (version, date, folder, size, SHA-256, longest path, notes)
- the installer, if its `$InstallerVersion` is not there yet: `malros-installer/<installer version>/Malros-Mod-Installer.zip`

Last it creates a release of the tag with the notes and links to both. The installer offers the builds that have a release, with the release text as notes, so the text can be corrected in GitLab (Deploy > Releases) afterwards. Deleting a release takes its build out of the installer; delete the package too (Deploy > Package registry) to free storage, since the free plan has 10 GiB per namespace. The release links have fixed paths, so these links always give the newest release's files:

- installer: https://gitlab.com/FevziVila/snowve-bingusslopification/-/releases/permalink/latest/downloads/Malros-Mod-Installer.zip
- build: https://gitlab.com/FevziVila/snowve-bingusslopification/-/releases/permalink/latest/downloads/Malros-Mod.zip

Nobody needs a token; the job (CI/CD > Pipelines) takes a few minutes. `python3 tools/installer/publish.py --tag 8.5.3-B3.4 --dry-run` zips a tag locally and shows its `info.json` without uploading.

To fix a published build without a new version, commit the fix on `skirm`, move the tag there and push it again (`git tag -a -f <version> -m "..."`, `git push -f origin <version>`). The job uploads the zip and `info.json` again under the same names (the registry serves the newest upload) and updates the existing release: its notes and links, including the installer link. Players who installed the first upload have to install again.

After a change to `MalrosInstaller.ps1`, raise `$InstallerVersion`; the next build publishes it, and older installers then show a link to it. If the installer files differ from the zip published under the same version, the job uploads them again under that version (the registry serves the newest upload), so a fix can keep the version number; installers already downloaded then show no notice.

The installer downloads without a token. If the job warns that a file cannot be downloaded anonymously, set Settings > General > Visibility > Package registry to "Everyone with access".

## Discord announcement

After a successful publish, the `announce` job (`announce_discord.py`) posts the tag message to a Discord channel: an embed titled "Malros Mod <version>" that links to the release. First comes a direct download link to this version's zip (`.../-/releases/<version>/downloads/Malros-Mod.zip`, with its size from `info.json`): the release link redirects to the file, so a click in Discord starts the download without a GitLab page. Below it the steps to install by hand and the installer as the other way, then the notes (`###` headings as bold lines). The zip is too big for a Discord attachment (over 250 MB; Discord takes 10 MB, 100 MB with a level 3 boost). Long notes are split over several embeds or messages. Nobody is pinged. If the tag was moved and pushed again (the release is more than an hour old), the title says "updated". The job fails without harm to the release (`allow_failure`), so the pipeline only shows a warning.

It runs only if the CI/CD variable `DISCORD_RELEASE_WEBHOOK` is set:

1. Discord: the channel's settings > Integrations > Webhooks > New Webhook, then Copy Webhook URL.
2. GitLab: Settings > CI/CD > Variables > Add variable: key `DISCORD_RELEASE_WEBHOOK`, the URL as value, Visibility "Masked". Leave "Protect variable" off, unless the version tags are protected tags (Settings > Repository > Protected tags): a protected variable reaches only jobs of protected tags.

Anyone with the URL can post in the channel, so it goes only into that variable, never into the repo. `python3 tools/installer/announce_discord.py --tag 8.5.3-B3.4 --dry-run` prints the messages of a tag without sending them.
