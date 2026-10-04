# Building CvGameCore_Expansion2.dll

Everything below marked "verified" was read out of this repo's own project files.
Anything marked "confirm" depends on your Windows machine, which the Cowork
session cannot see, so check it locally.

## Why this matters

The DLL cannot be compiled from a Cowork session (no MSVC, and the shell runs in
a Linux VM). Every C++ change sits inert until someone builds it here. Worse, a
plain compile error can sit in HEAD unnoticed -- `nVersion` in `CvPlayer::Read`
did exactly that, and `bSpawnWithNoExpendedTrigger` in `CvCityCitizens.cpp:3714`
still does. `tests/lint_cpp.py` is a stand-in; an actual build is the real gate.

## What the project needs (verified)

`CvGameCoreDLL_Expansion2.vcxproj` and friends reference six dependency trees
through `$(SolutionDir)`, and **none of them are in this repo**:

    CvWorldBuilderMap\      CvGameCoreDLLUtil\    CvLocalization\
    CvGameDatabase\         FirePlace\            ThirdPartyLibs\Lua51\

Each supplies headers (`\include\`) and a prebuilt Win32 import library
(`\lib\`): `CvWorldBuilderMapWin32.lib`, `CvGameCoreDLLUtilWin32.lib`,
`CvLocalizationWin32.lib`, `CvGameDatabaseWin32.lib`, `FireWorksWin32.lib`,
`FLuaWin32.lib`, `lua51_Win32.lib`, plus `winmm.lib`.

They ship with the **Sid Meier's Civilization V SDK**: Steam -> Library -> filter
to Tools -> "Sid Meier's Civilization V SDK" -> install. It lays down a
`CvGameCoreSource` tree containing those six folders and a solution.

Other verified settings:

| Setting | Value |
|---|---|
| Configuration to build | `Mod\|Win32` (32-bit; there is no x64 config) |
| Output name | `CvGameCore_Expansion2.dll` |
| Output dir | `$(SolutionDir)\BuildOutput\...\` |
| Exports | `DllGetGameContext` only, via `CvGameCoreDLL.def` |
| Character set | MultiByte |
| Mod-config defines | `FXS_IS_DLL;WIN32;NDEBUG;_WINDOWS;_USRDLL;CVGAMECOREDLL_EXPORTS;FINAL_RELEASE` |

## Which toolset (verified, and this is the decision)

Four project files exist, and they do **not** agree:

| File | PlatformToolset | Needs |
|---|---|---|
| `CvGameCoreDLL_Expansion2.vcproj` | VS2008 native (`Version="9,00"`) | Visual Studio 2008 |
| `CvGameCoreDLL_Expansion2.vcxproj` | **v120** | Visual Studio 2013 |
| `...vs2010.vcxproj` | v90 | VS2010 shell + VS2008 compiler |
| `...vs2012.vcxproj` | v90 | VS2012 shell + VS2008 compiler |
| `...vs2013.vcxproj` | v90 | VS2013 shell + VS2008 compiler |

`v90` is the VC++ 2008 compiler. The `vs20xx` variants only change which IDE
hosts the build -- they still compile with VC9, which must be installed. The
plain `.vcxproj` is the retargeted one: v120, i.e. it builds with VS2013's own
compiler and needs no VS2008 at all. (Its `OutDir` still says `VS2008_`; that is
a copy-paste leftover, harmless.)

Prefer the plain `.vcxproj` + VS2013 unless you have a reason not to. Civ5
shipped built with VC9, so v90 is the most conservative choice for ABI
compatibility, but the v120 variant exists in this repo because someone already
made it work.

## Steps

1. Install the Civilization V SDK from Steam Tools (above). Note where it puts
   `CvGameCoreSource` -- **confirm** the path.
2. Install Visual Studio matching your chosen toolset (VS2013 for the plain
   `.vcxproj`; otherwise VS2008 SP1, optionally hosted in a newer IDE).
3. Put this repo's `CvGameCoreDLL_Expansion2` folder **as a sibling of the six
   dependency folders**, so `$(SolutionDir)` resolves. Either:
   - copy/symlink it into the SDK tree, or
   - create a `.sln` in the SDK root that references
     `<snowve>\CvGameCoreDLL_Expansion2\CvGameCoreDLL_Expansion2.vcxproj`.
   There is no `.sln` in this repo, so one has to come from the SDK or be made.
   A directory symlink avoids keeping two copies of the source:
   `mklink /D "<SDK>\CvGameCoreDLL_Expansion2" "<snowve>\CvGameCoreDLL_Expansion2"`
4. Build configuration `Mod`, platform `Win32`.
5. Copy `BuildOutput\...\CvGameCore_Expansion2.dll` over the copy in this repo's
   root, replacing it. Keep the old one until the new build is known good.
6. Launch and check a variant actually behaves (Secret Societies is pure Lua and
   proves nothing here -- use e.g. Expansionism, whose Settler/Worker costs are
   easy to eyeball).

## After every build: upload the PDB to Sentry

Skip this and native crashes are unreadable. Verified on the first three real crashes: Microsoft's
symbol server resolved the system frames (`CD3DHal::SetViewportI`, `BaseThreadInitThunk`) while every
frame that might name this DLL came back `<unknown>` -- and with no FPO/unwind data the crashed thread
walked to *zero* frames, so Sentry displayed an unrelated thread instead. The issue titles were named
after whatever thread it could walk, not the actual fault.

    sentry-cli debug-files upload --org snowve --project snowve CvGameCore_Expansion2.pdb

- `sentry-cli` is a single binary from its GitHub releases -- no build step. It needs an auth token
  (`sentry-cli login`, or `SENTRY_AUTH_TOKEN`); that token is a *write* credential, unlike the DSN in
  `CvSentry.cpp`, so keep it out of the repo.
- Upload the PDB produced by **that same build**. Sentry matches on debug ID, so a PDB from a different
  build silently fails to match and you get `<unknown>` again with no error to explain it.
- The repo-root `CvGameCore_Expansion2.pdb` is the one that pairs with the shipped
  `CvGameCore_Expansion2.dll`; keep them replaced together (step 5 above).
- The Sentry release is `SNOWVE_VERSION` in `Override/CIV5Units.xml`: bump it per release, no rebuild
  needed. Rebuilds are told apart with no manual step by the `dll_build` tag (the DLL's link time).
  `CIV5_XP2_DLL_VERSION` is only the fallback for events sent before the database loads.
- You cannot symbolicate `CivilizationV.exe` frames: those are Firaxis's and no PDB exists. Expect the
  stack to run `<unknown>` through EXE frames even once this DLL resolves.

See `docs/sentry-monitoring.md` for what the DLL actually reports and why.

## Before the first build

Fix `bSpawnWithNoExpendedTrigger` (`CvCityCitizens.cpp:3714`) or the build will
fail. It is a hard error under a live `#ifdef`; see the note in Claude.md -- it
needs an API decision, not a guess.

Run `python3 tests/lint_cpp.py CvGameCoreDLL_Expansion2/<changed files>` first;
it catches this class of thing without a compiler.

## Known unknowns (confirm locally)

- Whether the SDK's prebuilt `.lib` files link cleanly against a v120 build. If
  you hit LNK2038 / CRT mismatch errors, that is the ABI problem -- fall back to
  the v90 route with VS2008 installed.
- Whether your SDK copy has all six dependency folders; some installs are partial.
- Whether the game requires the DLL to also sit next to `zlib1.dll` (present in
  this repo root, so probably yes -- do not remove it).
