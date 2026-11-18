# Rohan

Théoden leads Rohan, a tier D civilization for new Malros Mod games.

## Gameplay

- **Riders of the Riddermark** gives mounted melee units +10% Combat Strength
  when attacking into or defending in open terrain. It uses the game's existing
  open-ground test, which excludes hills, mountains and rough features such as
  forest and jungle. `Trait_FreePromotionUnitCombats` grants the promotion only
  to `UNITCOMBAT_MOUNTED` units. Units keep it on upgrade, following other
  civilization-wide combat promotions such as Greenland's.
- **Rohirrim** replace Knights. They have 5 Movement and inherit the Knight's
  20 Combat Strength, 150 Production cost, 1 Horse requirement, Chivalry,
  Cavalry upgrade, starting promotions and selection sounds.
- **Mearas Stables** replace Stables. They inherit the Stable's 100 Production
  cost, 1 Gold maintenance, Horseback Riding, local resource requirements,
  +15% Production for mounted melee and mounted ranged units, +1 Production
  from worked Horses, Sheep and Cattle, and +1 Food from worked Maize. They add
  +1 Culture from worked Horses through `Building_ResourceYieldChanges`.

## Integration and art

`Override/CIV5Units.xml` registers the civilization, leader and gameplay.
English text lives in `Override/CIV5Units_Mongol.xml`. The lobby, drafter and
Civilopedia use the shared tier list and name map in `UI/StagingRoom/SkirmCivTiers.lua`.
The setup screens and Civilopedia discover the uniques through the unit and
building class overrides. The existing DLL implements the gameplay effects.

The Rohan art in `Mods/Rohan` comes from Middle Earth Civilizations by Yenyang
and contributors; the MEC atlases and map are the shared copies in `Mods/LotR`.
The 16-pixel alpha atlas (`LotRMECIconAtlasAlpha16.dds`) is downsampled from
the 32-pixel atlas, and the strategic-view texture uses the Rohirrim unit flag. The model
from Chuggi's Rohan Units uses the base-game Knight animations, effects and
shared lighting textures. Mearas Stables use the base game's Stable art define,
and Rohan uses England's soundtrack with a green and gold player palette.
See the [art sources](../civart/lotr/SOURCES.md) and [model conversion notes](../civart/lotr/rohirrim/README.md).

## Validation

Run from the worktree.

    powershell -NoProfile -ExecutionPolicy Bypass -File tools/rohan/verify.ps1
    python tests/verify_xml.py
    python tests/luacheck_blocks.py UI/StagingRoom/SkirmCivTiers.lua "UI/Main Menu/SkirmPatchNotes.lua"

The focused verifier checks Rohan's IDs, localization, gameplay and linked
baseline rows, tier registration, and packaged art references.

## In-game checks

1. Start a new game and verify Rohan in tier D, the draft and free-pick lobby,
   and the civilization, promotion and uniques in the Civilopedia and setup
   screens with and without EUI. Check leader fallback, Dawn of Man, colors,
   diplomacy text, England's music, and city and spy names.
2. Compare mounted melee and mounted ranged units. Attack into and defend on
   open ground, then compare hills, forests and jungle. Upgrade a Rohirrim into
   Cavalry and check that it keeps the promotion and uses Cavalry's Movement.
3. Check the Rohirrim flag and strategic view, and the 3D model's riding, idle,
   attack, damage and death animations, lance and shield placement, and texture
   orientation.
4. Build Mearas Stables in cities with each eligible local resource. Check the
   yields on worked and unworked tiles, +15% Production for each mounted class,
   and starting XP against an ordinary Stable.
5. Start and play a new multiplayer game with matching packs. Check Rohan's
   draft and selection, combat, unit upgrades and production on both clients.
