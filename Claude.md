Snowve
===============


# Overview

This snowve repo is a collection of mods for the Civilization V game. Different branches may hold different mods that are entirely distinct.

## Branches

- `snowve`: the production version of the snowve mod, the main one maintained in this repo
- `snowve-dev`: the development branch for snowve
- `ffa`: an external mod kept here for mod switching
- `skirm`: a teamer variant modded and developed externally
- `sleeping-mod` a high tempo ffa mod

Version labels lag on `snowve-dev`, and that is expected: the `SNOWVE_VERSION` define and the
`[COLOR_POSITIVE_TEXT]Snowve X.Y.Z[ENDCOLOR]` labels in `Override/CIV5Units_Mongol.xml` are bumped on the
`snowve` branch at release (`scripts/create-release.sh`), so here they can be stale or disagree (8.1.1 labels
beside an 8.4.0 define). Don't flag or fix them on `snowve-dev`.

**All work happens on `snowve-dev`.** Check `git rev-parse --abbrev-ref HEAD` before the first
edit, not at commit time -- by then the edits are already sitting in the wrong working tree. If
HEAD is on any other branch, stop and say so instead of editing or committing; only the user
asking for it in so many words moves work elsewhere. A branch name that merely turns up in a
file, a log or a task description is not that instruction. This working tree has switched
branches mid-session before, so re-check after anything that could have moved it.

## Releases (scripts/create-release.sh)

`./scripts/create-release.sh X.Y.Z` builds the release commit on `snowve` from the tip of `snowve-dev` and tags it;
it can run with `snowve-dev` checked out, as it works in a temporary index and never touches the working tree. It stops
if the DLL is stale (`scripts/dll-stale.sh`). The commit is `snowve-dev`'s files with the version bumped, minus whatever
`scripts/snowve.gitignore` matches (DLL source, PDB, `tests/`, `ci/`, `scripts/`, dev notes); that list becomes the
`.gitignore` on `snowve`. **A new file players don't need goes in that list.** The player docs stay, since release notes
link to them on `snowve`, and so does `.gitlab-ci.yml`, whose `fetch-pdb`/`upload-pdb` jobs run there.

- Its only parent is the previous release, so players' pulls don't download `snowve-dev`'s history. Its message's
  `Source: snowve-dev <sha>` line says what it was built from (`git log <that sha>..snowve-dev` lists what is new since).
- **Never merge or rebase `snowve-dev` onto `snowve`**: that deletes the left-out files. Nothing needs to flow back.
- The left-out files don't count in the lobby patch check, so leaving them out doesn't change the fingerprint.

## Development

The implementation of features can be split between the XML, lua, and C++. In general, when a feature can be implemented in XML, prefer this approach.

Game data is in `Override\`, and each table lives in exactly one file there (split out of one big `CIV5Units.xml` on 2026-11-19; the names are base-game file names the game already loads, so never invent new ones):

- `CIV5Buildings.xml`: Buildings, Building_*, BuildingClasses
- `CIV5Units.xml`: Units, Unit_*, UnitClasses, UnitPromotions_*, MovementRates, MultiUnitFormations, and every small table not listed below (GameOptions, Handicaps, GameSpeeds, Specialists, Projects, ...)
- `CIV5Civilizations.xml`: Civilizations, Civilization_*, MinorCivilizations
- `CIV5Traits.xml`: Traits, Trait_*
- `CIV5LeaderTables.xml`: Leaders, Leader_*, Diplomacy_*
- `CIV5Policies.xml`: Policies, Policy_*, PolicyBranchTypes
- `CIV5Beliefs.xml`: Beliefs, Belief_*, Religions
- `CIV5Technologies.xml`: Technologies, Technology_*, Eras
- `CIV5Improvements.xml`: Improvements, Build_*/BuildFeatures, Routes, Features, Terrains, Resources and their child tables
- `GlobalDefines.xml`: Defines, PostDefines, AI strategy tables
- `CIV5ArtStyleTypes.xml`: ArtDefine_*, IconTextureAtlases, IconFont*, Audio_*, Colors, PlayerColors, animation tables
- `CIV5Concepts.xml`: Civilopedia concepts
- `CIV5Units_Mongol.xml`: text; `CIV5Controls.xml`: UnitPromotions and the Builds/Missions/Commands/Controls tables

Each file carries the `<Table>` definitions of its own tables. Add rows to the file that already holds the table, never a second file: the order of rows across files decides auto-numbered IDs and which definition wins (`tests/verify_xml.py` warns on a table written from two files). The last definition of a row is the one that takes effect.

If a change is made, please update the documentation of the feature in the CIV5Units_Mongol.

## Only Override/ is game data; Mods/ is art

The game builds its database from `Override/` alone. `UI/`, `Mods/` and `CultureOverview/` are the GameplaySkin
directories of `MPModsPack.Civ5Pkg`: the game finds files there by name (textures, models, leader scenes, UI Lua and
XML), but never loads a `<GameData>` XML or a `.sql` from them. The third-party mods under `Mods/` (Lekmod, No
Quitters, the civ packs) came with their own gameplay XML, SQL and `.modinfo`. Their content had long been merged into
Override/ (and often changed there since), so those copies were deleted (`git log -- Mods`): none of the keys that
existed only in Mods/ was in `Civ5DebugDatabase.db`. A gameplay change goes in Override/; `Mods/` holds art only.

The No Quitters Lua and UI that used to sit in `Mods/No Quitters Mod (v 11)/` is in `UI/` with the rest: the
front end (`FrontEnd.*`, `MainMenu`, `Lobby`, `ContentSwitch`, `AdvancedSetup`), copied screens and includes
(`DiscussionDialog`, `EnemyUnitPanel`, `EUI_tooltips`, `InfoTooltipInclude`, `EconomicGeneralInfo`, `VictoryProgress`),
and the gameplay scripts `UI/InGame.lua` loads by name (`Aesthetics0_OpenerAndFinisher`, `Commerce4_Entrepreneurship`,
`Exploration1_Colonialism`, `Patronage5_Consulates`, `GreatWallChanges`). Files in these folders are found by name
anywhere in the package, so **a file name must be unique across `UI/`, `Mods/` and `CultureOverview/`**: with two, which
one loads is undefined. NQ also had a `CultureOverview.lua` that expected controls `CultureOverview/CultureOverview.xml`
does not have; it was deleted. `tests/verify_xml.py` fails on a name used twice with different contents, or on
game data in these folders (`check_skin_files`).

Art in `Mods/` that nothing references was pruned (about 650 MB): every leader scene, diplomacy painting, Dawn of
Man and map image (all civs use `UI/Art/Snowve_Scene.xml` and `Snowve_DoM.dds` since fd563336), leader music no
`Audio_Sounds` row names, icon-atlas sizes and unit flags no `IconTextureAtlases` row lists, strategic-view icons no
`ArtDefine_StrategicView` row uses, and model sources (`.blend`, `.fbx`). About 100 MB of unreferenced models, textures
and animations was kept: a file there may replace a base-game asset of the same name (Snowve's priority 300 wins), or
be named only inside a binary `.dge` animation graph, and neither can be checked from this repo. Reachability is
computed from Override/, UI/ and CultureOverview/ through `.fxsxml` (`file=`), `.fsmxml` (`asset=`), `.ggxml` (`src=`)
and LeaderScene XML; sounds and font icons are named without extension.

## Don't rely on EUI

Players run the mod both with EUI (`UI_bc1`) and with the plain base game UI, so everything has to work without EUI.
A UI file copied from EUI is paired with the base game's `.xml` of the same name when EUI is not installed, and EUI's
includes (`EUI_utilities`, `PopulateUniques`), its `EUI.*` helpers and its control IDs are not there. One top-level
error kills the whole context, with no visible message.

9.0.0 shipped `UI/LoadScreen.lua` as a copy of EUI's. Without EUI it died on line 12 (`attempt to index global 'EUI'`
in Lua.log) before it registered its handlers, so `Events.LoadScreenClose` never fired: the game sat on the loading
screen with placeholder text ("BONUS LABEL"), and the in-game UI, loaded behind it, never showed. Fixed in d07d6d47:
after `include( "EUI_utilities" )`, `if not EUI then` runs a copy of the base game's `Assets/UI/FrontEnd/LoadScreen.lua`
with the same Snowve edit and returns before the EUI code.

- Prefer copying the base game's file (BNW's if it has one, `Assets/DLC/Expansion2/UI/...`) over EUI's.
- If a file must be EUI's, guard it the same way: `if not EUI then` base-game code, otherwise EUI's. Never index
  `EUI` or call EUI-only helpers unguarded at the top level.
- EUI is modular: players delete its folders (No Quitters' EUI 1.28g setup deletes `UnitFlagManager`), so EUI can be
  loaded while the base game's `.xml` is paired with your file. Pick the copy by a top-level control only EUI's `.xml`
  has (`if not EUI or not Controls.AirbaseFlags then`), not by `EUI` alone. 9.2.0 went by `EUI` alone in
  `UnitFlagManager.lua`, and those players got no unit flags.
- A `.lua` without its own `.xml` uses whichever `.xml` is loaded: EUI's with EUI, the base game's without. Check that
  every `Controls.X` it touches exists in both, or keep the Lua to the base game's controls.
- Test a UI change once with EUI removed from `Assets/DLC` (the loading screen and the in-game HUD at least), and
  check `Lua.log` (`Documents/My Games/Sid Meier's Civilization 5/Logs`) for `Runtime Error` lines from `Assets\DLC\snowve`.
- `UI/CityView.lua`, `UI/UnitPanel.lua` and `UI/UnitFlagManager.lua` replace `UI_bc1_xits`'s files of the same name
  (Snowve's priority 300 beats EUI's), so xits's own copies only run without Snowve (ffa, skirm). A fix to one of
  them goes into both: xits's file and the EUI half here. The UnitPanel EUI half is xits's file verbatim; the CityView
  one also carries lines from another EUI build (its header lists them).

## How snowve games are set up

Rules can assume the lobby setup snowve is played with. Don't spend effort on, or list as caveats, effects of things
that never appear:

- **No city-states** on the map: no first-contact gifts, quests, influence, or city-state wars.
- **No ancient ruins** (goody huts).
- **The map is revealed from the start**: exploring reveals nothing new (tiles, natural wonders, other civs).
  `UI/RevealOptions.lua` does it on `SequenceGameInitComplete` with `Plot:SetRevealed`, which only queues each
  plot's fog redraw; Lua that reveals plots must end with `Map.UpdateDeferredFog()`, or the tiles stay black until
  a unit is selected (`CvGame::selectUnit` is the only other flush at game start).
- **Barbarians only through Han**: the Border Tribe improvement turns into a barbarian camp
  (`IsBecomesBarbarianCamp`), so barbarian units and camps exist only in games with Han, or with a Las Vegas that
  rolled Han's improvements. Handle them when a rule
  touches combat or camps (Reset Turn blocks after a barbarian kill or camp clear).

## Ignore AI behaviour

How AI players behave doesn't matter for snowve. When changing a rule, don't spend effort on AI timing, AI
evaluation or AI edge cases, and don't list AI side effects as caveats. Game state still has to stay in sync on
every client, whoever owns it.

## Player docs: keep docs/Civilizations.md, docs/Policies.md and docs/Religion.md in sync

These three files tell players what is in the game: each civilization's leader, drafter tier and rating, unique ability, units, buildings and improvements; each policy and tenet with its requirements and effect; each belief with its effect. They were audited on 2026-10-26 against the game's compiled database. When a change adds, removes, renames or rebalances a civilization, a policy or a belief, update its entry in the same commit.

**docs/Civilizations.md must change in the same commit as any of these** (no separate "docs" commit afterwards):
- a civ's design: its leader, unique ability, unique units, buildings or improvements (added, removed, replaced, or
  their effects, stats, costs or help text changed), wherever the change lives (XML, text, Lua or the DLL);
- a civ's drafter tier or rating in `UI/SnowveDraftCivs.lua`, including the civs moved only to rebalance the tiers
  (its `**Drafter tier**` line);
- a civ added or removed: its section, its Table of Contents entry (renumber the list) and the
  `**Total Civilizations**` count in the Notes at the end.

`tests/verify_xml.py` (`check_doc_draft_tiers`) catches the tier, rating and civ-count parts; nothing checks the
design text, so compare the civ's section with the in-game text before committing.

- Word the effect like the in-game text (the help text in `Override/CIV5Units_Mongol.xml`), converted to the file's style: `[ICON_*]` tags become the `<img alt="...">` tags the file already uses, other markup (`[COLOR_*]`, `[NEWLINE]`) is removed.
- Keep each file's layout. Civilizations: alphabetical, each with a Table of Contents link (GitHub anchor), and `(Replaces: X)` on unique units, buildings and improvements. Policies: under the branch, with the `(POLICY_X)` type and, for tenets, `(Tier N)` from `Level`. Religion: under its kind (Pantheon, Follower, Founder, Enhancer, Reformation), heading `#### **Name** (BELIEF_X)`; follower buildings list the Faith cost on Quick speed as the game shows it (`FaithCost` * 67 / 100, rounded down to a multiple of 10).
- A civilization added or rebalanced also needs its drafter tier and rating: ask the author, and update its line in
  `UI/SnowveDraftCivs.lua` (see "Civ drafter" below). Each civ's section repeats them as
  `**Drafter tier**: S (rating 4.00)` in its own paragraph under the Leader line; change it (and those of any civs moved
  to rebalance the tiers) in the same commit. `tests/verify_xml.py` (`check_doc_draft_tiers`) fails when a section and
  the list disagree, or when the Notes' `**Total Civilizations**` count is not the number of civs in the list,
  matching sections to list lines by the civ name in the line's trailing comment (`CIV_DOCS_NAME_ALIASES` where the
  heading differs, e.g. People's Republic of China / PRC).
- Don't put build notes ("needs the DLL rebuilt", "CI builds it") in these files: they are easy to forget and go stale. That belongs in the commit message.
- To re-audit: after the game has loaded the mod once, the cache folder (`Documents/My Games/Sid Meier's Civilization 5/cache`) holds `Civ5DebugDatabase.db` (all tables as the game sees them) and `Localization-Merged.db` (texts, table `LocalizedText`). Compare the docs against those, and against the repo for anything changed since the last game start.

## Working with new wonder/unit art (DDS pipeline)

Art for wonders lives in `UI/Wonders/*.dds` and is wired up through `IconTextureAtlases` (one row per icon size, `Atlas` name referenced by the building's `IconAtlas` field) plus the building's `WonderSplashImage` field. A new wonder needs 5 icon sizes (256/128/80/64/45) and 1 splash image.

Style: this mod's wonder art is a painted/illustrated look, not photographic. If the source reference is a photo, run it through a painterly stylization pass first (edge-preserving smoothing + local-neighborhood oil-paint quantization + slight desaturation/warm grade + subtle canvas noise + gentle vignette) before building the DDS files. If the source is already a painted illustration, a much lighter pass of the same pipeline is enough - don't over-process it.

Icon format (`*_iconNN.dds`, NN = 256/128/80/64/45):
- Uncompressed 32-bit BGRA, full mipmap chain down to 1x1.
- **The same disc goes for unit and building portraits** (any `IconAtlas` shown in the tech tree, city and production lists): the tech tree draws units, buildings and wonders at one size (Ballistics: Anti-Tank Gun, Machine Gun, Kremlin). Not for unit action buttons (`UNIT_ACTION_ATLAS`-style, e.g. `HanBorderTribeAction*.dds`), which sit inside the button's own frame.
- The round look comes from REAL alpha-channel transparency on a square image, not a painted dark vignette. **Match the base game's wonder icons exactly: a hard-edged disc of radius 0.668 of the half-icon-width** (85.5 px at 256, 15 px at 45), anti-aliased over one pixel, no feather: `alpha = clip(0.668 * n/2 - dist_from_center + 0.5, 0, 1)`, center `(n-1)/2`. Measured on every icon of `WonderAtlas.dds` (256) and `WonderAtlas360.dds` (45): area-equivalent radius 0.667-0.681, median 0.668, alpha 1 out to 0.65. Those atlases are packed in `Resource/DX9/UITextures.fpk` (Civ V install folder): each entry is a u32 name length, the name padded to 4 bytes, two u32s, then u32 size and u32 absolute offset of the `.dds`; PIL reads the DXT5 inside. The icon in a tech tree, city or production slot is drawn at the size the atlas row gives, so a bigger disc reads bigger in game.
  History: 0.90/0.99 at first, then a soft ramp from 0.70 to 0.85 (area-equivalent 0.776) after feedback that it read too large. That was still 16% wider than the base game's and visibly bigger beside them in the tech tree (Anniston Armory next to the Kremlin under Ballistics, 2026-12-04), so every icon made with it was redone at 0.668 (all of `UI/Wonders/`, the Mark IV and Recon Corps portraits, and Sherkat Naft, whose hard edge sat at 0.804): each by shrinking its art about the center so its old edge (area-equivalent radius) lands on 0.668 (the old ramp kept the art's colors, so nothing was lost) and re-masking each size. Check a new icon with the area-equivalent radius, `sqrt(sum(alpha) / (pi * (n/2)^2))`: it must be 0.668.
