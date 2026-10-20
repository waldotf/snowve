# Qin art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | [秦 in Shuowen small seal script](https://commons.wikimedia.org/wiki/File:%E7%A7%A6-seal.svg), the script the Qin standardized. Rendered at 1024×1024 with `rsvg-convert`, shape turned white. | Public domain |
| `src/portrait.jpg` | Leader icon (Qin Shi Huang) | [Qin Shi Huang, colour portrait, 19th century](https://commons.wikimedia.org/wiki/File:Qin_Shi_Huang.jpg), British Library. Cropped to the head: box (234, 501, 1169, 1436) of the 1279×2000 original, scaled to 1024×1024. | Public domain |
| `src/nubing.jpg` | Nu Bing icon | [Qin State terracotta kneeling archer, painted](https://commons.wikimedia.org/wiki/File:2009_Qin_State-_Terracotta_Kneeling_Archer,_Painted.jpg), photo by Gary Todd. Box (0, 100, 1920, 2500) of the 1920×2880 Commons thumbnail, centered on a 2400×2400 canvas in the background color (9, 9, 8) with feathered side edges, scaled to 1024×1024. | CC0 |
| `src/flag.png` | Nu Bing map flag | Crossbow drawn for this mod | – |
| `src/scene.jpg` | Dawn of Man | [Terracotta Army – Pit 1](https://commons.wikimedia.org/wiki/File:Terracotta_Army_-_Pit_1_20240806_05.jpg), photo by 沈澄心. Cropped to box (960, 1450, 2867, 2880) of the 3840×2880 Commons thumbnail of the 12032×9024 original. | CC0 |

Reused from the game: leader screen (Wu Zetian's), Nu Bing model (Crossbowman), Cast Iron Forge icon (Forge), music (China).

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/qin/civart.json` (icons, Dawn of Man) and `python3 tools/civart/build_civ_art.py tools/civart/qin/flag.json` (Nu Bing flag)
