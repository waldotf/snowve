# Sentry monitoring for crashes and resyncs

This covers the crash + multiplayer-resync reporting added in `CvSentry.h`/`CvSentry.cpp`, why it
talks to Sentry's HTTP API directly instead of linking sentry-native, and the setup needed to get
useful data out of it (mainly: uploading the PDB per build).

## Why raw HTTP instead of sentry-native / crashpad

sentry-native's C SDK (the snippet with `sentry_options_new()`) defaults to a crashpad backend on
Windows, with breakpad as the fallback. Both need things this project doesn't have:

- **A build the code can actually reach.** `docs/building-the-dll.md` documents this DLL's toolchain:
  `v120` (VS2013) or `v90` (VS2008), 32-bit only, plain `.vcxproj`/`.vcproj` files with no CMake step.
  crashpad's own build (Chromium's `gn`/`ninja`, a mini_chromium base layer) targets a modern MSVC and
  doesn't fit into that project format at all -- you'd be standing up a second, unrelated build system
  next to the one this repo already has trouble keeping working (see the toolset table in
  `docs/building-the-dll.md`). breakpad is lighter but still wants CMake and its own external deps.
- **An out-of-process handler binary.** crashpad's reliability comes from running its handler as a
  *separate* process (`crashpad_handler.exe`) that watches the game process from outside, so it can
  still write a report even if the game's own heap/locks are corrupted. Standing that up means another
  build target, another file to ship next to `CvGameCore_Expansion2.dll`, and another thing to keep in
  sync across the ~25 DLL recommits this repo has already been through.
- **A partial attempt already in the tree.** `sentry-native/external/` currently holds crashpad's,
  breakpad's, and libunwindstack's own vendored dependencies (their `external/` trees), but not
  sentry-native's own `src/`, `include/`, or `CMakeLists.txt`, and it isn't a git submodule (no
  `.gitmodules` in this repo). It looks like a `git clone --recursive` that only completed the nested
  submodules. It isn't wired into any `.vcxproj` and isn't part of the build today.

None of that is needed for what's actually being asked for: catch crashes, catch resyncs, and get the
data into Sentry. Sentry's ingest API is a plain HTTPS POST of JSON (or a JSON+binary envelope for
attachments), and everything else this needs -- an HTTP client and a way to write a minidump -- ships
with Windows already (`winhttp.dll`, `dbghelp.dll`). So `CvSentry.cpp` talks to that API directly with
`WinHttpOpen`/`WinHttpSendRequest` and `MiniDumpWriteDump`, and adds `Winhttp.lib;Dbghelp.lib` to the
one `.vcxproj` this repo's own docs recommend building from. No new external dependency, no new build
step, no second binary to ship.

**Recommendation:** delete `sentry-native/` (the `external/` tree isn't used by anything and will
otherwise sit there looking like it's wired up when it isn't). Left it in place for now in case you
want to look at what's there first -- say the word and it comes out.

### The trade-off this makes, honestly

Because there's no separate handler process, `CvSentry.cpp`'s exception filter does the minimum
possible amount of work when the game actually crashes: write a minidump (`MiniDumpWriteDump`) and a
small JSON sidecar to `%LOCALAPPDATA%\snowve\crash-reports\`, and nothing else -- no network call from
inside the handler. Uploading happens on the *next* launch instead, from `CvSentry::Init()`, which is
an ordinary code path where spawning a thread and calling WinHTTP is safe. A crash report reaches
Sentry on the player's next session, not the instant it happens. That's the real cost of not vendoring
crashpad. If instant delivery ever matters enough to justify the build complexity above, that's the
point to revisit this decision -- but for a mod DLL, "we heard about it after their next launch" is a
reasonable trade for "no second build system."

## One-time setup

### 1. The DSN

Already in `CvSentry.cpp` as three constants (host / project id / public key) rather than parsed from
the DSN string at runtime -- there's exactly one DSN and it doesn't change often, so a runtime parser
is complexity this doesn't need. A DSN is meant to be embedded in client code like this (it's the same
kind of key a browser JS SDK ships with in cleartext) -- it lets someone send *events* to this Sentry
project, not read anything back. If it ever needs rotating, that's Sentry -> Project Settings -> Client
Keys (DSN) -> regenerate, then update the three constants at the top of `CvSentry.cpp`.

### 2. Upload the PDB after every build (this is the important one)

`CvSentry.cpp` deliberately does **not** walk the stack or resolve symbols itself -- it just ships the
raw minidump and lets Sentry's backend symbolicate it, the same way it would for a sentry-native/
crashpad integration. That only works if Sentry has the matching PDB for whatever build produced the
crash. This repo already recompiles and recommits `CvGameCore_Expansion2.dll` regularly (~25 times per
the audit); add one step to that workflow:

```
sentry-cli debug-files upload --org <your-org> --project <your-project> CvGameCore_Expansion2.pdb
```

`sentry-cli` is a single native binary (no build required) -- grab it from
`https://github.com/getsentry/sentry-cli/releases`. Do this from the same machine right after building,
using the `.pdb` that sits next to the `.dll` in this repo's root. Without this step, native crashes
show up in Sentry as raw hex addresses instead of file/line/function.

