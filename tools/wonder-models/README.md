# Custom wonder model sources

Five original, stylized low-poly wonder models, converted to GR2 and registered
in the repository modpack with half-built states. Althing and Via Appia were checked
in game on 2026-12-02 (visible, size roughly right); these are not historically
surveyed reconstructions.
Great Firewall is excluded.

Second geometry pass: projecting curved hip roofs and slender gate details for
Nine Garrisons; irregular rock formations and smaller seating stones for Althing;
twin summit-reaching stairs, columns and cornice panels for Huey; broken wall
profiles and irregular cliffs for Tintagel; rounded roadside monuments, milestones
and irregular paving for Via Appia. Large rectangular terrain plinths have been
replaced by thin irregular patches (Tintagel retains a cliff).

The next geometry pass adds vermilion gatehouse trim to Nine Garrisons, a
clearer assembly crescent and stone approach to Althing, stronger terrace
bands and two colored summit shrines to Huey Teocalli, a ruined gate arch
to Tintagel Castle, and a freestanding Roman arch to Via Appia. The
half-built meshes include the matching foundations and unfinished piers.

The open-ground draft removes the decorative terrain mesh from Nine Garrisons
and Althing. Both stages of Via Appia share a narrow roadbed, and both stages of
Tintagel share a smaller rock spur with a recess at the gate. Huey Teocalli
retains its stone plinth. The packaged GR2s were rebuilt from these sources on
2026-12-03 (test build W3); W1 and W2 still had the terrain meshes.

Material pass 6 draws on Ming frontier brickwork and roof tiles for Nine
Garrisons, turf-and-stone booths with woollen covers for Althing, and painted
stucco for Huey Teocalli. The Templo Mayor's two shrines retain muted red and
blue-green accents. Via Appia pairs dark paving with pale travertine-style stone.

Material pass 3 adds an original 1024 x 512 atlas with eight material regions,
polygon-continuous planar UV projection, brick joints, roof tiles, cracks and
weathering. Diffuse, tangent-space normal (+Y), height and grayscale specular maps
are supplied. Atlas regions have eight-pixel edge padding. This is a reusable
material atlas, not a unique non-overlapping bake. Small faces use a cropped
portion of their material to keep detail density more consistent.

These remain stylized drafts. Reference review, final UV/art direction, terrain
blending and inspection at actual Civ V camera distances remain outstanding.
`preview.png` is the previous flat-color geometry pass; `preview-materials.png`
is the current textured pass. `map-scale-preview.png` shows 200-pixel thumbnails
for readability comparison only: it is not calibrated to Civ V's camera.
The software renderer samples the actual diffuse atlas with flat face lighting;
it does not apply the supplied normal/specular maps or simulate Civ V's renderer.

| Building | Source folder | Current art tag |
| --- | --- | --- |
| Nine Garrisons | `assets/nine_garrisons` | `SKIRM_WONDER_NINE_GARRISONS` |
| Althing | `assets/althing` | `SKIRM_WONDER_ALTHING` |
| Huey Teocalli (`BUILDING_LAKE_WONDER`) | `assets/huey_teocalli` | `SKIRM_WONDER_HUEY_TEOCALLI` |
| Tintagel Castle | `assets/tintagel_castle` | `SKIRM_WONDER_TINTAGEL_CASTLE` |
| Via Appia (`BUILDING_APPIAN`) | `assets/via_appia` | `SKIRM_WONDER_VIA_APPIA` |

Each folder contains a triangulated Z-up OBJ, MTL, a self-contained Y-up GLB for
inspection in glTF viewers, four maps as PNG and uncompressed DDS, a textured
preview and a thumbnail. GLB embeds the diffuse atlas and uses a matte material;
normal/specular maps remain separate to avoid assuming a target shader setup.
Authoring geometry and texture pixels are generated here. The packaged GR2s also
retain Firaxis's wonder skeletons and two-triangle TreeCut from the local template;
see the packaged `WONDER-MODELS-CREDITS.md`. MTL references height as a bump map and specular as `map_Ks`;
applications may interpret these differently.

Regenerate with Python 3.9+ and Pillow:

```powershell
python tools/wonder-models/build_models.py
python tools/wonder-models/build_construction.py
python tools/wonder-models/validate_assets.py
```

`manifest.json` records vertex and triangle counts. Authoring units are arbitrary;
scale and placement must be matched against the target wonder template.
Validation checks exported triangle areas, finite coordinates, OBJ indices,
material atlas bounds, PNG/DDS decoding, GLB buffer layout and unit normals.
It does not validate the Civ V engine or target shader compatibility.

## Construction model sources

Each wonder now also has a separate `<name>_hb.obj` and `<name>_hb.glb` in its
existing asset folder. These use the same material atlas, authoring origin and
terrain coordinates as the completed version. `construction-manifest.json`
records the intended `UnderConstruction` mapping. This manifest is build metadata,
not a Civ V art-definition file.

- Nine Garrisons: low compound walls, unfinished towers and timber scaffolds.
- Althing: existing natural escarpment, a partly prepared assembly area and hut frames.
- Huey Teocalli: three completed tiers, partial stairs, scaffolding and a lifting frame.
- Tintagel: the same cliff with foundation walls, scaffolding and stone supplies.
- Via Appia: prepared roadbed, partial paving, unfinished monuments and survey stakes.

`construction-preview.png` shows the five construction meshes. Each asset folder
also has its own construction preview. These are one static half-built state per
wonder, not animated workers, progress-driven stages or additional UI icons.
The timber currently uses the brown earth material region; a separate wood
material may be authored during final art refinement.

Both mesh states are now embedded in each packaged GR2. Separate `_hb` filenames
alone are not sufficient for a city wonder: the original three-model structure
and the standard wonder decision tree are retained.

