# Skyrim art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ emblem, alpha icon, Dovahkiin map flag and badge | Skyrim dragon symbol cut out of cell 3 of `CivSymbolsColor256_TES.dds` (white silhouette on transparency) | Community art, reused with credit |
| `src/dragonborn.png` | Leader icon (the Dragonborn) and Dovahkiin icon (with emblem badge) | Cell 0 (Ysgramor) of `LeaderPortraits256_TES.dds`, upscaled | Community art, reused with credit |
| `src/sovngarde.png` | Sovngarde icon | Cell 2 (Shrine of Talos) of `BuildingSymbolsColor256_TES.dds`, upscaled | Community art, reused with credit |
| `src/scene.jpg` | Dawn of Man | `YsgramorDOM.dds`, converted | Community art, reused with credit |

All four come from the Steam Workshop mod [The Elder Scrolls Civilization V Pack (BNW + GK)](https://steamcommunity.com/sharedfiles/filedetails/?id=162011675). The mod description lists no terms of use.

Reused from the game: the leader screen (Harald Bluetooth's), city art and music (Denmark), the Dovahkiin's model and sounds (Spearman), Sovngarde's model (Temple).

Rebuild after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/skyrim/civart.json`
