# Paraguay art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Star of May inside a wreath, after the coat of arms of Paraguay, drawn for this mod by `draw_emblem.py` | – |
| `src/portrait.jpg` | Leader icon (Francisco Solano López) | [Aurelio García, Solano López (1866)](https://commons.wikimedia.org/wiki/File:Solano_Lopez_1866_by_Garcia.jpg). Cropped to the head: box (460, 110, 940, 590) of the 1294×1780 original, scaled to 1024×1024. | Public domain |
| `src/scene.jpg` | Dawn of Man | [Cándido López, Trinchera de Curupaytí (1899)](https://commons.wikimedia.org/wiki/File:C%C3%A1ndido_Lopez_-_Trinchera_de_Curupayt%C3%AD_-_Google_Art_Project_(iQFskrK0ykULXw).jpg), Museo Nacional de Bellas Artes, Buenos Aires. Cropped to box (2200, 0, 4233, 1525) of the 4679×1525 original, scaled to 2048×1536. | Public domain |
| `src/mbarete.png` | Mbareté icon | From the Steam Workshop mod [Paraguay Civilization [BNW]](https://steamcommunity.com/sharedfiles/filedetails/?id=234630185) by Leugi, JanBoruta and Viregel: the Acá Carayá unit portrait (by JanBoruta), cell 4 of `ParaguayIcons256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `Mods/Skirmish Mod/Civilization Art/Paraguay/aca_caraya.fxsxml`, `.gr2`, `_diff.dds`, `_sref.dds`, `sv_caraya.dds` | Mbareté model and strategic view icon | From the same mod: the Acá Carayá model, copied unchanged (not built by the script). The same files are in Uighur_Caesar's Paraguay (Solano Lopez), which took them from this mod. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Paraguay/ParaguayMbareteFlag_32.dds` | Mbareté map flag (a plumed helmet) | From the same mod: `flag_caraya.dds`, copied unchanged. | Community art, reused with credit |

The mod's description lists no terms of use.

Reused from the game: leader screen (Pedro II's), Mbareté animations (Cavalry), Red de Estancias icon (Stable), music (Brazil).

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/paraguay/civart.json`