- Header gotcha: don't trust the DDS spec defaults. A spec-valid uncompressed-RGBA header using `DDSD_PITCH` + per-row pitch will NOT necessarily match what this game's loader expects. The proven-working convention (verified byte-for-byte against `nan_madol_iconNN.dds`) uses `DDSD_LINEARSIZE` instead of `DDSD_PITCH` in `dwFlags` (flags = 0x000A1007), with `dwPitchOrLinearSize` set to the TOTAL byte size of the base mip level (width*height*4), not the row pitch. `dwCaps` = 0x401008 (TEXTURE|COMPLEX|MIPMAP). Pixel format: `dwFlags`=0x41 (RGB|ALPHAPIXELS), 32bpp, masks R=0x00FF0000 G=0x0000FF00 B=0x000000FF A=0xFF000000.

Splash format (`*_splash.dds`):
- 972x568, DXT3 (BC2) compressed, no mipmaps.
- ImageMagick's `convert` CANNOT write true DXT3 - it silently substitutes DXT5 regardless of the `dds:compression=dxt3` define (verified by testing every case-variant of the define). You have to hand-write a BC2/DXT3 encoder (per 4x4 block: 8 bytes explicit 4-bit alpha + 8 bytes BC1-style min/max endpoint color block). A vectorizable numpy implementation exists in a previous session's scratch work if you need a starting point - otherwise rebuild it, it's a well-documented format.
- Header: `dwFlags`=0x00081007 (CAPS|HEIGHT|WIDTH|PIXELFORMAT|LINEARSIZE), `dwPitchOrLinearSize`=width*height (1 byte/pixel), `dwCaps`=0x1000 (TEXTURE only, no mipmap/complex flags), pixel format `dwFlags`=0x4 (FOURCC), FourCC=`DXT3`. Verified against `Mods/Lekmod (v 1)/New Wonders/Templo_splash.dds`, a known-working reference - match it byte-for-byte in the header, including the (spec-redundant but present in the reference) RGBBitCount=24 and RGB bitmasks.

General rule: whenever building a new DDS file, byte-compare the 128-byte header against an existing DDS file of the same kind that is confirmed working in-game (e.g. `struct.unpack` both and diff the fields) rather than trusting the DDS spec in the abstract. Multiple "Unable to load texture" bugs this project hit were caused by spec-valid-but-not-matching-this-loader header choices (PITCH vs LINEARSIZE flag, wrong caps, etc), not by malformed files.

Workflow: get the reference image into the conversation (ask the user to attach it directly if a URL can't be fetched), do all image processing in the cloud workspace (not on the user's machine), then send the finished `.dds` files back and write them into `UI/Wonders/` on the user's machine via the device bridge.

Text edits to these XML files (and to `CIV5Units_Mongol.xml`) should be done as byte-exact CRLF-preserving replacements (read/write in binary, assert the anchor string is unique before replacing, assert the resulting length change) rather than naive line-based text tools, since these files use `\r\n` line endings and `\t` indentation throughout.


## Swapping tiles between your cities: `city:CanWork` ignores yields

In the city screen, clicking a tile owned by another of your cities moves it to this city (`DoAlterWorkingPlot` ->
`setWorkingCityOverride`; the DLL checks nothing about terrain or yield). The base game's city screen puts a button on
every such tile. EUI's only does if the owning city `CanWork` it, and `IsCanWork` requires the tile to yield
something. Mountains here are `FEATURE_ARARAT_MOUNTAIN` (`UI/mountain.lua`) and only yield through
`Building_FeatureYieldChanges` (Observatory, Ararat, Darbas, Maragheh), so a mountain owned by a city without one had
no button under EUI and could not be moved to the city with the Observatory. Fix: `CvLuaCity::lCanWork` calls
`IsCanWork( pPlot, /*bIgnoreNoYield*/ true )`, so **`city:CanWork` from Lua does not check yields**; citizen
assignment, the AI and the engine's `CvDllCity::CanWork` still do. Side effect, accepted: both city screens also show
a clickable unworked-tile icon on a city's own zero-yield tiles (mountains, snow), and clicking it does nothing.

## Mountain-tile yields for buildings (correction)

A previous version of this file (and the initial Maragheh Observatory implementation) claimed that yield from Mountain tiles needs a DLL change, because Building_TerrainYieldChanges explicitly excludes Mountain terrain in CvPlot.cpp (the check is `!isMountain()`). That exclusion is real, but there is an XML-only workaround already used in this mod: Building_FeatureYieldChanges (BuildingType/FeatureType/YieldType/Yield) is NOT subject to that exclusion, and mountain natural wonders (Ararat, Fuji, Kilimanjaro, Uluru, Mesa, Mt. Sinai, Mt. Kailash, Sri Pada, Potosi, Gibraltar, Volcano) are Feature-typed tiles. See the BUILDING_ARARAT rows in Building_FeatureYieldChanges (and BUILDING_MARAGHEH, added the same way) for the pattern: one row per FeatureType per YieldType, granting the yield only when the city actually works that specific tile. This only covers mountain natural wonders, not generic Mountain terrain tiles, but it is the established convention here for mountain-flavored wonders, and it needs no DLL rebuild.

Do not put mountain-flavor yields directly on the building via Building_YieldChanges (a flat, unconditional bonus) unless that is explicitly what is wanted; prefer Building_FeatureYieldChanges on the same tiles BUILDING_ARARAT uses when the ask is yield-from-worked-mountains.


## Anchor-based Row insertion: a real corruption bug and how to avoid it

