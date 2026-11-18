# Sim City art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ emblem, alpha icon, City Founder map flag and badge | Drawn by `draw_sources.py` (skyline and rocket) | Original, made for this mod |
| `src/cirria.png` | Legacy source photo of Cirria for `rocket.png` | Supplied by the mod owner | Provided for this mod |
| `src/rowboat.png` | Rowboat source artwork | Owner screenshot adapted with built-in Imagegen: white rowing pictogram on electric blue nebula, remove UI, center complete motif for circular portrait, no text | Provided for this mod |
| `src/leader.png` | Leader icon (Rowboat) | From `rowboat.png` by `draw_sources.py` | As `rowboat.png` |
| `src/diplo.png` | Leader screen (Rowboat) | `rowboat.png` fitted on navy widescreen by `draw_sources.py` | As `rowboat.png` |
| `src/founder.png` | City Founder icon (with emblem badge) | Drawn by `draw_sources.py` (surveyor stake on a zoned plot) | Original, made for this mod |
| `src/rocket.png` | Rocket Scientists icon | Drawn by `draw_sources.py` (Cirria from `cirria.png` in a space helmet, rocket on a blueprint) | As `cirria.png` |
| `src/scene.jpg` | Dawn of Man | Drawn by `draw_sources.py` (skyline at dusk with a launch) | Original, made for this mod |

Reused from the game: city art and music (America), the City Founder's model and sounds (Settler).

Redraw the sources: `python3 tools/civart/simcity/draw_sources.py`
Rebuild after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/simcity/civart.json`

Internal CIRRIA database keys and diplomacy filenames are retained for compatibility.
