"""Adds the Pokemon civilization to Override/CIV5Units.xml and its texts to Override/CIV5Units_Mongol.xml.

Usage (from the repo root):  python3 tools/civart/pokemon/insert_rows.py

Run it once on files without Pokemon rows (it stops if they are already there), e.g. again after taking the other
side of a merge conflict in these files. Rows tied to the Crossbowman and the Colosseum (AI types, flavors,
upgrades, art defines...) are copied from the current file, so they follow later changes of the originals.
"""
import re
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[3]
UNITS = REPO_ROOT / "Override/CIV5Units.xml"
TEXTS = REPO_ROOT / "Override/CIV5Units_Mongol.xml"
MARK = "\t\t<!-- Pokemon -->\n"


def row(**fields):
	lines = "".join(f"\t\t\t<{key}>{value}</{key}>\n" for key, value in fields.items())
	return f"\t\t<Row>\n{lines}\t\t</Row>\n"


def section(text, name):
	"""Start and end of the data section <name>...</name> (not the <Table name=...> schema)."""
	start = re.search(rf"\n\t<{name}>[ \t]*\n", text)
	if start is None:
		sys.exit(f"no data section {name}")
	end = re.compile(rf"\n\t</{name}>").search(text, start.end())
	return start.end(), end.start() + 1


def rows_of(text, name, needle):
	"""The rows of a data section that contain the needle, cleaned of IDs and trailing spaces."""
	start, end = section(text, name)
	found = []
	for match in re.finditer(r"\t\t<Row>.*?</Row>\n", text[start:end] + "\n", re.S):
		block = match.group(0)
		if needle in block:
			block = re.sub(r"[ \t]+\n", "\n", block)
			block = re.sub(r"\t\t\t<ID>\d+</ID>\n", "", block)
			block = re.sub(r"\n\s*\n", "\n", block)
			found.append(block)
	if not found:
		sys.exit(f"no row with {needle} in {name}")
	return found


def insert(text, name, rows):
	_, end = section(text, name)
	return text[:end] + MARK + "".join(rows) + text[end:]


def copied(text, name, needle, replacements):
	result = []
	for block in rows_of(text, name, needle):
		for old, new in replacements:
			block = block.replace(old, new)
		result.append(block)
	return result


def set_field(block, key, value):
	block, count = re.subn(rf"<{key}>[^<]*</{key}>", f"<{key}>{value}</{key}>", block)
	if count != 1:
		sys.exit(f"field {key} found {count} times")
	return block


CITY_NAMES = ["Pallet Town", "Viridian City", "Pewter City", "Cerulean City", "Vermilion City", "Lavender Town",
	"Celadon City", "Fuchsia City", "Saffron City", "Cinnabar Island", "Indigo Plateau", "New Bark Town",
	"Cherrygrove City", "Violet City", "Azalea Town", "Goldenrod City", "Ecruteak City", "Olivine City",
	"Cianwood City", "Mahogany Town", "Blackthorn City"]
SPY_NAMES = ["Brock", "Misty", "Gary", "Jessie", "James", "Giovanni", "Erika", "Sabrina", "Koga", "Blaine"]


