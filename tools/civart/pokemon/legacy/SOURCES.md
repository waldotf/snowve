# Pokemon art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon, badges on the Pikachu and Pokemon Gym icons | [Crowned skull](https://game-icons.net/1x1/lorc/crowned-skull.html) by Lorc from game-icons.net, white on transparent, rendered at 1024×1024 with `rsvg-convert`. | CC BY 3.0 |
| `src/bc_leader_cell.png` | Leader icon (Ash Ketchum) | From the Steam Workshop mod [The Black Company](https://steamcommunity.com/sharedfiles/filedetails/?id=1899970555): the leader portrait, cell 1 of `Blackcompany_Icons_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/bc_company_cell.png` | Pokemon Gym icon | From the same mod: the Black Company unit portrait, cell 3 of `Blackcompany_Icons_256.dds`, unchanged. | Community art, reused with credit |
| `src/dawn.png` | Dawn of Man | From the same mod: `BlackcompanySplashScreen.dds`, unchanged. | Community art, reused with credit |
| `src/jfd_pavise_cell.png` | Pikachu icon (darkened by `draw_art.py` into `src/pikachu.png`) | From the Steam Workshop mod [Genoa (Simone Boccanegra)](https://steamcommunity.com/sharedfiles/filedetails/?id=3337161396) by JFD: the Pavise Crossbowman portrait, cell 3 of `JFD_GenoaBoccanegra_IconAtlas_256.dds`. | Community art, reused with credit |
| `src/pavise_texture.png` | Pikachu model texture (darkened by `draw_art.py` into `PaviseCrossbowman.dds`) | From the same mod: `Art/Graphics/Pavise Crossbowman/PaviseCrossbowman.dds`. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/PaviseCrossbowman.gr2`, `.fxsxml`, `_gloss.dds` | Pikachu model | From the same mod, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/sv_pokemon_pikachu.dds` | Pikachu strategic view icon | From the same mod: `sv_PaviseCrossbowman.dds`, renamed. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/PokemonPikachuFlag_32.dds` | Pikachu map flag | From the same mod: `JFD_GenoaBoccanegra_UnitFlagAtlas_32.dds`, renamed. | Community art, reused with credit |

Neither mod's description lists terms of use. The Black Company says "All rights belong to Novels Author" (Glen Cook's novels).

Reused from the game: leader screen (Harald Bluetooth's), Pikachu animations (Crossbowman), Pokemon Gym model (Colosseum), music (Germany).

Rebuild after changing a source:

	python3 tools/civart/pokemon/draw_art.py
	python3 tools/civart/build_civ_art.py tools/civart/pokemon/civart.json
