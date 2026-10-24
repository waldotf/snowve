-------------------------------------------------
-- Patch notes shown on the main menu (MainMenu.lua).
-- Player-facing summary of CHANGELOG.md: gameplay and lobby changes, no technical notes.
-- Change ID whenever the notes change, so players who hid the panel see it again.
-- ModVersion is also shown at the bottom of the main menu. Keep it in sync with the chat line in InGame.lua.
-------------------------------------------------
g_PatchNotes = {
	ID = "8.5.3-B3.2",
	ModVersion = "Malros Mod 8.5.3-B3.2",
	Subtitle = "Patch notes - changes since v8.5.3",
	Sections = {
		{
			Header = "[COLOR_WARNING_TEXT]Before you play[ENDCOLOR]",
			Entries = {
				"[COLOR_YELLOW]Update your Defiance maps.[ENDCOLOR] The map files changed (see Bug Fixes). Every player needs the new files in their Maps folder. The file names are the same as before, so replace the old ones.",
			},
		},
		{
			Header = "Lobby",
			Entries = {
				"[COLOR_YELLOW]Ratings panel:[ENDCOLOR] The staging room shows each player's ELO rating from the match archive, by team, with the team averages and the win chance. Overall by default; 1v1, 2v2, 3v3 or 4v4 can be selected. For current ratings, run UpdateRatings.cmd in the mod folder, then start or restart the game.",
				"[COLOR_YELLOW]Suggest teams[ENDCOLOR] (host only): posts in the chat which two equal teams have the closest average rating, and who has to switch. Each player changes their own team.",
				"[COLOR_YELLOW]Teams:[ENDCOLOR] Players who join start in Team 1 (slots 1, 3, 5...) or Team 2 (slots 2, 4, 6...), so the drafter pairs play against each other. Teams 3, 4... can still be picked by hand.",
				"[COLOR_YELLOW]Draft picks:[ENDCOLOR] Pick one of the two civs the drafter gave you, or mirror the civ of your drafter opponent. Drafter pairs follow the teams: the first player of Team 1 against the first of Team 2, and so on (with the default teams slot 5 against slot 6). You can only ready up with one of these civs. Settle the teams before you pick. The host can allow every civ with the game option Free Civ Pick.",
				"[COLOR_YELLOW]Civilopedia:[ENDCOLOR] Opening it in the lobby no longer clears the chat, rolls a new draft or puts you back into your slot's default team. Chat lines written while it is open show when you close it.",
				"[COLOR_YELLOW]Drafter fixes:[ENDCOLOR] Every civ now comes up about equally often (before, some came up almost four times as often as others). A reroll no longer shows a civ another pair already has, and when the host leaves, the new host keeps the draft.",
			},
		},
		{
			Header = "In Game",
			Entries = {
				"[COLOR_YELLOW]City spot marks:[ENDCOLOR] Press Ctrl+K over a tile to mark it as a planned city spot for your team. The tile is tinted and outlined in your color and shows your civ symbol; only your team sees it. Ctrl+K on a marked tile removes the mark. At most 15 marks per player. Marks are not saved with the game.",
			},
		},
		{
			Header = "New Civilizations",
			Entries = {
				"[COLOR_YELLOW]Atlantis[ENDCOLOR] (Amphitrite): internal Trade Routes +3 [ICON_FOOD] Food and +1 [ICON_CULTURE] Culture, River tiles +1 [ICON_GOLD] Gold after Civil Service. Atlantean Cargo Ship (Caravan). River Guardian (Spearman): +1 [ICON_MOVES] Movement, double speed in Marsh, +20% [ICON_STRENGTH] on River tiles, Amphibious (no penalty attacking across rivers or from the sea), all kept on upgrade.",
				"[COLOR_YELLOW]Qin[ENDCOLOR] (Qin Shi Huang): gains [ICON_CULTURE] Culture equal to the base [ICON_STRENGTH] Combat Strength of each unit it loses. Cast Iron Forge (Forge): available with Engineering, needs no Iron, +20% [ICON_PRODUCTION] Production towards melee units, but melee units trained in its city are Mass Produced (-10% [ICON_STRENGTH]). Nu Bing (Composite Bowman): starts with Cover I and Ambush Formation I and keeps them on upgrade.",
				"[COLOR_YELLOW]Triumvirate[ENDCOLOR] (Crassus): all units cost 20% less [ICON_GOLD] Gold to buy, and military units bought with Gold start with 15 XP. +2 [ICON_GOLD] Gold in cities with a garrisoned unit. Legio Mercenaria (Swordsman): cannot be trained, only bought with Gold; as strong as the Legion, builds Roads and Forts, and gains [ICON_GOLD] Gold equal to half the [ICON_STRENGTH] Combat Strength of each enemy it defeats. Cohors Vigilum (Workshop): no maintenance, +1 [ICON_GOLD] Gold for every 2 [ICON_CITIZEN] Citizens.",
				"[COLOR_YELLOW]Tikal[ENDCOLOR] (Chak Tok Ich'aak I): Jungle tiles +2 [ICON_PRODUCTION] Production. K'uh Nah (Shrine): Jungle tiles worked by the city +1 [ICON_PEACE] Faith and +1 [ICON_CULTURE] Culture. Ajaw (Great General): a ranged Great General with Logistics and March; its kills give [ICON_CULTURE] Culture, and its [ICON_RANGE_STRENGTH] Ranged Combat Strength grows with the era from 12 to 200.",
				"[COLOR_YELLOW]Paraguay[ENDCOLOR] (Francisco Solano López): enemy land units spend 1 extra [ICON_MOVES] Movement for each tile they enter in Paraguayan territory, but Paraguayan land units spend 50% more [ICON_MOVES] Movement in enemy territory (only at war). Mbareté (Lancer): 23 [ICON_STRENGTH] instead of 26, cheaper, +20% [ICON_STRENGTH] in friendly territory (lost on upgrade). Red de Estancias (Stable): +1 [ICON_FOOD] Food and +1 [ICON_PRODUCTION] Production from each Horses, Sheep, Cattle and Maize.",
				"[COLOR_YELLOW]Olmec[ENDCOLOR] (Lo-Pok): Dinosaur units have +1 [ICON_MOVES] Movement in Olmec territory and have their own promotions: Pack Hunter (free for Dinosaurs trained or purchased in a city with an Obsidian Altar: +25% flanking, +10% attacking next to another Dinosaur), then Thick Hide (+25% Defense against Ranged attacks, +10% in open terrain), then Apex Predator (+20% against wounded units, heals 15 HP per kill). Raptor Scout (Scout): 7 [ICON_STRENGTH], 32 [ICON_PRODUCTION]. Triceratops Pikeman (Pikeman): 16 [ICON_STRENGTH], 110 [ICON_PRODUCTION], Cover I (+25% Defense against Ranged attacks). Rex Rider (Knight): 26 [ICON_STRENGTH], 200 [ICON_PRODUCTION], requires Horses, Terror. Triceratops and Rex upgrade to Lancer and Cavalry; the Raptor cannot be upgraded. Obsidian Altar (Shrine): +1 [ICON_PEACE] Faith, +1 [ICON_CULTURE] Culture, no maintenance; Dinosaur units trained or purchased there receive Pack Hunter for free.",
				"[COLOR_YELLOW]Oregon[ENDCOLOR] (John McLoughlin): Settlers +1 [ICON_MOVES] Movement, Roads and Railroads cost 50% less [ICON_GOLD] Gold maintenance. Wagon Train (Caravan): +25% [ICON_PRODUCTION] Production towards it. Frontier Post (Workers, Trapping): +1 [ICON_FOOD] Food, +1 [ICON_PRODUCTION] Production, +1 [ICON_GOLD] Gold for each adjacent Frontier Post; flat land without resources.",
				"[COLOR_YELLOW]R'lyeh[ENDCOLOR] (Cthulhu): Holy Sites +1 [ICON_FOOD] Food and +1 [ICON_PRODUCTION] Production. Shoggoth (Longswordsman): needs no Iron, builds Roads, Forts, Mines and Quarries, +25% [ICON_STRENGTH] against melee, gunpowder and mounted units but no Cover, enemy land units next to it -10% [ICON_STRENGTH], heals 10 HP per kill. Blood Shrine (Shrine): +1 [ICON_RESEARCH] Science for every 3 [ICON_CITIZEN] Citizens, at most +2. Temple of the Nameless City (Temple): Holy Sites worked by the city +2 [ICON_PEACE] Faith, +1 [ICON_GOLD] Gold, +1 [ICON_CULTURE] Culture.",
			},
		},
		{
			Header = "Balance",
			Entries = {
				"[COLOR_YELLOW]Art of War - Epic Training:[ENDCOLOR] Newly trained units get +5 XP for every [ICON_GREAT_WORK] Great Work in their city (was +10; the tooltip said +8). The free Scriptorium (+50% flanking) stays.",
				"[COLOR_YELLOW]Art of War - Finisher:[ENDCOLOR] No longer grants a free Social Policy. Instead, every city gets a free Military Academy (+15 XP for newly trained units).",
				"[COLOR_YELLOW]Nine Garrisons:[ENDCOLOR] +15% [ICON_PRODUCTION] Military Production in its city (was +5% per Great Work in the city).",
				"[COLOR_YELLOW]Apostolic Palace[ENDCOLOR] is split into two Reformation beliefs. Both work through the Grand Temple:\n   - Apostolic Palace: +5 [ICON_FOOD] Food, +5 [ICON_GOLD] Gold, +5 [ICON_CULTURE] Culture\n   - Holy See (new): +5 [ICON_PRODUCTION] Production, +5 [ICON_RESEARCH] Science\nBefore, Apostolic Palace alone gave +5 Food, +5 Production, +5 Gold, +3 Science and +3 Culture.",
				"[COLOR_YELLOW]Walayah[ENDCOLOR] (Reformation belief) has been removed.",
				"[COLOR_YELLOW]Prussia - Zielstrebigkeit:[ENDCOLOR] Can no longer be combined with Logistics or Blitz. Before, Prussian units could stack these and attack three times per turn.",
				"[COLOR_YELLOW]Religious buildings:[ENDCOLOR] Mosques cost 80 [ICON_PEACE] Faith (was 100), Gurdwaras 80 (was 60), Shinsens 50 (was 100), Cathedrals 80 (was 120), Yeshivas 200 (was 250). Georgia pays exactly half the Faith cost in [ICON_PRODUCTION] Production.",
				"[COLOR_YELLOW]Piety - Mandate of Heaven:[ENDCOLOR] +1 [ICON_FOOD] Food from every Shrine and +2 [ICON_FOOD] Food from every Temple. Before, it gave +1 Food only while a city was building one.",
				"[COLOR_YELLOW]Monasteries:[ENDCOLOR] +2 [ICON_GOLD] Gold and +1 [ICON_GOLD] Gold from each worked Luxury resource, instead of [ICON_PEACE] Faith and [ICON_CULTURE] Culture.",
				"[COLOR_YELLOW]Stupas:[ENDCOLOR] +2 [ICON_FOOD] Food instead of +2 [ICON_PEACE] Faith.",
				"[COLOR_YELLOW]Beliefs:[ENDCOLOR] Feed the World: Temples +3 [ICON_FOOD] Food (was +2). Zakat: +12 [ICON_GOLD] Gold (was +10). Zodiac: its buildings +1 [ICON_PEACE] Faith (was +3) and +1 [ICON_PRODUCTION] Production. World Church: per 3 foreign followers (was 5). Kotel: +6 [ICON_HAPPINESS_1] Happiness (was +3 from the Palace and +1 from each National Wonder). Hawk's Spirit: Aqueducts +3 [ICON_GOLD] Gold and +3 [ICON_FOOD] Food (was +7 [ICON_PEACE] Faith and +2 [ICON_FOOD] Food).",
				"[COLOR_YELLOW]Archers[ENDCOLOR] can no longer take Targeting I-III.",
				"[COLOR_YELLOW]Siege units[ENDCOLOR] can no longer take Range and Logistics.",
			},
		},
		{
			Header = "Effects that were only in the descriptions",
			Entries = {
				"[COLOR_YELLOW]Civilizations:[ENDCOLOR] Tibet gets +5 [ICON_PEACE] Faith on Mountains in every city. Iceland gets a free Skald at Guilds. Greenland's land units get +5% [ICON_STRENGTH] Combat Strength in Tundra (and no longer an unlisted +20% everywhere).",
				"[COLOR_YELLOW]Units:[ENDCOLOR] Jaeger +20% [ICON_STRENGTH] when defending. Swiss Guard starts with Medic and Medic II. Reisläufer earn [ICON_GOLD] Gold from kills (twice the enemy's strength). Pracinha +20% [ICON_STRENGTH] outside friendly territory. Mehal Sefari +30% [ICON_STRENGTH] in or near the capital, 3% less per tile away. Sissi pillage without spending movement.",
				"[COLOR_YELLOW]Buildings and wonders:[ENDCOLOR] Red Fort makes defensive buildings 25% stronger in all cities. Field Hospital gives trained units Medic I. Serai: +1 air unit slot and Airlift. Scriptorium +1 [ICON_CULTURE] Culture, Gallery +1 [ICON_HAPPINESS_1] Happiness, Conservatory +1 [ICON_TOURISM] Tourism. Blast Furnace +1 [ICON_PRODUCTION] Production from Coal and Aluminum. Chateau must be built next to a luxury resource.",
				"[COLOR_YELLOW]Policies:[ENDCOLOR] Tradition finisher +20% [ICON_FOOD] Growth in every city. Affinity: mounted and armored units earn XP 50% faster. Lightning Warfare: armored units +15% [ICON_STRENGTH] when attacking.",
			},
		},
		{
			Header = "Bug Fixes",
			Entries = {
				"[COLOR_YELLOW]Prussia - Fleiss:[ENDCOLOR] Now gives +25% [ICON_STRENGTH] Attack to all units, as its description says. Ranged units wrongly got +50%.",
				"[COLOR_YELLOW]Zimbabwe:[ENDCOLOR] The capital's +25% [ICON_PRODUCTION] Production towards buildings and military units now works. It never applied before.",
				"[COLOR_YELLOW]Percival:[ENDCOLOR] Now gets Medic I too. Before, it only had Medic II and III.",
				"[COLOR_YELLOW]Georgia:[ENDCOLOR] Cities can only build a religious building if their religion has the belief for it, the same rule as buying it with [ICON_PEACE] Faith. Cities without a religion cannot build any of them.",
				"[COLOR_YELLOW]Defiance maps:[ENDCOLOR] Citrus no longer appears on desert. It now goes on forested or jungle hills, like Coconut and Rubber. Desert tiles no longer get a forest under Deer, Fur, Citrus, Dye, Truffles or Cocoa. Applies to Defiance Skirmish v7, Ball, Donut, Seton's Clutch and North vs South.",
				"[COLOR_YELLOW]Cathedral:[ENDCOLOR] Its description read \"Weed\". It now lists the building's effects.",
				"[COLOR_YELLOW]Ireland - Fenian:[ENDCOLOR] Its unit art was missing, which could crash the game when the unit appeared. It now uses the Rifleman model.",
				"[COLOR_YELLOW]Reveal Sides and Reveal Wonders:[ENDCOLOR] A player who rejoins a running game no longer gets out of sync with the others.",
			},
		},
	},
};
