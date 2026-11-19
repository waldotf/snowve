# Lord of the Rings civs: art sources

Source art is archived for Gondor, Rohan, Mordor, Isengard and Easterlings.
All four integrated civs (Gondor, Mordor, Rohan, Isengard) use the shared MEC
atlases and map in `Mods/LotR/`; their own scenes, Dawn of Man images and
models are in `Mods/LotR/`, `Mods/Rohan/` and `Mods/Isengard/`.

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

## Credits and terms

Middle Earth Civilizations v9 is by Yenyang. MEC credits J. R. R. Tolkien,
seZereth and S3rgeous (Cave Troll), Civitar (Elves and Dwarves), Nomad or What
(Orcs, Goblins and Dwarves, with source art from Fall from Heaven II, Warhammer
mods, Deliverator's Orc Spearman, Dragonia II and Atlantica Online), Danrell
(Wainrider), Zwei833 (True Pikeman), contributors to the Lord of the Rings Wiki
and Wikipedia, David Day, EA Games, New Line Cinema, Karen Wynn Fonstad,
ndrfn0, vadoalmax, PeaCross and Last Sword (Wood Elf invisibility from Kyrat).
[MEC Special Thanks](mec/MEC%20Special%20Thanks.pdf)

The modinfo states no reuse terms. The leader scenes retain the original MEC
film stills. MEC's MP3s and custom Orc audio stay in the reference tree.
Gondor uses the England soundtrack and Mordor uses Mongolia's.

## Shared files in `Mods/LotR/`

**Update:** the 8x8 MEC icon and alpha sheets are no longer shipped. `tools/civart/slim_fantasy_art.py`
repacks the cells the mod uses into `LOTR_ICON_ATLAS` (`LotRIconAtlas_*.dds`, 4x2: 0 Rohan, 1 Gondor,
2 Mordor, 3 Isengard emblem, 4 Rohirrim, 5 Mearas Stables, 6 Ithilien Ranger) and `LOTR_ALPHA_ATLAS`
(`LotRAlphaAtlas_*.dds`, 2x2, the four emblems). Leader icons and the other unit icons are painted
(`LOTR_ART_ATLAS`, see `custom/SOURCES.md`). The table below records the original MEC cells.

| MEC source in `Art/` | Game file | Atlas |
| --- | --- | --- |
| `MECIconAtlas{32,45,64,80,128,256}.dds` | Same name with `LotR` prefix | `LOTR_MEC_ATLAS` |
| `MECIconAtlasAlpha{24,32,45,48,64,80,128,214,256}.dds` | Same name with `LotR` prefix | `LOTR_MEC_ALPHA_ATLAS` |
| `MECUnitFlagAtlas32.dds` | `LotRMECUnitFlagAtlas32.dds` | `LOTR_MEC_UNIT_FLAG_ATLAS` |
| `MAP_Middle_Earth.dds` | `LotRMECMapMiddleEarth.dds` | |

The shared files are byte-for-byte copies. Each registered atlas has eight
columns and eight rows. Cells are zero-based in row-major order. The source
`MECIconAtlasAlpha16.dds` measures 156 × 156 pixels and has no usable
16-pixel grid. `LotRMECIconAtlasAlpha16.dds` (128 × 128, uncompressed) is the
full sheet downsampled for 16-pixel cells, made for the Rohan integration.

| Civilization | Civ portrait and alpha | Leader portrait | Unique portraits | Unit flags |
| --- | ---: | --- | --- | --- |
| Rohan | 0 | Théoden 1 | Rohirrim 2, Mearas Stable 3 | Rohirrim 0 |
| Isengard | 8 | Saruman 9 | Uruk-hai 10, Isengard Ballista 11 | Uruk-hai 8, Ballista 22 in `UNIT_FLAG_ATLAS` |
| Mordor | 24 | Sauron 25 | Morannon Orc 26, Nazgûl 27 | Morannon Orc 24, Nazgûl 90 in `UNIT_FLAG_ATLAS` |
| Easterlings | 44 | Khamûl 45 | Halberd 46, Wainrider 47 | Halberd 46, Wainrider 47 |
| Gondor | 48 | Aragorn 49 | Citadel Guard 50, Ithilien Ranger 51 | Citadel Guard 49, Ithilien Ranger 48 |

Rohan and Isengard reference these three atlases and `LotRMECMapMiddleEarth.dds`
directly; their earlier per-civ copies were removed when the branches were
merged.

## Civilization and unit files in `Mods/LotR/`

| MEC source | Game files |
| --- | --- |
| `Gondor/Art/{DOM,FBI}_Gondor.dds` | `LotRMECGondorDOM.dds`, `LotRMECGondorFBI.dds` |
| `Mordor/Art/{DOM,FBI}_Mordor.dds` | `LotRMECMordorDOM.dds`, `LotRMECMordorFBI.dds` |
| `Gondor/XML/gondor_scene.xml`, `Mordor/XML/mordor_scene.xml` | `LotRMECAragornScene.xml`, `LotRMECSauronScene.xml` |
| `Gondor/Art/Units/Gondor Spearman/gondor_spearman.*` and its diffuse and specular textures | `LotRMECCitadelGuard.{fxsxml,gr2}`, `LotRMECCitadelGuard_{Diff,Sref}.dds` |
| `Gondor/Art/Units/Gondor Archer/gondor_archer.*` and its diffuse and specular textures | `LotRMECIthilienRanger.{fxsxml,gr2}`, `LotRMECIthilienRanger_{Diff,Sref}.dds` |
| `Mordor/Art/Units/Orc Swordsman/Orc_Swordsman.*` | `LotRMECMorannonOrc.{fxsxml,gr2}` |
| `Mordor/Art/Units/Orc Swordsman/{Orc_Chain,Plate_Armor,Shield_Sword}*.dds` | `LotRMEC{OrcChain,PlateArmor,ShieldSword}.dds` and matching `_Sref.dds` files |
| `Mordor/Art/Units/Nazgul/Nazgul.*`, `fx_triggers_Nazgul.ftsxml` | `LotRMECNazgul.{fxsxml,gr2}`, `LotRMECNazgulTriggers.ftsxml` |
| `Mordor/Art/Units/Nazgul/mublkriderhorseh_256.dds`, `mublkriderh_256.dds` | `LotRMECNazgulHorse.dds`, `LotRMECNazgulRider.dds` |
| `Mordor/Art/Units/Orc Spearman/black_4x4.dds` | `LotRMECNazgulBlack.dds` |

The scene XML points to the renamed fallback images. The unit art defines
retain MEC's formations and scales. The `fxsxml` and `gr2` material paths
point to the renamed textures. The Spearman uses the Sumerian Phalanx
animations shipped with Civ V's Wonders of the Ancient World DLC. MEC's
bundled copies are identical to those files. The Ranger uses the Archer
animations, the Orc uses the Pictish Warrior animations and stock animation
graphs, and the Nazgûl uses the Conquistador animations with MEC's trigger
file. The four shipped models have no dependency on `Edited Animations/`.
For strategic view the units use the game's Spearman, Longbowman, Pictish
Warrior and Great General icons respectively.

## Notes for later imports

- Files under `Mods/` share a filename namespace. Rename the source
  `Easterlings/Art/Units/Wainrider/Chariot_Persia.*` and `no_gloss.dds`
  and update their references before importing them.
- `Orc_Base.dds`, `Orc_Chain.dds`, and `Orc_Chain_sref.dds` occur in
  both Mordor and Isengard. The Orc Swordsman uses the shipped
  `LotRMECOrcChain.dds` and `LotRMECOrcChain_Sref.dds`, which later
  imports can share.

## Rohirrim model

`rohirrim/` holds a Rohan cavalry model converted from Chuggi's Civ4 "Rohan Units"
onto the Knight skeleton (MEC has no Rohan models). See `rohirrim/README.md`.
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

The game-facing files below are in `Mods/Isengard/`, except the atlases and
map, which now come from `Mods/LotR/` (the `Isengard_` copies listed here were
removed when the branches were merged). The original files are archived
under `mec/`.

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
