# Native Civs PR1.6

Current combat correction: Fortified Church has no Defense bonus or adjacent HP
damage. Unpillaged churches give directly adjacent units at war with their owner
-10% Combat Strength, without stacking across churches. Yields remain unchanged.
Viteaz has no fortified-unit bonus; it heals 15 additional HP when pillaging a
non-route improvement (normally 35 total, capped at missing HP). ZOC immunity
and the healing promotion are retained on upgrade. Live testing remains pending.


Current trait correction: Markets, Workshops and Universities each provide +1 Culture,
+1 Gold and -10% local population Unhappiness. All former pillaging bonuses
(free pillaging movement, tile-based Production/XP and Resistance/Razing) are removed
from the XML promotions, native hooks and legacy Lua. New-game testing is required.


## EUI rules

From Snowve's `Claude.md` (gitlab.com/megawac1/snowve). The package has priority 300 and wins over EUI (250).

- A `.lua` without its own `.xml` gets EUI's `.xml` with EUI and the stock one without; every `Controls.X` must exist in both, otherwise ship the pair. This is what broke our former `CityBannerManager.lua`.
- Prefer copying the stock file over EUI's, and guard EUI-only code with `if not EUI`.
- Test UI changes once with EUI removed from `Assets/DLC`, and check `Lua.log` for runtime errors.

## Unreleased follow-up

The paired candidate restores Dracula's local population Unhappiness reduction
from Markets, Universities and Workshops (-10% each), adds the Legalism
Population bonus, and updates Honor/Tradition finishers. Fortified Church
construction now removes Forest, Jungle and Marsh. The DLL
compiled and focused native tests pass; live-game validation remains pending.
See [DRACULA-POLICIES.md](DRACULA-POLICIES.md). The PR1.6 notes below describe
the earlier baseline.


PR1.6 connects land resources through Improvement_ResourceTypes.ResourceTrade. It does not import Mine/Plantation/etc. yields, reveal resources early, or bypass resource trade technologies. NoTwoAdjacent remains true, including on resource tiles.

PR1.6 uses the original Oppidum models from TarcisioCM’s The Iberians (model art by Leugi), under JFD’s display name **Fortified Church** and the existing JFD/Janboruta church portrait. It is a unique Wallachian tile improvement. No Obste or European Fort model is imported into this build. Build requirements, defense, adjacent enemy damage and PR1.3 yields remain unchanged. The internal improvement/build IDs are retained. Asset hashes and credits are in `assets/wallachia-oppidum/manifest.json` and `CREDITS.md`.

PR1.6 removes Wallachia's Fortified Church civilization override, restores the
normal Temple, and disables the legacy building's construction, yields and free
Walls effect while reserving its database ID. This is a data/UI-only update using
the same DLL as PR1.2. `COLOR-AUDIT.md` and `color-audit.svg` compare the twelve
custom civ palettes; no colors were changed as part of the inspection.
The Fortified Church has +1 base Production, +1 Gold at Guilds,
+1 Culture at Chivalry and another +1 Production at Chemistry. Its help text
matches these milestones. `COLOR-PROPOSAL.md` and `color-proposal.svg` contain
an unapplied proposal compared against all 149 defined civ palettes.
`WALLACHIA-REVIEW.md` records model candidates and territorial build rules.

PR1.2 follows the native Maya calendar flow with a dedicated Creative Mode
notification hash. The package does not override `NotificationPanel`: other
UIs such as EUI replace that panel and EUI hosts its diplomacy list there, so
an override broke EUI's diplomacy panel. Stock and EUI show the unknown
Creative type as a generic notice. Pending choices block end turn and cannot
be dismissed. Activation uses the calendar popup channel with a distinct marker;
the normal Maya popup ignores only that marker. Confirmation uses the existing
Maya network choice packet, intercepted only for reserved Creative payloads.
No Maya boost/free-GP counters are modified. The title, tooltip, icon and rewards
are Minecraft's. The two missing text clarifications from `2d57452e` are included;
the missed-turn description retains actual loss/random-fallback behavior.

