# Lua helpers: what belongs in the DLL

An audit of the 61 scripts in `UI/Civilizations/` and of `UI/prophetreplace.lua`,
prompted by the Philippine
worker-movement bug. The point is not that Lua is slow - it is that a handful of
these scripts are standing in for engine state they cannot actually reach, and
every one of them is wrong in the same few ways.

## The three failure modes

**1. Toggling a promotion from `UnitSetXY`.** A promotion's `MovesChange` /
`Combat` only reaches the unit through `getExtraMoves()` / the combat
recalculation, both of which are read when `CvUnit::doTurn()` refills the
movement pool. Adding the promotion mid-turn changes nothing until the next
turn. On top of that, `UnitSetXY` fires only for the unit that *moved*, so an
aura centred on a Great General goes stale for everything that stayed put.

**2. Polling dummy buildings from `PlayerDoTurn`.** The yield is always one turn
behind whatever it is counting, and the rescan runs over every city (sometimes
every player) every turn whether anything changed or not.

**3. Lua precedence and scoping bugs** that silently disable or over-apply an
ability. These are cheap to fix in place and are listed separately below.

## Done

**Philippines** - `FriendlyTerritoryMoveChange` on Traits, read live off the
plot in `CvUnit::baseMoves()`, with the movement pool topped up in
`CvUnit::setXY()` and `CvPlot::setOwner()`. The old script hung
`PROMOTION_GOOD_FIGHT` on the unit from `UnitSetXY`, which is why a Worker had
to own the tile at the start of a turn before it moved any faster.

**Dummy policies** - `Trait_FreePolicies` (TraitType, PolicyType), granted by
`CvPlayerTraits::GrantFreePolicies` from `CvPlayer::initFreeState` and after a
tech refreshes the traits (CvTeam). The scripts called `GiveDummyPolicy(iCiv, ...)`
once the game was set up, after the starting units existed: a +moves promotion
from the policy (England's `PROMOTION_CIVIL_MOVES`, Maori's
`PROMOTION_MAORI_CIVILIAN`) reached the first Settler with its moves for turn 0
already filled, so it only moved faster from turn 1. Now the policy comes before
`initFreeUnits`. Keyed on the trait, the policy also reaches Las Vegas when it
rolls the UA. Granted policies still count as free ones (no policy cost increase).
Austria, England, Germany, Goths, Ireland, Manchuria (`jurchen.lua`), Khmer,
Mexico (`lexico.lua`), Prussia, Scotland and Vietnam had nothing else and are
gone; Akkad, California, Ethiopia, Kilwa, Korea, Maori, Norway, PRC, Romania and
Turkey keep their other code. Madagascar's Reformation policy still comes from Lua.

**Mysore and Golden Horde** - their free Capital building at a tech (Mysore Walls
at Masonry, Jarliq at Philosophy) is `FreeCapitalBuilding` +
`CapitalFreeBuildingPrereqTech` on the trait; `mysore.lua` and `horde.lua` are
gone. The DLL places it as a free building (`SetNumFreeBuilding`), not a built
one: both have no maintenance, but a free one cannot be sold.

**Zulu city connection** - `ConnectedCityBuilding` + `ConnectedCityBuildingPrereqTech`
on Traits: `CvPlayer::DoUpdateTraitConnectedCityBuilding` keeps the building
(`BUILDING_ZULU_CITY_CONNECTION`, +1 Production and +1 Culture) in the Capital and in
every city with `IsRouteToCapitalConnected` once the team has The Wheel, after the
turn's connection update, on founding and on a tech. `zulu.lua` did the same from
`PlayerDoTurn` with a path search per city and is gone.

**Unique-building and unique-unit scripts follow the unique, not the civ** - Las Vegas can
roll another civ's UB or UU. The scripts for Canterbury Cathedral, the Obelisk, the Dance
Hall, the Minaa', the Rock-Cut Tomb, the Mercado do Bolhão, the TVE, the Ski Resort, the
Langi and Mala'e, Silicon Valley and the Aahkyayhkya Sai now load when
`SnowveIsUniqueBuildingActive` / `SnowveIsUniqueUnitActive` (UI/snowveutilities.lua) say
the unique is in the game, and act for players for whom `SnowvePlayerHasUniqueBuilding` /
`SnowvePlayerHasUniqueUnit` are true (the player's own civ table through the DLL's
`GetEffectiveCivilization*`, so its civ's unique or its Las Vegas roll), instead of
checking the civ type. UA code in the same files (Cuba, California) keeps its civ check.

**UA scripts follow the trait, not the civ** - so a Las Vegas that rolled the UA gets it.
`SnowveIsTraitActive(iCiv)` (the civ is in the game, or a Las Vegas rolled its trait)
replaces `JFD_IsCivilisationActive` as the gate, and `SnowvePlayerHasTraitOf(player, iCiv)`
replaces `player:GetCivilizationType() == iCiv`, in the scripts of Akkad, Aksum, Bolivia,
Byzantium, California, Chile, Cuba, Ethiopia, Finland, France, India, Indonesia, Italy,
Kilwa, Korea, Madagascar, Maori, Mongolia, Moors, New Zealand, Norway, Nubia, the
Ottomans, the Papal States, the Philippines, Romania, the UAE, Ukraine and Venice. Korea's
free buildings are the player's own building of each class. Akkad's Great General aura in
`DoSnowveCivUnitMoveEffects` checks its trait. Left on the civ: Turkey's aura (it only
reaches Turkish unique units), Bolivia's Colorado refresh and the UAE Cargo Ship plunder.

