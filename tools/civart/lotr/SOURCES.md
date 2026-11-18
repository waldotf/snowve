# Lord of the Rings civs: art sources

Source art is archived for Gondor, Rohan, Mordor, Isengard and Easterlings.
The game loads the Isengard imports listed below from `Mods/Isengard/`.

## Source

`mec/` is an unchanged copy of the parts of the Steam Workshop mod
[Middle Earth Civilizations](https://steamcommunity.com/sharedfiles/filedetails/?id=257882191)
(v9) by Yenyang that these five civs need, downloaded on 2026-11-02 with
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
- `Orc_Base.dds`, `Orc_Chain.dds` and `Orc_Chain_sref.dds` exist in both
  Mordor and Isengard. Use civ-specific names until the art is merged and
  the models and wrappers can be pointed to a shared copy.

## Isengard

MEC v9 by Yenyang, with Orc models credited to Nomad or What and film stills
to New Line Cinema. See the [pack's art credits](../../../NATIVE-CIVS-ART-CREDITS.md#isengard)
and [MEC Special Thanks](mec/MEC%20Special%20Thanks.pdf) for the full contributor list.

The game-facing files below are in `Mods/Isengard/`. The original files are
archived under `mec/`.

| MEC source | Game-facing basename |
| --- | --- |
| `Isengard/Art/DOM_Isengard.dds` | `Isengard_DOM_Isengard.dds` |
| `Isengard/Art/FBI_Isengard.dds` | `Isengard_FBI_Isengard.dds` |
| `Art/MAP_Middle_Earth.dds` | `Isengard_MAP_Middle_Earth.dds` |
| `Isengard/XML/isengard_scene.xml` | `Isengard_Saruman_Scene.xml` |
| `Art/MECIconAtlas{32,45,64,80,128,256}.dds` | Same names with `Isengard_` prefix |
| `Art/MECIconAtlasAlpha{24,32,45,48,64,80,128,214,256}.dds` | Same names with `Isengard_` prefix |
| `Art/MECIconAtlasAlpha128.dds` (also used to derive a 128×128 sheet of 16 px cells) | `Isengard_MECIconAtlasAlpha16.dds` |
| `Art/MECUnitFlagAtlas32.dds` | `Isengard_MECUnitFlagAtlas32.dds` |
| `Isengard/Art/Units/Orc Champion/Orc_Champion.{fxsxml,gr2}` | `Isengard_Orc_Champion.{fxsxml,gr2}` |
| `Orc Champion/` textures `Orc_Chain{,_sref}.dds`, `Orc_Plate{,_sref}.dds`, `Uruk_Shield_Sword{,_sref}.dds`, `urukarmor_{diff,sref}.dds` | Same names with `Isengard_` prefix |
| `Isengard/Art/Units/Orc Warg Rider/Orc_WargRider.{fxsxml,gr2}` | `Isengard_Orc_WargRider.{fxsxml,gr2}` |
| `Orc Warg Rider/` textures `Orc_Base.dds` and `Warg_{body,head,limbs}_d.dds` | Same names with `Isengard_` prefix |
| `Mordor/Art/Units/Orc Spearman/black_4x4.dds` (Warg gloss map) | `Isengard_black_4x4.dds` |

The copied atlas sheets retain their original 8×8 grids. The MEC alpha-16
sheet is 156×156 with a 19.5 px cell pitch, so the registered 16 px sheet uses
the same 8×8 cells reduced from alpha-128. The model wrappers and the internal
Granny material references use the renamed textures. The models use the
stock Swordsman and Spanish Conquistador animations and textures where
referenced, with no imports from MEC's `Edited Animations/`. Strategic View
uses the stock Longswordsman and Horseman art.

| Atlas row names | Zero-based cells |
| --- | --- |
| `ISENGARD_MEC_ICON_ATLAS` | Isengard 8, Saruman 9, Uruk-hai 10, unused Ballista 11 |
| `ISENGARD_MEC_ICON_ATLAS_ALPHA` | Isengard 8 |
| `ISENGARD_MEC_UNIT_FLAG_ATLAS` | Uruk-hai 8 |
| `UNIT_ATLAS_1` and default unit flag atlas | Warg Rider uses the stock Horseman portrait and flag, both 17. MEC has no dedicated Warg Rider icon. |

Isengard uses Denmark's soundtrack, Harald's stock peace and war themes,
and European city art. The MEC soundtrack files stay in the source archive.