Also bump `CIV5_XP2_DLL_VERSION` in `CvDllVersion.h` when you do this -- `CvSentry.cpp` uses it as the
Sentry "release", and release tracking is what lets you tell "this crash is from the build with the
skirm-optimizations rewrite" from "this crash predates it." It's currently `"1.0.0"` and hasn't moved,
so today every crash reports the same release regardless of which of the ~25 DLL builds produced it.

### 3. Multiplayer-only by design

The turn-checksum breadcrumbs in `CvGame::calculateSyncChecksum()` and the resync events in
`CvDllNetworkSyncronization.cpp` are gated on `isGameMultiPlayer()` / only fire from the multiplayer
sync path -- singleplayer games never touch the network. Crash reporting has no such gate; it's
process-wide the moment the DLL loads.

## What gets reported

### Crashes

Any unhandled SEH exception (access violation, etc.) in this DLL's thread writes a minidump + JSON
event to `%LOCALAPPDATA%\snowve\crash-reports\` and uploads it (with the crash-time breadcrumb trail
attached) on the next launch, via `SetUnhandledExceptionFilter`. It chains to whatever filter was
already installed (if any) rather than replacing it, so it shouldn't interfere with any existing
crash/error handling the base game or `CvGameCoreDLLUtil` installs.

**Worth checking locally:** `_Defines.h` already has `NQM_MINIDUMPS` defined (live, not inside the
disabled-flags comment block), and `CvGameCoreDLL.cpp`'s `DllMain` already calls
`FDebugHelper::GetInstance().LoadSymbols(...)`. `FDebugHelper` lives in the external
`CvGameCoreDLLUtil` SDK library (not in this repo, so its source isn't something this review could
read) -- it's plausible it already installs its own crash/symbol handling. If so, this new handler
chains to it rather than replacing it, so the two shouldn't conflict, but it's worth a look at what
`NQM_MINIDUMPS` actually gates before assuming this is the only thing writing dumps.

This does **not** address the six null-dereference crashes the audit found in `CvUnitCombat.cpp`, or
the city-sync lock issue -- it just means that whenever those (or anything else) crash, Sentry sees it
with a stack Sentry can symbolicate, instead of a player reporting "it crashed" with no other detail.

### Resyncs

There's no direct "a resync just happened" callback from the closed-source EXE into this DLL -- the
EXE compares `calculateSyncChecksum()` results between clients and decides on its own whether to
declare a desync. The closest DLL-side proxy is `CvDllNetworkSyncronization::SyncCities/SyncPlayers/
SyncPlots/SyncUnits` -- these are how the EXE asks the DLL to hand over full object state, which is
what a resync needs (as opposed to the `Clear*Deltas()` calls in the same file, which fire routinely
every turn and are left alone). Each `Sync*()` call now sends a Sentry event tagged with which stream
fired, carrying the last ~40 turns of checksum-component breadcrumbs.

This is the audit's suggestion #5 ("logging its individual terms per turn per client would show which
one diverges first") wired up as actual telemetry rather than a manual log. **Flagging the uncertainty
honestly:** I inferred that `Sync*()` firing correlates with resyncs from the method names and this
file's role as the DLL/EXE network-sync boundary, not from the `ICvNetworkSyncronization1` interface's
own documentation (that interface is declared in the external SDK, not in this repo). If `Sync*()` also
fires on some other schedule, this will show up as more noise in Sentry than expected -- easy to tell
from the event volume within the first few multiplayer sessions after this ships, and easy to
narrow down further (e.g. only report when two clients' logged checksums for the same turn actually
differ, once there's a way to compare them) once real data comes back.

### Game start: players, civs, map

`CvGame::DoGameStarted()` -- this is the one hook here I didn't have to infer anything about: it's
called by the closed-source EXE through `CvDllGame::DoGameStarted()` (`DLLCALL`), exactly once, when
the EXE itself considers the game started. No guessing about timing or frequency needed.

Sends one event per game start: `map_script` tag (from `CvPreGame::mapScriptName()` -- the same
accessor `CvReplayInfo::createInfo()` uses for what it calls the map, so "map variant" here means the
map script, e.g. whatever this mod's competitive matches actually run: Pangaea, a fixed custom map,
etc. -- **flag if you meant something else**, like a `GAMEOPTION_VARIANT_*`-style ruleset toggle; that
system lives entirely on the `wve-variants` branch per `Claude.md` and doesn't exist here to read from),
plus one `playerN` tag per ever-alive player slot with their civilization and human/AI status. The
message body reads like `Game started: map=Fractal | player0=CIVILIZATION_ROME (human) | player1=...`.

### Graphs (game over)

`CvGame::setGameState()`, in the `GAMESTATE_OVER` branch, right after `saveReplay()`. This builds a
`CvReplayInfo` and calls `createInfo()` -- the exact struct `UI/ReplayViewer.lua` reads from, and the
same call `saveReplay()`/`writeReplay()` already makes a few lines up. Its `getPlayerDataSetName()` /
`getPlayerDataSetValue()` per player per turn *is* "the graphs" (this is the same per-turn dataset
machinery the audit's finding #3 was about -- the double-counted pause/reset counters). The whole thing
-- map, victory type, every player's civ/leader, and every dataset's full per-turn values for every
player -- goes out as one event's `extra` payload (a new `pszExtraJson` parameter on
`CvSentry::CaptureMessage`, since this is too large/structured to flatten into tags).

**Flagging the real uncertainty here, not glossing over it:** I could not find the word "surrender" or
"concede" anywhere in this repo's C++ or Lua source. `GAMESTATE_OVER` is a process-wide state change,
synced to every client -- it's what's reachable from this DLL, and it's what leads into
`showEndGameSequence()` -> `OpenEndGameMenu()`, which is presumably what puts the local player in front
of the graphs. But if this mod's surrender flow lets one player concede and view graphs while an FFA
keeps running for everyone else, that is a *different*, per-player transition, and I found no DLL-side
hook for it -- which means it's handled by the base game's own closed-source UI, outside this repo
entirely. If that's the actual flow you meant, this won't fire for it, and I don't have a way to find
that hook from here -- worth confirming in an actual game (does the whole match end when the last human
surrenders, or can one player alone see graphs mid-game?) before trusting this covers it.

**Size, honestly:** for a long game with many players and many datasets, the full per-turn dump could
run past what you'd want inline in one Sentry event (no hard limit hit in review, but nothing here
downsamples or caps it either). This mod's faster-tempo variants (`sleeping-mod`, `skirm`) are probably
fine as-is; if a marathon-length FFA ever produces a payload Sentry truncates or rejects, the fix is to
send the dataset dump as an envelope attachment (the crash-report code already has the envelope-sending
machinery to copy) instead of inline JSON -- not implemented now since there's no evidence yet it's
needed.

## Files touched

- `CvGameCoreDLL_Expansion2/CvSentry.h` / `CvSentry.cpp` -- new. All of this is guarded by
  `SNOWVE_SENTRY_MONITORING` (`_Defines.h`); flip that off and every call site compiles to nothing.
  `CaptureMessage()` gained a `pszExtraJson` parameter (for the graphs payload) and `JsonEscape()` is
  now a public function (was file-local) so `CvGame.cpp` can build valid JSON for it.
- `_Defines.h` -- added the flag.
- `CvGameCoreDLL.cpp` -- `CvSentry::Init()` / `Shutdown()` in `DllMain`.
- `CvGame.cpp` -- breadcrumb in `calculateSyncChecksum()` (both the unsigned and signed variants of the
  function -- see `AUI_GAME_FIX_SYNC_CHECKSUM_USE_UNSIGNED`); the game-start event at the end of
  `DoGameStarted()`; the graphs event in `setGameState()`'s `GAMESTATE_OVER` branch.
- `CvDllNetworkSyncronization.cpp` -- resync event in the four `Sync*()` methods.
- `CvGameCoreDLL_Expansion2.vcxproj` / `.vcxproj.filters` -- added the new files and
  `Winhttp.lib;Dbghelp.lib`.

**Only the plain `.vcxproj` was updated** -- per `docs/building-the-dll.md` that's the one this repo
recommends building from (v120/VS2013). The `.vcproj` and three `vs20xx.vcxproj` variants were left
alone; if you build from one of those, it needs the same `ClCompile`/`ClInclude`/lib entries added by
hand, or it will link without Sentry support and silently do nothing (the `SNOWVE_SENTRY_MONITORING`
guard means a project that doesn't compile `CvSentry.cpp` just never calls anything real -- it won't
fail to build, it'll just report nothing).

Run `python3 tests/lint_cpp.py CvGameCoreDLL_Expansion2/CvSentry.cpp CvGameCoreDLL_Expansion2/CvGame.cpp CvGameCoreDLL_Expansion2/CvDllNetworkSyncronization.cpp CvGameCoreDLL_Expansion2/CvGameCoreDLL.cpp`
before building -- and then an actual build, since none of this has been compiled (no MSVC in this
environment, same limitation `docs/building-the-dll.md` already notes). I checked brace/paren balance
and did a manual pass for the undeclared-identifier bug class `lint_cpp.py` is built around, but that
check itself needs the full source tree (plus the six external SDK folders) to run for real, which
isn't available here either.
