# Atlantis art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Trident drawn for this mod | – |
| `src/leader_full.png` | Face reference for the leader icon and leader screen (Amphitrite) | Generated for this mod with the built-in ImageGen tool (Codex): painted head-and-shoulders portrait, 1024×1024. | Generated for this mod |
| `src/leader_cutout.png` | Figure of the leader icon | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: waist-up figure on a transparent background, 1024×1536. | Generated for this mod |
| `src/leader_icon.png` | Leader icon (atlas cell 1) | Built from `src/leader_cutout.png` by `compose_leader_icon.py` (sunburst disc in the civ colors, head above the ring). | Generated for this mod |
| `src/diplo.png` | Leader screen (`Mods/Lek Mod/Civilization Art/Atlantis/AtlantisAmphitrite_Diplo.dds`, shown through `AtlantisAmphitrite_Scene.xml`) | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: Amphitrite in her throne hall, 1672×941. | Generated for this mod |
| `src/scene.jpg` | Dawn of Man | [Mosaic of Neptune and Amphitrite, Herculaneum](https://commons.wikimedia.org/wiki/File:Neptune_Amphitrite_mosaic_Herculaneum.jpg), photo by Jebulon. Cropped to box (0, 187, 4502, 2719) of the 4502×3056 original, scaled to 1920×1080. | CC0 |
| `src/thalamako.png` | River Guardian icon | From the Steam Workshop mod [Atlantean Civilization – New Atlantis Version](https://steamcommunity.com/sharedfiles/filedetails/?id=786192116) by DTurner: the Thalamako unit portrait, `Icon_THALAMAKO256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `Mods/Skirmish Mod/Civilization Art/Atlantis/thalamako.fxsxml`, `.gr2`, `_diff.dds`, `sv_thalamako.dds` | River Guardian model and strategic view icon | From the same mod: the Thalamako model, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Atlantis/AtlantisGuardianFlag_32.dds` | River Guardian map flag (a feathered crown) | From the same mod: `flag_thalamako.dds`, renamed. | Community art, reused with credit |
| `src/galea.png` | Atlantean Cargo Ship icon | From the Steam Workshop mod [MC's Minoans](https://steamcommunity.com/sharedfiles/filedetails/?id=382652213) (art by Sukritact, unit model by Leugi): the galea portrait, cell 3 of `MC_Minoa_256.dds`, unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Atlantis/minoan_galea.fxsxml`, `.gr2`, `_diff.dds`, `_sref.dds`, `sv_galea.dds` | Atlantean Cargo Ship model and strategic view icon | From the same mod: Leugi's galea model, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Atlantis/AtlantisGaleaFlag_32.dds` | Atlantean Cargo Ship map flag (a galley) | From the same mod: `GaleaFlag.dds`, renamed. | Community art, reused with credit |

Neither mod's description lists terms of use. MC's Minoans credits Pouakai (XML), Sukritact (art, Lua), Leugi (unit model, leaderhead), JFD (Lua), Reedstilt (pedias).

Reused from the game: River Guardian animations (Spearman), Atlantean Cargo Ship animations (Carthaginian Quinquereme), music (Greece).

Rebuild the leader icon after changing `src/leader_cutout.png`: `python3 tools/civart/compose_leader_icon.py tools/civart/atlantis/civart.json`, then the DDS files.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/atlantis/civart.json`
