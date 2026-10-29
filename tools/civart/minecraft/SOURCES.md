# Minecraft art sources

All source images are from the [Minecraft Wiki](https://minecraft.wiki/) and show Minecraft content by Mojang Studios, copied unchanged and renamed.

| File | Wiki file | Used for |
|---|---|---|
| `src/steve_render.png` | `Steve (classic) JE6.png` | Leader icon (`src/portrait.png`), Steve icon (`src/steve.png`), Dawn of Man (`src/dawn.png`) |
| `src/creeper_render.png` | `Creeper JE3 BE1.png` | Creeper icon (`src/creeper.png`), Dawn of Man |
| `src/creeper_skin.png` | `Creeper (texture) JE2.png` | Civ icon, alpha icon and Creeper map flag (`src/emblem.png`: the dark pixels of the 8×8 face) |
| `src/crafting_table_render.png` | `Crafting Table JE4 BE3.png` | Crafting Table icon (`src/crafting_table.png`) |
| `src/iron_pickaxe.png` | `Iron Pickaxe JE3 BE2.png` | Steve icon, Steve map flag (`src/flag_steve.png`) |
| `src/grass_block_render.png` | `Grass Block JE7 BE6.png` | Creative Mode icon (`src/grass.png`) |
| `src/grass_side.png`, `src/dirt.png`, `src/stone.png`, `src/oak_log.png`, `src/oak_leaves.png` | `Grass Block (side texture) JE2 BE2.png`, `Dirt (texture) JE2 BE2.png`, `Stone (texture) JE5 BE3.png`, `Oak Log (texture) JE3.png`, `Oak Leaves (texture) JE3 BE1.png` | The block landscapes behind the icons and in the Dawn of Man (the leaves are tinted green by the script) |

`draw_art.py` cuts the Creeper out of its black background and builds the landscapes, the sky and the sun itself.

Reused from the game: leader screen (Hiawatha's), Steve model (Worker), Creeper model (Catapult), city art (European), music (Sweden).

Rebuild after changing a source:

	python3 tools/civart/minecraft/draw_art.py
	python3 tools/civart/build_civ_art.py tools/civart/minecraft/civart.json
