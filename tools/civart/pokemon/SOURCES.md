# Pokemon art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/cartoon/*.png` | Leader icon (Ash), Pikachu icon, alpha icon, Pikachu map flag | Drawn by `draw_cartoon.py` from ellipses and polygons in a flat anime look (black outlines, one shade per part). No outside artwork. Its `pokeball.png`, `gym.png` and `dawn.png` are fallbacks and not used. | Made for this mod |
| `src/codex/dawn.png`, `pokeball.png`, `gym.png` | Dawn of Man, civ icon (Poke Ball), Pokemon Gym icon | AI-generated fan art (Codex built-in image generation), prompts below. Not official artwork. | Fan art, no license asserted |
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

Prompts for `src/codex/pokeball.png` and `gym.png` (1024x1024 each), with the common style "Pokemon anime cel-shaded style, clean black outlines, bright saturated colors, one centered subject with about 18% safe margin, simple soft background, no text, no borders, no circle frame":

> a classic red and white Poke Ball, front view, slight shine, on a bright blue background with soft light rays.

> a Pokemon Gym building, front view, red roof with a large Poke Ball emblem above the entrance, glass doors, small green lawn, blue sky.

The image generator's moderation rejected an Ash icon, an Ash leader screen, a Pikachu icon and a Pikachu leader screen, so the Ash and Pikachu icons are drawn by `draw_cartoon.py` and the leader screen is still Harald Bluetooth's.
