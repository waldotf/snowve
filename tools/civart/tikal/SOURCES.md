# Tikal art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | [Tikal emblem glyph (Mutal)](https://commons.wikimedia.org/wiki/File:Tikal_(glyph).png), drawing by Zykasaa. Scaled 8× to 1088×952; the white areas inside the black outline became the shape (paper connected to the border dropped, lines shrunk by 3 px), so the lines show as gaps. | Public domain |
| `src/portrait.jpg` | Leader icon (Chak Tok Ich'aak I) | [Offering vessel with Chahk Tok Ich'aak I, ruler of Tikal, emerging from the Underworld, 350–400 AD](https://commons.wikimedia.org/wiki/File:Offering_vessel_with_Chahk_Tok_Ich%27aak_I,_ruler_of_Tikal,_emerging_from_the_Underworld,_350-400_AD,_Guatemala,_Tikal,_Maya,_earthenware_-_De_Young_Museum,_San_Francisco.jpg), de Young Museum, photo by Daderot. The whole 2219×2219 image, scaled to 1024×1024. | CC0 |
| `src/scene.jpg` | Dawn of Man | [Tikal Temple I](https://commons.wikimedia.org/wiki/File:Tikal_Temple_I_01.jpg), photo by Kaldari. Cropped to box (0, 420, 3000, 2670) of the 3000×4000 original, scaled to 1600×1200. | CC0 |
| `src/ajaw.png` | Ajaw icon | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): the Hadzab unit portrait, cell 2 of `MC_Maya_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/kuh_nah.png` | K'uh Nah icon | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): the unique building portrait, cell 3 of `MC_Maya_256.dds`, unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Tikal/TikalAjawFlag_32.dds` | Ajaw map flag (a macuahuitl) | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): `MC_HadzabUnitFlag_32.dds`, copied unchanged (not built by the script). | Community art, reused with credit |

The mod's description lists no terms of use; its credits are Leugi (design, art), Pouakai, TopHatPaladin (code), Darth, JakeWalrusWhale, DuskJockey (art), Zharques (text).

Reused from the game: leader screen (Pacal's), Ajaw model (Atlatlist), music (Aztec).

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/tikal/civart.json`