def units(text):
	if "CIVILIZATION_POKEMON" in text:
		sys.exit("CIV5Units.xml already has the Pokemon rows")
	t = text

	# Buildings
	t = insert(t, "BuildingClasses", [row(Type=f"BUILDINGCLASS_POKEMON_{name}", DefaultBuilding=f"BUILDING_POKEMON_{name}",
		Description=f"TXT_KEY_BUILDING_POKEMON_{name}", MaxGlobalInstances=-1, MaxTeamInstances=-1, MaxPlayerInstances=-1,
		ExtraPlayerInstances=0, NoLimit="false", Monument="false") for name in ("EVOLUTION", "GYM_USED")])
	t = insert(t, "Building_Flavors", copied(t, "Building_Flavors", "<BuildingType>BUILDING_COLOSSEUM</BuildingType>",
		[("BUILDING_COLOSSEUM", "BUILDING_POKEMON_GYM")]))
	gym = rows_of(t, "Buildings", "<Type>BUILDING_COLOSSEUM</Type>")[0]
	for old, new in [("<Type>BUILDING_COLOSSEUM<", "<Type>BUILDING_POKEMON_GYM<")]:
		gym = gym.replace(old, new)
	gym = set_field(gym, "Description", "TXT_KEY_BUILDING_POKEMON_GYM")
	gym = set_field(gym, "Civilopedia", "TXT_KEY_BUILDING_POKEMON_GYM_TEXT")
	gym = set_field(gym, "Strategy", "TXT_KEY_BUILDING_POKEMON_GYM_STRATEGY")
	gym = set_field(gym, "Help", "TXT_KEY_BUILDING_POKEMON_GYM_HELP")
	gym = set_field(gym, "PortraitIndex", 3)
	gym = set_field(gym, "IconAtlas", "POKEMON_ATLAS")
	hidden = dict(NeverCapture="true", NukeImmune="true", Cost=-1, HurryCostModifier=-1, MinAreaSize=-1)
	t = insert(t, "Buildings", [gym,
		row(Type="BUILDING_POKEMON_EVOLUTION", Description="TXT_KEY_BUILDING_POKEMON_EVOLUTION",
			Civilopedia="TXT_KEY_BUILDING_POKEMON_EVOLUTION_HELP", Strategy="TXT_KEY_BUILDING_POKEMON_EVOLUTION_HELP",
			Help="TXT_KEY_BUILDING_POKEMON_EVOLUTION_HELP", **hidden, UnitUpgradeCostMod=-33,
			BuildingClass="BUILDINGCLASS_POKEMON_EVOLUTION", ArtDefineTag="MONUMENT", GreatWorkCount=-1,
			PortraitIndex=0, IconAtlas="POKEMON_ATLAS"),
		# Kept on capture (ConquestProb 100), so a Gym gives its unit once per city, whoever held the city before.
		row(Type="BUILDING_POKEMON_GYM_USED", Description="TXT_KEY_BUILDING_POKEMON_GYM_USED",
			Civilopedia="TXT_KEY_BUILDING_POKEMON_GYM_USED_HELP", Strategy="TXT_KEY_BUILDING_POKEMON_GYM_USED_HELP",
			Help="TXT_KEY_BUILDING_POKEMON_GYM_USED_HELP", NukeImmune="true", Cost=-1, HurryCostModifier=-1,
			MinAreaSize=-1, ConquestProb=100, BuildingClass="BUILDINGCLASS_POKEMON_GYM_USED", ArtDefineTag="MONUMENT",
			GreatWorkCount=-1, PortraitIndex=3, IconAtlas="POKEMON_ATLAS")])

	# Civilization
	civ = "CIVILIZATION_POKEMON"
	t = insert(t, "Civilization_BuildingClassOverrides", [row(CivilizationType=civ,
		BuildingClassType="BUILDINGCLASS_COLOSSEUM", BuildingType="BUILDING_POKEMON_GYM")])
	t = insert(t, "Civilization_CityNames", [row(CivilizationType=civ, CityName=f"TXT_KEY_CITY_NAME_POKEMON_{i}")
		for i in range(1, len(CITY_NAMES) + 1)])
	t = insert(t, "Civilization_FreeBuildingClasses", [row(CivilizationType=civ, BuildingClassType="BUILDINGCLASS_PALACE")])
	t = insert(t, "Civilization_FreeTechs", [row(CivilizationType=civ, TechType="TECH_AGRICULTURE")])
	t = insert(t, "Civilization_FreeUnits", [row(CivilizationType=civ, UnitClassType="UNITCLASS_SETTLER",
		UnitAIType="UNITAI_SETTLE", Count=1)])
	t = insert(t, "Civilization_Leaders", [row(CivilizationType=civ, LeaderheadType="LEADER_POKEMON_ASH")])
	t = insert(t, "Civilization_Religions", [row(CivilizationType=civ, ReligionType="RELIGION_SHINTO")])
	t = insert(t, "Civilization_SpyNames", [row(CivilizationType=civ, SpyName=f"TXT_KEY_SPY_NAME_POKEMON_{i}")
		for i in range(1, len(SPY_NAMES) + 1)])
	t = insert(t, "Civilization_UnitClassOverrides", [row(CivilizationType=civ, UnitClassType="UNITCLASS_CROSSBOWMAN",
		UnitType="UNIT_POKEMON_PIKACHU")])
	t = insert(t, "Civilizations", [row(Type=civ, Description="TXT_KEY_CIV_POKEMON_DESC", CivilopediaTag="TXT_KEY_CIV5_POKEMON",
		Playable="true", AIPlayable="true", ShortDescription="TXT_KEY_CIV_POKEMON_SHORT_DESC",
		Adjective="TXT_KEY_CIV_POKEMON_ADJECTIVE", DefaultPlayerColor="PLAYERCOLOR_POKEMON",
		ArtDefineTag="ART_DEF_CIVILIZATION_ENGLAND", ArtStyleType="ARTSTYLE_EUROPEAN", ArtStyleSuffix="_EURO",
		ArtStylePrefix="EUROPEAN", PortraitIndex=0, IconAtlas="POKEMON_ATLAS", AlphaIconAtlas="POKEMON_ALPHA_ATLAS",
		MapImage="generic_map.dds", DawnOfManQuote="TXT_KEY_CIV5_DAWN_POKEMON_TEXT", DawnOfManImage="Pokemon_DoM.dds",
		SoundtrackTag="Germany")])
	t = insert(t, "Colors", [
		row(Type="COLOR_PLAYER_POKEMON_ICON", Red=0.86, Green=0.82, Blue=0.72, Alpha=1),
		row(Type="COLOR_PLAYER_POKEMON_BACKGROUND", Red=0.3, Green=0.04, Blue=0.05, Alpha=1)])
	t = insert(t, "PlayerColors", [row(Type="PLAYERCOLOR_POKEMON", PrimaryColor="COLOR_PLAYER_POKEMON_ICON",
		SecondaryColor="COLOR_PLAYER_POKEMON_BACKGROUND", TextColor="COLOR_PLAYER_WHITE_TEXT")])
	atlases = [row(Atlas="POKEMON_ATLAS", IconSize=size, Filename=f"PokemonAtlas_{size}.dds", IconsPerRow=2,
		IconsPerColumn=2) for size in (256, 128, 80, 64, 45, 32)]
	atlases += [row(Atlas="POKEMON_ALPHA_ATLAS", IconSize=size, Filename=f"PokemonAlpha_{size}.dds", IconsPerRow=1,
		IconsPerColumn=1) for size in (128, 80, 64, 48, 45, 32, 24, 16)]
	atlases.append(row(Atlas="POKEMON_PIKACHU_FLAG_ATLAS", IconSize=32, Filename="PokemonPikachuFlag_32.dds",
		IconsPerRow=1, IconsPerColumn=1))
	t = insert(t, "IconTextureAtlases", atlases)

	# Leader
	t = insert(t, "Leader_Flavors", copied(t, "Leader_Flavors", "<LeaderType>LEADER_CTHULHU</LeaderType>",
		[("LEADER_CTHULHU", "LEADER_POKEMON_ASH")]))
	t = insert(t, "Leader_Traits", [row(LeaderType="LEADER_POKEMON_ASH", TraitType="TRAIT_POKEMON")])
	t = insert(t, "Leaders", [row(Type="LEADER_POKEMON_ASH", Description="TXT_KEY_LEADER_POKEMON_ASH",
		Civilopedia="TXT_KEY_LEADER_POKEMON_ASH_PEDIA", CivilopediaTag="TXT_KEY_CIVILOPEDIA_LEADERS_POKEMON_ASH",
		ArtDefineTag="Denmark_Bluetooth_Scene.xml", VictoryCompetitiveness=8, WonderCompetitiveness=4,
		MinorCivCompetitiveness=5, Boldness=8, DiploBalance=4, WarmongerHate=4, DenounceWillingness=6, DoFWillingness=5,
		Loyalty=6, Neediness=4, Forgiveness=4, Chattiness=5, Meanness=6, PortraitIndex=1, IconAtlas="POKEMON_ATLAS")])
	t = insert(t, "Traits", [row(Type="TRAIT_POKEMON", Description="TXT_KEY_TRAIT_POKEMON",
		ShortDescription="TXT_KEY_TRAIT_POKEMON_SHORT", ExcludeFromRandomUA="true")])

	# Pikachu
	unit = "UNIT_POKEMON_PIKACHU"
	promotion = dict(PortraitIndex=59, IconAtlas="ABILITY_ATLAS", Sound="AS2D_IF_LEVELUP", CannotBeChosen="true",
		PediaType="PEDIA_ATTRIBUTES")
	t = insert(t, "UnitPromotions", [
		row(Type="PROMOTION_POKEMON_QUICK_JOLT", Description="TXT_KEY_PROMOTION_POKEMON_QUICK_JOLT",
			Help="TXT_KEY_PROMOTION_POKEMON_QUICK_JOLT_HELP", **promotion,
			PediaEntry="TXT_KEY_PROMOTION_POKEMON_QUICK_JOLT", MovesChange=1),
		row(Type="PROMOTION_POKEMON_SUPER_EFFECTIVE", Description="TXT_KEY_PROMOTION_POKEMON_SUPER_EFFECTIVE",
			Help="TXT_KEY_PROMOTION_POKEMON_SUPER_EFFECTIVE_HELP", **promotion,
			PediaEntry="TXT_KEY_PROMOTION_POKEMON_SUPER_EFFECTIVE"),
		row(Type="PROMOTION_POKEMON_NOT_VERY_EFFECTIVE", Description="TXT_KEY_PROMOTION_POKEMON_NOT_VERY_EFFECTIVE",
			Help="TXT_KEY_PROMOTION_POKEMON_NOT_VERY_EFFECTIVE_HELP", **promotion,
			PediaEntry="TXT_KEY_PROMOTION_POKEMON_NOT_VERY_EFFECTIVE", CityAttack=-5)])
	t = insert(t, "UnitPromotions_UnitCombatMods", [row(PromotionType="PROMOTION_POKEMON_SUPER_EFFECTIVE",
		UnitCombatType="UNITCOMBAT_MELEE", Modifier=5)])
	to_unit = [("UNIT_CROSSBOWMAN<", f"{unit}<")]
	for name in ("UnitGameplay2DScripts", "Unit_AITypes", "Unit_ClassUpgrades", "Unit_Flavors"):
		t = insert(t, name, copied(t, name, "<UnitType>UNIT_CROSSBOWMAN</UnitType>", to_unit))
	free = copied(t, "Unit_FreePromotions", "<UnitType>UNIT_CROSSBOWMAN</UnitType>", to_unit)
	free += [row(UnitType=unit, PromotionType=f"PROMOTION_POKEMON_{name}")
		for name in ("QUICK_JOLT", "SUPER_EFFECTIVE", "NOT_VERY_EFFECTIVE")]
	t = insert(t, "Unit_FreePromotions", free)
	pikachu = rows_of(t, "Units", "<Type>UNIT_CROSSBOWMAN</Type>")[0].replace("<Type>UNIT_CROSSBOWMAN<", f"<Type>{unit}<")
	pikachu = set_field(pikachu, "Description", "TXT_KEY_UNIT_POKEMON_PIKACHU")
	pikachu = set_field(pikachu, "Civilopedia", "TXT_KEY_UNIT_POKEMON_PIKACHU_TEXT")
	pikachu = set_field(pikachu, "Strategy", "TXT_KEY_UNIT_POKEMON_PIKACHU_STRATEGY")
	pikachu = set_field(pikachu, "Help", "TXT_KEY_UNIT_HELP_POKEMON_PIKACHU")
	pikachu = set_field(pikachu, "UnitArtInfo", "ART_DEF_UNIT_POKEMON_PIKACHU")
	pikachu = set_field(pikachu, "UnitFlagIconOffset", 0)
	pikachu = set_field(pikachu, "PortraitIndex", 2)
	pikachu = set_field(pikachu, "IconAtlas", "POKEMON_ATLAS")
	pikachu = pikachu.replace("\t\t</Row>", "\t\t\t<UnitFlagAtlas>POKEMON_PIKACHU_FLAG_ATLAS</UnitFlagAtlas>\n\t\t</Row>")
	t = insert(t, "Units", [pikachu])

	# Pikachu model: the Pavise Crossbowman of JFD's Genoa with the Crossbowman's art settings
	art = [("ART_DEF_UNIT_MEMBER_CROSSBOWMAN<", "ART_DEF_UNIT_MEMBER_POKEMON_PIKACHU<"),
		("ART_DEF_UNIT_CROSSBOWMAN<", "ART_DEF_UNIT_POKEMON_PIKACHU<")]
	t = insert(t, "ArtDefine_StrategicView", [row(StrategicViewType="ART_DEF_UNIT_POKEMON_PIKACHU", TileType="Unit",
		Asset="sv_pokemon_pikachu.dds")])
	t = insert(t, "ArtDefine_UnitInfos", copied(t, "ArtDefine_UnitInfos", "<Type>ART_DEF_UNIT_CROSSBOWMAN</Type>", art))
	for name in ("ArtDefine_UnitInfoMemberInfos",):
		t = insert(t, name, copied(t, name, "<UnitInfoType>ART_DEF_UNIT_CROSSBOWMAN</UnitInfoType>", art))
	for name in ("ArtDefine_UnitMemberCombatWeapons", "ArtDefine_UnitMemberCombats"):
		t = insert(t, name, copied(t, name, "<UnitMemberType>ART_DEF_UNIT_MEMBER_CROSSBOWMAN</UnitMemberType>", art))
	member = copied(t, "ArtDefine_UnitMemberInfos", "<Type>ART_DEF_UNIT_MEMBER_CROSSBOWMAN</Type>", art)
	t = insert(t, "ArtDefine_UnitMemberInfos", [set_field(member[0], "Model", "PaviseCrossbowman.fxsxml")])
	return t


