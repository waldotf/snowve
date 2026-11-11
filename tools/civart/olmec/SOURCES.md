# Olmec art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | A jaguar paw inside a sun with twelve rays ("Jaguar Sun"), drawn for this mod by `draw_emblem.py` | – |
| `src/leader_full.png` | Face reference for the leader icon and leader screen (Lo-Pok) | Generated for this mod with the built-in ImageGen tool (Codex): painted head-and-shoulders portrait, 1024×1024. | Generated for this mod |
| `src/leader_cutout.png` | Figure of the leader icon | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: waist-up figure on a transparent background, 1024×1536. | Generated for this mod |
| `src/leader_icon.png` | Leader icon (atlas cell 1) | Built from `src/leader_cutout.png` by `compose_leader_icon.py` (sunburst disc in the civ colors, head above the ring). | Generated for this mod |
| `src/diplo.png` | Leader screen (`Mods/Lek Mod/Civilization Art/Olmec/OlmecLoPok_Diplo.dds`, shown through `OlmecLoPok_Scene.xml`) | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: Lo-Pok before a carved throne at San Lorenzo, 1672×941. | Generated for this mod |
| `src/scene.jpg` | Dawn of Man | [Olmec Monument 19, La Venta, 1300-400 BC](https://commons.wikimedia.org/wiki/File:Olmec_Monument_19,_La_Venta,_1300-400_BC.jpg), photo by Gary Todd. Cropped to box (486, 0, 5087, 3450) of the 5184×3456 original, scaled to 2048×1536. | CC0 |
| `src/altar.jpg` | Obsidian Altar icon | [Altar 4 La Venta](https://commons.wikimedia.org/wiki/File:Altar_4_La_Venta_(Ruben_Charles).jpg), photo by Ruben Charles (http://www.rubencharles.com). Cropped to box (160, 60, 1040, 940) of the 1280×960 original, scaled to 1024×1024. | CC BY 2.0 |
| `src/raptor.png`, `src/triceratops.png`, `src/rex.png` | Raptor Scout, Triceratops Pikeman and Rex Rider icons | From the Steam Workshop mod [Wildlife (Reborn)](https://steamcommunity.com/sharedfiles/filedetails/?id=680230366) by LeeS and Xarsus: cells 49, 61 and 41 of `Wildlife_Dinos_Art_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/flag_raptor.png` | Raptor Scout map flag | [Velociraptor silhouette](https://www.phylopic.org/images/8d1c194f-3bf7-4114-a32e-5b895167a017) by Richard Rich, PhyloPic | CC0 |
| `src/flag_triceratops.png` | Triceratops Pikeman map flag | [Triceratops silhouette](https://www.phylopic.org/images/57d2507a-be74-453b-8522-f6993b2fc401) by Richard Rich, PhyloPic | CC0 |
| `src/flag_rex.png` | Rex Rider map flag | [Tyrannosaurus silhouette](https://www.phylopic.org/images/832a47bd-0cd4-4b0e-af7b-db9d7ff81867) by Fred Wierum, PhyloPic | CC BY 4.0 |
| `Mods/Skirmish Mod/Civilization Art/Olmec/velociraptor*`, `raptor_*_anim.gr2`, `triceratops*`, `trex*` | Dinosaur models, textures and animations | From the Steam Workshop mod [Wildlife (Reborn)](https://steamcommunity.com/sharedfiles/filedetails/?id=680230366) (v8): `ART/TRex/` and `ART/Triceratops/`, copied unchanged (not built by the script). | Community art, reused with credit |

The Wildlife (Reborn) description lists no terms of use and points to its CivFanatics thread for credits.

Reused from the game: music (Aztec), strategic view icons (Forest Elephant's).

Rebuild the leader icon after changing `src/leader_cutout.png`: `python3 tools/civart/compose_leader_icon.py tools/civart/olmec/civart.json`, then the DDS files.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/olmec/civart.json`
