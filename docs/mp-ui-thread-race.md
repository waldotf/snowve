# MP late-game lag and mid-turn crashes: the UI thread runs inside game logic

Findings from Nov 2026 (base `snowve-dev` a8da3804). Nothing in this branch has been compiled yet; GitLab CI builds the DLL.

## Symptoms this has to explain

From roughly two thousand hours of late-game MP:

- Only in MP with remote players connected. Never in single player, never in a one-person load of an MP save.
- Worse in team games, worse with more humans, worst at the start of a turn.
- With Quick Movement and Quick Combat on, units visibly step tile by tile. They step faster when zoomed in, so the stepping tracks frame rate.
- Input feels delayed, and other visuals lag too. Lag spikes when more enemy tiles and units are revealed. Selecting or deselecting a unit makes no difference.
- Mid-turn crashes with no menu open, which players connect to something a teammate did.
- Sentry's "Lua called a method on a deleted unit" warnings cluster just before those crashes, but refusing those calls (357a3b4e) did not stop the crashes.

## Main finding: every GameEvent call drops the game core lock, whichever thread makes it

- The game core thread runs game logic, including every remote player's orders as they arrive. The UI thread draws the frame and runs UI Lua (unit flags, city banners, panels).
- They share one game core lock. Each Lua→DLL call takes it separately (see 357a3b4e).
- `LuaSupport::CallHook`, `CallTestAll`, `CallTestAny` and `CallAccumulator` (`Lua/CvLuaSupport.cpp`) always release that lock around the Lua listeners, then take it back. Firaxis did this so the game core thread can't deadlock against the UI thread over the Lua lock.

That has two consequences.

1. **The game core hands the UI the lock in the middle of game logic.** Examples are `UnitSetXY` at the end of every tile step (`CvUnit::setXY`), `CanDisplaceCivilian` partway through `setXY`, and `UnitPrekill` in `kill`. UI Lua then reads half-updated state. This alone is mostly harmless reads. But UI calls that *write* shared caches also run there: the route finder through `IsCapitalConnectedToCity`, the main path finder through `GetRecommendedFoundCityPlots`, and a unit's `m_kLastPath`.
2. **DLL functions the UI calls drop the lock partway through, while holding raw pointers.** These UI-reachable functions fire TestAll/TestAny hooks:

| UI entry point (Lua) | DLL function | Hook |
|---|---|---|
| `Game.CanHandleAction` (unit panel; ~490 actions, two passes per rebuild) | `CvUnitMission::CanStartMission` | `CanStartMission` |
| load/rebase/paradrop actions | `canLoad`, `canRebaseAt`, `canParadrop` | `CanLoadAt`, `CanRebaseInCity`, `CanRebaseTo`, `CanParadropFrom` |
| policy and tech screens | `canAdoptPolicy`, `canResearch`, `canEverResearch` | `PlayerCanAdoptPolicy`, `PlayerCanAdoptPolicyBranch`, `PlayerCanResearch`, `PlayerCanEverResearch` |
| production list, city view | `CvCity::canTrain/canConstruct/canCreate/canMaintain/canPrepare` | `CityCan*`, `PlayerCan*` |
| diplomacy UI | `CvTeam::canDeclareWar` | `CanDeclareWar` |
| buy-plot UI | `CanBuyPlot`, `CanBuyAnyPlot`, `GetNextBuyablePlot` | `CityCanBuyPlot`, `CityCanBuyAnyPlot`, `CityCanAcquirePlot` |
| prophet / religion UI | `CvUnit::CanFoundReligion` | `PlayerCanFoundReligion` |

`SNOWVE_SKIP_UNLISTENED_LUA_HOOKS` (Mega, `_Defines.h`) already compiles out `CanHavePromotion`, `CanHaveUpgrade`, `CanHaveAnyUpgrade`, `CannotParadropFrom` and `UnitUpgraded` for exactly this reason, which was the upgrade-burst case. The table above lists the UI-reachable hooks that still drop the lock. **None of them has a listener anywhere in the repo, EUI or IGE.**

