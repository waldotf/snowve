# Malros game DLL (`CvGameCore_Expansion2.dll`)

The mod replaces Civ V's game core with its own `CvGameCore_Expansion2.dll` in
the repository root. Everything that XML and Lua cannot do (native civ rules,
Sim City's Apollo replacement, AI lobby options, ...) lives in this DLL. Its
C++ source is in `source/`, which is excluded from release zips like the rest
of `tools/`.

## Which source is which

| Where | Source | Builds |
| --- | --- | --- |
| branch `dll-source`, commit `e1309ba7` | unmodified `CvGameCoreSource` from `Malros Mod vDEV4.zip` (SHA-256 `853ac19e...`), limited to the files of the next commit | the old vDEV4 DLL (`e2b5b457...`), not byte-identical |
| branch `dll-source`, commit `9e1fafdf` | vDEV4 + native civs + Sim City rework | the shipped **8.5.3-B3.7.2** DLL, SHA-256 `7b927dfcddaf0132...` |
| branch `wip/feature/ai-options` | B3.7.2 source + AI lobby options | the unreleased AI options DLL, SHA-256 `4104f3cb6fa526b2...` |

`git diff e1309ba7 9e1fafdf -- tools/dll/source` shows all Malros changes to
the DLL (about 1,200 lines). Use `--ignore-cr-at-eol`: `CvPlayer.cpp/.h` and
`CvTraitClasses.cpp/.h` changed their line endings in the native civs step.
`source/.gitattributes` (`* -text`) keeps the files byte-for-byte, so git does
not convert line endings on checkout.

From now on, change the C++ in `source/` directly and commit it together with
the rebuilt DLL in the repository root. The older route through
`tools/native-civs/prepare.mjs` (exact-match patches applied to a private vDEV4
copy) is documented in `tools/native-civs/README.md`; its inputs under
`tools/native-civs/local/` were not uploaded.

## Building

Toolchain (Windows only):

- Visual C++ 2008 Express SP1 (v90, compiler 9.00.30729) with its Windows SDK,
  installed under `C:\Program Files (x86)\Microsoft Visual Studio 9.0`. Civ V
  game DLLs are built with this v90 toolchain; the script calls its
  `vcbuild.exe` directly (pass `-VisualStudioRoot` for another install path).

Build a **copy** of `source/`, because the build writes `BuildTemp/`,
`BuildOutput/` and a log into the folder it builds:

```powershell
robocopy tools\dll\source C:\civdll\src /E
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\dll\build-malros.ps1 -SourceRoot C:\civdll\src
```

`build-malros.ps1` writes `ReplayBuild.vcproj` and `ReplayBuild.vs2008.sln`
(the legacy VS2008 project plus the compile inputs that only the VS2013 project
lists), runs `vcbuild.exe` for `Mod|Win32` and prints the SHA-256. Output:
`C:\civdll\src\BuildOutput\VS2008_ModWin32\CvGameCore_Expansion2.dll`, log:
`C:\civdll\src\replay-build.log`. A full build takes several minutes and
ends with 0 errors and about 590 warnings.

### Comparing with a shipped DLL

The DLL contains the absolute build path (PDB path and `__FILE__` strings) and
a link timestamp. A different path shifts the data, so the SHA-256 changes even
when the code is the same. To check that a source matches a shipped DLL, build
in a folder whose path has the same length as the original build path and
compare byte by byte; only the path characters and timestamps may differ.

Checked on 2026-11-07: a clean build of `source/` (commit `9e1fafdf`) in a
folder with a path as long as the original one has the same size as the
shipped B3.7.2 DLL (4,238,336 bytes) and differs in 90 bytes in 7 places: PE
timestamp and checksum, debug directory timestamp and PDB GUID, and the
build path in the strings. Code and data are identical.

## Using a new DLL

1. Copy the built DLL over `CvGameCore_Expansion2.dll` in the repository root
   and commit it together with the C++ change in `tools/dll/source/` and the
   XML/Lua that depends on it.
2. The DLL and the mod's XML/Lua must come from the same build: the DLL reads
   new columns and table rows from the XML, and Lua calls new DLL functions.
   Everyone in a multiplayer game needs the identical DLL, otherwise the game
   desyncs. Players therefore always install the complete build zip.
3. For a local test, close Civ V, copy the DLL into the installed mod folder
   (`<Civ V>\Assets\DLC\Malros Mod <version>\CvGameCore_Expansion2.dll`), keep
   the old one outside `Assets\DLC` as a backup, clear
   `Documents\My Games\Sid Meier's Civilization 5\cache` and start a **new**
   game. Saves from another DLL can break.
4. Releases go through a tag on `skirm` (see `tools/installer/README.md`); the
   CI zips the tagged tree including the root DLL.

A successful build does not show that the game loads the DLL, that saves work
or that multiplayer stays in sync. Test that in the game.

## Open DLL work

- **AI lobby options** (`wip/feature/ai-options`): AI Cannot Build Settlers,
  AI Cannot Build World Wonders, AI Cannot Spread Religion to Humans and AI
  Always Accepts White Peace had no effect, because their `NQM_AI_GIMP_*`
  defines were missing from `_Defines.h`. They are on now, plus the new options
  AI Cannot Vote In Congress (`NQ_AI_NO_VOTE`) and No AI Start Advantage
  (`NQ_AI_HANDICAP_START`). Two fixes come with it: the settler check in
  `CvSiteEvaluationClasses.cpp` had wrong parentheses, and AI Workers in
  network multiplayer react to immediate threats again (`CvUnitMission.cpp`).
  Barbarians and city-states stay inactive in network multiplayer
  (`SKIRM_MP_HUMAN_ONLY_MATCH()`), and `NQ_AI_GIMP_NO_MINOR_SPREAD` stays off by
  choice. The branch has the source, the built DLL, the XML for the options and
  a changelog entry. Built, not released, not live-tested.
