# Lord of the Rings civs: art sources

Gondor and Mordor use the MEC art below. The Rohan, Isengard and Easterlings
entries record the source atlas cells for their integrations.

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

| MEC source in `Art/` | Game file | Atlas |
| --- | --- | --- |
| `MECIconAtlas{32,45,64,80,128,256}.dds` | Same name with `LotR` prefix | `LOTR_MEC_ATLAS` |
| `MECIconAtlasAlpha{24,32,45,48,64,80,128,214,256}.dds` | Same name with `LotR` prefix | `LOTR_MEC_ALPHA_ATLAS` |
| `MECUnitFlagAtlas32.dds` | `LotRMECUnitFlagAtlas32.dds` | `LOTR_MEC_UNIT_FLAG_ATLAS` |
| `MAP_Middle_Earth.dds` | `LotRMECMapMiddleEarth.dds` | |

The shared files are byte-for-byte copies. Each registered atlas has eight
columns and eight rows. Cells are zero-based in row-major order. The source
`MECIconAtlasAlpha16.dds` measures 156 × 156 pixels and has no usable
16-pixel grid, so the game uses the other alpha sizes.

| Civilization | Civ portrait and alpha | Leader portrait | Unique portraits | Unit flags |
| --- | ---: | --- | --- | --- |
| Rohan | 0 | Théoden 1 | Rohirrim 2, Mearas Stable 3 | Rohirrim 0 |
| Isengard | 8 | Saruman 9 | Uruk-hai 10, Isengard Ballista 11 | Uruk-hai 8, Ballista 22 in `UNIT_FLAG_ATLAS` |
| Mordor | 24 | Sauron 25 | Morannon Orc 26, Nazgûl 27 | Morannon Orc 24, Nazgûl 90 in `UNIT_FLAG_ATLAS` |
| Easterlings | 44 | Khamûl 45 | Halberd 46, Wainrider 47 | Halberd 46, Wainrider 47 |
| Gondor | 48 | Aragorn 49 | Citadel Guard 50, Ithilien Ranger 51 | Citadel Guard 49, Ithilien Ranger 48 |

When the Rohan integration moves to the shared art, its portrait, alpha and
flag cells stay the same. Its references can point to these three atlas
names and `LotRMECMapMiddleEarth.dds`.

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
