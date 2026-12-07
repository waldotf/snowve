# Tokugawa Shogunate art

- `leader_cutout.png`, `diplo.png`, `scene.png`, `ashigaru.png`, `shukuba.png`, `emblem.png`: generated with Codex image generation from `codex-prompt.txt` (painterly Edo-period style; no existing painting or photo copied).
- `leader_icon.png`: `leader_cutout.png` composed by `tools/civart/compose_leader_icon.py`.
- DDS files: `python tools/civart/build_civ_art.py tools/civart/tokugawa/civart.json`.
- The leader screen and Dawn of Man DDS files are then re-encoded as DXT1 (Pillow `pixel_format="DXT1"`), like the other scenes.