## Game integration

`Mods/Skirmish Mod/Building Art/Wonders/` contains five GR2s and FXSXML wrappers,
two shared DDS textures and `Civ5ArtDefines_Expansion2_Wonders.xml`.
Exactly five `Buildings.ArtDefineTag` values in `Override/CIV5Units.xml` are changed.

### How the art types are registered

The game never reads a `<WonderDefines>` file of this package. That was tested in game
on 2026-12-02. In the package root, in `Buildings/Wonders/` or in `Mods/` it made no difference.
A building pointing to an unknown wonder art type makes its whole city
disappear as soon as the wonder is under construction. That is what happened with the
first integration on 2026-11-17 (`bcbe9729`, removed in `dca7e07f`).

Loose files in `Mods/` do replace official files of the same name, also art define
files. `Civ5ArtDefines_Expansion2_Wonders.xml` is therefore a copy of BNW's file (its
eight wonders unchanged) with our five `WonderArtInfo` entries between the
`SKIRM CUSTOM WONDERS` markers. `package_wonders.py` rewrites only that block;
`verify_game_assets.py` checks that BNW's eight entries are still there. Every player
has BNW, so every player loads the copy. Do not add `<WonderDefines>` to
`MPModsPack.Civ5Pkg`.
The existing production icons and completion splash pictures are unchanged.

Since W4 each GR2 is built on the Mausoleum of Halicarnassus (DLC_06) as its template,
like Firaxis' own DLC wonders: models `HB_Ground`, `HB_Halicarnassus`, `Tree_Cutter`,
`Ground`, `Halicarnassus`. `Gr2Convert --landmark-wonder` replaces the two building
meshes with our sources (`BuildingShader`, shared atlas) and keeps the template's ground
quads and their `LandmarkShader` materials, pointing them at this wonder's decals
(`Skirm_<name>_Ground.dds`, `Skirm_<name>_GroundHB.dds`, painted by
`make_ground_decals.py` from each model's footprint, soft and frayed towards the
terrain) plus a flat `SkirmWonder_GroundSREF.dds` and `SkirmWonder_GroundHeight.dds`.
The wrappers list every texture and, like the DLC wonders, carry no decision tree.
Until W3 the template was Hagia Sophia (three models, no ground decal).

Scale: one source unit is `WORLD_PER_UNIT` = 1.92 game units (1.2 until W1, 1.44 in W3),
from BR2 scale `BR2_SCALE` = 7.68 times art scale `ART_SCALE` = 0.25, all in
`export_br2.py`. The art scale also sizes the template's ground quad (about 40 game
units), which has to cover every footprint. Since W5 the buildings are also stretched
1.5x in height (`HEIGHT_SCALE`); footprints and ground decals keep their size.

Material pass 7 (`materials.py`) is warmer and brighter. Pass 8 (W6) grows the atlas to
1024 x 1024 (`ATLAS`) for three more tiles: `rock` (warm grey-brown, Althing's rocks),
`paving` (lighter basalt with joints, Via Appia) and `roof2` (warmer tiles, every other
Nine Garrisons compound). W6 also gives Althing five turf-roofed booths, Via Appia wider
kerbs and every Nine Garrisons compound a red gate frame. Content pass for W4: Althing's
escarpment is higher, its booths stand closer with turf roofs and a tall red flag;
Via Appia's arch and tombs, Tintagel's keep and the central Nine Garrisons compound
are taller. No installed game files were modified.

`native-verification.json` records successful independent reads of all five
packaged files without the source GSD. Model/mesh counts, stage triangle counts,
shader bindings, asset hashes, XML references and DDS layout are checked.
In game (2026-12-02): Althing and Via Appia show their models at roughly the right
size; the city stays visible. Huey Teocalli, Tintagel Castle and Nine Garrisons, the
half-built stages in detail, and a multiplayer game are not checked yet.

## Rebuild the game assets

Requires Windows .NET Framework 4.x, Python/Pillow, Git and a local Civ V install.
No Blender installation is needed: `export_br2.py` exports directly from OBJ.
Players only need the modpack, not these build tools.

Clone [Deliverator's Nexus Buddy 2](https://github.com/deliverator23/Nexus-Buddy-2)
into `.toolchain/nexus-buddy` and use commit
`c42a7f6d1bac7190dec5fd27efe588db91fc24a3` (the version used here). Then run:

```powershell
.\tools\wonder-models\convert_wonders.ps1 -GamePath "C:\Steam\steamapps\common\Sid Meier's Civilization V"
```

The script reads only `hagia_sophia.gr2` and its GSD from the local
`Resource/Common/WonderModels.fpk` into the ignored toolchain, builds Nexus Buddy
and the headless driver, exports BR2s, converts both model states, stages the
repository package and runs native verification. Outputs use fresh run folders.
Nexus Buddy may require execution outside a sandbox to access its registry config.
If `HKCU\Software\Firaxis\Tools\ToolAssetPath` is absent, the script temporarily
creates it pointing to an isolated Dummy directory, then removes its own value in
`finally`. Existing values are preserved. .NET 4 targeting warnings occurred on
this machine, but compilation and the native round-trip checks succeeded.

Primary tool documentation:
- [Deliverator's Civilization Blender scripts](https://github.com/deliverator23/Civilization-Blender-Scripts)
- [Wonder and building mesh replacement workflow](https://forums.civfanatics.com/threads/modding-3d-graphics-for-wonders-buildings-citystyles-etc.519418/)
- [Nexus Buddy 2](https://forums.civfanatics.com/threads/nexus-buddy-2-granny-editor-for-civ-5.496855/)