During one of those hooks the waiting game core thread runs the next part of a remote order. If that order kills, captures or upgrades the unit or city the UI-side C++ is holding, the UI thread resumes on freed memory and crashes. 357a3b4e cannot catch this. It checks the pointer when Lua hands a unit to the DLL, but here the object was alive at that point and dies inside the call.

**Why it fits.**
- It needs remote orders running while your UI works, so MP only.
- In a team game your UI queries your teammates' units and cities constantly, because they are visible to you. Their combat, captures and upgrades delete exactly those objects.
- The deleted-unit warnings are the same interleaving, caught at the one point that checks.
- For lag: while other players' orders run, the two threads hand the lock back and forth at every hook (every `UnitSetXY` step), and each UI→DLL call can wait on the core. That fits the input delay, low FPS and FPS-tied hopping. This part is unmeasured.

## Sentry instrumentation (commit 1, always on)

`Lua/CvLuaSupport.cpp`, `CvUnit.cpp`, `CvCity.cpp`:

- `lua.ui_hook_dropped_core_lock` (counter): a GameEvent call on the UI thread dropped the game core lock while the game core was executing.
- `lua.ui_hook_core_deleted_objects` (counter plus breadcrumb with the hook name): a unit or city was deleted during that window. `g_uiSnowveDeleteEpoch` is bumped in `~CvUnit` and `~CvCity`.
- `lua.ui_hook_skipped` (counter): fix A below skipped a UI-thread query.

With fix 0 in place, `ui_hook_dropped_core_lock` should only come from the listened hooks.

What to look for: `ui_hook_core_deleted_objects` breadcrumbs shortly before mid-turn crashes, and how often `ui_hook_dropped_core_lock` fires per turn in late-game teamers versus FFA.

Cost: two engine calls (`IsGameCoreThread`, `IsGameCoreExecuting`) per hook call, small next to the Lua dispatch the hook already does.

## Suggested fixes

### 0. Answer every unlistened GameEvent without dropping the lock (commit 2, on)

This extends Mega's `SNOWVE_SKIP_UNLISTENED_LUA_HOOKS` from five hand-guarded call sites to a name table in `Lua/CvLuaSupport.cpp` (`s_aszUnlistenedLuaHooks`, 66 events with `CanSaveUnit` from commit 9). Each name has zero `GameEvents.<Name>` listeners in the repo, EUI or IGE. `LuaSupport::Call*` answers those with "no listeners" before touching the lock. With no listeners the call did nothing else, so behaviour is unchanged. It removes the lock drop from every row of the table above, plus core-side mid-logic drops such as `CanDisplaceCivilian` in `setXY` and `UnitPrekill` in `kill`. `tests/check_skipped_hooks.py` now also reads the table (between `SKIPPED_LUA_HOOKS_BEGIN/END`) and fails if a script starts listening to one. Its self-test covers the table.

Still dropping the lock, because they have listeners: `PlayerDoTurn`, `PlayerAdoptPolicy`, `TeamSetHasTech`, `CityConstructed`, `CityTrained`, `PlayerCityFounded`, `CityCaptureComplete` (Anglican and PRC only, after commit 13), `SetPopulation`, `CityBoughtPlot`, `SettlerMoveNeedsConfirm` (UI thread, settler orders), `GreatPersonExpended` and a few religion events.

This is the one I'd test first: one late-game teamer on this build. Late teamers crash nearly every game, so one clean session is strong evidence.

### A. Skip UI-thread hook queries while the core runs (commit 3, off by default)

GlobalDefines `SNOWVE_UI_HOOK_GUARD` (Override/GlobalDefines.xml), default `0`. When it is `1` and the UI thread makes a TestAll/TestAny/Accumulator call while the game core is executing, the Lua listeners are skipped. The call returns "no listeners", so the caller keeps its default answer. Plain `CallHook` events are unchanged.

- It can't deadlock, because nothing new waits on anything.
- Downside: a UI screen can briefly show an option a listener would hide, for example a unit in the production list or a mission button. Real orders are checked again on the game core thread, so nothing desyncs, but a click may do nothing.
- Assumes UI-thread TestAll listeners are pure questions. Worth a quick audit of snowve's listeners before turning it on.
- Doesn't cover consequence 1 above (the core handing the lock to the UI at its own hooks).

