g_PatchNotes = {
 ID = "8.5.3-B4.7.1", ModVersion = "Malros Mod 8.5.3-B4.7.1",
 Subtitle = "New civilization Tokugawa Shogunate, Training Plans, team replay graphs, Reload from Autosave, religion balance",
 Sections = {
  { Header = "Civilizations", Entries = {
   "New: [COLOR_YELLOW]Tokugawa Shogunate[ENDCOLOR] (Tokugawa Ieyasu, C tier). Each Trade Route between your cities gives the destination +1 [ICON_RESEARCH] Science with a Library, +1 [ICON_GOLD] Gold with a Market, +1 [ICON_PRODUCTION] Production with a Workshop and +1 [ICON_CULTURE] Culture with an Amphitheater; routes to other players give 2 less [ICON_GOLD] Gold. Teppo Ashigaru replaces the Musketman, Shukuba replaces the Caravansary.",
   "[COLOR_YELLOW]Olmec[ENDCOLOR] is no longer drafted (listed as zzOlmec, still free to pick). [COLOR_YELLOW]The Christian Empire[ENDCOLOR]: Jesus' Civilopedia page shows its texts; Communion names [ICON_RELIGION_CHRISTIANITY] Catholicism. Maori and Bolivia show their emblem again."
  } },
  { Header = "Religion and policies", Entries = {
   "[COLOR_YELLOW]Defender's Fervor[ENDCOLOR]: back to the original, with +4 [ICON_PRODUCTION] Production from Castles. [COLOR_YELLOW]Indulgences[ENDCOLOR]: no more [ICON_CULTURE] Culture. [COLOR_YELLOW]Sacred Sites[ENDCOLOR]: +1 [ICON_GOLD] Gold (was +2). [COLOR_YELLOW]Church Property[ENDCOLOR]: +2 [ICON_GOLD] Gold per following city and +1 [ICON_GOLD] Gold from the Palace again.",
   "[COLOR_YELLOW]Fertile Rivers[ENDCOLOR]: land units +5% [ICON_STRENGTH] Combat Strength in friendly territory."
  } },
  { Header = "Units", Entries = {
   "Mounted ranged units can no longer take Logistics (Keshik and Camel Archer still can). The Longswordsman is obsolete with Gunpowder again; only the unique Longswordsmen can be built until Rifling."
  } },
  { Header = "Interface", Entries = {
   "[COLOR_YELLOW]Training Plans[ENDCOLOR] replace auto-promotions: one plan for all cities, a city can have its own (city screen, Military Overview or Shift+T).",
   "Victory Progress opens on [COLOR_YELLOW]Team Graphs[ENDCOLOR]: your team's replay graphs so far. Replay graphs: Combat and Units groups, a Team Totals checkbox, Production of units killed and lost; Fighting Ability is a running score in points.",
   "[COLOR_YELLOW]Reload from Autosave[ENDCOLOR] and Save and Reload for the host (map options). Movement Outlines (map options) colour your unit flags by what they can still do. Player Indicators: fainter arrows up to 10 tiles.",
   "Drafter: click a drafted civ to open it in the Civilopedia. Closing the Civilopedia in the lobby no longer lags. Five new painted main menu backgrounds."
  } },
  { Header = "Fixes", Entries = {
   "A crash when a notification went to a player who cannot receive one. Messages with missing names or numbers (pantheon, captured units, lost and regained Capitals), the Obsidian notification and the Public Opinion tooltip. Replays show losing and regaining the original Capital. The hotkey manager no longer floods Lua.log.",
   "[COLOR_YELLOW]Tokugawa Shogunate[ENDCOLOR] (in 8.5.3-B4.7.1): the Library, Market, Workshop and Amphitheater bonuses on internal Trade Routes and the Shukuba's +2 [ICON_FOOD] Food or [ICON_PRODUCTION] Production did nothing; they apply now."
  } }
 }
};

