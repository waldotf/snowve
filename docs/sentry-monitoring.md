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
4. **These events carry Steam persona names**, so game start/over reports identify real people rather
   than being anonymous telemetry. That is deliberate (knowing who was in a desynced game is the point),
   but it means Sentry retention/access is now a privacy question, and it ignores `MPOPTION_ANONYMOUS` --
   `CvPlayer::getName()` honours that option, `getNickName()` (used here) does not.

## One report, not six

The DLL is deterministic: every client runs the same code, so an unguarded report fires once per
player -- six copies of every event in a 3v3, including six copies of the ~450KB game-over attachment.
Whole-game reports (game start, game over) are therefore gated on `SentryIsDesignatedReporter()` in
`CvGame.cpp`, which nominates the lowest-index living human major; every client computes the same answer
from synced state, so exactly one sends. Religion events are gated on the founder's own client
(`getActivePlayer() == ePlayer`). The game-over guard sits *before* `createInfo()`, so the other five
clients never build the payload at all.

Crash and resync reports deliberately do NOT use this -- those are per-client facts, and which machines
resynced is exactly what you want to see.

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
  Reports map script (`CvPreGame::mapScriptName()`) and, per major player, Steam name + civ + human/AI.
  City states are skipped (`!isMinorCiv()`) -- they turned a 3v3 into ~40 tag rows.
- **Religion** -- `CvGameReligions::FoundReligion` / `EnhanceReligion` / `AddReformationBelief`, each
  reporting the religion's *complete* belief list (`BELIEF_*` type strings, not display names), the
  founder (Steam name + civ) and the turn. Deliberately a full snapshot rather than a diff, so an
  `enhanced` event still carries the pantheon and founder beliefs and each event stands alone. Tagged
  `religion_event` (founded/enhanced/reformation), `religion`, `turn`. Multiplayer only. Note the
  reformation hook sits *outside* the `NQ_ADD_REFORMATION_LUA_HOOK` block so it doesn't inherit that
  flag's gating. Pantheons are NOT reported -- `PantheonFounded` has a hook in the same file if wanted.
- **Wonders** -- `CvCity::popOrder`'s `ORDER_CONSTRUCT` / `bFinish` branch, right after the
  `CityConstructed` hook. Reports the wonder (`BUILDING_*` type), builder (Steam name + civ), city and
  turn; tagged `wonder` and `turn`. Builder's client only. **World** wonders only -- national wonders
  come through the same path but everyone builds their own set, roughly tripling volume for something
  nobody balances against (swap `isWorldWonderClass` for `isNationalWonderClass` to change that).
  Hooked at production completion rather than `CreateBuilding`, which also fires for free grants
  (`FreeBuildingThisCity` and friends) that were never actually built.
- **Graphs** -- `CvGame::setGameState()`'s `GAMESTATE_OVER` branch builds a `CvReplayInfo` (same struct
  `UI/ReplayViewer.lua` reads) and sends the whole thing as a Sentry envelope **attachment**
  (`game-graphs.json`), with only a small curated summary inline in `extra` (final Gold / Military
  Might / Population / Techs / Cities / Faith per player, plus `graph_bytes`) so the event still reads
  at a glance in the UI. It has to be an attachment: there are ~81 `REPLAYDATASET_*` series, so a 6-player
  100-turn game is ~450KB of points, and Sentry rejects events over 200KB compressed / 1MB decompressed
  *and* trims oversized `extra` during normalization -- inline, this would have been dropped or silently
  clipped. Attachment items are stored byte-for-byte.
  Only players that can actually have data are included: `GatherPerTurnReplayStats` records for non-minor
  players, and in a network game humans only, so the report mirrors that condition exactly. Without it a
  3v3 shipped ~35 empty city-state rows in each of the 81 datasets, because `CvReplayInfo::createInfo`
  lists every `isEverAlive()` player. That mapping (replay index -> `CvPlayer`) is rebuilt by repeating
  createInfo's own walk, and falls back to reporting everyone if the two walks ever disagree -- `extra`
  carries `player_mapping: exact|degraded` so that rare path is visible rather than just quietly shaped
  differently. Players are identified by `steam_name` (Steam persona, via `CvPreGame::nicknameDisplayed`)
  rather than leader; AI slots and single-player have no persona, so those fall back to `leader`.
  Caveat: I found no "surrender"/"concede" anywhere in this repo, so this fires on the whole game ending
  (process-wide, synced to all clients), not necessarily on one player conceding mid-FFA -- confirm
  in-game which one you meant.
- **Failed sends** -- a refused POST (413, offline, TLS) leaves a `sentry.transport` breadcrumb naming
  the payload size, which rides along on the next event that does get through. Previously these were
  discarded in silence, which is how an oversized graph event could look like a working feature while
  never once arriving.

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