## Worth moving to the DLL, in order

### 1. Akkad and Turkey Great General aura (`akkad.lua` 40-92, `turkey.lua` 9-61)

Both reimplement an aura the DLL already has: `CvUnit::IsNearGreatGeneral()`
(CvUnit.cpp:16502) is what the stock Great General combat modifier rides on, and
it is evaluated live, from the beneficiary's point of view, every time the
modifier is read.

The Lua versions sweep a radius-2 ring from `UnitSetXY` and clear everything from
`PlayerDoTurn`. Two consequences: when the General walks *away*, the units it
left behind keep the promotion until the owner's next turn; and because the
promotion is applied after the move, a combat resolved on the move that entered
the aura is fought without it.

Fix: a promotion field (`NearGreatGeneralCombatModifier`, or reuse the existing
`GreatGeneralCombatModifier` with a trait gate) consulted inside the combat
modifier path, exactly like the stock bonus. Both civs collapse to XML.

### 2. Swiss Mountaineer (`swiss.lua` 22-46)

Same shape, simpler: `PROMOTION_SWISS_MOUNTAINEER_ACTIVE` is toggled from
`UnitSetXY` based on whether any adjacent plot is a mountain. Whatever the active
promotion grants arrives a turn late, and there is no `PlayerDoTurn` reset here
at all, so a unit that is picked up and teleported keeps it.

Fix: a promotion field evaluated against `plot()` at read time. If the bonus is
combat strength, the hook is `GetGenericMaxStrengthModifier`; if it is movement,
it is the same `baseMoves()` path the Philippines change just opened.

### 3. Bolivia Colorado strength (`bolivia.lua` 32-47)

`SetBaseCombatStrength` recomputed from excess Happiness, written onto every
Colorado. It is registered on **both** `PlayerDoTurn` and `UnitSetXY` - on the
latter it ignores the unit that moved and rescans the player's entire unit list,
so every single unit move costs a full sweep. The strength is also baked into the
unit, so it is wrong for the whole turn after Happiness moves.

Two further bugs in the same function: `math.min(x)` with one argument does
nothing, and when excess Happiness is negative the Colorado is pinned at a
hard-coded 40 rather than its base strength.

Fix: a trait column read in `CvUnit::GetGenericMaxStrengthModifier()` (or
`GetBaseCombatStrength`) against the owner's current excess Happiness. Nothing is
stored, nothing goes stale, and the unit list is never walked.

### 4. Trade-route dummy counters

`kilwa.lua`, `aksum.lua`, `nabatea.lua`, `oman.lua` 39-51, `portugal.lua`

Five civs that all do the same thing: count this city's trade routes on
`PlayerDoTurn` and set that many copies of a dummy building. The yield is a turn
behind the route, a route created and cancelled inside one turn is free, and
`SetNumRealBuilding` churn shows up in the city screen.

Fix: one trait table, `Trait_DomesticRouteYieldChanges` /
`Trait_RouteYieldChanges`, folded into `CvCity::GetBorderTraitYield()`'s caller alongside the
Quebec border yields. That retires five scripts and the
five dummy buildings behind them.

### 5. Moors era gate (`moors.lua`)

The worst offender for cost rather than correctness: both functions are
registered on `PlayerDoTurn` and both iterate `pairs(Players)` internally, so
the work is quadratic in the player count: in a ten-player game that is two
hundred full player passes a turn to maintain two buildings. (The inner
`playerID` also shadows the parameter, which is why it happens to work at all.)

Fix: `Trait_YieldChangesPerEra`, or a `TraitPrereqEra` / `TraitObsoleteEra` pair
on the existing trait yield tables.

### 6. Romania golden-age trait (`romania.lua`)

Clears and re-adds a dummy building every turn to express "while in a Golden
Age". The DLL already has `CvPlayer::isGoldenAge()` and the trait system already
reads it (`GetGoldenAgeMoveChange`). A `Trait_GoldenAgeYieldChanges` table is a
dozen lines and removes the per-turn churn.

### 7. Greece Hoplite garrison (`greece.lua`)

Already event-driven for the common cases, but `CheckGarrisionInAllCities` still
sweeps every player on `PlayerDoTurn` to catch the ones it misses - a garrison
walking out of a city is one of them, so the city keeps the bonus for a turn.
`CvCity::GetGarrisonedUnit()` exists in the DLL; a trait column checked there
would be exact. Lowest priority of the seven, because the hooks catch most of it
and the effect is small.