TEXT = {
	"TXT_KEY_CIV_POKEMON_DESC": "Pokemon",
	"TXT_KEY_CIV_POKEMON_SHORT_DESC": "Pokemon",
	"TXT_KEY_CIV_POKEMON_ADJECTIVE": "Pokemon",
	"TXT_KEY_LEADER_POKEMON_ASH": "Ash Ketchum",
	"TXT_KEY_TRAIT_POKEMON_SHORT": "Evolution",
	"TXT_KEY_TRAIT_POKEMON": "Upgrading units costs 33% less [ICON_GOLD] Gold.",
	"TXT_KEY_BUILDING_POKEMON_EVOLUTION": "Evolution",
	"TXT_KEY_BUILDING_POKEMON_EVOLUTION_HELP": "Upgrading units costs 33% less [ICON_GOLD] Gold.",
	"TXT_KEY_UNIT_POKEMON_PIKACHU": "Pikachu",
	"TXT_KEY_UNIT_HELP_POKEMON_PIKACHU": "Medieval ranged infantry Unit. Only Pokemon may build it. This Unit has +1 [ICON_MOVES] Movement, is stronger against melee Units and weaker against Cities, unlike the Crossbowman which it replaces.",
	"TXT_KEY_UNIT_POKEMON_PIKACHU_STRATEGY": "The Pikachu is the Pokemon unique unit, replacing the Crossbowman. It has +1 [ICON_MOVES] Movement, +5% [ICON_RANGE_STRENGTH] Ranged Combat Strength against melee Units and -5% [ICON_RANGE_STRENGTH] Ranged Combat Strength against Cities.",
	"TXT_KEY_UNIT_POKEMON_PIKACHU_TEXT": "Behind a tall shield painted with the sign of their lord, the crossbowmen of the Pokemon wait in silence. They do not shout, they do not sing, and they do not flee. When the enemy is close enough, a single word runs down the line, and the bolts strike before the echo of it has died.",
	"TXT_KEY_PROMOTION_POKEMON_QUICK_JOLT": "Quick Jolt",
	"TXT_KEY_PROMOTION_POKEMON_QUICK_JOLT_HELP": "+1 [ICON_MOVES] Movement.",
	"TXT_KEY_PROMOTION_POKEMON_SUPER_EFFECTIVE": "Super Effective",
	"TXT_KEY_PROMOTION_POKEMON_SUPER_EFFECTIVE_HELP": "+5% [ICON_STRENGTH] Combat Strength against melee units.",
	"TXT_KEY_PROMOTION_POKEMON_NOT_VERY_EFFECTIVE": "Not Very Effective",
	"TXT_KEY_PROMOTION_POKEMON_NOT_VERY_EFFECTIVE_HELP": "-5% [ICON_STRENGTH] Combat Strength when attacking Cities.",
	"TXT_KEY_BUILDING_POKEMON_GYM": "Pokemon Gym",
	"TXT_KEY_BUILDING_POKEMON_GYM_HELP": "Unique Pokemon Colosseum replacement. When completed, provides a random melee, ranged or siege Unit, the most advanced of its kind available. Only once per City.",
	"TXT_KEY_BUILDING_POKEMON_GYM_STRATEGY": "In addition to the regular abilities of the Colosseum which it replaces, the Pokemon Gym provides a melee, ranged or siege Unit when completed, chosen at random among the kinds the player can field, as the most advanced Unit of that kind researched. Only once per City. Only Pokemon may build it.",
	"TXT_KEY_BUILDING_POKEMON_GYM_TEXT": "The Gym is a walled yard of packed earth and old blood, where the strong are made stronger and the weak are carried out. Lords send their sons there to learn the sword, the spear and the crossbow, and the masters of the Gym send back whoever survives. It is said that no city with a Gym has ever been taken by surprise.",
	"TXT_KEY_BUILDING_POKEMON_GYM_USED": "Pokemon Gym",
	"TXT_KEY_BUILDING_POKEMON_GYM_USED_HELP": "A Pokemon Gym in this City provides no more Units.",
	"TXT_KEY_CIV5_DAWN_POKEMON_TEXT": "Ash Ketchum, the fields are burning and the crows are fat. Out of the smoke of a hundred villages your warriors have come to you, hard men in black iron who have known nothing but the sword. They do not ask for gold, nor glory, nor a god to pray to; they ask only to be made stronger, and then stronger still. Train them, sharpen them, and send them against every wall that stands in your way. Will you forge an empire that will stand the test of time?",
	"TXT_KEY_CIV5_POKEMON_HEADING_1": "History",
	"TXT_KEY_CIV5_POKEMON_TEXT_1": "Nobody remembers where the Pokemon came from. The first chronicles speak of a war band in black armour that rode out of the eastern marshes in a year of famine, burning what it could not carry. The band did not disband when the war ended; it took the castles of the lords it had served, and its captains called themselves masters. Their law was simple: every man must grow stronger than he was, and whoever stops growing is replaced. Their training yards, the Gyms, became feared across the land, and the young men of every conquered valley were sent to them.",
	"TXT_KEY_LEADER_POKEMON_ASH_PEDIA": "Ash Ketchum was born in a small village at the edge of the marshes and left it at the age of ten with nothing but a crossbow. He fought for whoever paid, then for himself, and in time for the Pokemon, whose masters took him in after he had beaten eight of them in single combat. He is said never to sleep twice in the same bed and never to forget a defeat.",
	"TXT_KEY_CIVILOPEDIA_LEADERS_POKEMON_ASH_NAME": "Ash Ketchum",
	"TXT_KEY_CIVILOPEDIA_LEADERS_POKEMON_ASH_SUBTITLE": "Master of the Eight Gyms",
	"TXT_KEY_CIVILOPEDIA_LEADERS_POKEMON_ASH_LIVED": "unknown",
	"TXT_KEY_CIVILOPEDIA_LEADERS_POKEMON_ASH_TITLES_1": "The Very Best",
}
TEXT.update({f"TXT_KEY_CITY_NAME_POKEMON_{i}": name for i, name in enumerate(CITY_NAMES, 1)})
TEXT.update({f"TXT_KEY_SPY_NAME_POKEMON_{i}": name for i, name in enumerate(SPY_NAMES, 1)})


def texts(text):
	if "TXT_KEY_CIV_POKEMON_DESC" in text:
		sys.exit("CIV5Units_Mongol.xml already has the Pokemon texts")
	anchor = '\t\t<Replace Tag="TXT_KEY_SKIRM_SETTLE_PLAN_TT">'
	if text.count(anchor) != 1:
		sys.exit("text anchor not found")
	block = MARK + "".join(f'\t\t<Replace Tag="{tag}">\n\t\t\t<Text>{value}</Text>\n\t\t</Replace>\n' for tag, value in TEXT.items())
	return text.replace(anchor, block + "\n" + anchor)


def main():
	units_text = UNITS.read_text(encoding="utf-8")
	texts_text = TEXTS.read_text(encoding="utf-8")
	new_units = units(units_text)
	new_texts = texts(texts_text)
	UNITS.write_text(new_units, encoding="utf-8")
	TEXTS.write_text(new_texts, encoding="utf-8")


if __name__ == "__main__":
	main()