-- Changes from the original Malros Mod 8.5.3, shown with the "Changes from Malros Mod" button.
-- Short form of CHANGES-FROM-MALROS.md; update both together.
g_MalrosChanges = {
 Title = "Changes from Malros Mod",
 Subtitle = "Where this mod differs from the original Malros Mod 8.5.3",
 Sections = {
  { Header = "New civilizations", Entries = {
   "[COLOR_YELLOW]S tier:[ENDCOLOR] Atlantis, Bingus Empire, Minecraft.",
   "[COLOR_YELLOW]A tier:[ENDCOLOR] Call of Duty, Christian Empire, Pokemon, Sim City, Tikal.",
   "[COLOR_YELLOW]B tier:[ENDCOLOR] Assassin's Creed, Oregon, Paraguay, Qin, Triumvirate, Wallachia.",
   "[COLOR_YELLOW]C tier:[ENDCOLOR] Mali, R'lyeh. [COLOR_YELLOW]D tier:[ENDCOLOR] Buganda, Gondor, Mordor, Mughals, North Korea, Rohan, Skyrim, The Empire. [COLOR_YELLOW]F tier:[ENDCOLOR] Isengard, Ogre Kingdoms. Not drafted: Olmec.",
   "[COLOR_YELLOW]The Empire[ENDCOLOR]: during a [ICON_GOLDEN_AGE] Golden Age, every building gives +1 [ICON_PEACE] Faith. Greatsword (Longswordsman, +10% [ICON_STRENGTH] Combat Strength when adjacent to a friendly military unit), Warrior Priest (Swordsman, bought with [ICON_PEACE] Faith only, no Iron, kills give [ICON_GOLDEN_AGE] Golden Age points), Steam Tank (Cavalry, Armored, 40 [ICON_STRENGTH] Combat Strength, requires Iron; adjacent enemy land units suffer -10% [ICON_STRENGTH] Combat Strength).",
   "[COLOR_YELLOW]The Ogre Kingdoms[ENDCOLOR]: +1 [ICON_FOOD] Food in a city for each of its trade routes to another civilization, double [ICON_GOLD] Gold from capturing cities and clearing Barbarian encampments. Irongut (Knight, 23 [ICON_STRENGTH] Combat Strength, 150 [ICON_PRODUCTION] Production, requires 1 [ICON_RES_HORSE] Horse, heals 25 HP on kills), Maw Pit (Temple, +1 [ICON_FOOD] Food from worked Cattle and Sheep).",
   "[COLOR_YELLOW]Rohan[ENDCOLOR]: mounted melee units gain +15% [ICON_STRENGTH] Combat Strength in open terrain. Rohirrim (Knight, 5 [ICON_MOVES] Movement), Mearas Stables (Stable, +1 [ICON_CULTURE] Culture from worked Horses).",
   "[COLOR_YELLOW]Gondor[ENDCOLOR]: +50% [ICON_PRODUCTION] Production towards Walls and Castles. Workers build improvements 25% faster. Citadel Guard (Pikeman, 100 [ICON_PRODUCTION] Production, bonus near the Capital), Ithilien Ranger (Composite Bowman, +1 Sight, double movement in Forest and Jungle).",
   "[COLOR_YELLOW]Mordor[ENDCOLOR]: land combat units cost 25% less [ICON_GOLD] Gold maintenance. Morannon Orc (Swordsman, 14 [ICON_STRENGTH] Combat Strength, 70 [ICON_PRODUCTION] Production, heals 25 HP after destroying an enemy unit), Nazg\195\187l (fighting Great General, 14 [ICON_STRENGTH] Combat Strength before the Medieval Era, increasing in later eras; adjacent enemy land units suffer -10% [ICON_STRENGTH] Combat Strength; March (heals every turn, even after moving or attacking)).",
   "[COLOR_YELLOW]Isengard[ENDCOLOR]: +10 [ICON_PRODUCTION] Production from removing Forests, Jungles and Marshes. +1 [ICON_PRODUCTION] Production from Lumber Mills. Uruk-hai (Longswordsman, 135 [ICON_PRODUCTION] Production, 3 [ICON_MOVES] Movement, requires 1 [ICON_RES_IRON] Iron), Warg Rider (Horseman, 85 [ICON_PRODUCTION] Production, no Horses). Warg Riders pillage for no [ICON_MOVES] Movement and heal 40 HP when pillaging improvements outside friendly territory.",
   "[COLOR_YELLOW]Mughals[ENDCOLOR]: Cities with a majority religion gain +5% [ICON_RESEARCH] Science, +10% [ICON_CULTURE] Culture and +10% [ICON_GOLD] Gold. Zafarbaksh (Cannon, 16 [ICON_STRENGTH] Combat Strength, 3 [ICON_MOVES] Movement), Mansabdari Estate (Caravansary, Currency, +1 [ICON_CULTURE] Culture).",
   "[COLOR_YELLOW]Mali[ENDCOLOR]: The Palace provides +3 [ICON_GOLD] Gold and +2 local [ICON_HAPPINESS_1] Happiness. Skirmisher (Composite Bowman, 8 [ICON_STRENGTH] Combat Strength, can move after attacking), Grand Treasury of Mali (Bank, 180 [ICON_PRODUCTION] Production, +2 [ICON_PEACE] Faith, units bought here with [ICON_GOLD] Gold gain +10 XP).",
   "[COLOR_YELLOW]Buganda[ENDCOLOR]: Embarked units gain +1 [ICON_MOVES] Movement. Abambowa (Musketman, Amphibious, +100% embarked defense, heals up to 40 HP when pillaging improvements outside friendly team territory), Kabaka's Lake (Civil Service, +2 [ICON_FOOD] Food and +1 [ICON_GOLD] Gold on flat land by the coast, a river or fresh water).",
   "[COLOR_YELLOW]Tokugawa Shogunate[ENDCOLOR] (C tier). Each route between your cities gives the destination +1 [ICON_RESEARCH] Science with a Library, +1 [ICON_GOLD] Gold with a Market, +1 [ICON_PRODUCTION] Production with a Workshop and +1 [ICON_CULTURE] Culture with an Amphitheater. Routes to other players give the origin 2 less [ICON_GOLD] Gold, to a minimum of 0. Teppo Ashigaru (Musketman) costs 160 [ICON_PRODUCTION] Production and has +15% [ICON_STRENGTH] Combat Strength in friendly territory. Shukuba (Caravansary) gives +2 [ICON_GOLD] Gold, +1 [ICON_CULTURE] Culture and +1 [ICON_RES_HORSE] Horse. Its outgoing internal Food and Production routes deliver +2 of their respective yield.",
   "[COLOR_YELLOW]The Christian Empire[ENDCOLOR]: when an enemy kills one of its combat units, 10% chance the unit returns in the original [ICON_CAPITAL] Capital with 10 HP, its experience and its promotions. Communion (Temple, 3 [ICON_GOLD] Gold maintenance instead of 2; by the icon of the city's majority religion +3 [ICON_FOOD] Food for [ICON_RELIGION_CHRISTIANITY] Catholicism, +2 [ICON_PRODUCTION] Production for [ICON_RELIGION_PROTESTANT] Protestantism, +4 [ICON_GOLD] Gold for [ICON_RELIGION_JUDAISM] Judaism, +2 [ICON_RESEARCH] Science for [ICON_RELIGION_ISLAM] Islam), The Pope (Great Prophet, costs 10% more [ICON_PEACE] Faith, +1 [ICON_HAPPINESS_1] Happiness each time one is born, spreads religion once and is not consumed).",
   "[COLOR_YELLOW]Nabataea[ENDCOLOR] (S tier): A free Rock-Cut Tomb in the Capital. Rock-Cut Tomb (Circus) gives +2 [ICON_FOOD] Food, needs no luxury and +1 [ICON_FOOD] Food for each Trade Route leaving the city.",
   "[COLOR_YELLOW]Han[ENDCOLOR] (S tier): +1 [ICON_FOOD] Food and +1 [ICON_GOLD] Gold per land connection to another city, up to 3; from Railroad +1 [ICON_PRODUCTION] Production per railroad connection instead. +10 [ICON_CULTURE] Culture, [ICON_GOLD] Gold and [ICON_PEACE] Faith per enemy unit killed in or next to Han territory. Zhuge Nu (Composite Bowman) costs 30% less and starts with Logistics. Workers can build the Border Tribe next to Han or teammate territory, which becomes a barbarian encampment (also with barbarians turned off).",
   "[COLOR_YELLOW]Golden State[ENDCOLOR] (S tier): Each time the Capital grows, [ICON_GOLDEN_AGE] Golden Age points equal to the square of its population; +10% [ICON_FOOD] Food carryover in the Capital during Golden Ages; +2 [ICON_PRODUCTION] Production from Breweries, Censer Makers, Mints, Grocers, Textile Mills and Gemcutters; starts with a Pioneer. Silicon Valley (National Epic) gives [ICON_GOLD] Gold, Great People, a trade route slot and [ICON_RESEARCH] Science/[ICON_PRODUCTION] Production from Economics and Computers. Hollywood (Hermitage) gives +50% [ICON_CULTURE] Culture with a flat cost.",
   "[COLOR_YELLOW]PRC[ENDCOLOR] (B tier): +25% [ICON_PRODUCTION] Production towards Granary, Water Mill, Aqueduct, Grocer, Stable, Hospital, Medical Lab and Supermarket. Township and Village Enterprise (Factory) is cheaper, needs no technology (one per known Renaissance tech, three per Industrial tech) and gives +2 [ICON_PRODUCTION] Production per luxury building in the city. Type 59 (Tank) costs as much as a Landship and upgrades for free.",
   "[COLOR_YELLOW]Anglican England[ENDCOLOR] (B tier): Political Treatises give 50% more [ICON_CULTURE] Culture. Canterbury Cathedral (Grand Temple) needs no religion or Temples, gives +16 [ICON_PEACE] Faith and +4 [ICON_HAPPINESS_1] Happiness, and removes all Temples for good: each city that lost one gets +3 [ICON_PRODUCTION] Production and +3 [ICON_FOOD] Food. Mark IV (Landship) has 65 [ICON_STRENGTH] Combat Strength and pays 1 movement per tile except for rivers.",
   "[COLOR_YELLOW]Camelot[ENDCOLOR] (not drafted, listed as zzCamelot): Starts with King Arthur instead of a Warrior; +25% [ICON_PRODUCTION] Production towards defensive buildings; each Castle brings the next of 15 Knights of the Round Table, who give bonuses to the city they garrison.",
   "[COLOR_YELLOW]Anthropic[ENDCOLOR] (experimental, not drafted): all orders are given by prompting Claude in the Claude terminal (Ctrl+Shift+F12 gives normal control; the Civilopedia explains the first prompts). Slop Machine (Library, +1 [ICON_RESEARCH] Science and +1 [ICON_CULTURE] Culture for every 5 of your teammates'), Death Bot (Giant Death Robot, Combustion, 90 [ICON_STRENGTH] Combat Strength, +100% when attacking non-mechanized units).",
   "Abilities and uniques: see the Civilopedia."
  } },
  { Header = "Civilizations", Entries = {
   "[COLOR_YELLOW]Bavaria[ENDCOLOR]: the Schloss gets its +1 [ICON_PRODUCTION] Production for Feudalism when the tree is completed (was already with the opener), and also for completing Art of War (was missing).",
   "[COLOR_YELLOW]Quebec[ENDCOLOR] (Ren\195\169 L\195\169vesque): a city gets +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold for every 100 [ICON_GOLD] Gold spent in it. +1 [ICON_FOOD] Food in cities bordering another Quebec city, -1 [ICON_FOOD] Food in cities bordering another player. Cabane \195\160 Sucre needs a Lumbermill in the city.",
   "[COLOR_YELLOW]Prussia[ENDCOLOR]: Zielstrebigkeit cannot be combined with Logistics or Blitz. Fleiss: +25% [ICON_STRENGTH] Combat Strength for all units, ranged included.",
   "[COLOR_YELLOW]Tibet[ENDCOLOR]: +5 [ICON_PEACE] Faith on Mountain tiles in every city. [COLOR_YELLOW]Iceland[ENDCOLOR]: a free Skald at Guilds. [COLOR_YELLOW]Greenland[ENDCOLOR]: land units +5% [ICON_STRENGTH] Combat Strength in Tundra.",
   "[COLOR_YELLOW]Zimbabwe[ENDCOLOR]: +25% [ICON_PRODUCTION] Production towards buildings and military units in the [ICON_CAPITAL] Capital. [COLOR_YELLOW]Georgia[ENDCOLOR]: builds only the religious buildings of its city's religion. [COLOR_YELLOW]Sweden[ENDCOLOR]: Swedish Arms gives 2 Caroleans and costs 248 [ICON_PRODUCTION] Production.",
   "[COLOR_YELLOW]Bengal[ENDCOLOR]: Big Elephant Xbow costs 150 [ICON_PRODUCTION] Production. [COLOR_YELLOW]Wales[ENDCOLOR]: Saethwyr costs 135 [ICON_PRODUCTION] Production. Unique Warriors (Jaguar, Maori Warrior, Nelayan, Shona) become obsolete with Steel. Shoggoth never becomes obsolete.",
   "Jaeger +20% [ICON_STRENGTH] Combat Strength when defending. Swiss Guard starts with Medic I and II. Percival has Medic I to III. Reisl\195\164ufer earns [ICON_GOLD] Gold equal to twice the strength of defeated enemies. Pracinha +20% outside friendly territory. Mehal Sefari +30% near the [ICON_CAPITAL] Capital. Sissi pillages without spending Movement.",
   "[COLOR_YELLOW]Moors[ENDCOLOR]: Granadine Cavalry needs 1 [ICON_RES_HORSE] Horse. [COLOR_YELLOW]Moldova[ENDCOLOR]: Castel unlocked with Machinery. [COLOR_YELLOW]Hittites[ENDCOLOR]: Lion's Gate costs 60 [ICON_PRODUCTION] Production."
  } },
  { Header = "Social policies", Entries = {
   "[COLOR_YELLOW]Tradition[ENDCOLOR]: finisher +25% Growth in every city. Legalism +1 [ICON_CITIZEN] Population in your 2nd and 3rd city. Oligarchy +1 [ICON_HAPPINESS_1] Happiness, +1 [ICON_GOLD] Gold and +1 [ICON_CULTURE] Culture for every 7 [ICON_CITIZEN] Citizens.",
   "[COLOR_YELLOW]Liberty[ENDCOLOR]: Meritocracy -5% [ICON_HAPPINESS_4] Unhappiness from [ICON_CITIZEN] Citizens in non-occupied cities. Finisher +15% [ICON_PRODUCTION] Production towards Monuments, Libraries, Temples, Barracks, Markets, Workshops, Colosseums, Universities, Opera Houses, Constables and Hotels.",
   "[COLOR_YELLOW]Honor[ENDCOLOR]: Professional Army: newly trained and purchased land units earn 50% more Great General points from combat. Finisher +50% [ICON_PRODUCTION] Production towards Armories.",
   "[COLOR_YELLOW]Piety[ENDCOLOR]: opener +1 [ICON_CULTURE] Culture and +1 [ICON_PEACE] Faith in the [ICON_CAPITAL] Capital, no [ICON_PRODUCTION] Production. Mandate of Heaven +1 [ICON_FOOD] Food from Shrines, +2 [ICON_FOOD] Food from Temples. Religious Tolerance +1 [ICON_PRODUCTION] Production and [ICON_GOLD] Gold from Shrines, +1 [ICON_PRODUCTION] Production, +1 [ICON_PEACE] Faith and +2 [ICON_HAPPINESS_1] Happiness from Temples, no [ICON_PEACE] Faith from Settlers. Reformation +1 of all yields from the Grand Temple.",
   "[COLOR_YELLOW]Commerce[ENDCOLOR]: finisher +2 [ICON_GOLD] Gold and +2 [ICON_RESEARCH] Science from Markets, +5 each from Banks and Stock Exchanges, no Gold-to-Science conversion. Workers bought with [ICON_GOLD] Gold cost 70% less. Mercantilism does not speed up Great Merchants.",
   "[COLOR_YELLOW]Exchange[ENDCOLOR]: finisher +25% [ICON_FOOD] Food, [ICON_CULTURE] Culture and [ICON_PRODUCTION] Production from Trade Routes.",
   "[COLOR_YELLOW]Art of War[ENDCOLOR]: Epic Training +8 XP per Great Work in the city. War Heroes: units trained with a Gallery +2% [ICON_STRENGTH] Combat Strength per level. Finisher: a free Military Academy in your first 3 cities, no free policy. Nine Garrisons +15% military [ICON_PRODUCTION] Production in its city.",
   "[COLOR_YELLOW]Feudalism[ENDCOLOR]: Landed Knights +15% [ICON_PRODUCTION] Production towards Mounted and Armored units. Affinity: Mounted and Armored units earn 50% more XP. Tintagel Castle costs 400 [ICON_PRODUCTION] Production, needs Chivalry, and a killed Knight of the Round Table has a 50% chance to return in its city.",
   "[COLOR_YELLOW]Expansion[ENDCOLOR]: the policies Fertile Rivers, Craft Guilds and Skilled Labor (named after their effects). Craft Guilds +1 [ICON_CULTURE] Culture and +1 [ICON_HAPPINESS_1] Happiness in every city, and each city raises [ICON_CULTURE] policy costs 20% less. Fortified Cities: cities +20% [ICON_STRENGTH] Combat Strength. Fertile Rivers: land units +5% [ICON_STRENGTH] Combat Strength in friendly territory. Finisher: a Prefecture in every city (+1 [ICON_PRODUCTION] Production, [ICON_FOOD] Food, [ICON_GOLD] Gold, [ICON_CULTURE] Culture and [ICON_HAPPINESS_1] Happiness), +2 of each yield from Governor's Mansions (was +3), [ICON_GREAT_ENGINEER] Great Engineers for [ICON_PEACE] Faith instead of Great Admirals.",
   "[COLOR_YELLOW]Autocracy[ENDCOLOR]: Lightning Warfare gives Armored units +15% [ICON_STRENGTH] Combat Strength when attacking."
  } },
  { Header = "Religion", Entries = {
   "[COLOR_YELLOW]Apostolic Palace[ENDCOLOR]: +5 [ICON_FOOD] Food, +5 [ICON_GOLD] Gold, +5 [ICON_CULTURE] Culture. [COLOR_YELLOW]Holy See[ENDCOLOR] (separate belief): +5 [ICON_PRODUCTION] Production, +5 [ICON_RESEARCH] Science. No Walayah.",
   "[ICON_PEACE] Faith costs (Quick): Mosque, Gurdwara, Cathedral, Art/Music/Drama House 80, Shinsen 50, Yeshiva 150.",
   "Monasteries +2 [ICON_GOLD] Gold, +1 [ICON_GOLD] Gold per Luxury the city works. Stupas +2 [ICON_FOOD] Food, +2 [ICON_HAPPINESS_1] Happiness. Feed the World: Temples +3 [ICON_FOOD] Food. Zakat: +12 [ICON_GOLD] Gold from the Palace.",
   "Zodiac: Gem Cutters, Breweries, Grocers, Censer Makers and Textile Mills +1 [ICON_PEACE] Faith, +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture, +1 [ICON_FOOD] Food.",
   "World Church: +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold per 3 followers in foreign cities. Kotel: +3 [ICON_HAPPINESS_1] Happiness in each [ICON_CAPITAL] Capital following this religion. Choral Music: Temples +3 [ICON_PEACE] Faith, +3 [ICON_CULTURE] Culture, +1 [ICON_HAPPINESS_1] Happiness. Hawk's Spirit: Aqueducts +3 [ICON_GOLD] Gold, +3 [ICON_FOOD] Food, +1 [ICON_HAPPINESS_1] Happiness. Divine Inspiration: +2 [ICON_PEACE] Faith and +1 [ICON_CULTURE] Culture from National and World Wonders.",
   "Indulgences: +1 [ICON_PRODUCTION] Production, [ICON_PEACE] Faith, [ICON_GOLD] Gold, [ICON_RESEARCH] Science and [ICON_FOOD] Food in cities following this religion. The Covenant: +3 [ICON_PEACE] Faith, +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold from Luxury resources. Karma: +2 [ICON_RESEARCH] Science and +1 [ICON_CULTURE] Culture from Libraries.",
   "Sages and Analects: +2 [ICON_CULTURE] Culture, +1 [ICON_PEACE] Faith and +1 [ICON_GOLD] Gold from Libraries.",
   "Goddess of Protection: also +2 [ICON_PEACE] Faith from Walls. Messenger of the Gods: +2 [ICON_GOLD] Gold and +1 [ICON_PEACE] Faith from City Connections.",
   "Vision Quests: +1 [ICON_HAPPINESS_1] Happiness and +1 [ICON_PEACE] Faith from Shrines.",
   "Evangelism: +2 [ICON_PEACE] Faith in each city following this religion, Missionaries 25% cheaper.",
   "Greed: Markets +1 [ICON_PRODUCTION] Production, +2 [ICON_CULTURE] Culture, +1 [ICON_HAPPINESS_1] Happiness. Obeisance: Colosseums +2 [ICON_FOOD] Food, +1 [ICON_CULTURE] Culture; Circuses +2 [ICON_PRODUCTION] Production. Jesuit Education: Science buildings bought with [ICON_PEACE] Faith, +1 [ICON_PRODUCTION] Production and +1 [ICON_RESEARCH] Science each.",
   "Liturgical Drama: Amphitheaters +1 [ICON_PRODUCTION] Production, +2 [ICON_RESEARCH] Science, +1 [ICON_GOLD] Gold, +1 [ICON_HAPPINESS_1] Happiness; Opera Houses +3 [ICON_RESEARCH] Science, +2 [ICON_GOLD] Gold.",
   "Sacred Sites: +2 [ICON_PRODUCTION] Production, +2 [ICON_FOOD] Food and +1 [ICON_GOLD] Gold in cities with 1 religious building, +3 [ICON_PRODUCTION] Production, +3 [ICON_FOOD] Food and +1 [ICON_GOLD] Gold with 2 or more.",
   "Defender's Fervor: Castles +4 [ICON_PRODUCTION] Production.",
   "[COLOR_YELLOW]Sanctified Innovations[ENDCOLOR] (enhancer): Heroic Epic, National Epic, Grand Temple, National Treasury, Circus Maximus, National College, Ironworks, Oxford University and Hermitage can be purchased with [ICON_PEACE] Faith (200, +50 per city) and give +1 [ICON_PEACE] Faith, +1 [ICON_PRODUCTION] Production and +1 [ICON_RESEARCH] Science."
  } },
  { Header = "Units, buildings and wonders", Entries = {
   "Archers cannot take Targeting. Siege units cannot take Range or Logistics. Mounted ranged units cannot take Logistics.",
   "Repairing a pillaged road or improvement takes several turns.",
   "Unique Longswordsmen (Berserker, Reisl\195\164ufer, Razeshi, Greatsword, Uruk-hai) can be built until Rifling.",
   "[COLOR_YELLOW]Hanging Gardens[ENDCOLOR]: 225 [ICON_PRODUCTION] Production. +8 [ICON_FOOD] Food.",
   "[COLOR_YELLOW]Forbidden Palace[ENDCOLOR]: Civil Service, 300 [ICON_PRODUCTION] Production. +2 [ICON_PRODUCTION] Production from Workshops, +50% [ICON_PRODUCTION] Production towards Workshops and Aqueducts.",
   "[COLOR_YELLOW]Althing, Tintagel Castle, Nine Garrisons, Via Appia, Huey Teocalli[ENDCOLOR]: own 3D models with a half-built state.",
   "[COLOR_YELLOW]Terracotta Army[ENDCOLOR] (Metal Casting): a free Armory in its city and a Terracotta Warrior (20 [ICON_STRENGTH], March), +1 Great Engineer point. Duplicates no units.",
   "[COLOR_YELLOW]Red Fort[ENDCOLOR]: defensive buildings in all cities of its team are 25% more effective. [COLOR_YELLOW]Serai[ENDCOLOR]: +1 air unit slot, Airlift to cities with a Serai or Airport.",
   "[COLOR_YELLOW]Field Hospital[ENDCOLOR]: units trained in the city get Medic I. [COLOR_YELLOW]Chateau[ENDCOLOR]: next to a Luxury resource only. [COLOR_YELLOW]Blast Furnace[ENDCOLOR]: +1 [ICON_PRODUCTION] Production from Coal and Aluminum.",
   "[COLOR_YELLOW]Scriptorium, Gallery, Conservatory[ENDCOLOR]: +1 [ICON_CULTURE] Culture, +1 [ICON_HAPPINESS_1] Happiness, +1 [ICON_TOURISM] Tourism.",
   "[COLOR_YELLOW]Opera House[ENDCOLOR]: unlocked with Banking.",
   "[COLOR_YELLOW]Windmill[ENDCOLOR]: +20% [ICON_PRODUCTION] Production towards buildings. [COLOR_YELLOW]Forge[ENDCOLOR]: +1 [ICON_RES_IRON] Iron.",
   "[COLOR_YELLOW]Starbucks[ENDCOLOR] (Washington): Coffee Rush lasts 5 turns.",
   "[COLOR_YELLOW]Nuclear Missile[ENDCOLOR]: units within 2 tiles take 70 damage, Cities lose 70% [ICON_CITIZEN] Population and half their HP, Cities under 5 [ICON_CITIZEN] Population are destroyed (not original Capitals)."
  } },
  { Header = "Lobby and interface", Entries = {
   "Lobby: default teams 1 and 2. A new lobby starts as a 3v3 on Defiance Skirmish v7 (Small, Frontline Distance 5, not mirrored), Quick, Classical era, without City-States and barbarians, with turn timer. The Civilopedia lists the civs of each drafter tier (Civilization Tiers). Click a player's civ icon or portrait, or right-click a civ in the civ list, to open it in the Civilopedia.",
   "Drafter: every civ equally likely, no civ shown twice, 2 or 3 civs per player. Players pick any civ; with the host option Draft Picks Only each player picks one of their civs or mirrors their opponent's. A strong unique unit era of one team usually meets one of the other team. Click a drafted civ to open it in the Civilopedia.",
   "In game: G marks a tile for your team or passes it to a teammate. Hold G and drag to draw an arrow, up to 10 tiles long.",
   "Turn timer: the host clicks the speed in the middle of the turn timer to make it run faster (1x to 16x). Every turn starts at 1x.",
   "Hotkeys: every action can be given another key (Hotkey Manager button in the map options), saved on your computer.",
   "Map options: High Contrast Civ Colors shows the first six civs in six high-contrast colors, only on your screen.",
   "Multiplayer: when every human has left a network game, the next turn is held until a human comes back.",
   "Multiplayer: a network game loaded from a save starts with the Turn Timer paused.",
   "Lobby patch check: the host compares a fingerprint of each player's mod files with its own and warns in chat about another build or other mods installed beside the Malros Mod.",
   "Lobby: Ready waits until every slot has a connected player with a ping, then readies you up by itself; the lobby sees who is waiting.",
   "Notifications: \"Dismiss all\" button and Shift+D dismiss every notification except the research and production prompts.",
   "Unit list and Military Overview: a Promotions column with each unit's chosen promotions; the unit list marks planes on intercept, units that will heal and units that have not moved. Shift+F3 opens and closes the unit list.",
   "Training Plans: the promotions units take from their starting XP when trained, for all cities or one city (city screen, Military Overview or Shift+T).",
   "Lobby: Tech cost free cities (5 by default): each player's first cities, up to this number, don't make techs more expensive; every city beyond them adds 3%.",
   "Works with EUI. Special characters such as in J\195\182nk\195\182ping display correctly.",
   "Main menu: patch notes, own backgrounds and music, own version name.",
   "Installer: Malros-Mod-Installer.zip. The Defiance Map Pack comes with the mod, without Citrus and forests on desert.",
   "Map Defiance Lanes: every player shares a lane with one opponent. Mountain walls separate the lanes and are open only at the back edges of the map.",
   "Movement Outlines (map options): unit flag outlines show what your units can still do this turn.",
   "Reload from Autosave and Save and Reload (map options panel, host): everyone back to the main menu, the host hosts the save.",
   "Team Graphs: Victory Progress opens on a tab with your team's replay graphs up to this turn. Team Totals draws one line per team.",
   "Replay graphs: Combat and Units entries with a second pulldown; Combat also shows the Production of units killed and lost. Fighting Ability is a running score in points of unit Production cost: kills, damage and healing for you, losses and damage taken against you, plus conquered cities and Spoils of War techs."
  } }
 }
};
