# Sentry monitoring

`CvSentry.h`/`CvSentry.cpp` report crashes and multiplayer events to Sentry over plain HTTPS
(`winhttp.dll` + `dbghelp.dll`) instead of linking sentry-native/crashpad. Everything is gated by
`SNOWVE_SENTRY_MONITORING` in `_Defines.h`.

## Why not sentry-native

- Crashpad needs a modern MSVC + gn/ninja build and its own out-of-process handler binary. This repo
  builds with v120/v90, 32-bit, plain `.vcxproj` -- no CMake step to hang that off of.
- `sentry-native/external/` already in the repo is an incomplete `git clone --recursive` (only the
  nested crashpad/breakpad/libunwindstack submodules, no sentry-native `src/`/`CMakeLists.txt`, not a
  git submodule, not wired into any project file). Recommend deleting it; left in place for now.
- Trade-off of skipping crashpad: the exception filter only writes a minidump + JSON sidecar to
  `%LOCALAPPDATA%\snowve\crash-reports\` (no network from inside a crash handler). Upload happens on
  the *next* launch instead. Reports arrive a session late, not instantly.

## Setup

1. **DSN** -- hardcoded as 3 constants at the top of `CvSentry.cpp` (host/project id/key). Safe to
   embed (same as a browser JS SDK). Rotate via Sentry -> Project Settings -> Client Keys -> regenerate.
2. **Upload the PDB after every build** -- `CvSentry.cpp` ships raw minidumps and relies on Sentry's
   backend to symbolicate them, so it needs the matching PDB:
   ```
   sentry-cli debug-files upload --org <org> --project <project> CvGameCore_Expansion2.pdb
   ```
   (`sentry-cli`: single binary, no build, from the sentry-cli GitHub releases.) Also bump
   `CIV5_XP2_DLL_VERSION` in `CvDllVersion.h` each time -- it's the Sentry "release" and is currently
   stuck at `"1.0.0"`, so every crash today looks like the same build.
3. Resync/checksum/graphs events are multiplayer-only (`isGameMultiPlayer()`); crash reporting is not.

## What gets reported

- **Crashes** -- any unhandled SEH exception, via a chained `SetUnhandledExceptionFilter`. Worth
  checking: `_Defines.h` has `NQM_MINIDUMPS` already live and `DllMain` already calls
  `FDebugHelper::LoadSymbols(...)` from the external `CvGameCoreDLLUtil` SDK -- unclear if that already
  installs its own handler. This one chains rather than replaces, so it should coexist either way.
  Doesn't fix the audit's null-deref/lock bugs, just makes crashes visible with a symbolicated stack.
- **Resyncs** -- `CvDllNetworkSyncronization::SyncCities/Players/Plots/Units` (the DLL/EXE full-state
  handoff, not the per-turn `Clear*Deltas()` calls) fire a Sentry event with ~40 turns of
  checksum-component breadcrumbs from `CvGame::calculateSyncChecksum()` attached. Inferred from method
  names/role, not from `ICvNetworkSyncronization1`'s own docs (external SDK) -- watch event volume for
  false positives.
- **Game start** -- `CvGame::DoGameStarted()` (a real EXE->DLL callback, fires once, no guessing).
  Reports map script (`CvPreGame::mapScriptName()`) and each player's civ + human/AI status.
- **Graphs** -- `CvGame::setGameState()`'s `GAMESTATE_OVER` branch builds a `CvReplayInfo` (same struct
  `UI/ReplayViewer.lua` reads) and ships map/victory/players plus every dataset's full per-turn values
  as one event's `extra` payload. Caveat: I found no "surrender"/"concede" anywhere in this repo, so
  this fires on the whole game ending (process-wide, synced to all clients), not necessarily on one
  player conceding mid-FFA -- confirm in-game which one you meant. Also uncapped in size; if a long
  many-player game ever produces too large an event, switch to an envelope attachment (same mechanism
  the crash-dump upload already uses) instead of inline JSON.

## Files touched

`CvSentry.h`/`.cpp` (new), `_Defines.h` (flag), `CvGameCoreDLL.cpp` (`Init`/`Shutdown` in `DllMain`),
`CvGame.cpp` (checksum breadcrumbs, game-start event, graphs event), `CvDllNetworkSyncronization.cpp`
(resync events). All five project files reference the new files and link `Winhttp.lib;Dbghelp.lib`:
`CvGameCoreDLL_Expansion2.vcxproj` (v120/VS2013), `.vcproj` (native VS2008), and the `vs2010`/`vs2012`/
`vs2013` `.vcxproj` variants (v90, i.e. still the VC9 compiler) -- `vs2013.vcxproj` has both a `Mod` and
a `Debug` config, so the libs are added to both.

**Compiler compatibility (v90/VS2008):** the *language* level was never the problem -- `CvSentry.cpp`/`.h`
are plain C++03, no `auto`/`nullptr`/lambdas/range-`for`/`<stdint.h>`. The *SDK* was: VS2008 resolves to
Windows SDK v6.0A, whose `winhttp.h` predates two constants this file uses, and one of them
(`WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY`) is a hard `C2065` under v90 while compiling clean under v120.
Both are now `#ifndef`-defined at the top of `CvSentry.cpp` with their documented values rather than
`#ifdef`-ed out, because the OS understands them at runtime even when the headers don't declare them --
compiling them out would have left a v90 build silently without TLS 1.2 (Sentry's ingest requires it) and
without proxy auto-detection, differing from a v120 build of identical source. `AUTOMATIC_PROXY`
additionally needs Windows 8.1 at *runtime* and is rejected outright below that, so `HttpsPost` retries
once with `WINHTTP_ACCESS_TYPE_DEFAULT_PROXY`. `MiniDumpWriteDump`/`MiniDumpNormal` and everything else
used here are XP-era and fine. Not compiler-tested beyond that (no MSVC in this environment) -- run
`python3 tests/lint_cpp.py CvGameCoreDLL_Expansion2/CvSentry.cpp CvGameCoreDLL_Expansion2/CvGame.cpp CvGameCoreDLL_Expansion2/CvDllNetworkSyncronization.cpp CvGameCoreDLL_Expansion2/CvGameCoreDLL.cpp`,
then an actual build, before trusting any of this.
