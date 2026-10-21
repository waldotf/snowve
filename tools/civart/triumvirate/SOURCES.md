# Triumvirate art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Laurel wreath around the numeral III, drawn for this mod by `draw_emblem.py` | – |
| `src/portrait.jpg` | Leader icon (Crassus) | [Roman Marble Statue Head of Crassus, Louvre](https://commons.wikimedia.org/wiki/File:Roman_Marble_Statue_Head_of_Crassus,_Louvre_(28027339230).jpg), photo by Gary Todd. Cropped to the head: box (1148, 380, 3748, 2980) of the 5184×3456 original, scaled to 1024×1024. | CC0 |
| `src/scene.jpg` | Dawn of Man | [Hubert Robert, The Fire of Rome (1785)](https://commons.wikimedia.org/wiki/File:Hubert_Robert_-_The_Fire_of_Rome_-_Google_Art_Project.jpg), Musée d'art moderne André Malraux, Le Havre. The 3108×2497 original scaled to 2048×1645. | Public domain |
| `src/legio.png` | Legio Mercenaria icon | From the Steam Workshop mod [Rome (Julius Caesar)](https://steamcommunity.com/sharedfiles/filedetails/?id=1409489143) by JFD: the Praetorian Guard icon (art by DMS), cell 4 of `JFD_RomeJulius_IconAtlas_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `Mods/Skirmish Mod/Civilization Art/Triumvirate/Longswordsman_Rome.*`, `sv_Praetorian.dds` | Legio Mercenaria model and strategic view icon | From the same mod: the Praetorian Guard model by Danrell (from his [Civ5 Ancient Unit Pack 01 – Rome](https://forums.civfanatics.com/resources/civ5-ancient-unit-pack-01-rome.19536/)), copied unchanged (not built by the script). | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Triumvirate/TriumvirateLegioFlag_32.dds` | Legio Mercenaria map flag (a legionary's helmet) | From the same mod: `JFD_RomeJulius_UnitFlagAtlas_32.dds`, copied unchanged. | Community art, reused with credit |

The mod's credits list JFD (author), Danrell (unit model), DMS (unit icon) and Leugi (art); its description lists no terms of use.

Reused from the game: leader screen (Augustus'), Legio Mercenaria animations (Legion), Cohors Vigilum icon (Workshop), music (Greece).

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/triumvirate/civart.json`
