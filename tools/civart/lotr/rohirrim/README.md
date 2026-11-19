# Rohirrim unit model

Civ5 unit model for a Rohan cavalry unit, converted from a Civ4 model onto the
skeleton of the base game Knight. `Mods/Rohan/Rohirrim.gr2` is the repaired game
asset. The preview shows the repaired meshes in the first frame of `Knight_IdleA`,
using the diffuse texture resolved from each mesh's material binding. Civ V
runtime verification is pending. See the [Rohan integration notes](../../../rohan/README.md).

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

## Conversion inputs

- `model/Rohirrim.gr2` is the original Nexus Buddy export and the input to
  `scripts/repair.py`. It contains the 65-bone Knight skeleton and two meshes.
  The horse, barding and lance use 28 bone bindings. The rider, helmet and
  shield use 16.
- `model/Rohirrim.fxsxml`: the Knight's fxsxml with mesh and textures replaced.
- `model/Rohirrim_DIFF.dds` and `model/Rohirrim_SREF.dds` are uncompressed
  512×512 atlases of Chuggi's textures. DIFF alpha is 1 everywhere. SREF is
  derived from the Civ4 gloss maps.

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

## Visibility repair

The original GR2 registered both meshes in `Meshes` and in the model's
`MeshBindings`. Each mesh had one triangle group with `MaterialIndex = 0`,
but both meshes had empty `MaterialBindings` arrays. The global `Material #0`
entry did not supply a material slot to either mesh. The stock Knight,
Isengard Warg Rider, Gondor Citadel Guard and Mordor Morannon Orc all bind
their triangle groups to a material on each mesh. The missing slots are the
strongest explanation for the missing draw. [Granny exporter changelog](https://www.radgametools.com/granny/changelog.html)

The repair binds the existing `UnitShader_Skinned` material to slot 0 on both
meshes. It sets the texture filename, map `ExtendedData` filename and shader
texture parameter for each map to the same basename used by the fxsxml. The
old material used `Knight_Mounted_DIFF.dds` and `Knight_Mounted_SREF.dds` in
all three places despite the wrapper listing the Rohirrim atlases. The shared
lighting textures keep their stock basenames. The repaired file uses
uncompressed GR2 sections with relocations and a rebuilt checksum.

| Mesh | X bounds | Y bounds | Z bounds | Vertices / triangles | Bone bindings |
| --- | ---: | ---: | ---: | ---: | ---: |
| Knight horse | −114.73 to 110.25 | −104.91 to 151.44 | −7.78 to 202.83 | 1242 / 1067 | 32 |
| Rohirrim horse | −121.24 to 115.93 | −104.91 to 151.44 | −1.30 to 202.83 | 2037 / 679 | 28 |
| Knight rider | −47.91 to 48.06 | −9.56 to 36.79 | 0.97 to 120.81 | 603 / 480 | 17 |
| Rohirrim rider | −47.91 to 51.58 | −12.52 to 25.87 | 0.97 to 123.07 | 2508 / 836 | 16 |

- The 65 bones match the Knight's names, order, parents, local transforms,
  inverse bind matrices and LOD values. The bone track-mask references are null
  in both. Both models use 39.37 model units per metre, the same coordinate
  basis and identity placement. Both Rohirrim palettes fit the material's
  32-bone limit. All indices are within their mesh palettes, and all four
  normalized byte weights sum to 255 per vertex.
- Rohirrim uses 40-byte skinned vertices with float3 position and normal,
  byte weights and indices, and float2 UVs. The Knight uses 68-byte vertices
  with additional float3 tangent and binormal fields and float3 UVs. The
  Knight also uses 16-bit indices and file-level vertex/topology tables.
  Warg Rider, Citadel Guard and Morannon Orc use the same 40-byte layout,
  32-bit indices and empty file-level tables as Rohirrim. Both Rohirrim
  topology groups cover valid triangle indices. Normals are unit length.
  Mesh and model `ExtendedData` are empty in the stock and custom references.
- The fxsxml differs from the Knight's only in the mesh and the two atlas
  filenames. Its animations, bone usage, graphs, state machine, triggers and
  shared textures resolve against the stock rig and installed game archives.
  The Warg Rider likewise references stock mounted animations and graphs.
  The Rohirrim art rows mirror the Knight's three members, 0.12 scale,
  `DefaultCavalry` formation and combat settings.
- The Warg Rider and Mordor assets use DXT5 and the Citadel Guard uses DXT3.
  The Swiss Guard diffuse/specular maps and Ethiopia Spearman specular map in
  `Mods/Lek Mod` use the same 32-bit BGRA pixel masks as the Rohirrim atlases.
  The Ethiopia Spearman specular map also has one mip level. The two Rohirrim
  DDS files decode successfully, and the diffuse atlas is opaque throughout.

## Rebuild the repaired GR2

From the repository root in a Windows command prompt, build the shared
[Fell Beast Oodle1 decoder](../fellbeast/README.md#rebuild) and run the repair
with Python 3.9 or later. Pillow is required for the optional `--preview`
output. Adjust the game and compiler paths for your installation.

```cmd
set "GAME=C:\steam\steamapps\common\Sid Meier's Civilization V"
set "WORK=%TEMP%\malros-rohirrim-repair"
set "SCRIPTS=tools\civart\lotr\rohirrim\scripts"
set "OODLE=%CD%\tools\civart\lotr\fellbeast\scripts\oodle1"
python -B "%SCRIPTS%\fpk.py" "%GAME%\Resource\Common\UnitModels.fpk" "%WORK%" "^(knight\.(gr2|fxsxml)|knight_idlea\.gr2|unitmodels_stringdatabase\.gsd)$"
call "C:\Program Files (x86)\Microsoft Visual Studio 9.0\VC\vcvarsall.bat" x86
pushd "%WORK%"
cl /nologo /MT /EHsc /Tp"%OODLE%\oodle1.c" "%OODLE%\decode.cpp" /Fedecode.exe
popd
python -B "%SCRIPTS%\repair.py" --knight-dir "%WORK%" --decoder "%WORK%\decode.exe" --output "%WORK%\Rohirrim.gr2" --preview "%WORK%\preview.png"
```

Copy the rebuilt GR2 into `Mods/Rohan` and the PNG into this directory.
The script rereads the output and checks the bone data against the stock
Knight, the vertex and index data against the conversion input, and the
material slots and filenames against the mesh groups and wrapper.

## Open points

- Confirm that both meshes draw in Civ V, and check textures and lighting.
- Check joint deformation, lance and shield position during attacks, and
  Knight death animations on the custom meshes. The preview shows some
  stretching around the horse's hindquarters in the mounted idle pose.
- The Rohan horse is stretched along its length to align its leg pivots with
  the Knight skeleton. The Knight's Sword bone has no Rohirrim geometry.
