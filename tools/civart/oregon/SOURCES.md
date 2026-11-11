# Oregon art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Covered wagon of the Oregon Trail, drawn for this mod by `draw_emblem.py` | – |
| `src/leader_full.png` | Face reference for the leader icon and leader screen (John McLoughlin) | Generated for this mod with the built-in ImageGen tool (Codex): painted head-and-shoulders portrait, 1024×1024. | Generated for this mod |
| `src/leader_cutout.png` | Figure of the leader icon | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: waist-up figure on a transparent background, 1024×1536. | Generated for this mod |
| `src/leader_icon.png` | Leader icon (atlas cell 1) | Built from `src/leader_cutout.png` by `compose_leader_icon.py` (sunburst disc in the civ colors, head above the ring). | Generated for this mod |
| `src/diplo.png` | Leader screen (`Mods/Lek Mod/Civilization Art/Oregon/OregonMcLoughlin_Diplo.dds`, shown through `OregonMcLoughlin_Scene.xml`) | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: McLoughlin in the Chief Factor's house at Fort Vancouver, 1672×941. | Generated for this mod |
| `src/scene.jpg` | Dawn of Man | [Albert Bierstadt, Emigrants Crossing the Plains, or The Oregon Trail (1869)](https://commons.wikimedia.org/wiki/File:Emigrants_Crossing_the_Plains,_or_The_Oregon_Trail_(Albert_Bierstadt),_1869.jpg), Butler Institute of American Art. Cropped to box (259, 0, 1500, 931) of the 1500×931 original, scaled to 2048×1536. | Public domain |
| `src/wagon.png` | Wagon Train icon | From the Steam Workshop mod [Oregon State](https://steamcommunity.com/sharedfiles/filedetails/?id=452653975) (leader John Whiteaker): the Pioneer unit portrait, cell 2 of `OR_IconAtlas256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/wagon_flag.png` | Wagon Train map flag (`OregonWagonFlag_32.dds`, built by `flag.json`) | From the same mod: the covered wagon silhouette, cell 6 of `OR_IconAtlas256.dds`, with the faint circle around it removed. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Oregon/SupplyTrain.fxsxml`, `.gr2`, `_diff.dds`, `_sref.dds` | Wagon Train model | Wolfdog's SupplyTrain model, copied unchanged from Oregon State (the same files are in [Octoski's Cascadia](https://steamcommunity.com/sharedfiles/filedetails/?id=296125107), which credits Wolfdog). | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Oregon/sv_oregon_wagon.dds` | Wagon Train strategic view icon | From Oregon State: `SV_ORsettler.dds`, renamed. | Community art, reused with credit |
| `src/frontier_post.png` | Frontier Post icon and build button | From the Steam Workshop mod [Oregon by Sir Ocean](https://steamcommunity.com/sharedfiles/filedetails/?id=2637325614): the Fur Trading Post portrait, cell 7 of `OR_IconAtlas256.dds`, unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Oregon/FTP.*`, `FTPHB.*`, `FTPPL.*`, `iroqueseMarket_cm.dds`, `iroqueseWall_cm.dds`, `iroqueseWorkshop_cm.dds` | Frontier Post model (built, under construction, pillaged) | From Oregon by Sir Ocean: DJSHenninger's Fur Trading Post asset, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Oregon/sv_oregon_frontier_post.dds` | Frontier Post strategic view icon | From Oregon by Sir Ocean: `OR_SV_FTP.dds`, renamed. | Community art, reused with credit |

Neither mod's description lists terms of use. Oregon State credits Wolfdog for the settler model; Oregon by Sir Ocean credits DJSHenninger for the Fur Trading Post asset and the icon backgrounds.

Reused from the game: Wagon Train animations (Chariot Archer), music (America).

Rebuild the leader icon after changing `src/leader_cutout.png`: `python3 tools/civart/compose_leader_icon.py tools/civart/oregon/civart.json`, then the DDS files.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/oregon/civart.json` and `python3 tools/civart/build_civ_art.py tools/civart/oregon/flag.json`