Rejected alternative: keep the lock when the UI thread fires a hook. It's a smaller change, but it can deadlock if a game core listener is calling back into the DLL at that moment, and we can't see the EXE's Lua locking.

With fix 0 in place this only matters for UI-thread queries that have listeners (today `SettlerMoveNeedsConfirm`). Keep it as a fallback switch if crashes continue after fix 0.

### B. Unit panel dirtied by every unit of every player (commit 4)

`CvUnit::setInfoBarDirty` set `UnitInfo_DIRTY_BIT` for any unit. It's called on every `setXY` step, every damage or heal change, and every combat. The mission code only dirties for the active player's selected unit. Each dirty rebuilds the unit panel (EUI and stock alike): two passes over all ~490 `GameInfoActions` with `Game.CanHandleAction`, each of which fired `CanStartMission` for mission actions until fix 0. The fix skips the dirty for units that aren't the active player's and aren't selected. It's UI only.

### C. City banner, top panel and resource refreshes from other players (commit 5)

- `CityInfo_DIRTY_BIT` makes every banner, the top panel and the civ list redraw. It was set for any city on: a unit entering or leaving it (`updateStrengthValue` from `setXY`), garrison damage, population changes, citizen reassignment and religion followers. New `CvCity::SetCityInfoDirtyForActiveTeam` keeps the full refresh for the active team's cities. Other revealed cities get a single-banner `SpecificCityInfoDirty(BANNER)`.
- `GameData_DIRTY_BIT` (top panel, civ list, MP list) was set for any player's strategic resource change, `changeNumResourceUsed/Total`. Now only for the active team.
- `lIsCapitalConnectedToCity` ran the shared route finder `GC.getRouteFinder()` on the UI thread for every active-team banner on every refresh. Stock BNW banners do this too (`CityBannerManager.lua:253`), as do EUI's banners and snowve's CityView and EconomicGeneralInfo. For a player's own non-capital city it now returns `IsRouteToCapitalConnected()`, the value `CvCityConnections` keeps and the one that pays trade-route gold. This removes a route-finder race with the game core's team-wide connection updates (city found or capture, trade-route pillage, AI workers) as well as the cost.

### D. Quick Movement teleports once per tile (commit 6)

With Quick Movement, `CvUnit::setXY` sends `GameplayUnitTeleported` on every tile of a path. The renderer applies them one per frame, which is the visible hopping, and each one also runs UnitFlagManager Lua. The fix defers the teleport while a move mission is evaluating and flushes it once at `ContinueMissionExit`, before embark/disembark, and at the start of `UnitAttack`. It's visual only and not saved. The Bolivia `UnitSetXY` listener now only rescans when the stepping unit is a Colorado (moved into the DLL in commit 14).

### E. Combat and remaining lock drops (commits 8 to 15)

Lag and crashes spike during wars, so these target what one combat does on every PC.

