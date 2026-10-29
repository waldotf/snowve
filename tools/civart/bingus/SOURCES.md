# Bingus art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/gif_sit.png` | Leader icon (`src/portrait.png`), Dawn of Man (`src/dawn.png`) | Frame 25 (Bingus sitting) of the [Bingus Cat GIF on Tenor](https://tenor.com/en-GB/view/bingus-cat-gif-11591925905258179985), 263×339, unchanged. | Internet meme, uploader unknown |
| `src/gif_tpose.png` | Civ icon and alpha icon (`src/emblem.png`), Bingus Worker icon (`src/worker.png`) and map flag, the banner of the Bingus Colosseum icon (`src/colosseum.png`) | Frame 84 (Bingus standing with spread arms) of the same GIF, unchanged. | Internet meme, uploader unknown |

`draw_art.py` cuts the cat out of the white background of both frames and draws the backgrounds (field, shovel, arena, river landscape, cushion) itself.

Reused from the game: leader screen (Ramesses'), Bingus Worker model (Worker), Bingus Colosseum model (Colosseum), music (Egypt).

Rebuild after changing a source:

	python3 tools/civart/bingus/draw_art.py
	python3 tools/civart/build_civ_art.py tools/civart/bingus/civart.json
