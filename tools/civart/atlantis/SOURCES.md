# Atlantis art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | Trident drawn for this mod | – |
| `src/portrait.jpg` | Leader icon (Amphitrite) | [Statue of Amphitrite by Yves-Étienne Collet](https://commons.wikimedia.org/wiki/File:Amphitrite_Collet.jpg), Musée national de la Marine, Brest; photo S. Déniel. Cropped to the head: box (646, 69, 2729, 2152) of the 3333×5000 original, scaled to 1024×1024. | Public domain |
| `src/scene.jpg` | Dawn of Man | [Mosaic of Neptune and Amphitrite, Herculaneum](https://commons.wikimedia.org/wiki/File:Neptune_Amphitrite_mosaic_Herculaneum.jpg), photo by Jebulon. Cropped to box (0, 187, 4502, 2719) of the 4502×3056 original, scaled to 1920×1080. | CC0 |
| `src/cargo_ship.png` | Atlantean Cargo Ship icon (sail symbol swapped, trident badge) | The game's Cargo Ship unit portrait (256×256), as hosted on the [Civilization Wiki](https://civilization.fandom.com/wiki/File:Cargo_Ship_(Civ5).png) | Game art © Firaxis / 2K, reused like the other game art in this mod |
| `src/hoplite.png` | River Guardian icon (shield symbol swapped, trident badge) | The game's Hoplite unit portrait (256×256), as hosted on the [Civilization Wiki](https://civilization.fandom.com/wiki/File:Hoplite_(Civ5).png) | Game art © Firaxis / 2K, reused like the other game art in this mod |

Reused from the game: leader screen (Alexander's), River Guardian model (Greek Hoplite), Atlantean Cargo Ship model (Cargo Ship), music (Greece). The unit flags are drawn by the script from `src/emblem.png`.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/atlantis/civart.json`
