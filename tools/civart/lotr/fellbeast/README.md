# Nazgûl Fell Beast

![Fell Beast and mounted Nazgûl in two hover poses](preview.png)

The model preserves the dragon's 111-bone skeleton and six skinned meshes. A
seventh mesh carries the MEC rider, cloak, and sword with full weight on
`spine03`, just behind the wing roots. The build bakes the mounted Conquistador
idle pose, removes the rider mesh's lance, and moves the sword to the right hand.
The beast's DXT1 texture is darker and less saturated across the original mip
chain. The rider uses the original diffuse and specular textures.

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
with the source, checks rider geometry and its binding, verifies all animation
tracks and asset references, and renders the PNG from the result. The stock
textures and animation graphs referenced by the wrapper were found in the
installed Civ V archives. Engine loading, action blending, melee contact timing,
and placement over map tiles remain to be checked in Civ V.
