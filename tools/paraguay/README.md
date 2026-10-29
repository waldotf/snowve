# Paraguay native movement preparation

Status: isolated source prototype, not compiled or installed, not live-tested.
The active Lua implementation is unchanged. Do not deploy both implementations:
that would charge the Paraguay penalty twice.

## Prepare

Run `prepare-native.ps1 -SourceRoot <Malros-vDEV4-CvGameCoreSource>`.
It reads the supplied source and writes only ignored `local-prepared/` copies
of `CvUnitMovement.cpp`, original and modified. It fails if the expected two
movement functions differ. It does not modify the other session's source/build.

## Approach

Apply the surcharge after choosing the native terrain/route cost, in both
`MovementCost` and `MovementCostNoZOC`, including their flat-cost paths.
`CvAStar.cpp` and `CvPlot.cpp` call these functions, so the proposed integration
exposes the surcharge to path calculation as well as actual movement.
Existing full-turn cases (zone of control, unrevealed terrain, embarkation)
remain full-turn cases. The existing caller handles exhaustion of remaining
movement; no negative movement is intentionally introduced.

For adjacent land-to-land steps by land units, at war with the destination
owner: add one movement point if that owner has `TRAIT_PARAGUAY`; add half the
native step cost (integer floor) if the mover has that trait. Both apply for
opposing Paraguay players. No surcharge on water steps, neutral territory,
peaceful foreign territory, or non-land units. No new savegame fields.

This first prototype deliberately recognizes the existing trait by name; a
general database-configurable trait mechanism can follow after validation.
It queries the database ID per eligible step rather than caching IDs across
database reloads. Review pathfinder performance before production use.

## Remaining integration and validation

1. Compile this translation unit in a separate complete SDK/source copy, then
   link a candidate DLL. The other session's baseline build is documented in
   `../skirmish-replay/recorder/WINDOWS-BUILD.md`.
2. Add an explicit native capability exposed to Lua, and gate the old Lua
   handler on it, allowing the same mod files to work with the old DLL. The
   source prototype alone has no such capability and must not be deployed.
3. Compare actual movement and path previews for roads/railroads, terrain
   discounts, bridges, flat-cost units, civilians, both Paraguay opponents,
   war/peace changes, exhausted movement, ZOC, embark/disembark paths and
   relocations that do not use the ordinary movement-cost path.
4. Validate AI routes, save/load and multiplayer clients using identical builds.
   The native cost uses all existing Skirmish modifiers; this can intentionally
   differ from the incomplete terrain/route reconstruction in the Lua version.

Preparation verification: the generator was run against Malros vDEV4 and the
diff was reviewed. This does not establish compilation or game correctness.
