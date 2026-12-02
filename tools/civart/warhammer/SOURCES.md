# Warhammer Fantasy Workshop sources

RSJ-87 published both v2 mods on Steam Workshop. The source copies in
`workshop/` were downloaded on 2026-11-18 via the Steam API. Neither listing
states terms of reuse. Malros reuses the art and adapts the English text with
credit, as it does for other community civilizations.

- [Empire Civilisation (v 2), Workshop item 297194143](https://steamcommunity.com/sharedfiles/filedetails/?id=297194143)
- [Ogre Kingdoms Civilisation (v 2), Workshop item 327842708](https://steamcommunity.com/sharedfiles/filedetails/?id=327842708)

The source copies omit the following unused Blender and FBX working files.

- `workshop/empire/Art/BearWarrior.fbx`
- `workshop/empire/Art/l-b5.blend`
- `workshop/empire/Art/l6.blend`

The tables map Workshop filenames under `Art/` unless a different source
directory is given. Game files are loaded by basename.

## Warhammer Empire

Game directory `Mods/Skirmish Mod/Civilization Art/Warhammer Empire/`.

| Workshop file | Game file |
| --- | --- |
| `DBaro2nClay_gloss.dds` | `WHEmpire_DBaro2nClay_gloss.dds` |
| `DBaronClay.dds` | `WHEmpire_DBaronClay.dds` |
| `DBaronClay_2.dds` | `WHEmpire_DBaronClay_2.dds` |
| `dopp_a.fxsxml` | `WHEmpire_dopp_a.fxsxml` |
| `dopp_a.gr2` | `WHEmpire_dopp_a.gr2` |
| `dopp_b.fxsxml` | `WHEmpire_dopp_b.fxsxml` |
| `dopp_b.gr2` | `WHEmpire_dopp_b.gr2` |
| `Empire_Map.dds` | `WHEmpire_Empire_Map.dds` |
| `EmpireAlpha48.dds` | `WHEmpire_EmpireAlpha48.dds` |
| `EmpireAlphaAtlas128.dds` | `WHEmpire_EmpireAlphaAtlas128.dds` |
| `EmpireAlphaAtlas16.dds` | `WHEmpire_EmpireAlphaAtlas16.dds` |
| `EmpireAlphaAtlas24.dds` | `WHEmpire_EmpireAlphaAtlas24.dds` |
| `EmpireAlphaAtlas32.dds` | `WHEmpire_EmpireAlphaAtlas32.dds` |
| `EmpireAlphaAtlas45.dds` | `WHEmpire_EmpireAlphaAtlas45.dds` |
| `EmpireAlphaAtlas64.dds` | `WHEmpire_EmpireAlphaAtlas64.dds` |
| `EmpireAtlas128.dds` | `WHEmpire_EmpireAtlas128.dds` |
| `EmpireAtlas214.dds` | `WHEmpire_EmpireAtlas214.dds` |
| `EmpireAtlas256.dds` | `WHEmpire_EmpireAtlas256.dds` |
| `EmpireAtlas32.dds` | `WHEmpire_EmpireAtlas32.dds` |
| `EmpireAtlas45.dds` | `WHEmpire_EmpireAtlas45.dds` |
| `EmpireAtlas64.dds` | `WHEmpire_EmpireAtlas64.dds` |
| `EmpireAtlas80.dds` | `WHEmpire_EmpireAtlas80.dds` |
| `GreatswordAlphaAtlas32.dds` | `WHEmpire_GreatswordAlphaAtlas32.dds` |
| `GreatswordAtlas128.dds` | `WHEmpire_GreatswordAtlas128.dds` |
| `GreatswordAtlas256.dds` | `WHEmpire_GreatswordAtlas256.dds` |
| `GreatswordAtlas45.dds` | `WHEmpire_GreatswordAtlas45.dds` |
| `GreatswordAtlas64.dds` | `WHEmpire_GreatswordAtlas64.dds` |
| `GreatswordAtlas80.dds` | `WHEmpire_GreatswordAtlas80.dds` |
| `KarlFranz_DOM.dds` | `WHEmpire_KarlFranz_DOM.dds` |
| `KarlFranz_Scene.dds` | `WHEmpire_KarlFranz_Scene.dds` |
| `KarlFranzAtlas128.dds` | `WHEmpire_KarlFranzAtlas128.dds` |
| `KarlFranzAtlas256.dds` | `WHEmpire_KarlFranzAtlas256.dds` |
| `KarlFranzAtlas45.dds` | `WHEmpire_KarlFranzAtlas45.dds` |
| `KarlFranzAtlas64.dds` | `WHEmpire_KarlFranzAtlas64.dds` |
| `u_german_landsknecht_a_diff.dds` | `WHEmpire_Lands_A_DIFF.dds` |
| `u_german_landsknecht_a_sref.dds` | `WHEmpire_Lands_A_SREF.dds` |
| `u_german_landsknecht_b_diff.dds` | `WHEmpire_Lands_B_DIFF.dds` |
| `u_german_landsknecht_b_sref.dds` | `WHEmpire_Lands_B_SREF.dds` |
| `XML/Leaders/KarlFranz_Scene.xml` | `WHEmpire_KarlFranz_Scene.xml` |
| `BearWarrior.dds` | `WHEmpire_BearWarrior.dds` |
| `BearWarrior.fxsxml` | `WHEmpire_BearWarrior.fxsxml` |
| `BearWarrior.gr2` | `WHEmpire_BearWarrior.gr2` |
| `BearWarrior_sref.dds` | `WHEmpire_BearWarrior_sref.dds` |
| `WarriorPriestAlphaAtlas32.dds` | `WHEmpire_WarriorPriestAlphaAtlas32.dds` |
| `WarriorPriestAtlas45.dds` | `WHEmpire_WarriorPriestAtlas45.dds` |
| `WarriorPriestAtlas64.dds` | `WHEmpire_WarriorPriestAtlas64.dds` |
| `WarriorPriestAtlas80.dds` | `WHEmpire_WarriorPriestAtlas80.dds` |
| `WarriorPriestAtlas128.dds` | `WHEmpire_WarriorPriestAtlas128.dds` |
| `WarriorPriestAtlas256.dds` | `WHEmpire_WarriorPriestAtlas256.dds` |

The Warrior Priest uses RSJ-87's Bear Warrior and three stock Swordsman
variants. The Workshop assets can be rebuilt with
`python -B tools/civart/warhammer/import_warrior_priest.py --granny-tools <scripts-dir> --decoder <decode.exe>`
from the repository root with Pillow installed. The Granny reader (`gr2.py`)
and Oodle1 decoder build instructions are in
`tools/civart/lotr/fellbeast/` at commit `f2d33065`. The importer keeps the
mesh's existing material binding, writes the prefixed texture names to the
GR2 shader and fxsxml, and takes cell 0 from each Workshop icon sheet.

## Warhammer Ogre Kingdoms

Game directory `Mods/Skirmish Mod/Civilization Art/Warhammer Ogre Kingdoms/`.

| Workshop file | Game file |
| --- | --- |
| `black_4x4.dds` | `WHOgre_black_4x4.dds` |
| `Greasus_DOM.dds` | `WHOgre_Greasus_DOM.dds` |
| `Greasus_Scene.dds` | `WHOgre_Greasus_Scene.dds` |
| `GreasusAtlas128.dds` | `WHOgre_GreasusAtlas128.dds` |
| `GreasusAtlas256.dds` | `WHOgre_GreasusAtlas256.dds` |
| `GreasusAtlas45.dds` | `WHOgre_GreasusAtlas45.dds` |
| `GreasusAtlas64.dds` | `WHOgre_GreasusAtlas64.dds` |
| `IrongutAtlas128.dds` | `WHOgre_IrongutAtlas128.dds` |
| `IrongutAtlas256.dds` | `WHOgre_IrongutAtlas256.dds` |
| `IrongutAtlas45.dds` | `WHOgre_IrongutAtlas45.dds` |
| `IrongutAtlas64.dds` | `WHOgre_IrongutAtlas64.dds` |
| `IrongutAtlas80.dds` | `WHOgre_IrongutAtlas80.dds` |
| `IrongutFlagAtlas32.dds` | `WHOgre_IrongutFlagAtlas32.dds` |
| `MawPitAtlas128.dds` | `WHOgre_MawPitAtlas128.dds` |
| `MawPitAtlas256.dds` | `WHOgre_MawPitAtlas256.dds` |
| `MawPitAtlas45.dds` | `WHOgre_MawPitAtlas45.dds` |
| `MawPitAtlas64.dds` | `WHOgre_MawPitAtlas64.dds` |
| `Ogre_Map.dds` | `WHOgre_Ogre_Map.dds` |
| `ogre_panzerung.dds` | `WHOgre_ogre_panzerung.dds` |
| `OgreAlphaAtlas128.dds` | `WHOgre_OgreAlphaAtlas128.dds` |
| `OgreAlphaAtlas16.dds` | `WHOgre_OgreAlphaAtlas16.dds` |
| `OgreAlphaAtlas24.dds` | `WHOgre_OgreAlphaAtlas24.dds` |
| `OgreAlphaAtlas32.dds` | `WHOgre_OgreAlphaAtlas32.dds` |
| `OgreAlphaAtlas45.dds` | `WHOgre_OgreAlphaAtlas45.dds` |
| `OgreAlphaAtlas48.dds` | `WHOgre_OgreAlphaAtlas48.dds` |
| `OgreAlphaAtlas64.dds` | `WHOgre_OgreAlphaAtlas64.dds` |
| `OgreAtlas128.dds` | `WHOgre_OgreAtlas128.dds` |
| `OgreAtlas214.dds` | `WHOgre_OgreAtlas214.dds` |
| `OgreAtlas256.dds` | `WHOgre_OgreAtlas256.dds` |
| `OgreAtlas32.dds` | `WHOgre_OgreAtlas32.dds` |
| `OgreAtlas45.dds` | `WHOgre_OgreAtlas45.dds` |
| `OgreAtlas64.dds` | `WHOgre_OgreAtlas64.dds` |
| `OgreAtlas80.dds` | `WHOgre_OgreAtlas80.dds` |
| `stoneskin_ogre_short.fxsxml` | `WHOgre_stoneskin_ogre_short.fxsxml` |
| `stoneskin_ogre_short.gr2` | `WHOgre_stoneskin_ogre_short.gr2` |
| `stoneskin_ogre_tall.fxsxml` | `WHOgre_stoneskin_ogre_tall.fxsxml` |
| `stoneskin_ogre_tall.gr2` | `WHOgre_stoneskin_ogre_tall.gr2` |
| `stoneskinogre.dds` | `WHOgre_stoneskinogre.dds` |
| `u_polynesian_maori_warrior_attack_city.gr2` | `WHOgre_u_polynesian_maori_warrior_attack_city.gr2` |
| `u_polynesian_maori_warrior_attacka.gr2` | `WHOgre_u_polynesian_maori_warrior_attacka.gr2` |
| `u_polynesian_maori_warrior_attackb.gr2` | `WHOgre_u_polynesian_maori_warrior_attackb.gr2` |
| `u_polynesian_maori_warrior_bombard_defense.gr2` | `WHOgre_u_polynesian_maori_warrior_bombard_defense.gr2` |
| `u_polynesian_maori_warrior_bombard_defense_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_bombard_defense_idle.gr2` |
| `u_polynesian_maori_warrior_bombard_defense_idle_trans_idlea.gr2` | `WHOgre_u_polynesian_maori_warrior_bombard_defense_idle_trans_idlea.gr2` |
| `u_polynesian_maori_warrior_charge_attack.gr2` | `WHOgre_u_polynesian_maori_warrior_charge_attack.gr2` |
| `u_polynesian_maori_warrior_charge_run.gr2` | `WHOgre_u_polynesian_maori_warrior_charge_run.gr2` |
| `u_polynesian_maori_warrior_combat_ready.gr2` | `WHOgre_u_polynesian_maori_warrior_combat_ready.gr2` |
| `u_polynesian_maori_warrior_combat_ready_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_combat_ready_idle.gr2` |
| `u_polynesian_maori_warrior_combat_ready_idle_trans_idlea.gr2` | `WHOgre_u_polynesian_maori_warrior_combat_ready_idle_trans_idlea.gr2` |
| `u_polynesian_maori_warrior_deatha.gr2` | `WHOgre_u_polynesian_maori_warrior_deatha.gr2` |
| `u_polynesian_maori_warrior_deatha_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_deatha_idle.gr2` |
| `u_polynesian_maori_warrior_deathb.gr2` | `WHOgre_u_polynesian_maori_warrior_deathb.gr2` |
| `u_polynesian_maori_warrior_deathb_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_deathb_idle.gr2` |
| `u_polynesian_maori_warrior_fidgeta.gr2` | `WHOgre_u_polynesian_maori_warrior_fidgeta.gr2` |
| `u_polynesian_maori_warrior_fidgetb.gr2` | `WHOgre_u_polynesian_maori_warrior_fidgetb.gr2` |
| `u_polynesian_maori_warrior_fortify.gr2` | `WHOgre_u_polynesian_maori_warrior_fortify.gr2` |
| `u_polynesian_maori_warrior_fortify_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_fortify_idle.gr2` |
| `u_polynesian_maori_warrior_fortify_idle_fidget.gr2` | `WHOgre_u_polynesian_maori_warrior_fortify_idle_fidget.gr2` |
| `u_polynesian_maori_warrior_fortify_idle_trans_combat_ready_idle.gr2` | `WHOgre_u_polynesian_maori_warrior_fortify_idle_trans_combat_ready_idle.gr2` |
| `u_polynesian_maori_warrior_fortify_idle_trans_idlea.gr2` | `WHOgre_u_polynesian_maori_warrior_fortify_idle_trans_idlea.gr2` |
| `u_polynesian_maori_warrior_idlea.gr2` | `WHOgre_u_polynesian_maori_warrior_idlea.gr2` |
| `u_polynesian_maori_warrior_idlea_trans_idleb.gr2` | `WHOgre_u_polynesian_maori_warrior_idlea_trans_idleb.gr2` |
| `u_polynesian_maori_warrior_idleb.gr2` | `WHOgre_u_polynesian_maori_warrior_idleb.gr2` |
| `u_polynesian_maori_warrior_idleb_trans_idlea.gr2` | `WHOgre_u_polynesian_maori_warrior_idleb_trans_idlea.gr2` |
| `u_polynesian_maori_warrior_run.gr2` | `WHOgre_u_polynesian_maori_warrior_run.gr2` |
| `u_polynesian_maori_warrior_shuffle.gr2` | `WHOgre_u_polynesian_maori_warrior_shuffle.gr2` |
| `u_polynesian_maori_warrior_stop_run.gr2` | `WHOgre_u_polynesian_maori_warrior_stop_run.gr2` |
| `u_polynesian_maori_warrior_stop_run_idleb.gr2` | `WHOgre_u_polynesian_maori_warrior_stop_run_idleb.gr2` |
| `u_polynesian_maori_warrior_victory.gr2` | `WHOgre_u_polynesian_maori_warrior_victory.gr2` |
| `XML/Leaders/Greasus_Scene.xml` | `WHOgre_Greasus_Scene.xml` |

The DDS files are byte-for-byte copies except for the Ogre 16 px alpha icon.
Its source has 18 px cells, so the first cell was resized to 16 px. All other
atlas rows use the cell grid measured from the original DDS dimensions.

The four unit mesh files retain their geometry, rigging and section-relative
references. Their material sections were decoded from Oodle 1 and stored
uncompressed so the DDS names embedded in them could be updated. The
Greatsword uses the stock Longswordsman animations. The Irongut uses the
prefixed Maori Warrior animation files supplied with the Workshop mod. Both use stock
shader textures, effect triggers and animation graphs. Strategic View
reuses the Longswordsman and Maori Warrior icons.

The Steam Tank reuses the Smoky Skies Landship model, icon and flag shipped
with Gods & Kings. The Maw Pit uses the stock Temple city art and Workshop
portraits. No Warrior Priest art, Maw Pit improvement art, or music is installed.
The GR2 repack follows the [Granny2 file format documentation](https://github.com/arves100/Granny2-research/wiki/File-Format-Documentation).

The five Workshop XML files named like the game's core files carry a `Workshop_` prefix (`Workshop_Civ5Units.xml` in both mods, `Workshop_Civ5Buildings.xml`, `Workshop_Civ5Improvements.xml`, `Workshop_Civ5UnitPromotions.xml`); the `.modinfo` files still list the original names. With their original names they replaced the base game's core XML when the whole repository was copied into `Assets\DLC` (the game picks up every file there by name), so the core database was never built and joining a game crashed. Release zips leave out `tools/`, but other installers may not.
