# LotR civs: painted art

Replaces the film stills that Middle Earth Civilizations uses for leader screens, Dawn of Man images,
leader icons and some unit icons. The sources in `src/` were generated with Codex's built-in image
generation on 2026-11-19 (original faces, not resembling any actor); `contact_sheet.png` shows them all.

Built with `python3 tools/civart/build_civ_art.py tools/civart/lotr/custom/<config>.json`:

| Config | Output |
| --- | --- |
| `atlas.json` | `Mods/LotR/LotRArtAtlas_{256,214,128,80,64,45,32}.dds` (`LOTR_ART_ATLAS`, 4x2): 0 Théoden, 1 Aragorn, 2 Sauron, 3 Saruman, 4 Citadel Guard, 5 Morannon Orc, 6 Nazgûl, 7 Uruk-hai |
| `rohan.json`, `gondor.json`, `mordor.json`, `isengard.json` | `Mods/LotR/LotR<Civ>_DoM.dds` (Dawn of Man) and `Mods/Lek Mod/Civilization Art/LotR<Civ>/LotR<Civ>_<Leader>_Diplo.dds` (static leader screen; its scene XML sits next to it, like the other civs' leader screens) |

Not replaced: the civ emblems (drawn, from MEC), Rohirrim and Mearas Stables icons (painted, from MEC), and the
Ithilien Ranger icon (film still from MEC): its generation was refused by the image moderation
(`violence`, a ranger drawing a bow); a calmer motif can be generated later. The old film-still cells
are still inside the shared MEC atlas sheets (`Mods/LotR/LotRMECIconAtlas*`) but no row uses them except
the Ranger's.
