# Pokemon art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/cartoon/*.png` | Civ icon (Poke Ball), leader icon (Ash), Pikachu icon, Pokemon Gym icon, alpha icon, Pikachu map flag | Drawn by `draw_cartoon.py` from ellipses and polygons in a flat anime look (black outlines, one shade per part). No outside artwork. Its `dawn.png` is a fallback and not used. | Made for this mod |
| `src/codex/dawn.png` | Dawn of Man | AI-generated fan art (Codex built-in image generation, 1448x1086), prompt below. Not official artwork. | Fan art, no license asserted |
| `src/pavise_texture.png` | Pikachu model texture (recolored yellow and blue by `draw_art.py` into `PaviseCrossbowman.dds`) | From the Steam Workshop mod [Genoa (Simone Boccanegra)](https://steamcommunity.com/sharedfiles/filedetails/?id=3337161396) by JFD: `Art/Graphics/Pavise Crossbowman/PaviseCrossbowman.dds`. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/PaviseCrossbowman.gr2`, `.fxsxml`, `_gloss.dds` | Pikachu model | From the same mod, copied unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Pokemon/sv_pokemon_pikachu.dds` | Pikachu strategic view icon | From the same mod: `sv_PaviseCrossbowman.dds`, renamed. | Community art, reused with credit |
| `src/icons/*.svg` -> `src/emblem.png`, `src/pikachu.png` | Lightning bolt and mouse icons of 8.5.3-B3.7, no longer used | [Electric](https://game-icons.net/1x1/sbed/electric.html) by sbed and [Mouse](https://game-icons.net/1x1/lorc/mouse.html) by Lorc from game-icons.net, rendered by `draw_art.py`. | CC BY 3.0 |

Reused from the game: leader screen (Harald Bluetooth's), Pikachu animations (Crossbowman), Pokemon Gym model (Colosseum), music (Germany).

Earlier art is kept in `legacy/`: the dark Black Company / Genoa look of 8.5.3-B3.6, whose leader icon, Gym icon and Dawn of Man stayed in use until 8.5.3-B3.7.2.

Rebuild after changing a drawing (needs Pillow):

	python3 tools/civart/pokemon/draw_cartoon.py
	python3 tools/civart/build_civ_art.py tools/civart/pokemon/civart.json

`draw_art.py` (needs Pillow and resvg-py) only has to run again to rebuild the Pikachu model texture.

Prompt for `src/codex/dawn.png`:

> Pokemon anime style establishing shot: Pikachu in the foreground on a grassy hill at sunrise, a Poke Ball in the grass, a few other first-generation Pokemon (Bulbasaur, Charmander, Squirtle, Pidgey) in the meadow behind, distant town and mountains. No text, no logos, no watermark.

The same request for an icon sheet (Poke Ball, Ash, Pikachu, Gym) and a leader screen with Ash was rejected by the image generator's moderation, so those are drawn by `draw_cartoon.py`.
