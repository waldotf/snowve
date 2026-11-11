# Triumvirate art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Laurel wreath around the numeral III, drawn for this mod by `draw_emblem.py` | – |
| `src/leader_full.png` | Face reference for the leader icon and leader screen (Crassus) | Generated for this mod with the built-in ImageGen tool (Codex): painted head-and-shoulders portrait, 1024×1024. | Generated for this mod |
| `src/leader_cutout.png` | Figure of the leader icon | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: waist-up figure on a transparent background, 1024×1536. | Generated for this mod |
| `src/leader_icon.png` | Leader icon (atlas cell 1) | Built from `src/leader_cutout.png` by `compose_leader_icon.py` (sunburst disc in the civ colors, head above the ring). | Generated for this mod |
| `src/diplo.png` | Leader screen (`Mods/Lek Mod/Civilization Art/Triumvirate/TriumvirateCrassus_Diplo.dds`, shown through `TriumvirateCrassus_Scene.xml`) | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: Crassus in his villa atrium on the Palatine at dusk, 1672×941. | Generated for this mod |
| `src/scene.jpg` | Dawn of Man | [Hubert Robert, The Fire of Rome (1785)](https://commons.wikimedia.org/wiki/File:Hubert_Robert_-_The_Fire_of_Rome_-_Google_Art_Project.jpg), Musée d'art moderne André Malraux, Le Havre. The 3108×2497 original scaled to 2048×1645. | Public domain |
| `src/legio.png` | Legio Mercenaria icon | From the Steam Workshop mod [Rome (Julius Caesar)](https://steamcommunity.com/sharedfiles/filedetails/?id=1409489143) by JFD: the Praetorian Guard icon (art by DMS), cell 4 of `JFD_RomeJulius_IconAtlas_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `Mods/Skirmish Mod/Civilization Art/Triumvirate/Longswordsman_Rome.*`, `sv_Praetorian.dds` | Legio Mercenaria model and strategic view icon | From the same mod: the Praetorian Guard model by Danrell (from his [Civ5 Ancient Unit Pack 01 – Rome](https://forums.civfanatics.com/resources/civ5-ancient-unit-pack-01-rome.19536/)), copied unchanged (not built by the script). | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Triumvirate/TriumvirateLegioFlag_32.dds` | Legio Mercenaria map flag (a legionary's helmet) | From the same mod: `JFD_RomeJulius_UnitFlagAtlas_32.dds`, copied unchanged. | Community art, reused with credit |

The mod's credits list JFD (author), Danrell (unit model), DMS (unit icon) and Leugi (art); its description lists no terms of use.

Reused from the game: Legio Mercenaria animations (Legion), Cohors Vigilum icon (Workshop), music (Greece).

Rebuild the leader icon after changing `src/leader_cutout.png`: `python3 tools/civart/compose_leader_icon.py tools/civart/triumvirate/civart.json`, then the DDS files.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/triumvirate/civart.json`
