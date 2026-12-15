Maps
====

Map scripts that ship with Snowve. The game lists map scripts only from
`Assets/Maps` (and Documents' `Maps`) and from Firaxis' own DLC packages, so the
DLL copies every `.lua` here into `Assets/Maps/Snowve/` when it loads
(`SnowveSyncMapScripts` in `CvDllDatabaseUtility.cpp`, called from `DllMain`). It
copies a file that is missing there or differs, deletes a `.lua` there that this
folder no longer has, and touches nothing else. `xml.log` gets a line like
`Snowve maps: ...\Assets\Maps\Snowve\: 3 copied, 7 unchanged, 0 removed`, and a
failed copy is also sent to Sentry. Edit the maps here, never in
`Assets/Maps/Snowve/`: the next launch overwrites that folder.

Each DLC activation parses map scripts before it loads the DLL (seen in
`stopwatch.log`: "Discover and Parse Base Game Map Scripts", then "Reload GameCore
DLL"), so when the copy changed anything (a fresh install, an update that
changed, added or removed a map, or a deleted `Assets/Maps/Snowve/`) the map list
is out of date. The front end then reloads the DLC once, which parses map scripts
again (`SnowveRescanMapsIfStale` in `UI/MPGameDefaults.lua`; `Lua.log` says when
it does): when the `maps=` part of `SNOWVE_PATCH_PARTS` (the DLL's hash of this
folder) differs from the one the list was last updated for, or when Weevee Map
(Standard) isn't listed. At most once per game launch, told apart by
`os.time() - os.clock()` (when the game started). It runs before the license screen, and the
game's "Configuring Game Data" popup says "Updating Snowve's maps" meanwhile.
(The game's own startup activation comes earlier still, before the front end.)
A reload only happens when the set of active DLC changes, so it turns one
optional DLC the player has off and on again (never Gods and Kings or Brave New
World): two reloads, about 5 seconds each whichever DLC it is. A player with no
other DLC sees the maps from the next launch.

The map scan also runs the helpers on their own; `SnowveWeeveeHoiW.lua` returns
early then, since there is nothing to replace.

| Map                     | Made from                                                              |
|-------------------------|------------------------------------------------------------------------|
| `Weevee Map (Standard)` | Weevee v10.5 by Meota                                                  |
| `Weevee Map (Hoi)`      | Weevee 11.1.0, <https://github.com/brunotho/Weevee-v11.1.0-Map>        |
| `Ocean WvE`             | Ocean WvE v2.0, from the same 11.1.0 repo                              |

The names carry no version: the maps change with the mod, and the lobby's patch
check (it hashes every `.lua` in the mod folder, `Maps/` included) already makes
sure every player has the same files. Standard is the lobby's default map, with
its options set by position in `UI/MPGameDefaults.lua`.

Shared helpers
--------------

Both maps include the same helpers, which are Weevee v10.5's:
`SnowveMapGeneratorW`, `SnowveAssignStartingPlotsW`, `SnowveFeatureGeneratorW`,
`SnowveMapmakerUtilitiesW`, `SnowveMultilayeredFractalW`, `SnowveTerrainGeneratorW`.

11.1.0's copies of these files differed from v10.5's in 14 functions and two
fields of `AssignStartingPlots.Create`. `SnowveWeeveeHoiW.lua` holds 11.1.0's
version of each. Weevee Map (Hoi) and Ocean WvE, which used 11.1.0's helpers,
include it after the shared helpers and before their own code (Hoi keeps some
of these functions as `...Vanilla` locals).

Each map makes the same maps as the version it was made from. That was checked
by loading both include chains in Lua 5.1 and comparing the source of every
function the map ends up with, including the `...Vanilla` locals. The only
differences: the map names, Hoi's "script loaded" log lines, the `__CustomInit`
hook that sets 11.1.0's two `Create` fields (Hoi and Ocean WvE), and a nil check 11.1.0 added to
`GetShuffledCopyOfTable` (v10.5 raised an error there instead).

Since then the map descriptions were rewritten; the maps place Lekmod luxuries
the Weevee luxury code doesn't list (`SnowveExtraLuxuriesW.lua` holds their
weights and plot lists, each map picks its own): rubber and coconut on Standard,
coconut on Hoi and Ocean WvE; and Weevee Map (Hoi) got two
Snowve options, Min Unique Luxuries and Min Triplicate Luxuries
(`ApplyLuxMinimumOptions`): each replaces that luxury tier's target (the number
of luxury types each side has at least 1, or at least 3, copies of) with the
chosen number. On Default they change nothing, and the target rolls always run,
so the map's other random choices don't depend on them. Hoi also never leaves
another player's regional luxury in a capital (`CapCapitalLuxuries`): it moves
toward its owner, and the capital's second luxury is filled from non-regionals.
Every capital ends with at least 2 luxuries within 3 tiles, its regional and a
secondary that is no player's regional (`EnsureCapitalLuxuryPair`, after
`ShapeCapitalLuxuries` and again after the late strip passes): a missing one is
moved in from the nearest copy outside the capitals, a new copy is placed only
when none can move, and the cap and fill passes keep a place for both.

