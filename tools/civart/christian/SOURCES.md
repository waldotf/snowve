# The Christian Empire art

- `leader_cutout.png`, `diplo.png`, `pope.png`, `communion.png`, `scene.jpg`: generated with Codex image generation from `codex-prompt.txt` (classic devotional painting style; no real person's face).
- `leader_icon.png`: `leader_cutout.png` composed by `tools/civart/compose_leader_icon.py`.
- `emblem.png`: drawn by `draw_emblem.py`.
- DDS files: `python tools/civart/build_civ_art.py tools/civart/christian/civart.json`.
- The leader screen and Dawn of Man DDS files are then re-encoded as DXT1 (Pillow `pixel_format="DXT1"`), like the other scenes.