`calendar-ui.mjs` derives minimal end-turn-label and normal
Maya-popup adaptations from the installed stock Expansion2 UI. The Minecraft
popup uses the native popup shown/processed and timer lifecycle. Automated
tests execute the staged UI and verify separate Minecraft/Maya controls,
selection + OK, synchronized confirmation, stale-message rejection and balanced
timers. Actual rendering and multiplayer transport remain game test requirements.

PR1 is superseded: a Minecraft turn-change crash was reported and its dump
confirmed the PR1 DLL was loaded. Creative Mode used
`NOTIFICATION_GREAT_PERSON_ACTIVE_PLAYER` with private tag `1296257618` in the
unit-ID field. The stock Expansion2 NotificationPanel requests a unit portrait
for that field; the same tag is present in the fault-time crash stack. PR1.1
uses `NOTIFICATION_GENERIC`, data `-1`, and matching localized text in the popup
adapter. This removes the identified invalid portrait request. An actual
in-game retest of PR1.1 is still required. Install the full new package because
the DLL and popup adapter changed together.

Isolated native migration for twelve custom civilizations, based on the supplied
Malros vDEV4 source. This is a **pre-release for new-game testing**, not a
live-validated gameplay fix. Quebec and the replay recorder are not modified.
The production mod files, installed DLL and the other session's build tree are
unchanged by this work.

## Scope

