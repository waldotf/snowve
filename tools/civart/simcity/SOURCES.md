# Sim City art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ emblem, alpha icon, City Founder map flag and badge | Drawn by `draw_sources.py` (skyline and rocket) | Original, made for this mod |
| `src/cirria.png` | Source photo of Cirria for `leader.png`, `diplo.png` and `rocket.png` | Supplied by the mod owner | Provided for this mod |
| `src/leader.png` | Leader icon (Cirria) | Cropped from `cirria.png` by `draw_sources.py` | As `cirria.png` |
| `src/diplo.png` | Leader screen (Cirria) | `cirria.png` with its wall extended by `draw_sources.py` | As `cirria.png` |
| `src/founder.png` | City Founder icon (with emblem badge) | Drawn by `draw_sources.py` (surveyor stake on a zoned plot) | Original, made for this mod |
| `src/rocket.png` | Rocket Scientists icon | Drawn by `draw_sources.py` (Cirria from `cirria.png` in a space helmet, rocket on a blueprint) | As `cirria.png` |
| `src/scene.jpg` | Dawn of Man | Drawn by `draw_sources.py` (skyline at dusk with a launch) | Original, made for this mod |

Reused from the game: city art and music (America), the City Founder's model and sounds (Settler).

Redraw the sources: `python3 tools/civart/simcity/draw_sources.py`
Rebuild after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/simcity/civart.json`
