# Rohirrim unit model (prototype)

Civ5 unit model for a Rohan cavalry unit, converted from a Civ4 model onto the
skeleton of the base game Knight. **Not tested in the game yet**: the model,
textures and weights are only checked with static renders and a GR2 export
round trip. The Rohan test branch copies these assets into `Mods/Rohan` and registers
the Rohirrim unit; see `../../../rohan/README.md`. Live testing remains pending.

![preview](preview.png)

## Source

- Model and textures: "Rohan Units" by Chuggi, CivFanatics resource
  [rohan-units.22124](https://forums.civfanatics.com/resources/rohan-units.22124/)
  (Civ4, NIF), the Heavy Cavalry (`rohanheavycavalry/cavalry.nif`). Terms on
  the resource page: "feel free to use it for whatever you like".
- Skeleton, animations, effects: base game Knight (`knight.gr2`, `Knight_*.gr2`
  from `Resource/Common/UnitModels.fpk`). Only the skeleton is copied (inside
  `Rohirrim.gr2`); `Rohirrim.fxsxml` references the Knight animations of the
  base game by name.

## Files

- `model/Rohirrim.gr2`: Knight skeleton (65 bones, unchanged) with two new
  meshes: "Rohirrim Horse" (horse, barding, lance; 28 bones) and "Rohirrim
  Rider" (rider, Rohan helmet, Rohan shield; 16 bones).
- `model/Rohirrim.fxsxml`: the Knight's fxsxml with mesh and textures replaced.
- `model/Rohirrim_DIFF.dds`, `model/Rohirrim_SREF.dds`: 512×512 uncompressed
  atlases of Chuggi's textures. DIFF alpha is 1 everywhere (no team colour
  areas); SREF is derived from the Civ4 gloss maps.

## How it was built

1. `scripts/fpk.py` extracts `knight*` from `UnitModels.fpk`.
2. `scripts/nbcli.cs` (x86 console host for Nexus Buddy 2.2, compile with
   .NET Framework `csc -platform:x86`, needs a `.exe.config` with
   `useLegacyV2RuntimeActivationPolicy`) exports `knight.gr2` to NB2 and later
   runs Nexus Buddy's "Overwrite Meshes From BR2". Nexus Buddy reads the game
   folder from `HKCU\Software\Firaxis\Tools\ToolAssetPath`.
3. `cavalry.nif` is imported into Blender 3.6 with niftools 0.1.0.
4. `scripts/rohirrim.py` (in Blender) takes the rider and horse in their bind
   pose, moves the helmet and shield from the NIF pose into the bind pose
   (Kabsch on nearby rider vertices), fits rider, horse and lance onto the
   Knight's bind pose (per-axis bounding box), copies bone weights from the
   nearest Knight vertices (helmet → neck, shield → left palm, lance → Lance
   bone), builds the atlases and writes `rohirrim.br2` via `scripts/nb2lib.py`.
5. Round trip check: Knight → NB2 → BR2 → GR2 → NB2 is lossless, and a test
   mesh shifted by +10 arrives shifted in the GR2.

## Open points

- In-game test: animations (riding, attacking, death), weights at the joints,
  lance and shield position during attacks, texture orientation.
- The Rohan horse is shorter than the Knight's; it is stretched along its
  length to keep the leg pivots on the Knight bones.
- Chuggi's sword is not included; the Knight's Sword bone has no mesh.
- The DDS files are uncompressed (1 MB each); DXT compression would shrink them.
