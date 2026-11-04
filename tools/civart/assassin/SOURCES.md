# Assassin's Creed art sources

Everything in `src/` is painted by `draw_art.py` from shapes and noise; no art of the game series is used in these images. Only exception: the map flag's hood, `src/icons/hood.svg`, [Hood](https://game-icons.net/1x1/lorc/hood.html) by Lorc, CC BY 3.0.

Reused from the game: city art and music (Venice), the Assassin's sounds (Scout), the Stonemason's Temple model (Temple).

Assassin model: `Assassin.gr2`, its texture and animations in `Mods/Skirmish Mod/Civilization Art/Assassin/`, from [Assassins (Assassins creed)](https://forums.civfanatics.com/resources/assassins-assassins-creed.21203/) by EclipZe, a retexture of the Assassin unit by Kwadjh. That mod states no license. Its icons, leader screen, Dawn of Man and map were not taken.

Rebuild after changing a source: `python tools/civart/assassin/draw_art.py`, then `python tools/civart/build_civ_art.py tools/civart/assassin/civart.json`