- Commit 8: every melee, ranged, city ranged, air strike and air sweep combat set `UnitInfo_DIRTY_BIT` on every PC, so each PC rebuilt its unit panel (the ~490-action `CanHandleAction` passes from fix B) for every fight anywhere in the game. It's now only set when the active player is the attacker, owns the defender, or owns the tile or city. The nuclear one is unchanged. UI only.
- Commit 9: `CvUnit::kill` fires `CanSaveUnit` at the start of every unit death. Its only listener was UAE's `DetectPlunder` in `uae.lua` (200 Gold to an enemy combat unit on the tile where a UAE Cargo Ship dies). With UAE in the game, every death in the game, on every PC, dropped the game core lock before the unit was removed. The plunder gold is now in `CvUnit::kill` with the same rule, the Lua listener is gone, and `CanSaveUnit` is in the unlistened table, so `check_skipped_hooks.py` fails if anything listens again. The Lua version also defined `QasimiPillageGold` after its first use, so the first plunder of a game errored.
- Commit 11: `g_CitySyncLock` now also covers the city destructor's erase and `ClearCityDeltas`; `ottoman.lua` no longer registers a `UnitPromoted` listener for the undefined `OttoPromotion`.
- Commit 12: city ranged attacks, air strike defense, interception and the unused melee fear damage pass `bIncludeRand=false`, like unit combat already did, so no combat damage draws the synchronous RNG. As with unit combat, no-rand means the top of the extra-damage range. Evasion and interception chance rolls are unchanged.
- Commit 13: city capture no longer drops the lock in every game. Arsenal of Democracy's +15 XP for air units and Helicopters is three `Policy_UnitCombatFreeExperiences` rows instead of a dummy building kept by Lua. NQMP Treasure Fleets granted `BUILDING_TREASURE_FLEETS`, which has no yields in Snowve's database, so its context is no longer loaded. Anglican and PRC still listen to `CityCaptureComplete` when in the game.
- Commit 14: the `UnitSetXY` listeners (Swiss Mountaineer, Akkad and Turkey General auras, Bolivia Colorado strength) run in `CvUnit::setXY` (`DoSnowveCivUnitMoveEffects`), ported as written. `UnitSetXY` and `UnitPromoted` join the unlistened table, so a unit step no longer drops the lock in any game.
- Commit 15: the init-handler fix for rejoins and resyncs (Finland recount removed, RevealOptions reveals only hidden plots).
- Commit 10: `FSerialization::unitsToCheck`, the `std::set` behind Mega's dead-unit guard (`CvUnit::IsLiveInstance`), had no lock. The UI thread reads it on every Lua unit call while the game core thread inserts and erases in the unit constructor and destructor, which can happen at the same time inside a lock-drop window (a core-side listener that creates or kills units). A set read during an insert or erase can follow a freed node. It now has `g_UnitSyncLock`, the same pattern as Mega's `g_CitySyncLock` for cities, around insert, erase, `IsLiveInstance`, `SyncUnits` and `ClearUnitDeltas`.
- Test (IGE) for commits 13 and 14: adopt Arsenal of Democracy and train a Fighter and a Helicopter: each starts with 15 XP. As Swiss, move a Mountaineer next to a Mountain and away: the active promotion follows. As Akkad or Turkey, move a Great General within 2 tiles of a combat unit (Turkey: one with the free-upgrade promotion), then move the unit away. Lua.log should show no UnitSetXY errors.
- Test (IGE): play UAE, give yourself a Cargo Ship on a trade route, and put another player at war with you. As that player, plunder the route with a combat unit on the Cargo Ship's tile: that player gets 200 Gold and Lua.log shows no `DetectPlunder` error. For commit 8, watch the unit panel during an AI war you aren't in (`docs/probes/ui-dirty-counter.lua` shows the UnitInfo count stays flat).

## Other things found

- Every unit's facing change sets `ColoredPlots_DIRTY_BIT` (`setFacingDirection`). The cost is inside the engine and wasn't measured.
- The FFA branch's `InGame.lua:954` still calls `GetRecommendedFoundCityPlots` (main path finder, UI thread) while a settler is selected.
- During the end-of-turn wait, `UpdateMoves` re-runs `AutoMission` on every human unit roughly 9 times a second, and logs each run. In the March log that was ~750k lines in 48 minutes. This only happens at turn end.

## Checked and fine

- EUI's enemy-in-range banner handler (`UpdateRangeIcons`). EUI defers banner and top panel refreshes to once per frame.
- BNW UnitFlagManager fog handler (per-plot, cheap).
- Snowve per-frame Lua, MP panels, Sentry sync checks, Lua print spam, unit art squad sizes.
- Plot sync archive: only `m_eFeatureType` is synced.

## Probes (no build needed, FireTuner)

- `docs/probes/update-timing.lua` (InGame context): CvGame::update rate, gap and duration.
- `docs/probes/ui-dirty-counter.lua` (InGame context): per-second counts of CityInfo/GameData/UnitInfo dirties, specific-city dirties, teleports and fog events.
- `docs/probes/unitpanel.lua` (UnitPanel context): unit panel rebuilds per second and ms per rebuild.
