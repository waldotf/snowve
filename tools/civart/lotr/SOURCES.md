# Lord of the Rings civs: art sources

Planned civs: Gondor, Rohan, Mordor, Isengard, Easterlings. Traits, units and
buildings for four civs are not decided yet. The Rohan test integration copies selected
assets into Mods/Rohan; see ../../rohan/README.md.

## Source

`mec/` is an unchanged copy of the parts of the Steam Workshop mod
[Middle Earth Civilizations](https://steamcommunity.com/sharedfiles/filedetails/?id=257882191)
(v9) by Yenyang and contributors that these five civs need, downloaded on 2026-11-02 with
`steamcmd +workshop_download_item 8930 257882191`:

- `Gondor/`, `Rohan/`, `Mordor/`, `Isengard/`, `Easterlings/`: Dawn of Man
  (`DOM_*.dds`), leader background (`FBI_*.dds`), unit models, music and the
  original gameplay/text XML (reference only).
- `Art/`: shared icon atlases (`MECIconAtlas*`, `MECIconAtlasAlpha*`),
  unit flag atlas and Middle-earth map image.
- `Edited Animations/`: animation graphs the unit models depend on.
- `MEC Special Thanks.pdf`, `MEC Documentation.pdf`, `*.modinfo`: the mod's
  own credits and documentation.

The Workshop overhaul
[Lord of the Rings Civ 5](https://steamcommunity.com/sharedfiles/filedetails/?id=2155408716)
(v4) contains the same art for these civs (same file sets, fewer XML files)
and is not used.

## Terms

The modinfo lists Yenyang as author and refers to the Special Thanks PDF for
other contributors; no terms of use are stated. Reused with credit like the
other community civs in this mod. The music in `*/MP3/` belongs to the
companion mod "Middle Earth Soundtrack" context and should be checked before
it ships.

## Before wiring into the game

- Files under `Mods/` are loaded by name. `Easterlings/Art/Units/Wainrider/`
  contains `Chariot_Persia.*` and `no_gloss.dds`, which would replace base
  game / R'lyeh files of the same name; rename them (and the `.fxsxml`
  references) on import.
- `Orc_Base.dds`, `Orc_Chain.dds`, `Orc_Chain_sref.dds` exist in both Mordor
  and Isengard; import them once.
- Icons are packed in the MEC atlases; extract the cells per civ into
  `src/` and build per-civ atlases with `build_civ_art.py` like the other civs.

## Rohirrim model

`rohirrim/` holds a Rohan cavalry model converted from Chuggi's Civ4 "Rohan Units"
onto the Knight skeleton (MEC has no Rohan models). See `rohirrim/README.md`.
