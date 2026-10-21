# R'lyeh art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon | From the Steam Workshop mod [Cthulhu Civ](https://steamcommunity.com/sharedfiles/filedetails/?id=291506112) by Charles Zhao: the civ symbol (Cthulhu's head in knotwork), cell 0 of `CthulhuSymbol256.dds`. Only its shape is used: the teal knotwork inside the black disc, turned into a white shape (green channel as alpha, the outer ring left out). | Community art, reused with credit like the other community civs in this mod |
| `src/alpha.png` | Alpha icon | From the same mod: `Religion/CallofCthulhu128.dds`, unchanged. | Community art, reused with credit |
| `src/portrait.png` | Leader icon (Cthulhu) | From the same mod: cell 0 of `Cthulhu256.dds`, unchanged. | Community art, reused with credit |
| `src/shoggoth.png` | Shoggoth icon | From the same mod: cell 0 of `Shoggoth256.dds`, unchanged. | Community art, reused with credit |
| `src/blood_shrine.png` | Blood Shrine icon | From the same mod: cell 0 of `BloodShrine256.dds`, unchanged. | Community art, reused with credit |
| `src/dawn.png` | Dawn of Man | From the same mod: `CthulhuDOM.dds` (1024×720), unchanged; the script scales it to cover 1024×768. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Rlyeh/Rlyeh_Map.dds` | Map image of the civ (game setup) | From the same mod: `CthulhuMapImage.dds`, copied unchanged and renamed (not built by the script). | Community art, reused with credit |
| `src/temple.png` | Temple of the Nameless City icon | From the Steam Workshop mod [Supernatural Civilizations](https://steamcommunity.com/sharedfiles/filedetails/?id=195925898), which its description says Opusegg originally made in 2011: a dark temple over misty water, the Yaoguai's Demon Gate there, cell 21 of `Art/icons/SCS_IconAtlas256.dds`, unchanged. The Workshop mod Great Old one by asura223 carries the same atlas. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Rlyeh/CryptBig.gr2`, `CryptBig.fxsxml`, `CryptBig_PL.fxsxml`, `UndeadCenterBase.dds`, `UndeadCenterBasePL.dds`, `UndeadMarketBase.dds`, `UndeadQuarryBase.dds` | R'lyeh Holy Site model (built, pillaged) | From the Steam Workshop mod [Touhou - Evil Spirits](https://steamcommunity.com/sharedfiles/filedetails/?id=332431576) by BouncyMischa: its big crypt (the Relic Crypt there), copied unchanged from `Art/Improvements/`. The `.fxsxml` files name the Fort's textures of the base game; which textures the compressed mesh uses cannot be read, so all four `Undead*` textures of its crypts are copied. The file names (Undead city textures, Soul Cage, Wood Elf and Blight models next to them) suggest the models were ported from the Civilization IV mod Fall from Heaven. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Rlyeh/FAWM_Beholder_02.gr2`, `FAWM_c_beholder2.dds`, `FX_Triggers_FAWM_Beholder_04.ftsxml`, `Rlyeh_Shoggoth.fxsxml` | Shoggoth model | From the Steam Workshop mod [Fantasy Army - Wandering Monsters Expansion](https://steamcommunity.com/sharedfiles/filedetails/?id=1404202983) by sman1975: the purple Beholder ("Eye of Flames"), copied unchanged from `DATABASE/Units/Beholders/ART/`. `Rlyeh_Shoggoth.fxsxml` is its `FAWM_Beholder_02.fxsxml` with one line changed: it uses the effect triggers of `FAWM_Beholder_04` (a religious glow) instead of its own (fire breath). The animations are the base game's Horseman animations. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Rlyeh/sv_rlyeh_shoggoth.dds` | Shoggoth strategic view icon | From the same mod: `ART/Common DDS/sv_barb_monster_generic.dds`, copied unchanged and renamed. | Community art, reused with credit |
| `src/shoggoth_flag.png` | Shoggoth map flag (`RlyehShoggothFlag_32.dds`) | From the same mod: a beholder silhouette, cell 21 of `ART/Icons/FantasyArmyWanderingMonstersFlags032.dds`, unchanged. | Community art, reused with credit |

Cthulhu Civ, Supernatural Civilizations and Touhou - Evil Spirits list no terms of use. Fantasy Army - Wandering Monsters lists no terms of use either; it thanks "an extensive community of dedicated Civ V modelers" (Bloublou, Danrell, Deliverator, Patum333, Zwei833, Wolfdog, Hangman, Nutty, JTitan, Nomad or What, Uruk, Civitar, Ispanets, Murphy613, S3rgeus, Pouakai, Sukritact, janboruta, Leugi, Reedstilt, JFD, Renlav) without naming the maker of each model.

Reused from the game: leader screen (Attila's), Shoggoth animations (Horseman), music (Indonesia). Cthulhu Civ has a leader screen of its own (a still picture, `CthulhuScene.dds`), but the package cannot load leader scenes.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/rlyeh/civart.json`. The map flag is written unchanged from `src/shoggoth_flag.png`:

```
python3 -c "import sys; sys.path.insert(0, 'tools/civart'); from pathlib import Path; from PIL import Image; import build_civ_art; build_civ_art.write_dds(Image.open('tools/civart/rlyeh/src/shoggoth_flag.png'), Path('Mods/Skirmish Mod/Civilization Art/Rlyeh/RlyehShoggothFlag_32.dds'))"
```