Hoi's Back Coast option (`OPT_BACK_COAST`: Random by default, Edge, Bridgey;
Random is half and half, rolled once per map) has a second layout, Bridgey
(`ResolveBridgeyLayout`, `PlaceBridgeySea`): no coast on the map edge; a quarter
of the side's width of land plus 1 (6 columns on Small), then an inland sea 3-4
tiles wide (rolled per map) in the first half of the side's width, crossed by 3 land bridges 2-3 rows thick, mirrored to the
east side. On Small half the maps have 2 bridges, and then the sea is 2 tiles wide
(`BRIDGEY_SEA_W_2_BRIDGES`), its stretches about 7 rows long instead of 4-5. The sea runs from the north edge of the map to the south edge, so the
bridges are the only way across. Bridges are rough: hills (forest and jungle from
the feature pass), and in every row but one a mountain on 1 tile in 4; that row
(`pass`) stays free of mountains from shore to shore, so every bridge can be
crossed (`BridgeyKeepPassable`, rechecked by `CheckBridgeySea` after the late
passes). Half the maps run it straight
north-south, 0-1 columns farther in, each stretch of water at least 4 rows long
(fewer bridges only on Duel); half slant it as far as that half allows, starting
a column nearer the edge (on Small 3-4 columns over the map's height). Every stretch of water between bridges has
at least 9 tiles, so it is salt water and not a lake. Capitals can start on
either side of the sea: on Bridgey the start regions and moved starts reach to
2 columns from the back edge (`BRIDGEY_START_BACK`, instead of `DEF_BACK - 1`),
and wherever they land is left to the usual start placement. They stay at least
2 tiles from the sea and bridges
(`StartTooCloseToWater`; the 4 from other salt water doesn't apply to it), and
interior lakes stay 4 away. Natural wonders stay 3 from a bridge and 2 from
the sea (`BridgeyRejectsWonderCore`), except Krakatoa and the Great Barrier
Reef, which may stand in the sea where no tile next to the core is land (both
reef tiles on sea tiles). Same canvas size as Edge.
Standard, Standard - Diagonal and Murky only; with Edge the map is as before.
`Lua.log` has a "Bridgey:" line with the layout and a "Bridgey check:" line
with what survived the later passes.

Hoi's Lanes option (`OPT_LANES`: Off by default, On; `IsLanesMap`) cuts each
side into one lane per player, with separators 2 rows thick (`GetLaneLayout`)
from the back edge to the front mountain line. Lane heights are symmetric, so
the 180-degree mirror lines the east side's separators up with the west's; the
west player of a lane faces the mirror image of the west player of the
opposite lane, so the two don't get the same land. A separator is rough land
(`PaintLaneSeparatorPlots`, `EnforceLaneSeparatorFeatures`): its mountains
become hills, 45% of its flat tiles too, and the rest get forest (jungle, or
hills where neither grows); then one lone mountain per 10 land tiles and one
1-tile lake per 16, spread along it, behind the front mountain columns, never
next to another mountain or water, so it can be crossed anywhere. Lane
mountains behind the front turn to hills until the west side has at most 20%
more mountains than before. The features are enforced again before the mirror,
skipping tiles with a resource. Each lane is one start region, and capitals
stay 3 tiles from a separator and 3 rows from the map edge (`StartYAllowed`,
`LaneStartRows`), so capitals in neighbouring lanes are at least 7 rows apart;
a moved start stays in its lane (`FindNearestStartOffEdge`). Lanes have at
least 7 rows: the canvas grows taller when the players need it (4 or more per
side on Small; 3v3 fits as 7, 8 and 7 rows). Standard and Murky only, with two
teams of 2 or more players; it turns Bridgey off. `Lua.log` has "Lanes:" lines
with the layout, what the separators got, and their tiles after each pass.

Hoi places 4 natural wonders per side (the shared `PlaceNaturalWonders`'
`wonderamt`), 5 when one of them is the Great Barrier Reef (`reefBonus`);
it used to roll 2-5.

Not carried over: v10.5's and 11.1.0's non-W8 `AssignStartingPlotsW` and
`MapGeneratorW` (no map included them).

Antiquity sites
---------------

The game places antiquity sites when the first player researches Archaeology, long
after the map script has run, so the DLL mirrors them itself
(`SpawnArchaeologySitesHistorically` in `CvGame.cpp`). It treats a map as mirrored
when its script is in `Assets\Maps\Snowve\` and its "Mirrored Map" option, if it
has one, is Yes (Weevee Map (Hoi) has none and always mirrors). The option is found
by name, not position. Each site then gets a twin on the mirror tile, the same
180-degree turn as `getMirroredPlot`: (x, y) and (width-1-x, height-1-y). A new map
here must mirror the same way, or name its option "Mirrored Map".

File names
----------

`include()` finds files by bare name anywhere under `Assets`, so a helper named
like another map's (Weevee's `DEF*` and `WV11*`, Defiance's `SKI*`, Lekmap's
`HB*`) would replace it. Hence the `Snowve` prefix; the `W` suffix keeps every
name from ending in a base game file name such as `MapGenerator.lua`. Players
can keep standalone Weevee installs in `Assets/Maps` next to these. The copies
in `Assets/Maps/Snowve/` are byte for byte the files here, so it doesn't matter
which of the two `include()` finds.

Updating Hoi from upstream
--------------------------

1. Compare the new upstream helpers with 11.1.0's, function by function.
2. Put every function that now differs from the shared helpers into
   `SnowveWeeveeHoiW.lua`. Change a shared helper only if Standard should
   change too.
3. Replace `Weevee Map (Hoi).lua` with the new map script and redo its edits:
   the `include` lines (`Snowve*W` names, `SnowveWeeveeHoiW` last), `Name` in
   `GetMapScriptInfo`, the `Description`, the two "script loaded" lines, the
   header note, and the two luxury options (`OPT_LUX_MIN_*`, their entries in
   `CustomOptions`, `ApplyLuxMinimumOptions` and its call in
   `ResolveLuxTargets`), and the Back Coast and Lanes options with every call
   into them.
4. Update the version in the table above and in the script's header note.
5. If the repo's `oceanwve` script changed, redo Ocean WvE the same way (its
   `include` lines, `Name` and header note).
