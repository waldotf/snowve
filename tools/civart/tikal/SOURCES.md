# Tikal art sources

| File | Used for | Source | License |
|---|---|---|---|
| `src/emblem.png` | Civ icon, alpha icon | [Tikal emblem glyph (Mutal)](https://commons.wikimedia.org/wiki/File:Tikal_(glyph).png), drawing by Zykasaa. Scaled 8× to 1088×952; the white areas inside the black outline became the shape (paper connected to the border dropped, lines shrunk by 3 px), so the lines show as gaps. | Public domain |
| `src/leader_full.png` | Face reference for the leader icon and leader screen (Chak Tok Ich'aak I) | Generated for this mod with the built-in ImageGen tool (Codex): painted head-and-shoulders portrait, 1024×1024. | Generated for this mod |
| `src/leader_cutout.png` | Figure of the leader icon | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: waist-up figure on a transparent background, 1024×1536. | Generated for this mod |
| `src/leader_icon.png` | Leader icon (atlas cell 1) | Built from `src/leader_cutout.png` by `compose_leader_icon.py` (sunburst disc in the civ colors, head above the ring). | Generated for this mod |
| `src/diplo.png` | Leader screen (`Mods/Lek Mod/Civilization Art/Tikal/TikalChakTokIchaak_Diplo.dds`, shown through `TikalChakTokIchaak_Scene.xml`) | Generated for this mod with the built-in ImageGen tool (Codex), with `src/leader_full.png` as the face reference: Chak Tok Ich'aak I on a temple plaza of Tikal at sunrise, 1672×941. | Generated for this mod |
| `src/scene.jpg` | Dawn of Man | [Tikal Temple I](https://commons.wikimedia.org/wiki/File:Tikal_Temple_I_01.jpg), photo by Kaldari. Cropped to box (0, 420, 3000, 2670) of the 3000×4000 original, scaled to 1600×1200. | CC0 |
| `src/ajaw.png` | Ajaw icon | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): the Hadzab unit portrait, cell 2 of `MC_Maya_256.dds`, unchanged. | Community art, reused with credit like the other community civs in this mod |
| `src/kuh_nah.png` | K'uh Nah icon | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): the unique building portrait, cell 3 of `MC_Maya_256.dds`, unchanged. | Community art, reused with credit |
| `Mods/Skirmish Mod/Civilization Art/Tikal/TikalAjawFlag_32.dds` | Ajaw map flag (a macuahuitl) | From the Steam Workshop mod [MC and Leugi's Mayans (Lady Xoc)](https://steamcommunity.com/sharedfiles/filedetails/?id=2237495475) (art by Leugi, Darth, JakeWalrusWhale, DuskJockey): `MC_HadzabUnitFlag_32.dds`, copied unchanged (not built by the script). | Community art, reused with credit |

The mod's description lists no terms of use; its credits are Leugi (design, art), Pouakai, TopHatPaladin (code), Darth, JakeWalrusWhale, DuskJockey (art), Zharques (text).

Reused from the game: Ajaw model (Atlatlist), music (Aztec).

Rebuild the leader icon after changing `src/leader_cutout.png`: `python3 tools/civart/compose_leader_icon.py tools/civart/tikal/civart.json`, then the DDS files.

Rebuild the DDS files after changing a source: `python3 tools/civart/build_civ_art.py tools/civart/tikal/civart.json`