Note that greece.lua also registers its hooks with no `JFD_IsCivilisationActive`
guard, unlike every other script in the folder, so its `PlayerDoTurn` sweep runs
in games with no Greece in them.

## Fix in Lua - no DLL work needed

- **`uae.lua` 37-62**: `QasimiPillageGold` is defined *inside* `DetectPlunder`,
  after the line that calls it. The call on line 50 hits a nil global and throws,
  which means the definition on line 56 never runs either. Qasimi plunder gold
  has never worked. Move the function to file scope.
- **`oman.lua` 26**: `A and B or C or D or E` binds as `(A and B) or C or D or E`,
  so the at-war check only guards `UNITCOMBAT_NAVALRANGED`. Adjacent melee ships,
  submarines and carriers take 30 damage at peace. Parenthesise the combat-type
  test.
- **`portugal.lua` 8,13**: two `print()` calls, one of them outside the civ
  guard, so every player's turn writes to Lua.log.
- **`philippines.lua` 14**: `pCity:IsCapital()` on the result of `GetPlotCity()`
  with no nil check (harmless from `PlayerCityFounded`, but it is the same shape
  as the stale-handle reads behind SNOWVE-GR).

## Leave alone

The `TeamSetHasTech`, `CityConstructed`, `GreatPersonExpended`,
`PlayerCityFounded` and `PlayerAdoptPolicy` scripts are genuinely event-driven,
fire once, and express things the trait system has no column for
(`italy.lua`, `indonesia.lua`, `lithuania.lua`, `vatican.lua`, `byzantium.lua`,
`california.lua`, `norway.lua`, `nubia.lua`, `zulu.lua`, and the rest). Moving
those into the DLL would buy nothing and cost a rebuild for every tweak.

## UI/prophetreplace.lua

The policy and global helpers, same three failure modes. Seven effects have moved into
the DLL; what is left is genuinely event-driven.

### Moved

| Was | Now |
| --- | --- |
| Exploration finisher sea-luxury Happiness, a full `Map.GetNumPlots()` walk every turn | `Policies.HappinessPerImprovedSeaLuxury`, `CvPlayer::GetNumImprovedSeaLuxuries` |
| Honor / Tradition / Fascism national-wonder Happiness, three dummy counters | `Policies.HappinessPerNationalWonder`, `CvPlayer::GetNumNationalWonders` |
| Per-city science penalty, stamped on founding | `SCIENCE_PENALTY_PER_EXTRA_CITY`, `CvCity::GetEmpireSizeYieldPenalty` |
| Fascist Art, a `UnitSetXY` listener sniffing new Great Generals | `Policies.GreatGeneralFreeUnitClass`, `CvPlayer::createGreatGeneral` |
| Snow attrition, a per-turn sweep of every unit | `Terrains.TurnDamage`, `CvUnit::doTurn` |
| Autocracy Workers, a dummy policy plus a per-turn promotion sweep | `PolicyBranchTypes.WorkerIgnoreTerrainCost`, `CvUnit::ignoreTerrainCost` |
| Futurism, changing Golden Age turns from `Events.SerialEventUnitCreated` | `Policy_GoldenAgeTurnsFromGreatPerson`, `CvCityCitizens::DoSpawnGreatPerson` |

The retired dummy buildings keep their rows with their yields zeroed. Deleting them would
shift every later building ID and break existing saves; leaving them intact would let a
copy already standing in a save stack with the new rule.

Two of these were more than tidying. The sea-luxury count was the single most expensive
thing in the file: a walk of every plot on the map, with a database lookup per resource
tile, once per turn for each player holding the policy. And Futurism was mutating game
state from `Events.SerialEventUnitCreated`, which fires per client on local visibility -
a multiplayer desync, not just a slow path.

### Fixed in place

- **Arsenal of Democracy** only reached the cities standing when the policy was adopted.
  It now also fires on `PlayerCityFounded` and `CityCaptureComplete`.
- **Hoover Dam** kept `{x, y}` pairs forever: once the city was razed, `GetPlotCity()`
  returned nil and the next `city:GetID()` threw. The list is now pruned each pass and
  entries are deduplicated.
- **Piety holy-city food** assigned to a global `city` and never checked it for nil.
- **Alternative Energy** assumed the player had a capital.
- Debug `print()`s that fired on every building any player finished (Golem), on every
  building of a player holding a commented-out policy (Four Year Plan), and on load.
- **Fertility Rites** had two empty branches and passed its own uninitialised local as an
  argument to `Game.GetBeliefsInReligion`.

### Left in Lua

Economic Union still counts trade routes into dummy buildings on `PlayerDoTurn`; it belongs
with the five civ trade-route counters above, in one shared trait/policy table, rather than
being ported on its own. The rest - Patronage, Piety, City of God, the Golem notification,
Fertility Rites, Hoover Dam - are event-driven one-shots or presentation, and the DLL has
no column that would express them more cheaply.
