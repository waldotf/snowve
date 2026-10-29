# Wallachia art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/icon_civ.png`, `src/icon_vlad.png`, `src/icon_church.png` | Civ icon, leader icon (Vlad III), Fortified Church icon | Cells 0, 1 and 3 of `JFD_WallachiaAtlas_256.dds` from the Steam Workshop mod [JFD's The Principality of Wallachia (Vlad III Tepes)](https://steamcommunity.com/sharedfiles/filedetails/?id=820785818) by JFD (author) and Janboruta (artwork), unchanged | Community art, reused with credit like the other community civs in this mod |
| `src/icon_viteaz.png`, `src/flag_viteaz.png` | Viteaz icon and map flag | Cell 2 of `JFD_MoldaviaStephenIII_IconAtlas_256.dds` (the Calarasi, icon by Alga) and cell 0 of `JFD_MoldaviaStephenIII_UnitFlagAtlas_32.dds` from the Steam Workshop mod [Moldavia (Stephen III)](https://steamcommunity.com/sharedfiles/filedetails/?id=3524166950) by JFD, unchanged | Community art, reused with credit |
| `src/impaled_forest.png` | Forest of the Impaled icon and build button | Drawn for this mod by `draw_forest.py` | – |
| `Mods/Skirmish Mod/Civilization Art/Wallachia/Calarasi.fxsxml`, `.gr2`, `Calarasi.dds`, `Calarasi_Horse.dds`, `Calarasi_gloss.dds`, `no_gloss.dds`, `sv_Calarasi.dds` | Viteaz model (on the Companion Cavalry's animations) and strategic view icon | From the same Moldavia mod (Art/Graphics/Calarasi), copied unchanged (not built by the script); the mod credits Danrell's Ancient Unit Packs (Mongol, Turkey) | Community art, reused with credit |
| `WallachiaAlpha_*.dds`, `Wallachia_DoM.dds` | Alpha civ icon, Dawn of Man (Janboruta) | `JFD_WallachiaAlphaAtlas_*.dds` and `Janboruta_Wallachia_DOM.dds` from JFD's Wallachia mod, copied unchanged and renamed (not built by the script) | Community art, reused with credit |

Neither mod's description lists terms of use.

Not used from JFD's Wallachia mod: the leader screen (the game does not load leader scene XMLs from the mod pack), the map image (the mod uses `generic_map.dds` for all civs), the defeat screens, the promotion atlas, the Lefegii, and the music (film soundtracks).

Reused from the game: the leader screen (Casimir III's), the Forest of the Impaled's model (Fort), the Fortified Church's model (Temple), the Viteaz's sounds (Knight), music (Poland).

Rebuild the atlas and the flag after changing a source: `python3 tools/civart/wallachia/draw_forest.py`, then `python3 tools/civart/build_civ_art.py tools/civart/wallachia/civart.json`
