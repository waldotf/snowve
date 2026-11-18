# Nazgûl Fell Beast

![Fell Beast in flight with a close-up of the mounted Nazgûl](preview.png)

The model preserves the dragon's 111-bone skeleton and six skinned meshes. A
seventh mesh carries the MEC rider, cloak, and sword just behind the wing roots.
The build bakes the mounted Conquistador
idle pose, removes the rider mesh's lance, and moves the sword to the right hand.
The beast's DXT1 texture is darker and less saturated across the original mip
chain. The rider uses the original diffuse and specular textures.

## Rider visibility and scale

The original build registered the rider in both the file's `Meshes` array and
the model's `MeshBindings`, but gave every vertex one bone with full weight.
That's the likely cause of the missing draw. Granny's exporter treats
single-bone meshes as candidates for the rigid format, and Civ V modders have
reported meshes that appeared in Granny Viewer as rigid and disappeared in-game.
The previous preview directly skinned every mesh and supplied its diffuse DDS
by name, bypassing the engine's draw and material setup. The rider now uses
`spine03` and `spine02` with weights of 254/255 and 1/255. Across 11 samples in
each clip, the second influence shifted the rider by at most 0.04 model units
relative to full weight on `spine03`. [Granny development history](https://www.radgametools.com/granny/history.html), [Civ V mesh troubleshooting](https://forums.civfanatics.com/threads/howto-new-unit-creation.392985/page-10).

| Reference | Meshes / model bindings | Vertex layout | Bone bindings per mesh |
| --- | ---: | --- | --- |
| GoT black dragon | 6 / 6 | 40 bytes | 8–29 |
| Rohirrim | 2 / 2 | 40 bytes | 16 and 28 |
| Stock Knight | 2 / 2 | 68 bytes | 17 and 32 |
| Original Fell Beast rider | 7 / 7 in the model | 40 bytes | 1 |
| Rebuilt Fell Beast rider | 7 / 7 in the model | 40 bytes | 2 |

The 40-byte type has float3 position, four normalized byte weights, four byte
indices, float3 normal, and float2 UV. The Knight adds float3 tangent and
binormal and uses float3 UVs and 16-bit topology indices. The rider now shares
the dragon's exact vertex type and keeps 32-bit indices. Its one triangle group
uses material index 0, with an explicit material binding like the dragon and
Knight. Both bone names resolve in the original 111-bone skeleton, and the
bone records have zero OBBs and empty triangle lists like the reference meshes.
All the reference meshes and models have empty `ExtendedData`. The Knight also
registers vertex data and topology at file level. Those arrays are empty in
the GoT dragon, Rohirrim, and the Fell Beast.

The old rider material's Granny maps still pointed to the stock Conquistador
diffuse and specular files even though its shader parameters named the custom
Rider DDS files. It also supplied its own `AlphaValuesS` data slot. The builder
now clones the working GoT `UnitShader_Skinned` material, which supplies texture
names only through `ExtendedData` and leaves `AlphaValuesS` to the engine. It
substitutes the two rider DDS names and writes exact-case basename matches in
`LotRFellBeast.fxsxml`. The stock Knight has absolute authoring paths in the GR2
and basenames in its wrapper, so those paths are unnecessary for stock assets.
GoT's wrapper has no explicit texture entries. The exact lookup order and
case rules for custom assets have yet to be tested in the engine.

The art member scale is **0.30**, between the grown (0.25) and adult (0.35)
black dragon entries in the archive's `XML/Dragons_Art.xml`. The archive's
separate `XML/Unit_Black_Dragon_Art.xml` uses 0.10. The GR2 headers give MEC
39.37 units per meter and the GoT dragon 10.70. The build converts rider offsets
from the pelvis by `10.70 / 39.37` before placing them in dragon coordinates.
The member scale then applies to both meshes.

| Bind-space bounding box | X | Y | Z |
| --- | --- | --- | --- |
| Dragon | −384.82 to 305.57 | −420.58 to 420.58 | −1.42 to 346.27 |
| Rider | 72.02 to 92.43 | −15.04 to 9.27 | 186.49 to 230.60 |

The rider is 44.11 dragon units tall including the sword, giving a scaled
Z span of 13.23. For comparison, the stock Knight rider spans 119.83 model units,
or 14.38 at its 0.12 art scale.

## Sources

- The black mesh and skin come from `Art/Dragons` in [Winter is Coming to Civ Deluxe](https://steamcommunity.com/sharedfiles/filedetails/?id=730678316). Deliverator converted the dragon from *Wildlife Park 2* and credits Nomad or What for the effects work on the earlier release. The individual *Wildlife Park 2* model artist is unknown. [Original CivFanatics release](https://forums.civfanatics.com/threads/flying-dragon.563572/), [continuous flight release](https://forums.civfanatics.com/resources/flying-dragon-continuously-flying-version.25384/).
- The GoT `Art/DragonBlack` fight, hurt, idle, and landing files all contain the fly clip. The distinct versions come from `Art` in xalauch's [[GFC] Dark Elves](https://steamcommunity.com/sharedfiles/filedetails/?id=699825423). [Fantasy Army](https://steamcommunity.com/sharedfiles/filedetails/?id=974922021) has the flying variants and a separate ground-dragon rig.
- The rider is `Mods/LotR/LotRMECNazgul.gr2` from Yenyang and contributors' [Middle Earth Civilizations](https://steamcommunity.com/sharedfiles/filedetails/?id=257882191). The existing model's mounted idle pose comes from the stock Spanish Conquistador clip.

## Rebuild

1. Extract `Art/Dragons` from the GoT archive and `Art/dragon_*.gr2` from the Dark Elves archive into separate temporary directories. Use Workshop IDs `730678316` and `699825423` to locate the cached archives.
2. In a Visual C++ developer prompt, set `SCRIPTS` to this directory's `scripts` path and run the following from a temporary build directory. The decoder uses OpenGR2's MPL-2.0 Oodle1 implementation, derived from Arbos's nwn2mdk. [OpenGR2](https://github.com/arves100/opengr2), [nwn2mdk decoder](https://github.com/Arbos/nwn2mdk/blob/master/nwn2mdk-lib/gr2_decompress.cpp).

   ```cmd
   cl /nologo /MT /EHsc /Tp"%SCRIPTS%\oodle1\oodle1.c" "%SCRIPTS%\oodle1\decode.cpp" /Fe:decode.exe
   ```

3. Run the builder with Python 3.9+ and Pillow. The script extracts the stock rider pose and its string table from `SpanishModels.fpk` locally and writes the 16 game files to the staging directory.

   ```cmd
   python -B "%SCRIPTS%\build.py" --got GOT_EXTRACT --dark-elves DARK_ELVES_EXTRACT --game CIV5_DIR --decoder decode.exe --output staging --preview preview.png
   ```

4. Copy the staged `LotRFellBeast*` files into `Mods/LotR` and the preview here.

## Animation and verification

Movement uses fly and stop-to-hover. Normal idle and shuffle use hover. Fortify
uses landing, grounded idle, and fidget. Combat uses the original fight clip for
melee, charge strikes, and city attacks. The only timed triggers are melee
contact cues. Bombard defense uses hurt, and death uses die and dead.

The builder reopens the model, compares its dragon geometry, weights and skeleton
with the source, checks rider bounds, skin weights and shader parameters, and
verifies all animation tracks and asset references. The preview now reads
model bindings and resolves diffuse textures from the bound materials. The stock
textures and animation graphs referenced by the wrapper were found in the
installed Civ V archives. Rider visibility, action blending, melee contact timing,
and placement over map tiles remain to be checked in Civ V with the rebuilt pack.