| Civilization | Native implementation |
| --- | --- |
| Paraguay | Territory surcharges in both movement-cost paths, including flat-cost movement. |
| Bingus | River-city local happiness; Colosseum yields conditional on no Granary-class building. |
| Atlantis | Technology-gated river Gold; live River Guardian combat bonus; returning unique trade units. |
| Triumvirate | Purchase-cost modifier, military Gold-purchase XP and garrison Gold; no dummy policy/free-policy counter manipulation. |
| Tikal | Ajaw base ranged strength by era, instead of ranged-percentage promotions. This uses exact intended whole strengths. |
| Olmec | Home movement, live dinosaur-neighbor attack bonus, restricted promotion line and Altar training grant. |
| Oregon | Settler movement; returning Wagon Trains. |
| R'lyeh | Capped population Science, Cover eligibility and conversion cleanup with returned selection levels. |
| Qin | Loss Culture in the unit-death path; Lua retains cosmetic popup only. |
| Pokemon | Native upgrade discount, capped with other discounts; Gym reward once per city. |
| Wallachia | Pillaged tile counting, post-turn city effects, trained/purchased unit XP. |
| Minecraft | Saved Creative state, rewards, cycle eligibility, missed-turn handling, tech unit tracking; native Steve instant-build and exact-ten-production hurry. |
| Skyrim (Unreleased) | Per-turn Faith for cities producing units; Fus Ro Dah ignores positive defender terrain (Hills/Mountain/feature); Sovngarde death Faith in the unit-death path; arrow-to-the-knee and FUS RO DAH chat lines (`skyrim.mjs`). Chat goes through `sendChat` from the owner's client, or the host for AI owners; single player shows a local message. |
| Assassin's Creed (Unreleased) | Assassin melee damage x1.33 against Ancient/Classical units (unit-vs-unit melee damage in `GenerateMeleeCombatInfo`, mirrored in `EnemyUnitPanel.lua`); Behind Enemy Lines spy surveillance sight at the start of turns divisible by 5 from turn 10, plot stored as X+1/Y+1 hidden buildings in the Capital (Lua `ChangeVisibilityCount` cannot remove sight: its change argument is read with `lua_toboolean`), and that city may be opened like a spied city (`CvGame::CanOpenCityScreen`) through a notification that blocks End Turn until first opened and stays until the sight ends (`m_iGameDataIndex` 1 marks it opened); Stonemason's Temple +5% promotion toggled at turn start (`assassin.mjs`). |
| Sim City (Unreleased) | +100% Food/Production modifier while the team is at war with no civilization or city-state, +1 Science per constructed building (Cost > 0, not wonders), City Founder Gold/Golden Age points in `CvUnit::found`, Rocket Scientists as the Sim City Apollo Program: blocks Apollo for Sim City, one of the two per team like one project with MaxTeamInstances 1, never changes the Apollo count (no second completion), `SpaceRaceProjectCount` makes it count as Apollo only for spaceship parts, AI, capital art and Lua `Team:GetProjectCount`, +15% Science for the Sim City player (`simcity.mjs`). No new database columns or saved fields. There is no override table for unique projects, so the civ-to-project mapping is repeated in the Lua that lists uniques: `UI/ToolTips/UniqueBonuses.lua`, `UI/GameSetup/PopulateUniques.lua` (EUI setup screens, copy of EUI's file) and `UI/Civilopedia/CivilopediaScreen.lua` (copy of the Expansion2 file).

Most removed helper buildings/promotions remain **defined** in XML to avoid
renumbering database IDs, but no longer supply gameplay effects in a new game.
Pokemon's Gym keeps its existing saved once-per-city marker, now managed by C++.
The Creative popup remains Lua UI. Its state queries are read-only native calls;
the chosen option is one reserved, turn-stamped payload in the existing engine
MayaBonusChoice network packet. It no longer sends no-op sale frames, spawns
dummy Great People or edits the real free-GP counter. The engine's transport
acceptance and multiplayer behavior remain in-game test requirements.

Creative state is namespaced in existing synchronized player script data. This
avoids new save-layout fields and preserves unrelated existing bytes; scripts
that require exclusive ownership/formatting of that field are not supported.
No script-data users were found in this branch's UI/Mods Lua scan.

## Files and reproducibility

- `NativeCivs.h`, `NativeExtraCivs.h`, `NativeCivState.h`: native rules.
- `prepare.mjs`: exact-match source transformations; use on a **private copy** of
  the Malros vDEV4 `CvGameCoreSource`, never the other session's active tree.
  It rejects unexpected source layouts and emits source/helper hashes.
- `stage.mjs`: assembles a paired DLL/data/UI package, version labels and Lua
  capability gates. The legacy scripts are disabled only with native API v1.
- `merge-xml-delta.ps1`: applies XML row deltas without losing unrelated civ rows.
- `test-state.cpp`, `test-state.cmd`: executable C++ tests for the actual shared
  state serialization, cycle rules and packet decoder.
- `check-lua.cpp`, `test-staged.lua`: Lua 5.1 syntax checker and staged gate/UI tests.
- `TESTING.md`: installation and real-game test matrix included in the package.

Local inputs: `C:/Users/test/Downloads/Malros Mod vDEV4.zip`; its bundled DLL
matches the repository DLL SHA-256
`e2b5b457fffa91af66cd7d6aa4cf7362ba5b1490ede78da9fc9fb4c9770e6984`.
The complete source/SDK copy and artifacts are ignored under `local/`.

The isolated mod assembly is a detached worktree at `local/mod-source`, combining
`skirm-replay-archive` (`c9240a9e`), `skirm-test-mc-bingus-pokemon` (`a5251ad2`),
Wallachia (`e32a95ea`) and current Minecraft Creative UI (`f35f5087`). Additive
Wallachia XML rows were imported from its original commit rather than replacing
newer civ definitions with its older base. The assembly commits are local only.

With a Node runtime, import `prepare.mjs` and call
`prepare(privateSourceRoot, repositoryRoot)`, then build the private copy using
`../skirmish-replay/recorder/build-malros.ps1`. Import `stage.mjs` and call
`stage(assembledModRoot, privateSourceRoot, repositoryRoot)` after a successful
build. The output is `local/release/Malros-Native-Civs-PR1.6/`.

## Validation and remaining work

- x86 Mod/Win32 DLL compiled and linked with VC2008; legacy warnings remain.
- C++ state/protocol tests pass, including 45,000 packet round trips and invalid
  boundaries, preserved unrelated script data and round progression.
- All 77 staged UI Lua files parse with Lua 5.1. Actual staged legacy gates,
  Creative UI adapter and Qin popup/grant separation pass with engine doubles.
- Merged gameplay/localization XML parses; all twelve civ definitions are unique.

These checks do not verify engine turn settlement, UI rendering, AI behavior,
hotjoin/savegame synchronization or multiplayer transport. See `TESTING.md`.
Old-save migration is deliberately out of scope for PR1; use new games. The
Lua code and native code must not both apply the same ability. All clients must
use the paired pre-release DLL/data/UI package, not just exchange the DLL.

The rules currently name the custom traits/units and their balance constants in
C++; a later configurable schema and performance profiling can follow validated
gameplay. No public release, tag, deployment or installation is performed here.
