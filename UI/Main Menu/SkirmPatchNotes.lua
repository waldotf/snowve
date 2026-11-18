g_PatchNotes = {
 ID = "8.5.3-B4.0", ModVersion = "Malros Mod 8.5.3-B4.0",
 Subtitle = "Hotkey manager, Defiance Lanes map, Civilization Tiers page, Terracotta Army rework, policy balance, working nukes",
 Sections = {
  { Header = "Maps", Entries = {
   "New map [COLOR_YELLOW]Defiance Lanes[ENDCOLOR]: every player shares a lane with one opponent. Mountain walls separate the lanes and are open only at the back edges of the map.",
   "The map pack is now Defiance Map Pack v2.0.3. Every player needs it: install this build with Installer 1.3, which also puts the maps into the right folder."
  } },
  { Header = "Hotkeys", Entries = {
   "New [COLOR_YELLOW]Hotkey Manager[ENDCOLOR] button at the top of the map options panel: give every unit action, build, promotion and game control another key, with Ctrl, Alt and Shift. The Player Indicator key (G) is in the list too.",
   "A key that another action already has is only bound after you confirm. Bindings are saved on your computer and only change your own keys."
  } },
  { Header = "Lobby and Civilopedia", Entries = {
   "The Ratings panel is removed from the lobby.",
   "New Civilopedia page [COLOR_YELLOW]Civilization Tiers[ENDCOLOR]: the civs of each drafter tier.",
   "Atlantis, Olmec, Oregon, Tikal and Triumvirate have new leader icons and their own leader screens."
  } },
  { Header = "Wonders", Entries = {
   "[COLOR_YELLOW]Forbidden Palace[ENDCOLOR]: +50% [ICON_PRODUCTION] Production towards Workshops, Windmills and Factories again, on top of their +1 [ICON_PRODUCTION] Production.",
   "[COLOR_YELLOW]Terracotta Army[ENDCOLOR]: needs Metal Casting, 315 [ICON_PRODUCTION] Production. A free Armory and a Terracotta Warrior (20 [ICON_STRENGTH], March) instead of duplicating units.",
   "Althing, Tintagel Castle, Nine Garrisons, Via Appia and Huey Teocalli have their own quotes and Civilopedia texts."
  } },
  { Header = "Social policies", Entries = {
   "Republic: +1 [ICON_FOOD] Food in every city as well. Discipline: +1 [ICON_PRODUCTION] Production from Barracks; Courthouses no longer give +4 yields.",
   "Mandate of Heaven: +1 [ICON_FOOD] Food from Temples (was +2). Mercantilism: no longer speeds up Great Merchants.",
   "Commerce finisher: Markets +2 [ICON_GOLD] Gold and +2 [ICON_RESEARCH] Science (was +5 each).",
   "Expansion: Fertile Rivers, Craft Guilds and Skilled Labor are new names for three policies; their effects stay."
  } },
  { Header = "Civilizations and units", Entries = {
   "[COLOR_YELLOW]Tikal[ENDCOLOR]: the Ajaw has Range 3 instead of Logistics.",
   "[COLOR_YELLOW]Skyrim[ENDCOLOR]: Fus Ro Dah always pushes back an enemy that survives the attack.",
   "[COLOR_YELLOW]Call of Duty[ENDCOLOR]: a killstreak of 25 gives a Nuclear Missile.",
   "[COLOR_YELLOW]Nuclear Missile[ENDCOLOR]: now does damage. Units within 2 tiles take 70 damage, Cities lose 70% [ICON_CITIZEN] Population and half their HP."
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
   "[COLOR_YELLOW]A tier:[ENDCOLOR] Call of Duty, Pokemon, Sim City, Tikal.",
   "[COLOR_YELLOW]B tier:[ENDCOLOR] Assassin's Creed, Olmec, Oregon, Paraguay, Qin, R'lyeh, Triumvirate, Wallachia.",
   "[COLOR_YELLOW]C tier:[ENDCOLOR] Skyrim. [COLOR_YELLOW]D tier:[ENDCOLOR] North Korea.",
   "Abilities and uniques: see the Civilopedia."
  } },
  { Header = "Civilizations", Entries = {
   "[COLOR_YELLOW]Quebec[ENDCOLOR] (Ren\195\169 L\195\169vesque): a city gets +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold for every 100 [ICON_GOLD] Gold spent in it. +1 [ICON_FOOD] Food in cities bordering another Quebec city, -1 [ICON_FOOD] Food in cities bordering another player. Cabane \195\160 Sucre needs a Lumbermill in the city.",
   "[COLOR_YELLOW]Prussia[ENDCOLOR]: Zielstrebigkeit cannot be combined with Logistics or Blitz. Fleiss: +25% [ICON_STRENGTH] Combat Strength for all units, ranged included.",
   "[COLOR_YELLOW]Tibet[ENDCOLOR]: +5 [ICON_PEACE] Faith on Mountain tiles in every city. [COLOR_YELLOW]Iceland[ENDCOLOR]: a free Skald at Guilds. [COLOR_YELLOW]Greenland[ENDCOLOR]: land units +5% [ICON_STRENGTH] Combat Strength in Tundra.",
   "[COLOR_YELLOW]Zimbabwe[ENDCOLOR]: +25% [ICON_PRODUCTION] Production towards buildings and military units in the [ICON_CAPITAL] Capital. [COLOR_YELLOW]Georgia[ENDCOLOR]: builds only the religious buildings of its city's religion.",
   "Jaeger +20% [ICON_STRENGTH] Combat Strength when defending. Swiss Guard starts with Medic I and II. Percival has Medic I to III. Reisl\195\164ufer earns [ICON_GOLD] Gold equal to twice the strength of defeated enemies. Pracinha +20% outside friendly territory. Mehal Sefari +30% near the [ICON_CAPITAL] Capital. Sissi pillages without spending Movement."
  } },
  { Header = "Social policies", Entries = {
   "[COLOR_YELLOW]Tradition[ENDCOLOR]: finisher +25% Growth in every city. Legalism +1 [ICON_CITIZEN] Population in your 2nd and 3rd city.",
   "[COLOR_YELLOW]Liberty[ENDCOLOR]: finisher +15% [ICON_PRODUCTION] Production towards Monuments, Libraries, Temples, Barracks, Markets, Workshops, Colosseums, Universities, Opera Houses, Constables and Hotels.",
   "[COLOR_YELLOW]Honor[ENDCOLOR]: Professional Army: newly trained and purchased land units earn 50% more Great General points from combat. Finisher +50% [ICON_PRODUCTION] Production towards Armories.",
   "[COLOR_YELLOW]Piety[ENDCOLOR]: opener +1 [ICON_CULTURE] Culture and +1 [ICON_PEACE] Faith in the [ICON_CAPITAL] Capital, no [ICON_PRODUCTION] Production. Mandate of Heaven +1 [ICON_FOOD] Food from Shrines, +2 [ICON_FOOD] Food from Temples. Reformation +1 of all yields from the Grand Temple.",
   "[COLOR_YELLOW]Commerce[ENDCOLOR]: finisher +2 [ICON_GOLD] Gold and +2 [ICON_RESEARCH] Science from Markets, +5 each from Banks and Stock Exchanges, no Gold-to-Science conversion. Workers bought with [ICON_GOLD] Gold cost 70% less. Mercantilism does not speed up Great Merchants.",
   "[COLOR_YELLOW]Art of War[ENDCOLOR]: Epic Training +8 XP per Great Work in the city. Finisher: a free Military Academy in your first 3 cities, no free policy. Nine Garrisons +15% military [ICON_PRODUCTION] Production in its city.",
   "[COLOR_YELLOW]Feudalism[ENDCOLOR]: Landed Knights +15% [ICON_PRODUCTION] Production towards Mounted and Armored units. Affinity: Mounted and Armored units earn 50% more XP.",
   "[COLOR_YELLOW]Expansion[ENDCOLOR]: the policies Fertile Rivers, Craft Guilds and Skilled Labor (named after their effects).",
   "[COLOR_YELLOW]Autocracy[ENDCOLOR]: Lightning Warfare gives Armored units +15% [ICON_STRENGTH] Combat Strength when attacking."
  } },
  { Header = "Religion", Entries = {
   "[COLOR_YELLOW]Apostolic Palace[ENDCOLOR]: +5 [ICON_FOOD] Food, +5 [ICON_GOLD] Gold, +5 [ICON_CULTURE] Culture. [COLOR_YELLOW]Holy See[ENDCOLOR] (separate belief): +5 [ICON_PRODUCTION] Production, +5 [ICON_RESEARCH] Science. No Walayah.",
   "[ICON_PEACE] Faith costs (Quick): Mosque, Gurdwara, Cathedral, Art/Music/Drama House 80, Shinsen 50, Yeshiva 200.",
   "Monasteries +2 [ICON_GOLD] Gold, +1 [ICON_GOLD] Gold per Luxury the city works. Stupas +2 [ICON_FOOD] Food, +2 [ICON_HAPPINESS_1] Happiness. Feed the World: Temples +3 [ICON_FOOD] Food. Zakat: +12 [ICON_GOLD] Gold from the Palace.",
   "Zodiac: Gem Cutters, Breweries, Grocers, Censer Makers and Textile Mills +1 [ICON_PEACE] Faith, +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture, +1 [ICON_FOOD] Food.",
   "World Church: +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold per 3 followers in foreign cities. Kotel: +6 [ICON_HAPPINESS_1] Happiness. Hawk's Spirit: Aqueducts +3 [ICON_GOLD] Gold, +3 [ICON_FOOD] Food. Divine Inspiration: +2 [ICON_PEACE] Faith and +1 [ICON_CULTURE] Culture from National and World Wonders."
  } },
  { Header = "Units, buildings and wonders", Entries = {
   "Archers cannot take Targeting. Siege units cannot take Range or Logistics.",
   "Repairing a pillaged road or improvement takes several turns.",
   "[COLOR_YELLOW]Forbidden Palace[ENDCOLOR]: 400 [ICON_PRODUCTION] Production. +50% [ICON_PRODUCTION] Production towards Workshops, Windmills and Factories, and +1 [ICON_PRODUCTION] Production from each of them.",
   "[COLOR_YELLOW]Terracotta Army[ENDCOLOR] (Metal Casting): a free Armory in its city and a Terracotta Warrior (20 [ICON_STRENGTH], March), +1 Great Engineer point. Duplicates no units.",
   "[COLOR_YELLOW]Red Fort[ENDCOLOR]: defensive buildings in all cities of its team are 25% more effective. [COLOR_YELLOW]Serai[ENDCOLOR]: +1 air unit slot, Airlift to cities with a Serai or Airport.",
   "[COLOR_YELLOW]Field Hospital[ENDCOLOR]: units trained in the city get Medic I. [COLOR_YELLOW]Chateau[ENDCOLOR]: next to a Luxury resource only. [COLOR_YELLOW]Blast Furnace[ENDCOLOR]: +1 [ICON_PRODUCTION] Production from Coal and Aluminum.",
   "[COLOR_YELLOW]Scriptorium, Gallery, Conservatory[ENDCOLOR]: +1 [ICON_CULTURE] Culture, +1 [ICON_HAPPINESS_1] Happiness, +1 [ICON_TOURISM] Tourism.",
   "[COLOR_YELLOW]Nuclear Missile[ENDCOLOR]: units within 2 tiles take 70 damage, Cities lose 70% [ICON_CITIZEN] Population and half their HP, Cities under 5 [ICON_CITIZEN] Population are destroyed (not original Capitals)."
  } },
  { Header = "Lobby and interface", Entries = {
   "Lobby: default teams 1 and 2. The Civilopedia lists the civs of each drafter tier (Civilization Tiers).",
   "Drafter: every civ equally likely, no civ shown twice, 2 or 3 civs per player. Each player picks one of their civs or mirrors their opponent's. Host option Free Civ Pick.",
   "In game: G marks a tile for your team or passes it to a teammate. Hold G and drag to draw an arrow.",
   "Hotkeys: every action can be given another key (Hotkey Manager button in the map options), saved on your computer.",
   "Works with EUI. Special characters such as in J\195\182nk\195\182ping display correctly.",
   "Main menu: patch notes, own backgrounds and music, own version name.",
   "Installer: Malros-Mod-Installer.zip. The Defiance Map Pack comes with the mod, without Citrus and forests on desert.",
   "Map Defiance Lanes: every player shares a lane with one opponent. Mountain walls separate the lanes and are open only at the back edges of the map."
  } }
 }
};
