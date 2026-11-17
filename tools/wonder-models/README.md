# Custom wonder model sources

Five original, stylized low-poly models for this mod. These are work-in-progress source
assets, not historically surveyed reconstructions or game-ready replacements.
Great Firewall is excluded.

Second geometry pass: projecting curved hip roofs and slender gate details for
Nine Garrisons; irregular rock formations and smaller seating stones for Althing;
twin summit-reaching stairs, columns and cornice panels for Huey; broken wall
profiles and irregular cliffs for Tintagel; rounded roadside monuments, milestones
and irregular paving for Via Appia. Large rectangular terrain plinths have been
replaced by thin irregular patches (Tintagel retains a cliff).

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

| Building | Source folder | Existing art tag |
| --- | --- | --- |
| Nine Garrisons | `assets/nine_garrisons` | `PORCELAIN TOWER` |
| Althing | `assets/althing` | `PETRA` |
| Huey Teocalli (`BUILDING_LAKE_WONDER`) | `assets/huey_teocalli` | `THE HANGING GARDENS` |
| Tintagel Castle | `assets/tintagel_castle` | `PORCELAIN TOWER` |
| Via Appia (`BUILDING_APPIAN`) | `assets/via_appia` | `PORCELAIN TOWER` |

Each folder contains a triangulated Z-up OBJ, MTL, a self-contained Y-up GLB for
inspection in glTF viewers, four maps as PNG and uncompressed DDS, a textured
preview and a thumbnail. GLB embeds the diffuse atlas and uses a matte material;
normal/specular maps remain separate to avoid assuming a target shader setup.
All geometry and texture pixels are generated here; no third-party model assets
are included. MTL references height as a bump map and specular as `map_Ks`;
applications may interpret these differently.

Regenerate with Python 3.9+ and Pillow:

```powershell
python tools/wonder-models/build_models.py
python tools/wonder-models/validate_assets.py
```

`manifest.json` records vertex and triangle counts. Authoring units are arbitrary;
scale and placement must be matched against the target wonder template.
Validation checks exported triangle areas, finite coordinates, OBJ indices,
material atlas bounds, PNG/DDS decoding, GLB buffer layout and unit normals.
It does not validate the Civ V engine or target shader compatibility.

## Integration status and remaining work

No gameplay XML, packaged art definitions, DLL, or existing model has been changed.
The current art references remain functional while conversion is outstanding.

1. Import each OBJ into Blender with Z up and retain its UVs. Consolidate the
   materials onto the supplied atlas as required by the chosen Civ V shader.
2. Prepare the mesh for the Civ V exporter, including its expected skeleton/root
   and material settings. Convert supplied normal/specular maps to the shader's
   required channel packing, compression, mipmaps and normal-map convention.
3. Export BR2 using Deliverator's Blender scripts and use Nexus Buddy 2 to replace
   meshes in an appropriate wonder GR2 template. Wonders can contain multiple
   models: preserve or author the construction stages as well as the final model.
4. Create distinct wonder art definitions and asset references in the mod's actual
   art packaging pipeline. Changing only `Buildings.ArtDefineTag` does not import
   a model. Do not point the five buildings at undefined art tags.
5. Check DDS format, scale, origin, construction stages, texture paths, lighting,
   city placement and visibility in Civ V. Test existing saves and multiplayer
   asset parity before distributing the mod.

The converter and Blender were not available on PATH when these sources were
created. No GR2 conversion or in-game validation has been performed.

Primary tool documentation:
- [Deliverator's Civilization Blender scripts](https://github.com/deliverator23/Civilization-Blender-Scripts)
- [Wonder and building mesh replacement workflow](https://forums.civfanatics.com/threads/modding-3d-graphics-for-wonders-buildings-citystyles-etc.519418/)
- [Nexus Buddy 2](https://forums.civfanatics.com/threads/nexus-buddy-2-granny-editor-for-civ-5.496855/)
