# Pokemon art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/icons/electric.svg` → `src/emblem.png` | Civ icon, alpha icon, badge on the Pokemon Gym icon, bolt in the Pikachu icon | [Electric](https://game-icons.net/1x1/sbed/electric.html) by sbed from game-icons.net, rendered by `draw_art.py`. | CC BY 3.0 |
| `src/icons/mouse.svg` | Mouse in the Pikachu icon (`src/pikachu.png`, drawn by `draw_art.py`) | [Mouse](https://game-icons.net/1x1/lorc/mouse.html) by Lorc from game-icons.net. | CC BY 3.0 |
| `src/bc_leader_cell.png` | Leader icon (Ash Ketchum) | From the Steam Workshop mod [The Black Company](https://steamcommunity.com/sharedfiles/filedetails/?id=1899970555): the leader portrait, cell 1 of `Blackcompany_Icons_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/bc_company_cell.png` | Pokemon Gym icon | From the same mod: the Black Company unit portrait, cell 3 of `Blackcompany_Icons_256.dds`, unchanged. | Community art, reused with credit |
| `src/dawn.png` | Dawn of Man | From the same mod: `BlackcompanySplashScreen.dds`, unchanged. | Community art, reused with credit |
| `src/jfd_pavise_cell.png` | Former Pikachu icon (now only in `legacy/`) | From the Steam Workshop mod [Genoa (Simone Boccanegra)](https://steamcommunity.com/sharedfiles/filedetails/?id=3337161396) by JFD: the Pavise Crossbowman portrait, cell 3 of `JFD_GenoaBoccanegra_IconAtlas_256.dds`. | Community art, reused with credit |
| `src/pavise_texture.png` | Pikachu model texture (recolored yellow and blue by `draw_art.py` into `PaviseCrossbowman.dds`) | From the same mod: `Art/Graphics/Pavise Crossbowman/PaviseCrossbowman.dds`. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/PaviseCrossbowman.gr2`, `.fxsxml`, `_gloss.dds` | Pikachu model | From the same mod, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/sv_pokemon_pikachu.dds` | Pikachu strategic view icon | From the same mod: `sv_PaviseCrossbowman.dds`, renamed. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/PokemonPikachuFlag_32.dds` | Pikachu map flag | From the same mod: `JFD_GenoaBoccanegra_UnitFlagAtlas_32.dds`, renamed. | Community art, reused with credit |

Neither mod's description lists terms of use. The Black Company says "All rights belong to Novels Author" (Glen Cook's novels).

Reused from the game: leader screen (Harald Bluetooth's), Pikachu animations (Crossbowman), Pokemon Gym model (Colosseum), music (Germany).

The previous dark art (8.5.3-B3.6) is kept in `legacy/`.

Rebuild after changing a source (needs Pillow and resvg-py):

	python3 tools/civart/pokemon/draw_art.py
	python3 tools/civart/build_civ_art.py tools/civart/pokemon/civart.json