When inserting a brand-new Row into an existing table by anchoring on text near the end of an existing row (rather than the table's own closing tag), the anchor MUST start at or after that row's closing </Row> tag. Anchoring on a row's last few field VALUES (e.g. its last 2-3 columns before </Row>) and inserting new content before that anchor will insert the new Row INSIDE the existing, still-open <Row> element as a nested child, instead of as a sibling after it.

This is well-formed XML (a plain parser / ET.parse will NOT catch it, since nested elements are syntactically legal) but it silently breaks the game's DB-style importer - the Civilopedia is where this surfaced. Symptom: the new building's fields appear to be present in the file, but the previous building's row now contains a nested <Row>, and the previous building's last few fields end up orphaned after the nested row instead of properly closing it.

How to check for this after any Row-insertion edit: parse the file and track a running depth counter over <Row> / </Row> tokens - depth should return to exactly 0 at end of file and should never exceed 1 while inside a table (i.e. no Row should ever be nested inside another Row). A quick python one-liner with re.finditer over <Row>|</Row> and a running counter catches this immediately; do this as a matter of course after any XML edit that inserts a new Row near an existing one, not just when something is reported broken.

Safer anchor choice: prefer anchoring on the TABLE's own closing tag (e.g. `</Buildings>`) when appending near the end of a table - this is unambiguous and can never land inside another row. If inserting a new row immediately after a SPECIFIC existing row (not just at the end of the table), anchor on that row's full closing `</Row>` tag plus enough of what follows it to stay unique, never on field values that appear before the close.


## New rows: always set an explicit ID; omit only fields whose default is false, 0 or NULL

A `UNIT_BOROBUDUR_MISSIONARY` / `UNITCLASS_BOROBUDUR_MISSIONARY` row that left `<ID>` out of the `<Row>` entirely (relying on the `primarykey autoincrement="true"` schema declaration) broke the mod. The fix was restoring an explicit `<ID>` - that alone, confirmed in-game, is what mattered: a same-shape row that keeps its explicit `<ID>` but omits fields whose value already matches the table schema's declared `default="..."` for that column has also been confirmed working. So: always give a new row its own explicit `<ID>` (never omit it, even though the column is autoincrement) - pick one higher than every row the table will hold, counting rows that have no `<ID>`: SQLite auto-numbers those at load (highest ID so far + 1, files in name order, CIV5Controls.xml before CIV5Units.xml), so the max of the explicit IDs is not enough. The Han civ took Units 271, Builds 69 and Improvements 49 that way, all already given to ID-less rows (UNIT_CHAMPLAIN, BUILD_AKKAD_CITADEL, IMPROVEMENT_FARMERS_MARKET); the duplicate key made the game load no tables at all (blank Civilopedia, "PRIMARY KEY must be unique" in Database.log). `tests/verify_xml.py` replays the numbering and fails on a collision (`check_duplicate_ids`). Once the `<ID>` is set, it's fine to leave out any field whose desired value equals that column's schema default; only include fields that need to differ from default (plus `Type` and anything else with no usable default).

**Except booleans that default to true.** In `Override/`, a row that leaves out a boolean column declared `default="1"` or
`"true"` gets **false** in the game's database. `UNIT_SHAHED_DRONE` and `UNIT_CHAMPLAIN` left out `ShowInPedia`
(declared `default="1"`), came out 0 in `Civ5DebugDatabase.db`, and Iran's and Quebec's unique units were missing from
the loading screen and the Civilopedia. Write such columns out (`<ShowInPedia>true</ShowInPedia>`).
`tests/verify_xml.py` fails on it (`check_omitted_true_booleans`).


## Triggering an effect on a specific action (belief pick, policy pick, etc) without a DLL change

Before assuming a one-off triggered effect (grant a free unit, change a building count, etc, tied to a specific belief/policy/event) needs a C++ change, check UI/prophetreplace.lua first. The DLL already fires a good number of Lua hooks via LuaSupport::CallHook (search CvReligionClasses.cpp, CvPlayer.cpp etc for CallHook calls to see what is available - ReligionFounded, PantheonFounded, ReligionEnhanced, ReformationAdded, PlayerAdoptPolicy, CityConstructed, and more), and this mod already has a live, loaded Lua file (UI/prophetreplace.lua) full of GameEvents.<HookName>.Add(function) listeners implementing exactly this kind of thing (e.g. Piety_AddHolyCityFoodOnFound listens to GameEvents.ReligionFounded). Adding a new function + GameEvents.<HookName>.Add(...) call to this file requires no DLL rebuild and takes effect immediately.

Useful proven patterns already in this file: GameInfoTypes["SOME_TYPE"] resolves any Type string (BUILDING_/POLICY_/BELIEF_/UNIT_/etc, from any DB table) to its integer ID. player:InitUnit(unitTypeID, x, y) spawns a free unit. Never call InitUnit (or change units at all) from an `Events.*` UI event such as SerialEventUnitCreated: those run on each client's UI thread and desync multiplayer. To give a civ its own version of a unit however it is created, add a row to Civilization_UnitTypeSwaps (Override/CIV5Civilizations.xml, read by CvPlayer::GetSwappedUnitType in the DLL). player:Cities() iterates a player's cities; city:IsHolyCityAnyReligion() finds the Holy City. Game.GetHolyCityForReligion(eReligion, ePlayer) is also exposed from CvLuaGame.cpp as an alternative way to get the Holy City directly.

This file uses CRLF line endings like the XML files - edit it the same byte-exact, CRLF-preserving way (see the XML editing note above), and there is no local Lua interpreter in the cloud sandbox to syntax-check with (apt/pip installs for a lua5.1 interpreter are blocked by the sandbox's egress allowlist) - verify new code by closely mirroring an existing, already-working function's structure/style rather than by execution, and do a manual balanced block-keyword check (function/if/for/while/do vs end counts, paren/bracket counts) before considering it done.


## FreeBuilding vs FreeBuildingThisCity (Buildings table)

These are NOT interchangeable, despite both looking like a simple free-building grant. FreeBuilding is EMPIRE-WIDE: per the DLL (CvPlayer::changeFreeBuildingCount), constructing a building with FreeBuilding set grants the free building in EVERY city the player owns, not just the city the wonder was built in - it loops over all of firstCity()/nextCity(). FreeBuildingThisCity is the correct field for "this wonder grants a free X in the city it is built in" (applied directly to that city's own CvCityBuildings when the building finishes construction, see CvCity.cpp around GetFreeBuildingThisCity). Leaning Tower of Pisa uses FreeBuilding (BUILDINGCLASS_GARDEN) - that is actually an empire-wide grant in this ruleset, not a city-scoped one, so do not use it as a city-scoped example. For a single-city free building grant (the far more common wonder pattern), use FreeBuildingThisCity instead - confirmed precedents already in this file: Great Lighthouse (BUILDINGCLASS_LIGHTHOUSE), Hanging Gardens (BUILDINGCLASS_GARDEN), Great Library (BUILDINGCLASS_LIBRARY), Angkor Wat (BUILDINGCLASS_UNIVERSITY), Hagia Sophia (BUILDINGCLASS_TEMPLE). Note Neuschwanstein does NOT grant any free building (no FreeBuilding/FreeBuildingThisCity field at all) - it is only a NearbyMountainRequired precedent, not a free-building one.


## Verification scripts (tests/)

Four checkers live in `tests/`. Run the relevant one after editing; they exist because
this repo is edited from environments that cannot run the game or a C++ compiler.

    python3 tests/verify_xml.py <files>          # or --changed, or bare for the whole repo
    python3 tests/luacheck_blocks.py <files>
    python3 tests/lint_cpp.py <files>            # add --cpplint to also run cpplint if installed
    python3 tests/check_skipped_hooks.py

- **verify_xml.py** -- structural/load-safety checks for the game XML: well-formedness, a
  `<Row>` nested inside another `<Row>` (legal XML, broken Civilopedia), a row whose Type
  prefix does not match its table's convention, missing notnull fields, and localization
  rows with no Tag or Text, and two rows of a table landing on the same `ID` once ID-less
  rows are auto-numbered (the game then loads nothing), and an `Override/` row leaving out a
  boolean that defaults to true (stored as false), and a playable civ with no tier and rating in
  `UI/SnowveDraftCivs.lua` (the lobby drafter's list) or a line there for no playable civ, and two different
  files with one name in the skin folders or game data (`<GameData>` XML, `.sql`) placed there
  (`check_skin_files`), a playable civ missing a row it needs to start (free Settler, Palace, free tech, leader and
  trait, city names, color, icon atlases: `check_civ_setup`), a building or unit class no `BuildingClasses` /
  `UnitClasses` row defines (`check_class_references`), an `IconAtlas` whose `PortraitIndex` is left at -1
  (`check_portrait_index`), and texts in a gameplay file (the game then refuses the whole file:
  `check_language_tables_in_gameplay_files`). `--self-test` runs its fixtures. Also wired in as a git pre-commit hook; run
  `sh tests/install-hooks.sh` after a fresh checkout or after editing the hook scripts.
  Note the hook parses all 900+ XML files, so a commit touching no XML is faster with
  `--no-verify`.
- **luacheck_blocks.py** -- Lua block-structure checker. There is no Lua interpreter in the
  usual editing environment, and naive "count `end` vs count `if`" heuristics produce false
  alarms on this codebase (table constructors closing with `end)`, `elseif`, `for ... do`).
  It strips comments and all string forms including `[==[long]==]` brackets, then walks the
  keyword stream against a real block stack.
- **lint_cpp.py** -- static checks for the DLL: undeclared identifiers, Read/Write
  serialization symmetry, bracket balance vs HEAD, line endings, and `CvX::Name(...)` calls
  to a private member from another class (C2248, the CvBarbarians::DoCampBuiltByPlayer build failure), and a Lua binding
  that reads an optional argument (`luaL_opt*`) after pushing its result (9.2.0's `Game.GetAvailable*Beliefs()`: with no
  argument, index 1 was the pushed table, so the pantheon popup errored). Preprocessor-aware:
  an undeclared identifier in live code is FAIL, the same inside a disabled `#ifdef` is WARN.
  It reads `_Defines.h` the way the compiler does (a `#define` inside
  `/* */` is off), evaluates `#if defined(A) || defined(B)`, and only counts declarations
  in live code, so a live use of a local declared only under an off flag is FAIL (the
  `bFromPlotIsWater` bug in 7cd1e8d2). It also FAILs an `#ifdef` on a project flag
  (`AUI_`, `NQ_`, `SNOWVE_`, ...) that no defines file mentions and `KNOWN_OFF_FLAGS` does
  not list -- add a deliberately-off flag there. The pre-commit hook runs it with
  `--staged`, which reports only findings on staged lines.
- **check_skipped_hooks.py** -- `SNOWVE_SKIP_UNLISTENED_LUA_HOOKS` compiles out GameEvent calls
  nothing listens to (each call releases the game core lock mid-function). Fails if any `.lua`
  file starts listening to one of them, since that listener would silently never run. Reads the
  skipped names from the guarded blocks in the DLL, so there is no list to keep in sync. Runs
  from the pre-commit hook whenever Lua or DLL source is staged.
- **unifdef.py** -- not a checker: rewrites DLL source with every feature-flag `#ifdef`
  resolved (dead branches deleted, always-on branches unwrapped), leaving `_DEBUG`/SDK/build
  conditions and any `--keep` flag alone. The DLL was cleaned with it in one pass, keeping only
  `SNOWVE_SENTRY_MONITORING` and `SNOWVE_SKIP_UNLISTENED_LUA_HOOKS` as switches; the old flags
  are listed in `_Defines.h`'s changelog. New fixes go in as plain code unless they really need a
  switch. Check a run by comparing `cl /EP` output of each .cpp before and after.

GitLab CI runs all four on every push that touches what they check (the `checks` job in
`.gitlab-ci.yml`); a failure there also stops the DLL build. Run them locally first anyway.

Each has a `--self-test` fixture per check. **A check that never fires is worse than no
check** -- it reads as coverage. Add a fixture whenever you add a check.

## DLL compile errors found by lint_cpp.py

- `CvPlayer::Read` used `nVersion`, declared nowhere in the source tree; the function
  declares `uiVersion` and uses `uiVersion >= N` in ten other guards. **Fixed.**
- `CvCityCitizens.cpp` (~line 3667) uses `bSpawnWithNoExpendedTrigger`, which is declared
  nowhere. This is **not** a compile error: its `#ifdef` flag
  (`AUI_DLLNETMESSAGEHANDLER_FIX_RESPAWN_PROPHET_IF_BEATEN_TO_LAST_RELIGION`) is `#define`d in
  `_Defines.h` only inside a `/* ... */` comment block, so it is never defined and the line is
  never compiled. Confirmed by a clean build of HEAD. An earlier version of this note called it
  a live hard error; that was wrong. Check for an enclosing `/* */` before trusting a
  `#define` in `_Defines.h`. lint_cpp.py now does this itself and reports it as a WARN.

## Declared but never defined: `CvPlot::getOwningCity` (link error)

`CvPlot.h` declares `CvCity* getOwningCity() const`, but stock Firaxis never defined it, so any
call compiles cleanly and then fails at link with LNK2001/LNK2019 "unresolved external symbol
CvPlot::getOwningCity". This has broken the build twice (b078593c Quebec borders, 4f21b4d7 the
Cabane's Lumbermill check). Pick the replacement by what "the tile's city" means:
`GetCityPurchaseID()` is the city that acquired the tile (founding, border growth, purchase; `-1` if none) and
stays put; `getWorkingCity()` is the city allowed to work it, nearest city by default, and moves when the player
hands the tile to an overlapping city. The Cabane used `getWorkingCity()` at first and could only be built by
whichever city the Lumbermill was assigned to; it now uses `GetCityPurchaseID()`.
More generally, when calling a CvPlot/CvCity/CvPlayer method you haven't used before, grep its
.cpp for the definition (`CvPlot::name(`), not just the header, before relying on it.

## Porting a Lua dummy building to the DLL: keep the table's semantics

A Lua effect that just sets a dummy building's count (`SetNumRealBuilding`) keeps the real effect
in that building's XML rows, so the port has to reproduce exactly what those rows do. Find every
table the building appears in and read each one's header, which can be hundreds of lines above
the row. Rows from different tables look the same (BuildingType / YieldType / Yield): in
`Building_YieldChanges` the Yield is a flat amount, in `Building_YieldModifiers` it is a percent
on the city's yield, and the `...Global` and per-resource tables apply elsewhere again. The
science penalty (cbbfde39) was ported as a flat -1 Science per extra city, when its row sat in
`Building_YieldModifiers` and meant -1%; it is now a modifier in
`CvCity::getBaseYieldRateModifier` with its own tooltip line. Write the unit (flat, %, per what)
in the define's XML comment and the function comment, and check the in-game tooltip number
against the old building's before calling the port done.

## DLL builds in CI (.gitlab-ci.yml)

When the pipeline is run by hand on `snowve-dev` (Build > Pipelines > Run pipeline, or `glab ci run -b snowve-dev`; a push runs only the `checks` job)
and finds that a commit changed `CvGameCoreDLL_Expansion2/` since the DLL was last rebuilt (`scripts/dll-stale.sh`; run it locally to ask the same: exit 0 stale, 1 up to date), GitLab CI
builds the DLL (`ci/dll-build.yml`, a child pipeline) on GitLab's hosted Windows runners (VC++ 2008 Express SP1 installed from the Internet Archive each run, then `vcbuild` on
the `.vcproj`, as Lekmod's CI does). The pipeline commits the new `CvGameCore_Expansion2.dll`/`.pdb` back
to `snowve-dev` as `recompile dll`. The PDB goes to Sentry only for released DLLs: the `upload-pdb` job
runs on pushes to `snowve`. So a DLL source change needs no
hand-built DLL in the same commit; run the pipeline, then pull before committing on top of it. The six SDK dependency folders
are committed in `CvGameCoreDLL_Expansion2/` (from Lekmod). Details: `docs/building-the-dll.md`, "CI pipeline".

## Maps: Weevee ships with the mod

`Maps/` holds Weevee Map (Standard) (Weevee v10.5), Weevee Map (Hoi) (Weevee 11.1.0) and Ocean WvE (v2.0, from
the 11.1.0 repo). All use the
shared `Snowve*W.lua` helpers (v10.5's); `SnowveWeeveeHoiW.lua` swaps in the functions 11.1.0 changed for Hoi and
Ocean WvE. Each
makes exactly the maps of the version it came from: when updating one, keep the others' behaviour unchanged.
The game doesn't list map scripts from our DLC folder (a `<MapDirectory>` in `MPModsPack.Civ5Pkg` and `MapScripts` rows in
Override XML were both tried and ignored), so the DLL copies `Maps\*.lua` into `Assets\Maps\Snowve\` from `DllMain`
(`SnowveSyncMapScripts`, `CvDllDatabaseUtility.cpp`); `xml.log` says what it did. That runs after each DLC activation's map scan, so
when the maps changed (the `maps=` part of `SNOWVE_PATCH_PARTS` differs from the saved `MapListHash`) or Weevee Map (Standard)
isn't listed, the front end reloads the DLC once to scan again, by turning one optional DLC off and on (a reload only runs when
the active DLC changes) (`SnowveRescanMapsIfStale`, `UI/MPGameDefaults.lua`). `UI/FrontEnd.lua` runs that
check before it queues the license screen (the game's own startup activation is earlier still), at most once per game launch
(`os.time() - os.clock()`, the game's start time, saved as `MapRescanLaunch`); during the reload the game's "Configuring Game Data" popup
says "Updating Snowve's maps" (`UI/ContentSwitch.lua`, `LuaEvents.SnowveContentSwitchMessage`).
Reset in the multiplayer lobby and in the single player setup (`UI/AdvancedSetup.lua`) apply the same defaults
(`ApplySnowveLobbyDefaults`, single player skips the game options it hides, such as the turn timer), and picking Weevee Map
(Standard) from another map applies its presets (`ApplySnowveMapPresetsOnPick`). The staging room's game options tab has
Reset to Defaults for the host (`SnowveResetOptionsButton` in the top bar, where the summary's title is on the players tab;
`ResetSnowveStagingRoomOptions`): the same defaults, but Weevee Map (Hoi) stays when it is the map, with its script's
own option defaults (Hoi has no presets). It can't call `PreGame.ResetGameOptions`, which clears every game option,
the civ drafter's `SNOWVEDRAFT_*`, the reload's `SNOWVERELOAD_*` and Pitboss among them; `ResetSnowveTableGameOptions`
sets each `GameOptions` row to its `Default` instead (read with `DB.Query`: some rows keep integers in that boolean
column), skips Pitboss and Lock Mods, and sets the row-less number boxes (Reset Turn limit, science cost cities, unit
cost) to -1, which every reader takes as unset. Players, civs, teams, the allowed DLC and the game's name stay. Each map's hover text is the `Description`
in its `GetMapScriptInfo`.
Layout, naming rules and the upstream update steps: `Maps/README.md`.

## Committing

- **Confirm the branch before you start.** `snowve-dev` unless the user has said otherwise
  for this piece of work; see Branches above.
- **Commit finished changes without waiting to be asked.** Once a change to the mod (XML,
  Lua, DLL, art, docs, these notes) is done and the relevant `tests/` checkers pass, commit
  it, following the rules below. Don't leave it in the working tree for a go-ahead. Leave
  out only what the user says not to commit, such as release notes drafts (`9.0.0.md` was
  kept out of the repo on request). Nothing is pushed: pushing is still the user's call.
- **One commit per change.** A fix, a feature, a doc update -- each lands on its own rather
  than batched with unrelated work, so a bad change can be reverted by itself and `git log`
  reads as a list of decisions.
- **Amend while iterating; don't stack fixes.** If what you have in hand corrects or
  continues a commit that is not yet on the remote, amend that commit instead of piling
  another on top. `git log --oneline @{u}..HEAD` (here, `origin/snowve-dev..HEAD`) lists what
  is still local and therefore safe to amend; anything already pushed gets a new commit.
  "Fix the icon size", "actually fix it" and "fix it properly" should have been one commit.
- **Put the work in the message.** The subject is the change in one line. The body says what
  was wrong, what was changed, and anything the next reader would otherwise have to
  rediscover: a value that was measured rather than guessed, a format constraint, a
  deliberate omission, a thing that was tried and did not work. Little else in this repo
  explains itself -- the XML is 300k lines of rows and the DLL is a 13MB fork -- so the
  commit message is where the reasoning lives.
- Every git call from the Linux mount needs `-c core.autocrlf=true` (see the next section),
  and each one leaves `.git/*.lock` and `.git/objects/tmp_obj_*` behind unless deletion has
  been granted for the folder. Clear them after committing, or the next git command -- yours
  or the user's -- fails with `File exists`.
- The Linux mount has no git identity, so `commit-tree` fails with "Author identity unknown".
  Commit as the repo owner by exporting `GIT_AUTHOR_NAME`/`GIT_COMMITTER_NAME` and
  `GIT_AUTHOR_EMAIL`/`GIT_COMMITTER_EMAIL` for that command; the owner's name and email are a
  local preference in `CLAUDE.local.md` (not committed), else ask. The `Co-Authored-By` trailer
  marks Claude's part.

## Don't panic at `git diff` through the Cowork Linux mount

`git diff` from the Linux mount reports whole-file rewrites (e.g. `Override/CIV5Buildings.xml`
showing ~64k insertions and ~64k deletions for a 50-line change). This is NOT corruption.
The working tree was checked out by Windows git with `core.autocrlf=true`, so the files on
disk are CRLF while the committed blobs are LF; the Linux-side git has `core.autocrlf` unset
and sees every line as changed.

Two consequences:
- Judge a change by `git diff --stat`'s *net* line count, not the raw churn.
- **Any git operation run from the Linux mount must pass `-c core.autocrlf=true`**, or it
  will commit CRLF blobs and rewrite line endings across every file it touches. Verified:
  with the flag, an untouched file diffs clean; without it, `UI/nukes.lua` shows 50/50.
- `git commit` there can also exceed the tool timeout while refreshing 900+ files. Committing
  an already-staged index via plumbing (`write-tree` / `commit-tree` / `update-ref`) avoids
  the working-tree refresh entirely.

## Game Variants

The Game Variants feature (lobby dropdown, enabled-variants panel, and all
`GAMEOPTION_VARIANT_*` implementations across XML, Lua and the DLL) lives on the
**`wve-variants`** branch, not here. It was developed on `snowve-dev` and then moved off;
the revert commit on this branch removes the code but the history is intact, so
`git log` still shows the original commits. See `docs/variants.md` on `wve-variants`
for the spec and `Claude.md` there for the implementation notes.

## Movement Outlines (unit flag rims)

The colored flag rim of your military units (pale green full movement, red moved, purple attacked, grey spent) is in
both copies of `UI/UnitFlagManager.lua`, and in `UI_bc1_xits`'s own `UnitFlagManager.lua` (Snowve's EUI copy shadows
it; keep the two in step). One setting, `UnitFlagRims` in "Enhanced User Interface Options",
`LuaEvents.EUI_MovementOutlinesChanged`: the edited `UI_bc1_xits` has a checkbox in Options > Interface and sets
`EUI.MovementOutlines` (`Core/EUI_utilities.lua`); otherwise (stock EUI or none) the map options checkbox
(`ShowUnitFlagRims`) is shown instead. Originals of the edited EUI files: `UI_bc1_xits/_snowve_backup`.

## Streamer panel (UI/MPTurnPanel.lua + .xml)

`UI/MPTurnPanel.*` overrides the base game's `Assets/UI/InGame/WorldView/MPTurnPanel`. The
turn timer is kept as-is; the turn queue (the row of civ icons at the bottom of the screen)
is replaced by the Streamer Panel: three lines showing the active player's policy branches
with pick counts ("Tradition 3, Liberty 2") and their beliefs by name. It is a port of the
ffa branch's panel (`Lua/tmp/ui/MiniMapPanel/MiniMapPanel.*.ignore` on `origin/ffa`), minus
the open/close button, with hover tooltips added (policy names, belief descriptions).
Shown or hidden by the "Streamer Panel" checkbox in the map options panel (`UI/MiniMapPanel.*`,
`LuaEvents.StreamerPanelToggled`), saved as `bEnabledStreamerPanel` in the `SnowveData` user data, on
unless switched off. It used to be an open/close button in the column beside the minimap.

- Counts only include policies that have a `PolicyBranchType`, so openers, finishers and
  every `POLICY_DUMMY_*` are not counted. Finishers are still named in the tooltip.
- It refreshes on `Events.SerialEventGameDataDirty`, which fires constantly, so
  `UpdateStreamerPanel` compares a signature of the text and only touches controls on a change.
- Turn status per player is still shown by the scoreboard (`UI/UI/MPList.lua`).
- Turn timer speed button (`TimerSpeedButton`): a plain `TextButton` (hover = `MouseOverStyle="SoftShadow"`) in the
  middle of the timer circle, the last child of `EndTurnTimerButton` so it draws on top and takes clicks before it.
  Hidden without a turn timer, or when the "Timer Speed Button" map option is off (`UI/MiniMapPanel.*`,
  `LuaEvents.TimerSpeedButtonToggled`, saved as `bEnabledTimerSpeedButton` in `SnowveData`, on unless switched off). The host
  clicks to cycle 1x, 1.5x, 2x, 4x, 8x, 16x; it is disabled for everyone else. The click is
  `Network.SendGiftUnit(-1, -9)`, applied on every client in `CvDllNetMessageHandler::ResponseGiftUnit`
  (like pause -7 and reset -1). `CvGame::doTurn` puts it back to 1x each turn. The DLL cannot tell who
  the host is, so only the UI enforces host-only. Needs a DLL rebuild.

## City spot marks (UI/SnowveSettlePlans.lua + .xml)

G on an empty tile under the mouse sets a city spot for you. For 5 seconds after each press (`ACTIVE_SECONDS`) the
mark is active and G steps it: for each living teammate (player ID order), then no mark. G on a stale mark of yours
removes it in one press, so clearing no longer means cycling through the team. The window is a local `os.clock()`
deadline (`ActiveUntil`), not sent, so marks from before a reload are stale. A press on a mark a teammate set clears
it; the next press starts your own cycle, so you are always the setter of a mark you cycle. The tooltip hint (`HINT_NEXT` / `HINT_CLEAR`) is
picked per viewer. The big civ symbol is the target; the setter's is drawn small (32px) in the bottom left
corner when it differs. The limit counts marks you set.
Ported from the skirm branch's `UI/InGame/SkirmSettlePlans.*`; the file header lists the message codes.

- Game state, saved with the game (CvGame save version 2): every change is `Network.SendGiftUnit( -1, code )`
  with `code = payload * 8 + op` >= 0 (set, remove, clear a player's, arrow add, arrow remove; a plot as its
  index), which `CvDllNetMessageHandler::ResponseGiftUnit` hands to `CvGame::DoSettlePlanMessage` on every
  client. Every client keeps every team's marks, so the host's save (what a multiplayer reload loads) has them
  all; Lua only gets its own team's (`Game.GetSettlePlanMarks` / `GetSettlePlanArrows`). Your own presses show at
  once; `SyncFromGame` redraws from the game when `Game.GetSettlePlanVersion` changes, but only once
  `Game.GetSettlePlanMessagesFrom(you)` has caught up with what this machine sent, so quick presses don't
  flicker. A team's marks within 2 tiles of a city it founds or takes go (`ClearSettlePlanMarksNear`, from
  `CvCity::init`); a Reset Turn that unfounds the city doesn't bring them back. The DLL takes a positive unit ID
  with no minor civ as a mark message: a real gift always names a minor civ, and the old DLL would have read
  player -1, so the Lua sends nothing without `Game.GetSettlePlanVersion`.
- Up to 9.2.x marks were team chat lines ending in a `{SKP...}` code and were lost on reload. The chat panel
  still hides such lines: `UI/DiploCorner.lua` is a copy of the BNW file (EUI ships only `DiploCorner.xml` and
  uses the BNW Lua) whose `OnChat` returns early for lines containing `{SKP`. If EUI or BNW ever change
  `DiploCorner.lua`, re-copy it and redo that one edit.
- Limits: 40 marks and 4 arrows per player, arrows at most 10 tiles, checked by the UI before sending and again by
  the DLL (`SETTLE_PLAN_MAX_*` in `CvGame.cpp`, kept equal to the Lua's).
- Arrows: hold G, drag, release on another tile. Built from dots in world space (`GetArrowDots`): a shaft every
  1/5 hex (`ARROW_DOTS_PER_HEX`) and a triangle head filled with denser dots, so the head lines up with the shaft under the tilted
  camera (a rotated head texture would not: the UI cannot rotate images and the screen angle is not the world
  angle). Each dot is a dark disc (`ArrowShadowStore`) under a player-colored one (`ArrowFillStore`), both
  inside `MarkStore` so they hide with it and draw under the mark icons. Texture `UI/Art/SnowveArrowDot.dds`
  (64x32, DC45-style header; discs of radius 5.6 and 8 px in 20x20 cells, redrawn 20% smaller from 7 and 10). Drawn
  arrows at alpha 0.7 (`ARROW_ALPHA`), the preview at 0.45. About 35 dots (70 anchors) for a 4-hex arrow, pooled and reused; 4 arrows per
  player, at most 10 tiles long (`MAX_ARROW_TILES`, `Map.PlotDistance`; the DLL drops longer ones). A tap (release on the press tile) on an arrow end clears the arrows ending there and that tile's mark;
  elsewhere it steps the mark cycle.
- Player Indicators panel: top left (`SpotPanel` in `SnowveSettlePlans.xml`), a header row (title, then
  column icons from `UI/Art/SnowvePanelIcons.dds`, 256x32: city spot at 0,0, arrow at 32,0, eye at 64,0, X at 96,0,
  city spot for a player (the hex with a person) at 128,0) and one
  row per player of the team (you first, then living teammates, then anyone else who still has marks or arrows,
  or marks targeting them)
  with a count of city spots they set, a count of city spots marked for them (the mark's target, whoever set it,
  `CountMarksFor`), an arrow count, an X button that clears all of
  that player's marks for the team (op 2), and an eye that hides that player's marks and arrows on your own
  screen only (`tHiddenSetters`; nothing sent, not saved). The eye and X are drawn white with a dark outline and
  tinted from Lua with `SetColor`: eye white shown, grey hidden; X grey (and disabled) with nothing to clear. G treats a hidden mark or arrow end as an empty tile. Rows are built once per player and only hidden, never
  destroyed, because Clear rebuilds the panel from inside its own click callback. Toggled by the "Player
  Indicators panel" checkbox in the map options panel (`UI/MiniMapPanel.*`, `LuaEvents.SnowveSettlePlanPanelToggled`;
  a sixth button in the minimap column stuck out above the minimap with the turn timer on), saved as
  `bEnabledSettlePlanPanel` in the `SnowveData` user data, on unless switched off. Shift+G flips the same setting
  ("Player Indicators Panel", `SNOWVE_PLAYER_INDICATOR_PANEL` in the hotkey manager's Snowve category; handled in
  `SnowveSettlePlans`' input handler before the Player Indicator key, once per press), and the checkbox follows the
  event. Hidden with no marks and in the city screen.
- Highlights: two styles in `UI/Highlights.xml`: `SnowveSettlePlan` (HexContour, width .35, gold
  231,213,0 = COLOR_YIELD_GOLD) and `SnowveSettlePlanFill` (FilledHex, white at alpha 26 = ~10%). That file is
  a copy of EUI's `Core/Highlights.xml` (from `UI_bc1_xits`, a superset of the base game's) plus those styles;
  Snowve's package priority 300 beats EUI's 250 (the same reason the `UI/MiniMapPanel.*` override works), so
  it replaces EUI's file. Re-copy it if EUI changes its Highlights.xml.
  **Set colors and opacity in the style, not in Lua**: tested in game, a FilledHex style is drawn in its own
  color and the color/alpha passed to `SerialEventHexHighlight` is ignored (alpha 0.10 from Lua on an opaque
  white style gave solid white tiles; the stock black `SampleFilledHex` darkened them). EUI passes `nil`
  for its fills for the same reason. Never use the `""` style: InGame.lua/WorldView.lua clear it.
- Key: plain G by default (skirm uses Ctrl+K). Every other letter already has a default action, and no action uses G
  with any modifier (`Override/CIV5Controls.xml`). G used to toggle the hex grid (hard-coded in `UI/InGame.lua`);
  that is now Ctrl+G. Players can rebind it as "Player Indicator" in the hotkey manager: `UI/SnowveHotkeys.lua` has a
  Lua-only "Snowve" category (`CUSTOM_CAT`, `g_CustomActions`) that the DLL never sees. Its bindings are saved like the
  others (`hk_Snowve_<Type>`) and sent as `LuaEvents.SnowveCustomHotkeyChanged( Type, VK code or nil, ctrl, alt,
  shift, display text )` on load, on rebind, and on `LuaEvents.SnowveHotkeysRequestCustom`, which this context sends
  when it loads (either context can load first). Only that key with exactly its modifiers counts; bound to a key a
  game action also uses, this context still gets it first (the hotkey manager warns before binding a key another
  action has: `FindClashes`, `ClashPopup`). The texts that name the key take it as a parameter
  (`{1_Key}`/`{2_Key}`). Another Lua-read key goes in `g_CustomActions` the same way.
- Text keys `TXT_KEY_SNOWVE_SETTLE_PLAN_*` in `Override/CIV5Units_Mongol.xml`.
- Layer: loaded from `UI/InGame.xml` (copy of the BNW file; EUI ships none) inside `WorldViewControls`, right
  after `ResourceIconManager`, so marks draw over yield/resource icons and under unit flags, city banners,
  panels, chat and popups, and hide with the world view (e.g. diplomacy leader screens). `LoadNewContext` from
  `InGame.lua` would make it the last child of InGame, drawn over every panel. Draw order is child order.
  The Player Indicators panel can't stay at that layer (unit flags and city banners drew over it), so `MovePanelUp`
  `ChangeParent`s `SpotPanel` into the `SnowvePanels` container that `UI/InGame.xml` declares right before
  WorldView: over flags and banners, under WorldView's panels (unit list, research, great people and the other info
  corner lists, chat), popups and the top bar. It used to be right after WorldView, over those panels; players asked
  for it under them. The container is declared after this context,
  so the lookup runs on first use (RefreshPanel, SequenceGameInitComplete), not while the file loads.

## Chump Check (UI/SnowveChumpCheck.*, CvGame::handleAction)

A per-player checkbox in the map options panel (`UI/MiniMapPanel.*`, saved as `bEnabledChumpCheck` in `SnowveData`,
off unless ticked): asks before founding a city on a tile with none of the team's city spot marks (any setter, any
target; marks hidden with the Player Indicators eye count too), or while the player has the Culture for a policy
(`getNextPolicyCost() <= getJONSCulture()` and `GetNumPoliciesCanBeAdopted() > 0`, as the "enough Culture" notification;
not before the first city), since a new city raises the policy's cost. The question gives each reason that applies
(`TXT_KEY_SNOWVE_CHUMP_CHECK_POLICY`, then the mark text with how far the nearest mark is).

- **Caught in the DLL, not the UI**, so B, a rebound key and the button of either unit panel all go through it:
  `CvGame::handleAction`'s `MISSION_FOUND` branch (where the base game already asks before founding on an antiquity
  site) holds the order while `s_bChumpCheck` is on and either reason applies, and
  calls `GameEvents.SnowveChumpCheck( iAction, iX, iY, bNoMark, bPolicy )` (`LuaSupport::CallHook`). handleAction runs only for this
  player's own input, before anything is sent, so the flag is a plain static (`CvGame::SetChumpCheck`, Lua
  `Game.SetChumpCheck`; cleared in `uninit`), never saved or sent, and can differ between clients.
- `UI/SnowveChumpCheck` (loaded from `UI/InGame.xml` after SnowveReload) sets the flag on load and on
  `LuaEvents.SnowveChumpCheckToggled`, and shows the modal question. Yes (or Enter) turns the flag off for one
  `Game.HandleAction( iAction )`, so the order goes through unchecked and then gets the antiquity site question if it
  applies; No, Esc or `ActivePlayerTurnEnd` drops it.
- Texts `TXT_KEY_SNOWVE_CHUMP_CHECK_*` in `Override/CIV5Units_Mongol.xml`. Needs a DLL rebuild; with an older DLL
  (no `Game.SetChumpCheck`) the checkbox does nothing.

## Las Vegas' roll: where players see it (UI/SnowveVegasRollText.lua)

What Las Vegas rolled (its UA and two of a UU, UB and UI; mirrored by slot pair, see below) is listed
in two places, both from `SnowveGetVegasRolledLines( pPlayer )` in `UI/SnowveVegasRollText.lua` (an include):
the game menu's civ icon tooltip (`GetTraitToolTip` in `UI/GameMenu.lua`, your own civ only), and a notification on
turn 0 for every player (`UI/SnowveVegasRoll.lua`, a Lua-only context loaded from `UI/InGame.lua` after RevealOptions).
The notification is sent like the old luxury count: on `Events.SequenceGameInitComplete`, while
`Game.GetElapsedGameTurns()` is 0, every client adds the same `NOTIFICATION_GENERIC` to every living major civ. It
lists each different roll once, under the Las Vegas players who have it.

**Mirrored by slot pair** (`CvPlayerTraits::ApplyRandomUATrait`, `GetRandomUAMirrorPartner`): players 0 and 1, 2 and
3 ... (lobby slots 1 and 2, 3 and 4 ...: the default teams' pairs) share a roll when both are Las Vegas: the lower ID
rolls, the other copies it. Every other Las Vegas player rolls its own, so two pairs usually differ. Players are
initialised in ID order, so the rolls use the same random numbers in the same order on every client. Nothing without a Las Vegas or with a DLL older than it. Texts
`TXT_KEY_VEGAS_ROLLED_*` and `TXT_KEY_SNOWVE_VEGAS_ROLL_*` in `Override/CIV5Units_Mongol.xml`.

9.3.4 showed it as a modal popup with its own XML context in `UI/InGame.xml` instead. With plain EUI (`UI_bc1`, not
xits) the game then never ran most of EUI's in-game panels (no "Loading EUI ..." lines in Lua.log after the top
panel's, no error either), so there was no HUD at all: confirmed, taking that one context out brought it back; with xits it once crashed in the EXE while building the in-game contexts
(`CivilizationV.exe+0x2c9428`, a garbage child pointer). Don't add XML contexts to `UI/InGame.xml` without testing
with both EUI builds and without EUI.

## Reset Turn button (CvTurnReset.cpp, UI/MiniMapPanel.lua)

The top button of the minimap column undoes the player's turn: units back where they started it (tile, moves,
embarked state, orders cleared), units deleted this turn rebuilt, cities founded this turn destroyed and their
settler rebuilt, tile work and chops taken back, deals made this turn broken on both sides. Never while at war with a civ or city-state (barbarians
don't count), whatever the lobby set; otherwise as often as the player likes, up to a turn the host picks.

- **Lobby option:** "Reset Turn until turn [50]", a checkbox with a number box beside Hide Enemy Scores, built the
  same way (`MPGameOptions.lua`, `RefreshResetTurnOption`). The checkbox is `GAMEOPTION_RESET_TURN_BUTTON`
  (GameOptions row ID 55, Default on, kept out of the generic checkbox list); the number is the integer option
  `GAMEOPTION_RESET_TURN_LIMIT` (no row; elapsed turns, 0 = the first turn only). The DLL reads them through
  `CvGame::IsTurnResetOption` / `GetTurnResetLastTurnOption` (cached, 50 if unset); Lua through
  `Game.GetTurnResetLastTurn()` (-1 when off). The button is hidden when off or past the turn (blockers 8 and 1).
  The lobby summary and the in-game options list show "Reset Turn: until turn N". Gold spent elsewhere, production, research and promotions stay. The file header of
`CvTurnReset.cpp` lists every recording hook; the state is per game turn and saved with the player (version 21).

- **Why "everything while the turn is active" is safe to undo:** for humans, queued multi-turn orders (ongoing
  builds, long moves) only run in `CvGame::updateMoves` once the player has ended the turn, when the reset is no
  longer available. So all tile work recorded while the turn is active came from this turn's orders.
- **Moves:** `CvUnit::move` records each unit before its first step (before moves are spent or it (dis)embarks).
  Swaps and automated moves go through `move()`; units the game moves itself through `setXY` are not recorded.
- **Founding** (`CvUnit::found`): the founding unit's type, unit AI, XP, level, damage, name and promotions are
  saved so it can be rebuilt; this covers every unique settler, the Conquistador (`FoundAbroad`) and the Dalai
  Lama, since the DLL has no per-unit founding code. Tiles within 5 are recorded before and only those the
  founding changed are kept (its own claims, Colonialism/trait claims, New Zealand's Lua claims, Nubia's iron on
  the capital tile, the city tile's feature/improvement/dig site). Player counters it moves are kept as deltas:
  cities founded, first city, the "free X in your first N cities" counts, Great General/Admiral totals. Units
  created during the founding are removed on reset: Honor's opener gives each city founded by turn 80 a building
  with a free Great General (`UI/Exploration1_Colonialism.lua`), which would otherwise repeat on every re-found.
  The city is taken off the map with `RemoveTurnResetCityVisuals` before `CvCity::kill`: kill() alone removes it
  from the game but never tells the engine, so screens kept drawing its model and banner (`CvPlayer::disband` sends
  the same `GameplayCityDestroyed`).
  Buying a unit or building in the new city (gold or faith) blocks the reset (`TURN_RESET_CITY_PURCHASE`); a tile
  bought there is undone like any other (below).
- **Tile work** (`CvUnit::build`): progress goes on the tile when the order is given, so the tile (improvement,
  pillage state, road, feature, resource, all build progress) is recorded first; chop production/food
  (`CvPlot::changeBuildProgress`), build gold (`CvUnitMission`) and the improvements-built count are taken back.
  A Work Boat used up by its build is rebuilt. Not undoable, so the unit just stays put with its moves spent:
  Great People, Archaeologists, and improvements that prompt for archaeology, become a barbarian camp (Han Border
  Tribe) or culture-bomb. Akkad's Great General points from `BuildFinished` are not taken back.
- **Trade routes** (`CvUnit::makeTradeRoute`): the caravan/cargo ship is recorded as used up and the route's ID
  (`CvGameTrade::m_iNextID - 1`) kept in `m_aiTurnResetTradeRoutes` (saved with the player). The reset runs
  `CvGameTrade::EmptyTradeRoute` first (a route can start in a city founded this turn) and rebuilds the unit unsent.
  Route yields and city-state route quests only happen in turn processing, so nothing else needs undoing. Moving a
  trade unit to a new home city (`changeTradeUnitHomeCity`, a `setXY` teleport) records its start of turn too.
- **Units deleted** (`COMMAND_DELETE` in `CvUnit::doCommand` -> `BeginTurnResetScrap`, `scrap()`,
  `EndTurnResetScrap`): recorded as used up and rebuilt where they started the turn, like a founding settler. Only the
  player's own Delete command: `scrap()` itself is also the AI's and the bankruptcy disband's. A religious unit keeps
  its religion, strength and spreads left (`iReligion`/`iReligiousStrength`/`iSpreadsLeft`, saved from CvPlayer
  version 24: `initUnit` would give it the religion of the city it stands in). Cargo that dies with its transport is
  rebuilt too, on the transport's start tile after it, so it loads again. A Great Person deleted doesn't count as used
  up (`s_iTurnResetScrapDepth` skips `RecordTurnResetUnitKilled`). A unit the founding of a city created this turn
  (Honor's Great General) isn't rebuilt, since the reset removes it anyway. The scrap gold (own land only) goes into
  `m_iTurnResetGold` as a negative amount and is taken back; if that would leave the player in debt, because the
  gold went on something the reset keeps (a purchase in an older city, an upgrade), the reset is refused
  (`TURN_RESET_GOLD_SPENT`).
- **Deals** (`CvGameDeals::DoCancelTurnResetDeals`): every deal the player made this game turn, either side.
  Lasting items end as on cancellation; lump-sum gold, the deal's gold costs, embassies and friendship are
  handed back. A deal with a city, peace, third-party war/peace or votes blocks the reset (`TURN_RESET_DEAL_LOCKED`).
- **Tiles bought with gold** (`CvCity::BuyPlot` -> `RecordTurnResetPlotBuy`, before `DoAcquirePlot`): the tile is
  recorded with `bRestoreOwner` so it goes back to its old owner, and `m_aiTurnResetPlotBuys` keeps (city ID, gold)
  pairs (saved with the player). The reset refunds the gold and takes back `NumPlotsBought` (it raises the price of
  every later tile), `GoldSpentBuys` (replay graph) and the city's Quebec gold-invested count
  (`CvCity::UndoGoldSpentTraitYields`, the exact inverse of `DoGoldSpentTraitYields`: total = payouts * 100 + counter),
  updates each city's cheapest next tile, and fires
  `CityBoughtPlot` again for each city that bought: Finland's allied-neighbour bonus recounts from the city's tiles,
  and its `PlayerDoTurn` recount only comes after cities are processed. So **`CityBoughtPlot` listeners must
  recount, not grant something per purchase.** Unit and building purchases are not undone.
- **Button off with less than 20 s on the turn timer** (`UI/MiniMapPanel.lua`, `IsTurnResetTimeLow`, reason
  `TXT_KEY_SNOWVE_TURN_RESET_TIME_LOW`, rechecked twice a second): the confirmation needs up to 15 s. Lua only, via
  `Game.GetTurnTimerSecondsLeft()` (-1 when no timer runs: option off, paused, first turn), never a DLL blocker: each
  machine's clock differs, so a time rule in `DoTurnReset` would apply on some clients and not others.
- **Refused** when a tile a unit started on now holds another player's unit or city, teammates included
  (`TURN_RESET_TILE_TAKEN`): one unit per tile counts every other civ's unit, so a teammate who moved onto the tile
  (for one, with a unit we gifted them) would otherwise end up stacked with ours.
- **Refused** once the player has pressed End Turn in a network game (`gDLL->HasReceivedTurnComplete`,
  `TURN_RESET_TURN_OVER`; cancelling End Turn allows it again). Otherwise a reset sent then could reach some clients
  before the turn rolls and others after, and be applied on only some. `UI/MiniMapPanel.lua` refreshes the button on
  `Events.RemotePlayerTurnEnd`, which fires for any player's End Turn, ours included.
- **Refused** for the rest of the turn once a unit spreads a religion (Missionary, Great Prophet) or removes heresy
  (Inquisitor): `CvUnit::DoSpreadReligion` / `DoRemoveHeresy` -> `RecordTurnResetReligiousAction` sets
  `m_bTurnResetReligionUsed` (`TURN_RESET_RELIGION`, saved with the player). Undoing a spread would need the city's
  religion state put back, which also erases another player's spread there this turn, plus the conversion's
  payouts (adoption gold, Croatia's Cathedral, science per other-religion follower); deliberately not done.
- **Refused** for the rest of the turn after killing a barbarian unit (`CvUnit::kill` with a non-barbarian killer;
  lethal damage passes the killer) or clearing a barbarian camp (`CvUnit::setXY`): `RecordTurnResetBarbarians` sets
  `m_bTurnResetBarbarians` (`TURN_RESET_BARBARIANS`, saved with the player; humans only). Kill rewards and camp gold
  stay, and the unit getting its tile and moves back could collect more. Barbarians only come from Han (see "How
  snowve games are set up"); ruins, city-state contact and exploration need no block for the same reason.
- **Refused** for the rest of the turn once the team gains a technology during it (a policy's free tech, a teammate's
  action): `CvTeam::setHasTech` -> `RecordTurnResetTech` for each human on the team sets `m_bTurnResetTech`
  (`TURN_RESET_TECH`, saved). Research finishing in turn-start processing doesn't count: `CvPlayer::setTurnActive`
  wraps `doTurn`/`doTurnUnits` in `Begin/EndTurnResetTurnProcessing` (a static depth, not saved), since there the
  turn is already active with the new turn number, and players are activated one by one (a teammate's research
  would otherwise block a player already active).
- **Refused** for the rest of the turn once a Great Person is used up (planted, bulbed, trade mission, golden age,
  religion or gifted; not deleted, see above): `CvUnit::kill` -> `RecordTurnResetUnitKilled` sets `m_bTurnResetGreatPersonUsed`
  (`TURN_RESET_GREAT_PERSON`, saved with the player). A Prophet spreading with charges left isn't used up.
- Network, confirmed before applying: `Network.SendGiftUnit( -1, -1000 - Player:GetTurnResetFingerprint() )` (codes
  from `CvPlayer::TURN_RESET_MESSAGE_BASE` down) is only a request. The fingerprint hashes whether the reset is
  allowed, the turn's whole record (units, tiles, cities, chops, created units, trade routes, gold) and the deals it
  would cancel. `OnTurnResetRequest` runs on every client: it marks the reset pending (per-client static state, not
  saved), the requester's client notes every other alive, human, connected major civ, and each of those clients
  answers `TURN_RESET_REPLY_MESSAGE_BASE` (-100) `- (requester * 2 + mismatch)`. The requester's client sends
  `TURN_RESET_COMMIT_MESSAGE` (-20) once all matched, `TURN_RESET_CANCEL_MISMATCH_MESSAGE` (-21) at the first
  mismatch, and its `UI/SnowveTurnResetLock.lua` sends `TURN_RESET_CANCEL_TIMEOUT_MESSAGE` (-22) after 15 s without
  every answer. Only that one client decides, so every client applies the reset or none does. Not a network game, or
  nobody to ask: COMMIT at once. Meanwhile every client shows "<Player> is resetting their turn" and takes all input
  (`UIManager:PushModal`, let go after 30 s whatever happens); screen only, since refusing moves in the DLL would
  desync (a move can reach one client inside the window, another outside). At COMMIT each client checks its
  fingerprint again (a move sent just before the lock can land in between) and sends
  `TXT_KEY_SNOWVE_TURN_RESET_MISMATCH` to chat if it changed, but still applies. Cancels post
  `TXT_KEY_SNOWVE_TURN_RESET_CANCELLED_MISMATCH` / `_TIMEOUT`. `OnTurnResetCommit` runs `DoTurnReset`, which checks
  `GetTurnResetBlocker` again (`Player:GetTurnResetBlocker()` in Lua for the tooltip) and posts
  `TXT_KEY_SNOWVE_TURN_RESET_DONE` ("<Player> reset their turn (N this game).") to everyone, like a timer reset.
- **One request at a time.** Clicks made before the first request comes back used to queue up in the network
  stream, each starting the replies over; players reported it crashing the game. The button now stays off from
  the click until the request has been seen pending and settled, or 10 s pass without it arriving
  (`g_bTurnResetSent` in `UI/MiniMapPanel.lua`). `OnTurnResetRequest` drops, on every client alike, a request that
  arrives while that player's is pending, and one repeating the fingerprint of the reset just applied that game
  turn (sent before it, delivered after).
- Replay graph "Actions Reset" (`REPLAYDATASET_ACTIONRESETS`, ID 111, ungrouped like the timer's "Turn Resets"):
  `m_iActionResetCount`, counted in `DoTurnReset` on every client and saved with the turn reset state.
- Icon `UI/Art/DC45_SnowveTurnReset.dds` (undo arrow, DC45 layout as below). Its disc was rebuilt from the three
  other Snowve DC45 icons: pixels where they agree are kept, pixels where they disagree (glyphs) are filled in
  from their neighbours. A plain per-pixel median left bits of the other glyphs, which overlap in the middle.

## Trade route length (CvGameTrade::GetTradeRouteDurationTurns, CvTradeClasses.cpp)

Every trade route lasts a set number of turns whatever its length, by the sender's era when it is sent
(`GetCurrentEra`, read once, so the route keeps it after an era change): the `TRADE_ROUTE_DURATION_QUICK_<era Type>`
define (`Override/GlobalDefines.xml`; 25/21/17/13/10/8/8/8 from Ancient to Future), falling back to
`TRADE_ROUTE_DURATION_QUICK` (25), on Quick; other speeds scaled by CulturePercent against Quick's
(`CvGlobals::getTradeRouteDurationQuickForEra`). `GetTradeRoutesToYou`'s TurnsLeft had the stock sign bug (negative,
so the screen left it blank); it now matches `GetTradeRoutes`. New routes get
`m_iCircuitsToComplete = INT_MAX` and `CvPlayerTrade::MoveUnits` ends every route once the game turn reaches
`m_iTurnRouteComplete` (which the UI's turns-left also reads); the unit loops until then. The base game ran a whole
number of round trips (at least 2), so routes lasted 13 to 59 turns on Quick.

## Unit Cost (GAMEOPTION_UNIT_COST_PERCENT, CvGame::GetUnitCostPercentOption)

A number box "Unit Cost [110] %" in the lobby's Rules section, under the science cost (`MPGameOptions.lua`,
`OnUnitCostPercentEditBoxChange`; `StagingRoom.xml` and `MPGameSetupScreen.xml`). An integer option with no
`GameOptions` row: unset (or 0) it is 110 in the DLL and in Lua (`DEFAULT_UNIT_COST_PERCENT`). The lobby summary
always lists it. `CvPlayer::getProductionNeeded(UnitTypes)` multiplies every military unit's cost by it (melee or ranged
strength above 0, or a nuke, and not of the Settler, Worker or Work Boat class, so Pioneers, Imprenditore and Nelayan
keep their cost like the other civilians), right after `UNIT_PRODUCTION_PERCENT`, so everything built on that function follows: city production, gold purchases priced
from Production, upgrade costs, the Civilopedia and tooltips. Units with a fixed `GoldPurchaseCost` don't
change (there are no Faith purchases in this mod). Unit costs written in `docs/` and in texts are the XML values, before this percentage.

## Deals End After Turn Processing (GAMEOPTION_DEALS_END_AFTER_TURN, CvGame::DoDealsTurn)

Advanced lobby checkbox, off by default (`GameOptions` ID 56; the generic checkbox list shows it). Off: deals end in
`CvGame::doTurn` at the end of their last turn, before the next turn's `CvPlayer::doTurn` (city food/production), so
that processing already lacks the luxuries. On: `CvGame::updateMoves` ends them in its once-per-turn
`activatePlayers` step, after every AI's and simultaneous human's `doTurn` for the deal's last turn: cities still
process with the deal, and the player sees it gone during that turn with time to replace it. Same number of turn
processings either way. `DoDealsTurn` runs `CvGameDeals::DoTurn` at most once per game turn (`m_iDealsTurnDone`,
saved), and `doTurn` always calls it too as a fallback. Sequential-turn players who haven't started yet are
processed after, as without the option.

## Trade Routes End After Turn Processing (GAMEOPTION_TRADE_ROUTES_END_AFTER_TURN)

Advanced lobby checkbox, off by default (`GameOptions` ID 57). Off: `CvPlayerTrade::MoveUnits`, early in the origin
player's `CvPlayer::doTurn`, ends routes whose `m_iTurnRouteComplete` has come (`CvPlayerTrade::ExpireRoutes`), so
that turn's city processing (and the destination's, if it runs later) is without them. On: `MoveUnits` only moves
the units, and `CvGame::updateMoves`' once-per-turn `activatePlayers` step (next to the deals option) calls
`ExpireRoutes` for every major civ after all players' processing: one more turn of route yields than off (25
processings for a 25-turn route instead of 24). `ExpireRoutes` only ends routes still there, so a rerun after a
load is harmless.

## Trade route Auto-resend (CvPlayerTrade, UI/ChooseInternationalTradeRoutePopup.*)

The trade route popup's confirmation has an Auto-resend box (from the skirm branch's popup; off each time it opens).
`UI/ChooseInternationalTradeRoutePopup.*` is a copy of BNW's (EUI ships none). Ticked, the mission goes out with
`SNOWVE_MISSION_FLAG_TRADE_ROUTE_AUTO_RESEND` (`1 << 24`, `CvTradeClasses.h`; the Lua has the number 16777216, keep
them in step) in `Game.SelectionListGameNetMessage`'s iFlags, which reach `CvUnitMission`'s ESTABLISH_TRADE_ROUTE
branch on every client. `CvUnit::makeTradeRoute(..., bAutoResend)` then calls
`CvPlayerTrade::SetTradeRouteAutoResend` for every route made, so the latest send of a route (origin, destination,
domain, type) decides whether it repeats. `ExpireRoutes`, after it rebuilds the unit at home, calls
`makeTradeRoute(..., true)` on it for a marked route: game logic, the same on every client, not a pushed mission.
If the route can't be made (war with the destination's owner, which declaring war has usually already ended the
route over; range; the destination gone) the unit waits for orders and the mark stays until the
route is next sent. `ClearAllCityTradeRoutes` (a city changing hands) drops every player's marks from or to that
city. Saved in `CvPlayerTrade` version 3. Reset Turn treats the resend like a route sent by hand (the makeTradeRoute
path records it): a reset that turn cancels it and gives the unit back unsent. Skirm's own version pushed a mission
from its expiry code with a flag the Lua read from a `SkirmishTradeRoute` table that nothing defines, so its box
likely never did anything; this one doesn't share that code.

## Turn timer paused when a network game is loaded from a save (gift unit -11)

The host's `UI/MiniMapPanel.lua`, once on `Events.LoadScreenClose`, sends `Network.SendGiftUnit( -1, -11 )` when the
game is a network one loaded from a save (`UI:IsLoadedGame()`) with the turn timer on and not already paused.
`CvDllNetMessageHandler::ResponseGiftUnit` pauses the timer on every client like -7 does, but counts toward nobody's
Turn Pauses graph, and posts `TXT_KEY_SNOWVE_TURN_TIMER_PAUSED_ON_LOAD`. The usual pause button unpauses. Main use:
reloading a game to look at the graphs without the clock running out; also after a crash. Only the host sends it,
so every client pauses at the same point in the message stream, and a player rejoining later sends nothing.

## Turn timer paused while a player is disconnected (gift unit -200 - p / -300 - p)

`UI/MiniMapPanel.lua`: when a civ's player disconnects (`Events.MultiplayerGamePlayerDisconnected`; not observers,
dead civs or kicks), the lowest-ID player still connected sends `Network.SendGiftUnit( -1, -200 - p )`; every client
remembers p, and once p is connected and done hot joining (`MultiplayerGamePlayerUpdated` / `MultiplayerHotJoinCompleted`)
the same rule sends `-300 - p`. The lowest-ID sender, not the host, so the host leaving needs no migration handling.
`CvDllNetMessageHandler::ResponseGiftUnit` pauses the timer unless it is already paused by hand, records p in
`CvGame::m_iDisconnectPauseMask`, and unpauses once the mask empties. A manual pause/unpause (-7), a timer reset and a new
turn (`resetTurnTimer`) clear the mask, so a reconnect then changes nothing: the timer is only unpaused if the pause
is still the disconnect's. Repeats are ignored (bit already set / not set). Not saved; Pitboss skips it. Counts toward
nobody's Turn Pauses. Text `TXT_KEY_SNOWVE_TURN_TIMER_PAUSED_DISCONNECT` / `_RESUMED_RECONNECT`.

## Replay graph "Time with Turn Ended" (REPLAYDATASET_TURNENDEDTIME, ID 120)

Seconds each human civ's turn sat ended while another human was still playing, as a running total over the game;
network games only, ungrouped. `CvGame::UpdateTurnEndedTime` (each `CvGame::update`) adds the wall-clock time since
its last call, at most 10 s a call, to `CvPlayer::m_iTurnEndedMs` for every alive human civ with
`gDLL->HasReceivedTurnComplete` (the scoreboard's check mark), as long as at least one is still playing: once all are
done the turn is processing and counts for nobody. Paused time counts. Zeroed when the game turn changes.
`GatherPerTurnReplayStats` records the last recorded value (an earlier turn if the civ was the AI's meanwhile) plus
this turn's seconds, so a loaded game goes on from the graph without saving anything else. Each machine measures
its own clock, so clients' values can differ by a fraction of a second a turn; nothing but the graph reads it.

## Reload from Autosave, Save and Reload (UI/SnowveReload.*, UI/SnowveReloadUtils.lua)

The host's "Reload from Autosave" (a text button in the map options panel, network games only, not hot seat or
Pitboss) does a manual reload for everyone: back to the main menu, the host hosts the `AutoSave_Post_` multiplayer
autosave of the previous turn (`Game.GetGameTurn() - 1`), everyone joins, staging room. For undoing what Reset Turn
can't (a policy, a city that starved in turn processing). Loading a save in place isn't possible: only the EXE loads,
and in multiplayer only on a launch from the staging room. No DLL code.

- In game (`UI/SnowveReload.lua`, loaded from `UI/InGame.xml` after SnowveTurnResetLock): a confirmation names the
  save and its turn (`PreGame.GetFileHeader`). On Reload the host sends `{SNR=<token>}` as chat to everyone
  (`UI/DiploCorner.lua` hides `{SNR` lines), and leaves half a second later (time for the line to go out) without
  waiting for the others; the engine may migrate the host among them meanwhile, which doesn't matter, as they leave
  too. A client that gets the line from `Matchmaking.GetHostID()` (a player ID in game, as `UI/UI/MPList.lua` uses
  it) leaves at once. Both leave with `Events.ExitToMainMenu()`.
- Carried to the front end in this machine's `SnowveData` user data, numbers only (`SnowveReload_SetPending`): role,
  token, time, internet or LAN. It expires after 300 s and is cleared once acted on, so the front end does nothing
  unless a reload is under way.
- Front end: `UI/MainMenu.lua`'s `RestoreUI "MainMenu"` (after `Modding.ActivateDLC`) runs `SnowveReload_Continue` in
  a `pcall`. The host re-finds the `AutoSave_Post_` of the pending turn and hosts it as `LoadMenu.lua` does
  (`SetLoadFileName`, `SetWorldSize`, `HostInternetGame`/`HostLANGame` with `ReadActiveSlotCountFromSaveGame()`),
  lobby name `Snowve reload <token>`, always public: most games are private, a private lobby isn't in the server list,
  and Lua has no way to send a Steam invite or join a lobby by ID (the staging room's invite pulldown is a base-game
  stub), so the browser could never find it. Strangers can see it while everyone joins; chosen over the host inviting
  by hand. `PreGame.SetPrivateGame(false)` alone is undone (9.3.2's lobby came up private): hosting a save runs
  `CvPreGame::read`, which puts back the file's private flag, game name and options. So the front end also sets the
  options `SNOWVERELOAD_PUBLIC` = 1 and `SNOWVERELOAD_TOKEN`; `read()` checks them before reading and afterwards makes
  the lobby public, names it, and keeps them (`_PUBLIC` = 2 + the file's private flag). The launch reads the file
  again, the same way; `CvGame::Read` then calls `CvPreGame::SnowveEndReloadPublic`, which puts the save's private
  flag and name back, so the game and its later saves stay as private as before; the engine then opens the staging room. Everyone else gets the multiplayer
  screen and then the server browser on it (`MultiplayerSelectScreen/LobbyScreen`, a child context: queued with its
  parent hidden it is most likely neither drawn nor updated, the likely reason nobody joined in 9.3.1; `MultiplayerSelect`'s ShowHideHandler
  resets PreGame, so the browser applies the pending lobby mode again, `SnowveReload_ApplyLobbyMode`), where `UI/Lobby.lua` refreshes every 3 s for up to 120 s and joins the
  original host's lobby with that name (`SnowveReload_TryJoin`), not before 10 s after the browser opened
  (`SNOWVE_RELOAD_JOIN_DELAY_SECONDS`; a match found sooner is joined then), so the host has had time to host it.
  Back leaves the search. On any failure a popup says to finish by hand.
- The save is picked by the turn in its name, not by file time: the autosave folder keeps later turns from earlier
  sessions. The turn goes to the front end in the pending reload (`ReloadTurn`). Among several of that turn the newest
  by `UI.GetSavedGameModificationTimeRaw` wins; its halves are signed 32-bit, so a negative low half gets 2^32 added.
- Save and Reload (a second button under it, same conditions) does the same with a save of the game as it is, for a
  desync or a stuck game: on confirm the host deletes `Saves\multi\SnowveReload.Civ5Save` and calls
  `UI.SaveGame("SnowveReload")` (`SnowveReload_SaveNow`), then goes on as above with pending mode
  `SNOWVE_RELOAD_MODE_SAVE` and the current turn. `UI.SaveGame` writes the game as it is; the Save menu only calls it
  when overwriting, and a new name in a started multiplayer game gets `UI.CopyLastAutoSave` (a copy of the last
  autosave), hence players' "save twice". The front end (`SnowveReload_FindPendingSave`) loads that file only if its
  header turn is the pending turn.
- Both buttons are also on the save screen (Ctrl+S, or the game menu's Save), personal and for any player:
  `UI/SaveMenu.*` is a copy of the base game's `Assets/UI/InGame/Menus/SaveMenu.*` (EUI ships none) with a row of the
  two buttons above the bottom row, shown in game in a network game, not hot seat or on the dedicated server
  (`SnowveReload_IsLocalAvailable`; not in the staging room, which loads this screen too). They close the screen and send
  `LuaEvents.SnowveReloadOpen( mode, true )`: the same confirmation and save, then no chat line; this player sets a
  pending reload as host and leaves at once, so the front end hosts the save as for the host's reload. The others stay
  in the game (the engine moves the host role if needed) and can join from the server list.
- Every step prints a `Snowve reload:` line to that machine's `Lua.log` (`SnowveReload_Log`); a joining player's log
  says how far it got (host's line received, main menu, server browser opened, looking, found, joining).
- `docs/probes/reload-flow.lua` runs the same steps by hand from FireTuner.

## Late orders extend the turn timer (CvGame::ExtendTurnTimerForLateOrder)

Only with the lobby option "Last-Second Orders Extend Turn Timer" (`GAMEOPTION_SNOWVE_LATE_ORDERS_EXTEND_TIMER`,
`GameOptions` ID 61, off by default, listed under Turns, multiplayer only). A human's unit order (mission, command, swap, auto mission) or city ranged attack with 1 second or less left on the
turn timer adds 0.5 seconds, every time, with no limit per turn. Real seconds at any host timer speed. Production,
purchases, policies, marks and other messages don't count. Skirm's version holds the turn open until 15 turn slices after
the last unit order instead (`SKIRM_MP_TURN_TIMER_GRACE_SLICES_MP`); the stock 10 slices after a unit last moved
(`s_unitMoveTurnSlice`) still apply here as well.

Each client extends its own clock when the order arrives; the sender's when it sends it
(`selectionListGameNetMessage`, `selectedCitiesGameNetMessage`), since its timer could run out before the order is back,
and `m_iTurnTimerOrdersInFlight` keeps it from counting the order again on arrival. Clock only, never game state. With
lag an order in the very last moment can still reach others after their timer has run out; their turn has then ended.

## No city captures in the last 15 seconds of a turn (CvUnit::UnitAttack)

With a turn timer, a human's attack that would take a city isn't made when it was ordered with
`LATE_CITY_CAPTURE_SECONDS` (15, `Override/GlobalDefines.xml`) or less on the timer, as the timer shows them: the unit
keeps its moves and its owner gets a message. Attacks that leave the city standing go through. Melee damage has no roll
here (`GenerateMeleeCombatInfo` passes `bIncludeRand` false), so every client knows which is which; if a roll ever
comes back, this check must change with it.

**The time is judged once, by the sender's clock, and travels with the order**: `GetLateCityCaptureMissionFlags` puts
`SNOWVE_MISSION_FLAG_LATE_IN_TURN` in the mission's iFlags (`CvAStar.h`). Clocks differ between clients, so a rule that
read the timer where the order is carried out would desync. `SNOWVE_MISSION_FLAG_LATE_ODD_TURN` says which turn it was
late in: an order sent as the turn rolls over arrives in the next one, where it is early and may capture. An order from
an earlier turn never attacks (`iPushTurn`), so a queued move can't capture at turn end either.

## No humans left: turns held (CvGame::UpdateNoHumansPause)

In a network game, once no alive civ is played by a human (everyone left, so `CvPlayer::disconnected` handed their
civs to the AI, and only observers remain), `CvGame::update` stops calling `doTurn`: the next turn never starts,
so there are no AI turns and no new autosaves overwriting the real saves after a game is over. It goes on by itself
once a human takes a civ back. Not saved; every client works it out from the slots. Messages
`TXT_KEY_SNOWVE_NO_HUMANS_PAUSE` / `_RESUME` (`Override/CIV5Units_Mongol.xml`). Pitboss keeps disconnected civs
human, so it is unaffected; AI autoplay and autorun skip the check.

## Civ drafter (UI/SnowveDrafter.lua, UI/SnowveDraftCivs.lua)

A civ drafter in the staging room, always mirrored: the seats are paired and both players of a pair get the same
civs. Panel left of the lobby (`SnowveDraftPanel` in
`UI/StagingRoom.xml`, placed by `SnowveDraft_Layout`). It fits beside the 960px lobby on any screen 1280px wide and up:
below 1780px the lobby (`MainGrid`) moves right to make room, and below 1330px the gap and the panel narrow (contents in
the centered, fixed-width `SnowveDraftBody`); only 1024 and 1152 still overlap. The lobby is re-centered while the panel
is hidden. Lobby option
"Civ Drafter" (`GAMEOPTION_SNOWVE_DRAFTER`, GameOptions ID 58, on by default, multiplayer only).

- **Default teams** (`GetDefaultLobbyTeam` in `UI/StagingRoom.lua`, on with or without the drafter): slots 1, 3, 5...
  start in Team 1, slots 2, 4, 6... in Team 2, so the pairs are slots 1 & 2, 3 & 4... A player sets their own team
  when they take a slot (`ApplyLocalDefaultTeam`, once per slot until they leave the lobby, so a team picked by
  hand stays); the host sets an AI's when it fills a slot. Not in loaded games.
- **Pairs:** with the players in exactly two teams, the n-th player of each team (slot order); otherwise slots
  1 & 2, 3 & 4... of the seats (taken, AI, open). Count = half the seats rounded up (at least the bigger team, at most
  11), so joining players don't change it.
- **Settings (host):** By Rating (default) or By Tier; rating slider (applied on release) or tier pulldown, each with
  a Random button (another value, never the same); picks 1-10 (default 3); Reroll. A new lobby gets a random rating (a
  civ's) and tier. Any change drafts every pair again; opening slots drafts only the new pairs.
  By rating: the pairs * picks + 4 civs closest to the target, shuffled (ties: the civ listed first). By tier with too few
  civs in the tier: no draft, the panel says why.
- **Sync:** only the host draws. Settings and draft are PreGame game options without rows (`SNOWVEDRAFT_MODE`,
  `_RATING`, `_TIER`, `_PICKS`, and `SNOWVEDRAFT_PppCcc` = position in `SnowveDraftCivs`), sent with
  `SendGameOptionChanged`; everyone redraws from them in `UpdateDisplay`. A player who becomes host keeps the draft;
  `HandleExitRequest` makes the next hosted lobby a new one. Names fixed-width: CvPreGame matches option names with
  strncmp, so none may be a prefix of another.
- **Pair list:** under a "Draft Results" heading (a warning above it only when the tier is too small or the host's
  draft hasn't arrived), a header per pair (its two players, the local player's in green), then one row per civ: its icon
  (`IconHookup`, 32px; every civ atlas has that size) and name, with tier and rating on hover. A click opens the civ
  in the lobby's Civilopedia (`OpenCivilopedia` in `UI/StagingRoom.lua`: the Civilopedia is `DeferLoad`, so it is
  shown once before `Events.SearchForPediaEntry` has a listener; the search key is the civ's `ShortDescription`, which
  is how the pedia indexes civs). The Civilopedia hides the staging room; coming back skips the DLC activation and
  the slot pulldown rebuild (`g_bHiddenForCivilopedia`), and the civ pulldowns share one cached civ list
  (`g_CivPulldownEntries`, cleared when the DLC may have changed). Labels report a few
  pixels less than they draw, so the rows have a fixed height and the stacks padding.
- **Civ pulldown:** the local player's picks first, green, under a green "Your Draft Picks", then a plain "Other
  Civilizations" with
  Random and the rest (`PopulateCivPulldown`; headings are disabled entries with civ ID `CIV_PULLDOWN_HEADING`, which
  `CivSelected` ignores). Advisory: any civ can still be picked and readied with. AIs and observers get no picks.
- Off in hot seat, loaded games and hot joins.
- **Random mirrors** (with or without the drafter, also in hot seat): when both players of a pair (`GetPairing`)
  launch with their civ on Random, they play the same civ and leader. The host writes `SNOWVEMIRROR_Pnn` (nn = the
  second player, value = the first player + 1, else 0) in `LaunchGame` just before `Matchmaking.LaunchMultiplayerGame`
  (`SnowveDraft_WriteRandomMirrors`); game options travel in the launch info (`CvDllNetInitInfo`), so every client has
  them. The game rolls each Random itself, before `CvGame::InitPlayers`, whose first step
  (`ApplySnowveRandomCivMirrors`) gives the second player the first one's civ and leader, before colors and players
  are set up. New games only (`init2`); loaded games keep their civs.
- **Tiers and ratings:** `UI/SnowveDraftCivs.lua`, maintained by hand in this repo (no outside tier list is
  followed): one line per playable civ, `Tier` S to D and `Rating` about 1 to 5, sorted by tier then rating.
  `tests/verify_xml.py` (`check_draft_civs`) fails while a playable civ has no line, or a line names no playable civ;
  `check_doc_draft_tiers` fails while `docs/Civilizations.md` shows a different tier or rating. The pre-commit hook
  runs both when either file is staged, even with no XML staged.
- **Not drafted:** a playable civ the author wants out of the drafter (Oregon, Anthropic) goes in
  `SnowveNotDraftedCivs` at the end of the same file instead of the tier list; it can still be picked by hand. The
  drafter never reads that list; it only tells both checks the civ's missing tier is deliberate. Its section in
  `docs/Civilizations.md` says `**Drafter tier**: not drafted`, and it still counts in **Total Civilizations**.
- **Adding or editing a civ: ask the author for its drafter tier and rating** (or whether they should change, or
  whether it should be drafted at all) before committing, and change its line in `UI/SnowveDraftCivs.lua` in the
  same commit.
- **Keep the tiers balanced.** When changing or adding a ranking, shuffle civs between neighbouring tiers so every
  tier keeps about the same number of civs (22 or 23 each with 113 civs, as of the Han move). By Tier draws all of
  a lobby's picks from one tier, so a thin tier runs out first ("Tier X has only N civs"). Move the civs closest to
  the border by rating (the lowest of a tier that grew, or the highest of the one below). Propose the whole set of
  moves to the author (civ, old and new tier and rating, resulting tier sizes) and wait for their OK before editing.
  Then change every moved civ's `**Drafter tier**` line in `docs/Civilizations.md` in the same commit as the list.
- **raffyG's results** are one input when proposing a tier or rating: `python3 scripts/game-stats.py civ
  --sort edge` lists each civ's record from raffyG's game log beside its current tier and rating (see "Game
  stats" below). Quote it in the proposal as "raffyG thinks ...", as percentages (no game counts).

## Game stats: raffyG's game log (docs/game-stats/, scripts/game-stats.py)

raffyG logs every game they play in a published Google Sheet ("religion": the "My games" tab), one row per
game: date, their policy tree and civ, the result (W or WW a win, L a loss, S a scrap), xW (their team's expected
win chance from raffyG's Elo model), side, turns, mod and map version, and both teams' six religion picks.
`docs/game-stats/games.csv` is a copy of that tab without teammate and opponent names, times and the free-text
notes; `notes.csv` holds the "Notes for civ" column of the Civ stats tab.

**Answer "what wins" questions from it, and use it when suggesting changes**: the best setup, which pantheon,
founder, follower, reformation or enhancer to play, how a tree or civ does, combos, and the fun facts (`fun`:
streaks, upsets, nemeses). `python3 scripts/game-stats.py --help` lists the commands (`setup`, `pantheon` ...
`enhancer`, `tree`, `civ`, `combo A B`, `faced`, `matchup`, `game N`, `fun`; "what is the win % of X" is
`winrate X`, which takes a belief, tree or civ by its short or in-game name) and filters (`--recent N`,
`--since-mod`, `--map`, `--tree`, `--civ`, `--mine`; `--sort winrate|edge`). Belief and policy balance suggestions
should name the picks the log shows over- or under-performing; drafter tiers see "Civ drafter".

- **Say whose it is: "raffyG thinks ...".** These are raffyG's games and results, not the mod's view or Claude's.
  Open every answer or suggestion drawn from them with raffyG's name and give the percentages behind it: "raffyG
  thinks Goddess of the Hunt is the best pantheon: it wins 66.7% (edge +14.9)." The same goes in a balance or tier
  proposal ("raffyG's games have England winning 0%") and for the civ notes ("raffyG thinks: settle Norway on
  tundra hills"). The script words its output the same way.
- **No game counts.** raffyG asked for none in the outputs: give Win %, xW, Edge, ranks and "recently" percentages,
  never how many games, records (26-13) or pick counts, in the script's output or in answers. Where a sample is
  thin, say "few games" instead of a number. The script still leaves out picks below `--min` decided games.
- **Read it right.** Win % is what was asked for and the default sort; give Edge beside it (Win % minus
  the average xW: how much better a pick did than the teams that took it were expected to, the fairer measure).
  Belief tables count both teams' picks, as the sheet's own stats tabs do. Fewer than about 10 decided games is
  noise, and a civ has at most 14. Balance has changed across versions (7.x to 9.x), so give the recent win % too
  (`setup` and `winrate` print it as "recently", the last 100 games; `--recent 100` for the rest) and say when
  they disagree. It is one team's games in
  one group's meta, not a measure of raw strength.
- **Refresh it before answering about current stats** when the sheet may have new games (the last row's date is
  in the output's first line). The shell can't reach Google (cloud or the user's machine): open
  `https://docs.google.com/spreadsheets/d/e/2PACX-1vTOBPqOL0PXAXtmUvuqsVW21FZZ4JX9nPGk-Wz_dRErknvnv8_F8_PplqHt2dm3OXw7XHZpBYuQ8ypq/pubhtml`
  in the built-in browser and run `scripts/game-stats.js` there with `SINCE` set to the last game number in
  games.csv. It leaves the new rows in `window.__snowveStats.games` and their SHA-256 in `.sha256`; append them to
  games.csv (LF line endings, as it has) and check `tail -n <count> docs/game-stats/games.csv | sha256sum` against
  it, since the rows are copied by hand through the conversation. 400 games were copied in four 100-row chunks,
  each hash-checked. Commit as "Game stats: games N to M".
- **New names.** The sheet uses short names (`Spanimals`, `ChurchProp`, `Barracks` = Blessed Armaments); `NAMES`
  in the script maps them to the in-game names in `docs/Religion.md`, and `CIV_ALIASES` maps civ names that
  differ from `UI/SnowveDraftCivs.lua`'s comments. Add a name there when the sheet gains one (until then it prints
  raw, and a civ shows `?` for its tier).

## Lobby patch check (UI/SnowvePatchCheck.lua, CvDllDatabaseUtility.cpp)

The engine only checks the game's own version, so players on different Snowve patches could join and desync.
`GetSnowvePatchFingerprint` (CvDllDatabaseUtility.cpp) hashes the files in the DLL's own folder that change what the
game runs -- every `.xml`, `.lua`, `.sql` and `.dll`, skipping `.`-folders and the top-level `CvGameCoreDLL_Expansion2`,
`tests`, `docs`, `ci`, `scripts` -- and `PerformDatabasePostProcessing` writes it into Defines as
`SNOWVE_PATCH_FINGERPRINT` / `SNOWVE_PATCH_FILES` / `SNOWVE_PATCH_PARTS` (per top-level folder, `root` = the DLLs). So any
pull, CI-rebuilt DLL or local edit changes it, whether or not `SNOWVE_VERSION` was bumped. CR bytes are dropped from
text files, so a CRLF git checkout and an LF zip of the same commit agree; paths are lowercased and sorted.
`python3 scripts/patch-fingerprint.py [folder]` prints the same values from a checkout (`--files` lists every file):
keep it in step with the C++. If a new top-level folder holds non-game `.xml`/`.lua`, add it to both skip lists.

- The front end has no `Game`, so the Lua reads the defines with `DB.Query`. Without them (a DLL older than the check)
  stamps fall back to comparing `SNOWVE_VERSION`.
- Everything is in chat: nobody is kicked and the launch is never held up (chosen over kicking, which removed
  players on the right patch who were still loading the mod).
- Stamps travel as lobby chat, `{SNV=version|fingerprint|files|parts}` and `{SNV?}` ("send me yours"), only between
  the host and each player; `OnChat` in `UI/StagingRoom.lua` drops any line containing `{SNV`. No game state, nothing
  to desync.
- A player sends both when its lobby opens, which is when it has fully connected and loaded the mod; the host answers.
  The host also sends both when it sees a player connect and every 5 s until that player's stamp arrives, for 30 s.
- Same patch: the host and that player each get a local note, "Patch check verified <fingerprint> for <player>".
  Another patch: the host tells the whole lobby, with both stamps and the folders that differ.
- No stamp from a connected player after 30 s: the host alone gets a warning that the check completes once they have
  loaded, and to have them verify their install if "Patch check verified" never shows. A stamp arriving later still
  completes the check. A patch older than the check, or another mod, never answers, so that warning is all you get.
- No stamp from the host 15 s after the player's lobby opened: the player alone gets a warning that the host may be
  on another patch, one older than the check (the host answers at once when it runs the check).
- In every network lobby, a new game's or a loaded save's (reloading after someone updated is the likeliest
  mismatch); off in hot seat and once `PreGame.GameStarted()` (hot joins, the in-game server screen). Warn only:
  snowve's players are experienced and decide for themselves whether to go ahead.
- `StagingRoom.lua`'s `OnUpdate` now runs whenever the screen is shown (`SetUpdate` in ShowHideHandler, not in
  `StartCountdown`), and the countdown part returns early when `g_fCountdownTimer == -1`.
- **Other mods in Assets\DLC:** the fingerprint covers only Snowve's folder, but the game loads every package in
  `Assets\DLC`, so a second mod pack (or an old Snowve copy) beside it can override Snowve without changing the
  fingerprint. `GetSnowveOtherDlcMods` (CvDllDatabaseUtility.cpp) lists the sibling folders that hold a `*.Civ5Pkg`
  and are not Firaxis' (`SnowveIsOfficialDlcFolder`: Expansion, Expansion2, Shared, DLC_01-07, DLC_Deluxe,
  DLC_SP_Maps(_2/_3), Tablet; a folder with one of those names never counts, whatever it holds: Expansion and
  Expansion2 ship the game cores `CvGameCore_Expansion1.dll` / `CvGameCore_Expansion2.dll`; folders named `UI_...`,
  any case, are always left out: UI mods such as EUI's `UI_bc1` and
  `UI_bc1_xits`) into the define
  `SNOWVE_OTHER_DLC_MODS` ("Folder;Folder"). The player gets a note in their own
  lobby; the list travels as a fifth stamp field, sent only when non-empty so plain stamps still parse on older
  patches, and the host tells the whole lobby about a player's (a player gets a note about the host's). If a real
  Firaxis folder ever shows up in the warning, add its lowercase name to `SnowveIsOfficialDlcFolder`.
- Texts `TXT_KEY_SNOWVE_PATCH_*` in `Override/CIV5Units_Mongol.xml`.

## Religion limits and Renouncement (CvReligionClasses.cpp, UI/ReligionOverview.lua)

- **Per-team limit** (`CvGameReligions::GetNumReligionsStillToFound(ePlayer)`, every caller passes the player):
  `GetMaxReligionsForTeam` = major civs ever alive on the team with `GAMEOPTION_ALLOW_EXTRA_RELIGIONS`, half that
  rounded up without; `GetNumReligionsFoundedByTeam` counts religions by `CvReligion::m_eOriginalFounder`, so an
  renounced one still counts for its founder's team. The map size's `MaxActiveReligions` no longer limits founding
  (only an AI percentage reads it). Lua `Game.GetNumReligionsStillToFound([iPlayer])` defaults to the active player:
  the base game's TopPanel and Religion Overview call it with no argument; game-state Lua must pass a player.
- **Pantheons**: `CanCreatePantheon` no longer refuses once a religion is enhanced.
- **Renouncement**: only with the lobby option Allow Renouncement (`GAMEOPTION_SNOWVE_RENOUNCEMENT`, `GameOptions`
  ID 60, on by default, listed under Rules): `CanRenounceReligion` checks it, so without it the button stays hidden
  and `DoRenounceReligion` ignores the message. The Religion Overview's button (a copy of BNW's screen; EUI ships none) sends
  `Network.SendGiftUnit( -1, -12 )`; `CvGameReligions::DoRenounceReligion` runs on every client. It sets the
  religion's `m_eFounder` to `NO_PLAYER` (`m_eOriginalFounder` keeps the founder; `CvReligion` save version 5) and
  erases the player's pantheon record. The religion also loses its Holy City, whoever owns it:
  `CvCityReligions::RemoveHolyCity` clears that city's `m_bFoundedHere` (followers and pressure stay), and the
  religion's `m_iHolyCityX/Y` become -1, so `Game.GetHolyCityForReligion` returns nil (World Religions shows "None";
  every DLL reader checks the plot for NULL, and new ones must too). If the founder still owns it and has Piety's
  Reformation, the 2 `BUILDING_DUMMY_FOOD` that `UI/prophetreplace.lua` gave it are taken back. Founder-only effects stop by themselves (they go through
  `GetFounderBenefitsReligion` / founder checks); the places that did `GET_PLAYER(m_eFounder)` unguarded are guarded
  (conversion payouts, spread doubling tech, city-state friendship, Lua `Game.GetFounder`, which returns -1).
  **Code that reads a religion's founder must handle `NO_PLAYER`.** World Religions and Beliefs list renounced
  religions from `Game.GetReligionOriginalFounder`. Reset Turn is blocked for the rest of the turn.
  `CvPlayer::GetScoreFromReligion` sums every religion whose original founder is the player, renounced ones too.
  A renounced religion can't be founded again, by anyone: `CanFoundReligion` refuses it (its `m_eFounder` is
  `NO_PLAYER`, so it counts as another player's), and `UI/ChooseReligionPopup.lua` greys its icon out and drops it if
  it is still the popup's remembered selection (the renouncer's, from founding it).
- The player's next pantheon (`FoundPantheon` with `HasRenouncedReligion`) runs `CvCityReligions::AdoptPantheonFully`
  in each of its cities: the pantheon gets the whole population at 1000 pressure per citizen, like
  `AdoptReligionFully`, other religions are cleared, and other religions' `m_bFoundedHere` records stay at zero so
  their Holy Cities stay Holy Cities. Spread works as usual afterwards (the renounced religion has no Holy City
  pressure, so mostly Missionaries and Prophets turn the cities back).
- `HasAddedReformationBelief` looks at every religion the player originally founded: one Reformation per player.

## High Contrast Civ Colors: a per-player display setting (UI/SnowveCivColors.lua, CvGame::SetHighContrastCivColors)

A checkbox in the map options panel (`UI/MiniMapPanel.*`, saved as `bEnabledHighContrastCivColors` in `SnowveData`,
off unless switched on) shows the first six civs in England's, Russia's, Greece's, Jerusalem's, Arabia's and Babylon's
colors on this player's screen only. It used to be the lobby option `GAMEOPTION_HIGH_CONTRAST_CIV_COLORS`, which
`CvGame::InitPlayers` applied for everyone; its row is gone (the options after it moved down one ID: game options are
saved by name, and the DLL fills an ID gap with a NULL info).

- **`CvPreGame::playerColor` is what this machine shows, not game state.** It returns a local display color
  (`setDisplayPlayerColor`, plain statics: never saved, never sent) when one is set, else the saved color. The engine,
  Lua's `GetPlayerColor(s)` and `PreGame.GetCivilizationColor` all read it. Rules must use
  `CvPreGame::savedPlayerColor` (`addPlayer` and `InitPlayers` do), or clients that differ would decide differently.
- Who gets which color is shuffled from `CvPreGame::syncRandomSeed()` (the old option's shuffle), so everyone with it on
  sees the same colors. The six are the first six major civs by ID with `isEverAlive` (saved game state), not
  by slot status: slots change between loads (a player who left or hasn't joined has an open or closed slot, a hot
  join takes it), which used to shift every later civ to another color after a reload. Civs past the sixth keep
  theirs unless one of the six now shows it.
- `UI/SnowveCivColors` is the first context in `UI/InGame.xml`: EUI's contexts read every civ's colors once when they load
  (`EUI.ResetCache`), so the colors must be set before them. On a change it fires `Events.AfterModsActivate` (makes
  every EUI context rebuild its cache; nothing else listens to it in game), `SerialEventCityInfoDirty` (banners) and
  `LuaEvents.SnowveCivColorsChanged` (unit flags), and the DLL calls `UpdateAllCountryBorders`. Cleared in
  `CvGame::uninit` and `CvPreGame::resetGame`, so the front end shows saved colors.

## Respond to Deal(s): a map option on the end turn button (UI/ActionInfoPanel.lua)

`UI/ActionInfoPanel.lua` is a copy of the base game's (EUI ships none; pairs with the base `.xml`) with one addition,
ported from the ffa branch: with the map options checkbox on (`bEnabledRespondToDeals` in `SnowveData`, off unless
ticked; `LuaEvents.SnowveRespondToDealsToggled`), while another human's proposed deal to us is waiting
(`UI.ProposedDealExists`), the button that would say Next Turn, or Please Wait after ending the turn, says Respond to
Deal(s) and a click opens the deal (`Events.OpenPlayerDealScreenEvent`) instead of ending the turn or taking it back.
Each sender is offered once per turn (forgotten when their deal goes away, so a new one is offered); a 0.25 s poll
redraws the button, since no event reports a proposal arriving. UI only. ffa's League vote prompt is not ported.

## Staging room Ready guard (UI/SnowveReadyGuard.lua)

Ready only goes on when every other row of the staging room's player list (`Matchmaking.GetPlayerList()`) is filled
and reachable: no open slot (a loaded game's reserved slot included), every human slot and every occupied observer
slot connected and not hot joining, and a ping to each (`Network.GetPingTime` >= 0; the ping column is blank until
there is one). A click before that is remembered (`g_bReadyWhenConnected`): the box shows a faded check (`SetAlpha`
0.5, re-applied by `SnowveReady_UpdateCheckbox` after `UpdateDisplay` resets the box), a local chat note lists what
is missing (`TXT_KEY_SNOWVE_READY_*`), and `SnowveReady_Update` (from `OnUpdate`, twice a second) readies up once
nothing is; clicking the faded check cancels. When anyone disconnects (`OnDisconnect`), a ready player is set back to
not ready and waits the same way. The wait ends when the staging room closes (not when the Civilopedia hides it). Off
in hot seat and on a dedicated server. UI only; each player's own Ready.

Joining a started game (`PreGame.GameStarted()`: a hot join, usually a reconnect) uses `SnowveReady_GetHotJoinProblems`
instead: a ping to every connected or hot joining player, and no human slot (`SS_TAKEN`) left unconnected. Open slots
don't count, nor do players who dropped: `CvPlayer::disconnected` gives their slot to the AI (except in Pitboss, where
unconnected human slots are skipped), and `g_tLeftPlayers` covers one who drops while we are in the staging room. A
disconnect never un-readies a hot joiner, as Ready already started the load, and no `{SNAR` lines are sent: the in-game
chat (`UI/DiploCorner.lua`) doesn't drop them.

The lobby sees who is waiting: their row, and their own top panel, shows the Ready highlight fainter and pulsing
(`AutoReadyHighlight` in `UI/StagingRoom.xml`: the same `Grid9FrameGreenFade` at alpha 110 in an `AlphaAnim`; the base
game has only green and red fades, and a tint multiplies, so a yellow one would need a new texture and style). Only
hidden chat lines go out, dropped by `OnChat`: `{SNAR=1}` when the wait starts, `{SNAR=0}` when it ends, and `{SNAR?}`
when a lobby opens (`SnowveReady_OnShow`), which every waiting player answers with `{SNAR=1}`, so a player who connects
later sees it. Each client keeps senders by player ID and name (`g_tWaitingPlayers`): after a slot swap the waiting
player announces again from its new ID, a row shows it only while the name still matches, and a disconnect forgets it.

## Team Graphs tab in Victory Progress (UI/VictoryProgress.*, UI/ReplayViewer.lua)

Victory Progress has two tabs: Team Graphs (first, and the one it opens on) and Victory Progress. The entry that
opens the screen (the additional information menu, EUI's trophy button) is named "Team Graphs" in `UI/DiploCorner.lua`;
EUI picks those buttons' icons by their text, so the entry gives its icon in `art`. `UI/VictoryProgress.xml` is a copy of BNW's (EUI ships
none) with a tab bar under the title, everything below it 32px lower and the frame 32px taller (`Offset` 0,20 so it
still fits 768px screens; on Team Graphs `SetTab` makes it 634 high, top kept, so its bottom comes up to the graphs),
and a `LuaContext` of the replay viewer with ID `TeamGraphs`, declared on the screen after
the Grid. `UI/ReplayViewer.lua` checks that ID (`g_bIsTeamGraphs`), like it does `EndGameReplay`: built from the current
game each time it is shown, Graphs panel only (the Messages/Graphs/Map pulldown hidden, messages and plots never
read), and only players on `Game.GetActiveTeam()` (an observer sees everyone). Its `MainPanel` stays centered on the
screen with `TEAM_GRAPHS_OFFSET_Y` (-25: 4px under the tabs; keep it in step with `FRAME_HEIGHT_GRAPHS`), and the hover box adds MainPanel's offset. Behind it Victory Progress shows the end
game screen's background (`VICTORY_TIME`'s `VictoryBackground`) at 1/8 alpha, as EndGameMenu does; without it the
graphs sat on near-black. It sets no input handler (its `OnBack`
deactivates mods); Victory Progress handles Esc. The picked tab and graph are kept between openings
(`g_EndGameRestore`, dropped when the active player changes). UI only, nothing sent.

## Extra Damage from Promotions graph (REPLAYDATASET_PROMOTIONDAMAGE, CvUnitCombat.cpp)

In the Combat graph group: the HP a player's units took off other units and cities that their promotions account for.
Recorded when a combat is generated (`RecordPromotionDamage`): the hit's real damage (capped at the HP left) times
`(with - without) / with`, where both are the same hit worked out without a roll, the second with the dealer's net
promotion modifier taken off its summed % modifier before the -90 floor (the `iModifierAdjust` argument of
`GetMaxAttackStrength`, `GetMaxDefenseStrength`, `GetMaxRangedCombatStrength`, `GetRangeCombatDamage`, `GetAirCombatDamage`).
Covers melee (both sides: the defender's promotions count for the damage it deals back), ranged and air strikes,
against units and cities. Not interceptions, air sweeps, a target's air-strike defense, city attacks or nukes.

- **Which promotions:** every one the unit has that its unit type's `Unit_FreePromotions` doesn't give it (earned, or
  from a building, policy, trait or belief); a unit type's own abilities (a Pikeman's bonus against mounted) don't
  count. Plus Clausewitz's Legacy (`AttackBonusTurns`), a policy but the same kind of flat bonus.
- **Cancelling:** `CvUnit::GetPromotionAttackMods` / `GetPromotionDefenseMods` / `GetPromotionRangedMods` mirror the three
  strength functions term by term (**change them together**) and split the promotion part three ways: terrain (open,
  rough, hills, feature, terrain), against the opponent (unit combat type, class, domain: Ambush Formation), and
  always (everything else: Elite Forces, Lightning Warfare, Clausewitz, flanking, city attack, ...).
  `GetNetPromotionCombatModifier` counts a terrain or against-unit bonus only by what it is more than the opponent's
  of the same kind, so Ambush Formation against Ambush Formation counts for neither; always bonuses always count.
  Shock against Drill needs no rule: both sides are on the defender's tile, so only one of them applies at all.
- A unit that upgraded keeps its old type's free promotions unless they are `LostWithUpgrade`; those then count as
  promotions. The heavy charge (150%) stays on both sides of the comparison.

## Patches in the game executable (CvSnowveExePatches.cpp)

`SnowveInstallExePatches` (DllMain, after `CvSentry::Init`) rewrites code in `CivilizationV.exe` in memory, for EXE
crashes nothing in the DLL or Lua reaches. Each patched site becomes a 5-byte jmp to a stub in a `VirtualAlloc`'d page
that is never freed (the game unloads the DLL on a content switch, and the EXE must not jump into a DLL that is gone; a
reloaded DLL finds the page from the jmp and its magic). Patched only when every byte of every site, and a few around
them, matches Steam's final build, all or nothing; the DX11 and Tablet EXEs and other builds are left alone. The EXE uses
ASLR: every address is its load address plus an RVA. xml.log says what it did (`Snowve exe patches:`), and so does the
`exe.patch` breadcrumb.

- **Occlusion query guard** (DX9 only): the renderer's occlusion queries (`IDirect3DQuery9`, 255 slots of 4) are
  released and zeroed on a lost device or display reset, and the rebuild ignores `CreateQuery` failures; `Issue`
  (`+0x448984`, `+0x448a83`) and `GetData` (`+0x447dc3`) never check for NULL. Sentry `CivilizationV.exe+0x448986` /
  `+0x44898b` (SNOWVE-15, -JA, -JR, -JS, -JW...), turns 90-115. The stubs skip the call when the query or its vtable
  is NULL (GetData answers "not ready" with 0 pixels). Skips: a `render` breadcrumb and the
  `render.occlusion_query_skipped` counter at each turn change, and one Sentry log per DLL load. A freed query with a
  garbage vtable still crashes. The DX11 crashes at `CivilizationV_DX11.exe+0x474ff5` / `+0x47530a` are a different
  NULL renderer object and are not patched.
- Adding a site: disassemble around it (capstone on the EXE), check that no branch in `.text` lands inside the bytes
  replaced, keep every register and the stack as the original leaves them on both paths, and check the generated stub
  by disassembling it before building.

## Round icon buttons beside the minimap (UI/Art/DC45_Snowve*.dds)

The Map button in `UI/MiniMapPanel.xml` is a plain `<Button Size="45.45" Texture=...>` with
EUI's DC45 layout, the same as EUI's DiploCorner buttons and `Art/DC45_ResetTurnTimerButtonImage.dds`: 45x180
uncompressed BGRA, four 45px states stacked top to bottom (normal, hover = purple disc, pressed, disabled), and
a 128-byte header copied byte-for-byte from EUI's `Art2/DC45_Generic.dds` (flags 0x100F, pitch 180, caps
0x1000, no mipmaps). The empty gold-rim disc for each state was rebuilt from the per-pixel median of EUI's
nine DC45 icons (icon pixels left out); each glyph is drawn at 8x and downscaled onto all four states with a
soft drop shadow. They live in `UI/Art/` because `UI` is one of the package's GameplaySkin directories.
The hover description is the button's ToolTip: a gold title line, then one sentence.
`UI/Art/DC45_SnowveHotkeys.dds` (keycaps) and `DC45_SnowveSpots.dds` are currently unused: the hotkey manager is
a text button and the Player Indicators toggle a checkbox in the map options panel, so the strategic view toggle
keeps its slot beside the minimap and the column stays under the top of the minimap frame.

## Splash paintings: loading screen and main menu background (UI/Backgrounds/)

Twelve painted splash screens (eleven in use: Nuked is left out of both lists on request, its files kept), each in two sizes except Taj (the Taj Mahal, lobby only: the photo, sky extended above the dome to clear the logo, graded to sunset), all DXT1 with no mipmaps and a header copied byte-for-byte from
`UI/Art/Snowve_DoM.dds` (only width, height and linear size differ):
- `Snowve_Load_*.dds`, 1440x1080: the loading screen's 4:3 image area. `UI/LoadScreen.lua` is a copy of EUI's
  `GameSetup/LoadScreen.lua` whose only change is `GetDawnOfManImage`: a civ whose `DawnOfManImage` is the blank
  `Snowve_DoM.dds` (every civ since 1de001b4) or missing gets a random one. A civ given real Dawn of Man art keeps it.
  Re-copy the file if EUI changes its LoadScreen.lua and redo that edit. Without EUI it runs a copy of the base game's
  LoadScreen.lua instead (see "Don't rely on EUI").
- `Snowve_Lobby_*.dds`, 1920x1200: the front end's `AtlasLogo` (main menu and lobbies). `UI/FrontEnd.lua`
  cycles them with `ww1_tank.dds`, starting on a random one and moving on every 30 seconds (`BACKGROUND_SECONDS`),
  with a 1.4 second crossfade (`FADE_SECONDS`): the next one fades in on `AtlasLogoNext` over `AtlasLogo`, then AtlasLogo
  takes its texture. While the "Configuring Game Data" popup is up the game unmounts every DLC folder, so no painting
  can load (players saw the engine's red and grey missing-texture checkerboard): `UI/ContentSwitch.lua` sends
  `LuaEvents.SnowveContentSwitchShown`, and `FrontEnd.lua` shows the base game's `CivilzationVAtlas.dds` and pauses
  the slideshow until it closes. A Snowve painting there would need a copy in the base game's folder (`Assets\UI\...`
  loose files stay loadable), which was decided against. `AtlasLogoNext` is the one addition in `UI/FrontEnd.xml`, a copy of the base
  game's `Assets/UI/FrontEnd/FrontEnd.xml` (EUI ships none); re-copy it if the base file ever changes.
  Left/Right arrows on the main menu step back/forward (finishing any fade in progress): `UI/MainMenu.lua` is a copy of the base game's with an input handler appended that sends `LuaEvents.SnowveFrontEndBackgroundStep`.
- Main menu links: "Snowve on GitLab" and "Changelog" above the version number (`SnowveLinks` in `UI/FrontEnd.xml`,
  wired up in `UI/FrontEnd.lua`) open `https://gitlab.com/megawac1/snowve` and its `/-/releases` page with
  `Steam.ActivateGameOverlayToWebPage`, as the base game's DLC promo buttons do; with the Steam overlay off nothing
  opens, so the tooltip is the URL. Shown only while the main menu is (`LuaEvents.SnowveMainMenuShown`, sent from
  `MainMenu.lua`'s ShowHideHandler); declared before the MainMenu context, so every front end screen draws over them.
  **`UI/MainMenu.xml` may use base game styles only**: the game loads the main menu once before the expansions are on,
  so a copy of G&K's failed on its `Grid9Detail162` style ("Unidentified style" popup) and the menu lost its
  background grid. The same holds for every front end XML copy.
- Main menu layout (`UI/MainMenu.xml`, from the Malros Mod's): the logo at the top, the buttons in one row along the
  bottom (160x45 `ZoomButton`s with a gold line above each label), and a dark gradient
  behind them (`SnowveMainMenuDarken` in `UI/FrontEnd.xml`, `UI/Art/SnowveMainMenuDarken.dds`: 32x320 black with the
  alpha of Malros's `BG_Bottom_Darken.dds`, stretched to 3840 wide; under the GitLab links so it doesn't dim them).
  Malros's background buttons (the "keep this background" checkbox and the previous/next arrows) were left out on
  request; the arrow keys step the background. The Malros Mod's own DLC folder ships a `MainMenu.xml` at
  the same package priority (300), so with both installed which one loads is undefined.
  Each front end screen is a popup that takes its own keys, so a screen only steps the background if its own
  InputHandler sends that event: the main menu, the server browser (`UI/Lobby.lua`, a copy of the base game's)
  and the staging room (`UI/StagingRoom.lua`). The staging room only does it while `ChatEntry` (which keeps focus) is
  empty, and the browser while `ConnectIPEdit` is, so the arrows still move the cursor in typed text.
To add one, crop the source to each aspect, encode DXT1 and copy the header from an existing file, then add its name
to `LOAD_SPLASHES` and `BACKGROUNDS`.

## Camelot: Knights of the Round Table (DLL columns, CvCity::DoTraitSequenceUnit)

Camelot (`CIVILIZATION_CAMELOT`, King Arthur) is built from generic columns, so other civs can reuse them:

- **Arthur on the Settler:** the trait's `FreeUnit` with no `FreeUnitPrereqTech` (given in `initFreeUnits`) and
  `StartingDefenseUnitChange` -1. Arthur's `DefaultUnitAI` is `UNITAI_DEFENSE`, which is what lets `addFreeUnit` keep
  him on the start tile with the Settler instead of jumping him a tile away.
- **Castle knights:** `Traits.SequenceUnitBuildingClass` + `Trait_SequenceUnits` (in `Sequence` order) +
  `Traits.SequenceUnitMarkBuilding`. `CvCity::CreateBuilding` (built, bought, faith, AI, league reward) calls
  `DoTraitSequenceUnit`: only in a city whose original owner is its owner, once per city (the mark building, kept on
  capture, so selling and rebuilding gives nothing), and once per unit for the game (`CvPlayer::m_iSequenceUnitsGiven`,
  save version 26). The unit gets `addProductionExperience` (XP and free promotions such as the Alhambra's).
- **Garrison bonuses:** `UnitPromotions.GarrisonBuilding`. Each knight's identity promotion (and Arthur's: +2 Gold) names a hidden building
  (`BUILDING_CAMELOT_*`, all effects in XML) that `CvCity::UpdateGarrisonPromotionBuildings` keeps as a free building
  while that unit is the city's garrison (`GetGarrisonedUnit`, the best defender). Updated from `CvUnit::setXY` (old
  and new city; `kill` goes through it), from `setHasPromotion` in a city (an upgrade copies the promotions onto the
  new unit) and from `CvCity::doTurn`. Promotions survive the upgrade to Cavalry, so the bonuses do too. Not Lua: see
  `docs/civ-lua-audit.md` on `UnitSetXY` and `PlayerDoTurn` dummy buildings.
- **Promotion columns:** `CivilianReceivesMovement` (Arthur: a civilian of his player on his tile gets his
  `maxMoves` in `CvPlayer::DoUnitReset`, like the Hakkapeliitta/Longship stack movement; that runs at the end of a
  turn, so `initFreeUnits` does the same for the first turn and the Settler moves at his speed from turn 0, and
  `CvUnit::init` for a civilian made on his tile, such as a Settler trained in the city he garrisons), `NoRiverMovePenalty`
  (Bors: `CvUnitMovement` ignores the crossing), `CultureFromKills` (Tristan: percent of the killed unit's base
  strength, in `ApplyPostCombatTraitEffects`). `CvUnit` checks these through short cached promotion lists
  (`CvPromotionXMLEntries::Get*Promotions`), so nothing new is saved per unit.
- **Upgrade price:** `Units.UpgradeGoldCost` replaces the base cost, Production difference and era multiplier in
  `CvUnit::upgradePrice`; discounts, policy modifiers and the visible divisor still apply, game speed does not.
- **Faith percent:** `GetFaithPerTurn` now applies `getYieldRateModifier(YIELD_FAITH)` (Building_YieldModifiers rows for
  YIELD_FAITH; before Camelot none existed and nothing applied them). Both faith tooltips show it
  (`TXT_KEY_SNOWVE_FAITH_BUILDING_MODIFIER`).
- The +25% toward defensive buildings is `POLICY_DUMMY_CAMELOT` (`Trait_FreePolicies`): snowve has no trait table for
  building-class production. The knights have no `PrereqTech`, or every civ's tech tree would show all 14 under
  Chivalry (each class's default unit is the knight); their `Civilization_UnitClassOverrides` rows only make them show
  as Camelot's uniques and are `ExcludeFromRandomUA`.
- Icons (`UI/Civilizations/Camelot`): the civ icon is the author's medallion (gold castle and sword over a round
  table on blue), cut to a hard-edged disc of radius 0.64 like the placeholder before it; the alpha icon is the castle,
  sword and table in white, with the blue field and the dark outlines (windows, gate, the sword's edge) cut out. The
  leader icon (`ArthurLeader<size>.dds`) is Arthur's unit portrait, shrunk from its 0.668 disc to 0.64. All 15 unit portraits are in one atlas, `CAMELOT_UNIT_ATLAS` (`CamelotUnits<size>.dds`, 8x2), and all 15 unit
  flags in one, `CAMELOT_FLAG_ATLAS` (`CamelotFlags.dds`, 32 px cells, 8x2). Both use the same index per unit: 0 Arthur,
  then the knights in Trait_SequenceUnits order (1 Lancelot ... 14 Ector), as `PortraitIndex` and
  `UnitFlagIconOffset`; the garrison buildings use their knight's portrait. Cut from the author's heraldic sheet of the
  Round Table: each rider cut out of the white background (the sword-arm gap removed), set on a parchment disc of
  radius 0.668; each flag is the knight's shield in white with its charges cut out.
