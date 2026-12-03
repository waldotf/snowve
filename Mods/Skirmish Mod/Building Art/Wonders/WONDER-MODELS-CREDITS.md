# Custom wonder graphics

Nine Garrisons, Althing, Huey Teocalli, Tintagel Castle and Via Appia visible meshes
and diffuse atlas: original procedural assets authored for this repository in
`tools/wonder-models/`. Includes both completed and half-built geometry.

Ground decals (Skirm_*_Ground*.dds, SkirmWonder_Ground*.dds): painted for this
repository from each model's footprint (`tools/wonder-models/make_ground_decals.py`).

GR2 structure, skeletons, ground quads with their LandmarkShader materials and the
tree-cutter mesh: Firaxis Games / Civilization V, using the locally installed
Mausoleum of Halicarnassus (Ancient Wonders DLC) as the conversion template. Its
building meshes and textures are replaced. The wrappers reference the game's own
Unit_Irradiance.dds, which is not copied here.

Conversion: Nexus Buddy 2 by Deliverator,
https://github.com/deliverator23/Nexus-Buddy-2
commit c42a7f6d1bac7190dec5fd27efe588db91fc24a3.
The tool and its dependencies are not shipped with the modpack.

`Civ5ArtDefines_Expansion2_Wonders.xml`: Firaxis Games / Civilization V: Brave New World,
unchanged copy of the expansion's file with this mod's five wonder entries added
(the only way this modpack can register new wonder art).

Checked in game (previous model version, 2026-12-02): Althing and Via Appia.
