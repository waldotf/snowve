# Olmec art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | A jaguar paw inside a sun with twelve rays ("Jaguar Sun"), drawn for this mod by `draw_emblem.py` | – |
| `src/portrait.jpg` | Leader icon (Lo-Pok) | [Olmec Colossal Head, San Lorenzo, Veracruz, 1200-600 BC - front](https://commons.wikimedia.org/wiki/File:Olmec_Colossal_Head,_San_Lorenzo,_Veracruz,_1200-600_BC_-_front.jpg), photo by Gary Todd. Cropped to box (0, 346, 3456, 3802) of the 3456×5184 original, scaled to 1024×1024. | CC0 |
| `src/scene.jpg` | Dawn of Man | [Olmec Monument 19, La Venta, 1300-400 BC](https://commons.wikimedia.org/wiki/File:Olmec_Monument_19,_La_Venta,_1300-400_BC.jpg), photo by Gary Todd. Cropped to box (486, 0, 5087, 3450) of the 5184×3456 original, scaled to 2048×1536. | CC0 |
| `src/altar.jpg` | Obsidian Altar icon | [Altar 4 La Venta](https://commons.wikimedia.org/wiki/File:Altar_4_La_Venta_(Ruben_Charles).jpg), photo by Ruben Charles (http://www.rubencharles.com). Cropped to box (160, 60, 1040, 940) of the 1280×960 original, scaled to 1024×1024. | CC BY 2.0 |
| `src/raptor.png`, `src/triceratops.png`, `src/rex.png` | Raptor Scout, Triceratops Pikeman and Rex Rider icons | From the Steam Workshop mod [Wildlife (Reborn)](https://steamcommunity.com/sharedfiles/filedetails/?id=680230366) by LeeS and Xarsus: cells 49, 61 and 41 of `Wildlife_Dinos_Art_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/flag_raptor.png` | Raptor Scout map flag | [Velociraptor silhouette](https://www.phylopic.org/images/8d1c194f-3bf7-4114-a32e-5b895167a017) by Richard Rich, PhyloPic | CC0 |
| `src/flag_triceratops.png` | Triceratops Pikeman map flag | [Triceratops silhouette](https://www.phylopic.org/images/57d2507a-be74-453b-8522-f6993b2fc401) by Richard Rich, PhyloPic | CC0 |
| `src/flag_rex.png` | Rex Rider map flag | [Tyrannosaurus silhouette](https://www.phylopic.org/images/832a47bd-0cd4-4b0e-af7b-db9d7ff81867) by Fred Wierum, PhyloPic | CC BY 4.0 |
| `Mods/Skirmish Mod/Civilization Art/Olmec/velociraptor*`, `raptor_*_anim.gr2`, `triceratops*`, `trex*` | Dinosaur models, textures and animations | From the Steam Workshop mod [Wildlife (Reborn)](https://steamcommunity.com/sharedfiles/filedetails/?id=680230366) (v8): `ART/TRex/` and `ART/Triceratops/`, copied unchanged (not built by the script). | Community art, reused with credit |

The Wildlife (Reborn) description lists no terms of use and points to its CivFanatics thread for credits.

Reused from the game: leader screen (Montezuma's), music (Aztec), strategic view icons (Forest Elephant's).

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/olmec/civart.json`
