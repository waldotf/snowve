# Assassin's Creed art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/icons/eagle-emblem.svg` | Civ emblem, alpha icon, Assassin badge; eagle in the Dawn of Man | [Eagle emblem](https://game-icons.net/1x1/lorc/eagle-emblem.html) by Lorc | CC BY 3.0 |
| `src/icons/hood.svg` | Assassin map flag | [Hood](https://game-icons.net/1x1/lorc/hood.html) by Lorc | CC BY 3.0 |
| `src/icons/cowled.svg` | Leader icon (Ezio Auditore); figure in the Dawn of Man | [Cowled](https://game-icons.net/1x1/lorc/cowled.html) by Lorc | CC BY 3.0 |
| `src/icons/stiletto.svg` | Assassin icon | [Stiletto](https://game-icons.net/1x1/lorc/stiletto.html) by Lorc | CC BY 3.0 |
| `src/icons/greek-temple.svg` | Stonemason's Temple icon | [Greek temple](https://game-icons.net/1x1/delapouite/greek-temple.html) by Delapouite | CC BY 3.0 |
| `src/icons/stone-tower.svg`, `src/icons/church.svg` | Town in the Dawn of Man | [Stone tower](https://game-icons.net/1x1/lorc/stone-tower.html) by Lorc, [Church](https://game-icons.net/1x1/delapouite/church.html) by Delapouite | CC BY 3.0 |

`draw_art.py` draws the PNG sources in `src/` from these shapes in the civ colors (light grey on dark red); no art of the game series is used.

Reused from the game: the leader screen (Enrico Dandolo's), city art and music (Venice), the Assassin's model and sounds (Scout), the Stonemason's Temple model (Temple).

Rebuild after changing a source: `python3 tools/civart/assassin/draw_art.py`, then `python3 tools/civart/build_civ_art.py tools/civart/assassin/civart.json`
