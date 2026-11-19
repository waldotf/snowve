# LotR civs: painted art

Replaces the film stills that Middle Earth Civilizations uses for leader screens, Dawn of Man images,
leader icons and some unit icons. The sources in `src/` were generated with Codex's built-in image
generation on 2026-11-19 (original faces, not resembling any actor); `contact_sheet.png` shows them all.

Built with `python3 tools/civart/build_civ_art.py tools/civart/lotr/custom/<config>.json`:

| Config | Output |
| --- | --- |
| `atlas.json` | `Mods/LotR/LotRArtAtlas_{256,214,128,80,64,45,32}.dds` (`LOTR_ART_ATLAS`, 4x3): 0 Théoden, 1 Aragorn, 2 Sauron, 3 Saruman, 4 Citadel Guard, 5 Morannon Orc, 6 Nazgûl, 7 Uruk-hai, 8 Ithilien Ranger |
| `rohan.json`, `gondor.json`, `mordor.json`, `isengard.json` | `Mods/LotR/LotR<Civ>_DoM.dds` (Dawn of Man) and `Mods/Lek Mod/Civilization Art/LotR<Civ>/LotR<Civ>_<Leader>_Diplo.dds` (static leader screen; its scene XML sits next to it, like the other civs' leader screens) |

Not replaced: the civ emblems (drawn, from MEC) and the Rohirrim and Mearas Stables icons (painted, from MEC),
now in the compact `LOTR_ICON_ATLAS` / `LOTR_ALPHA_ATLAS` built by `tools/civart/slim_fantasy_art.py`, which also
re-encodes the Dawn of Man and leader screen images above as DXT1: run it after `build_civ_art.py`.

The Ithilien Ranger portrait was first refused by the image moderation (`violence`, a ranger drawing a bow); it was
generated again on 2026-11-19 with a different, calm motif (bow slung over the shoulder).
