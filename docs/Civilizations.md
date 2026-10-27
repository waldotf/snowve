# GIT_SNOWVE Mod - Civilizations Documentation

This document provides comprehensive information about the civilizations available in the GIT_SNOWVE mod for Civilization V.

**Note**: This mod contains a massive collection of civilizations from various mod authors. The data is extracted from CIV5Units.xml and CIV5Units_Mongol.xml files.

## Table of Contents (Alphabetically Sorted)

### Civilizations
1. [Akkad](#akkad)
2. [Aksum](#aksum)
3. [America](#america)
4. [Anglican England](#anglican-england)
5. [Arabia](#arabia)
6. [Argentina](#argentina)
7. [Armenia](#armenia)
8. [Assyria](#assyria)
9. [Australia](#australia)
10. [Austria](#austria)
11. [Ayyubids](#ayyubids)
12. [Aztec](#aztec)
13. [Babylon](#babylon)
14. [Belgium](#belgium)
15. [Boers](#boers)
16. [Bolivia](#bolivia)
17. [Brazil](#brazil)
18. [Brunei](#brunei)
19. [Bulgaria](#bulgaria)
20. [Burma](#burma)
21. [Byzantium](#byzantium)
22. [California](#california)
23. [Canada](#canada)
24. [Carthage](#carthage)
25. [Celts](#celts)
26. [Chile](#chile)
27. [China](#china)
28. [Cuba](#cuba)
29. [Denmark](#denmark)
30. [Egypt](#egypt)
31. [England](#england)
32. [Ethiopia](#ethiopia)
33. [Finland](#finland)
34. [Franks](#franks)
35. [France](#france)
36. [Gaul](#gaul)
37. [Germany](#germany)
38. [Golden Horde](#golden-horde)
39. [Goths](#goths)
40. [Greece](#greece)
41. [Hittites](#hittites)
42. [Huns](#huns)
43. [Hungary](#hungary)
44. [Inca](#inca)
45. [India](#india)
46. [Indonesia](#indonesia)
47. [Ireland](#ireland)
48. [Iroquois](#iroquois)
49. [Israel](#israel)
50. [Italy](#italy)
51. [Japan](#japan)
52. [Jerusalem](#jerusalem)
53. [Jurchen](#jurchen)
54. [Khmer](#khmer)
55. [Kilwa](#kilwa)
56. [Kongo](#kongo)
57. [Korea](#korea)
58. [Lexico](#lexico)
59. [Lithuania](#lithuania)
60. [Macedon](#macedon)
61. [Malagasy](#malagasy)
62. [Maori](#maori)
63. [Maurya](#maurya)
64. [Maya](#maya)
65. [Mexico](#mexico)
66. [Mongolia](#mongolia)
67. [Moors](#moors)
68. [Morocco](#morocco)
69. [Mysore](#mysore)
70. [Nabatea](#nabatea)
71. [Netherlands](#netherlands)
72. [New Zealand](#new-zealand)
73. [Normandy](#normandy)
74. [Norway](#norway)
75. [Nubia](#nubia)
76. [Oman](#oman)
77. [Ottoman](#ottoman)
78. [People's Republic of China](#peoples-republic-of-china)
79. [Persia](#persia)
80. [Philippines](#philippines)
81. [Phoenician](#phoenician)
82. [Poland](#poland)
83. [Polynesia](#polynesia)
84. [Portugal](#portugal)
85. [Prussia](#prussia)
86. [Romania](#romania)
87. [Rome](#rome)
88. [Russia](#russia)
89. [Scotland](#scotland)
90. [Shoshone](#shoshone)
91. [Siam](#siam)
92. [Sioux](#sioux)
93. [Songhai](#songhai)
94. [Spain](#spain)
95. [Sumer](#sumer)
96. [Sweden](#sweden)
97. [Switzerland](#switzerland)
98. [Tibet](#tibet)
99. [Timur](#timur)
100. [Tonga](#tonga)
101. [Turkey](#turkey)
102. [UAE](#uae)
103. [Ukraine](#ukraine)
104. [Vatican](#vatican)
105. [Venice](#venice)
106. [Vietnam](#vietnam)
107. [Wales](#wales)
108. [Zimbabwe](#zimbabwe)
109. [Zulu](#zulu)

---

## Akkad
**Leader**: Sargon of Akkad

### Unique Ability: The Great Unification
Chops yield both Production and Food.

### Unique Building

#### Akkadian Library (Replaces: Library)
Provides +2 Faith and +1 additional Science for every 2 Citizens in this City. 20% cheaper.

### Unique Unit

#### Laputtu (Replaces: Spearman)
Battle-hardened Ancient Era Unit that specializes in defeating Mounted Units. Greatly increases improvement speed in tiles it is stationed on.

---

---

## Aksum
**Leader**: Ezana of Axum (320s – c. 360 AD)

### Unique Ability: Saint Elesbaan's Blessing
Any of your cities emanate 33% additional religious pressure if the City is sending a Trade Route.

### Unique Buildings

#### King Ezana's Stele (Replaces: National Epic)
Must have built a Monument in all Cities. Upon Completion, every Monument receives +1 Food, +1 Production, +1 Faith and +1 Gold.

### Unique Improvement

#### Rock-Hewn
Can only be built on Hills or on Quarry resources. Provides extra Production and Faith. Available at Mining, yields +1 Production and +2 Faith. +1 Faith at the Theology technology.

---

---

## America
**Leader**: George Washington

### Unique Ability: Manifest Destiny
All land military units have +1 sight. 50% discount when purchasing tiles.

### Unique Building

#### MCD (Replaces: Market)
Replaces the Market. Provides additional Gold and trade route bonuses.

### Unique Unit

#### Pioneer (Replaces: Settler)
Replaces the Settler. Allows America to settle faster and earlier than other civilizations.

---

---

## Anglican England
**Leader**: Henry VIII

### Unique Ability: Book of Common Prayer
Great Writers give 50% more Culture when they write a Political Treatise, including gifted Great Writers. This is the `GreatWriterCultureModifier` trait column (DLL, `CvUnit::getGivePoliciesCulture`).

### Unique Building

#### Canterbury Cathedral (Replaces: Grand Temple)
Needs neither a religion nor Temples. When built, destroys all your Temples, and Temples can no longer be built or bought in your cities. Each city that lost a Temple, including Temples in cities captured later, gets +3 Production and +3 Food. +16 Faith, +4 Happiness and 2 Great Musician points. Costs 125 Production plus 30 per Temple in the empire, before game speed (`Building_ExtraCostPerBuildingClass`, DLL). `UI/Civilizations/anglican.lua` removes the Temples (free ones too, such as Hagia Sophia's, through the Snowve Lua method `City:SetNumFreeBuilding`) and sets two hidden buildings: `BUILDING_ANGLICAN_DISSOLVED` (+3/+3) and `BUILDING_ANGLICAN_NO_TEMPLE` (blocks the Temple through `Building_LockedBuildingClasses`).

### Unique Unit

#### Mark IV (Replaces: Landship)
65 Combat Strength instead of 60, same cost. Starts with Trench Crosser: every tile costs 1 movement point, but crossing a river still ends the move (`IgnoreTerrainCostExceptRivers` promotion column, DLL, `CvUnitMovement::GetCostsForMove`).

---

---

## Arabia
**Leader**: Harun al-Rashid

### Unique Ability: Trade Caravans
+1 Food from Desert tiles. Caravans gain 50% extended range. Your trade routes spread the home city's religion twice as effectively. Oil resources are doubled.

### Unique Buildings

#### Bazaar (Replaces: Market)
Provides 1 extra copy of each improved luxury resource near this City. Each source of Oil and each Oasis provides +2 Gold. Trade routes other players make to a city with a Bazaar generate an extra 1 Gold for the city owner, and the trade route owner gains an additional 1 Gold for the trade route.

#### House of Wisdom (Replaces: National College)
Unique National Wonder. Replaces the National College. Only Arabia may build it. In addition to the effects of a regular National College, also provides +50% Culture in this City.

### Unique Unit

#### Camel Archer (Replaces: Heavy Chariot)
Replaces the Heavy Chariot. Bonus against other ranged units.

---

---

## Argentina
**Leader**: Evita

### Unique Ability: Pride of the People
Build Pastures and Farms more quickly.

### Unique Building

#### Estable (Replaces: Stable)
+15% Production when building Mounted Units. Each source of Horses, Sheep and Cattle worked by this City produce +1 Food and +1 Production. Additionally provides +1 Food and +1 Production to Maize. City must have at least one of these resources improved.

### Unique Unit

#### Gaucho (Replaces: Horseman)
Unique Unit replacing the Horseman. Receives an extra Movement and has an increased flanking combat bonus (200%). It may also withdraw from melee combat (50%) and can build farms and pastures faster than workers.

---

---

## Armenia
**Leader**: Tiridates III

### Unique Ability: Splendor of the Caucasus
Mountains (including mountain natural wonders) provide +1 Food, +1 Gold and +2 Production.

### Unique Buildings

#### Darbas (Replaces: Observatory)
Provides +2 Science, +2 Culture, and +1 Production from mountain tiles and mountain natural wonders.

### Unique Units

#### Sparapet (Replaces: Horseman)
Armenia's replacement for Horsemen. Has higher combat strength but is more expensive and requires 2 Horses. Units surrounding it receive the Great General combat bonus. It does not become obsolete.

---

---

## Assyria
**Leader**: Ashurbanipal

### Unique Ability: Siege Warfare
Siege units receive +1 Movement. Receive a free Great Writer upon the discovery of Philosophy.

### Unique Building

#### Royal Library (Replaces: Library)
Replaces the Library. Provides additional Culture and Science.

### Unique Unit

#### Siege Tower (Replaces: Catapult)
Replaces the Catapult. Assyrian siege warfare unit.

---

---

## Australia
**Leader**: (Colonial Era Leader)

### Unique Ability: Dreamtime
+5 Culture from Natural Wonders.

### Unique Building

#### Convict Penitentiary (Replaces: Constabulary)
It is available earlier, and provides +5% Production and +5% Gold in the city where it is built.

### Unique Unit

#### Ngangkari (Replaces: Worker)
Unique Australian Worker replacement with +1 Movement.

---

---

## Austria
**Leader**: Maria Theresa

### Unique Ability: Noble Patronage
+20% Great Person points in all Cities.

### Unique Building

#### Coffee House (Replaces: Windmill)
Replaces the Windmill. Much cheaper to construct. +20% Great People generation in this City. Increases the city's Production and speed at which Great People are generated by 25%.

### Unique Unit

#### Austrian Hussar (Replaces: Cavalry)
Unique unit which replaces the Cavalry. Has +1 Sight and +1 Movement. Has a higher combat bonus when flanking.

---

---

## Ayyubids
**Leader**: Saladin

### Unique Ability: Justice of Saladin
+50% Worker improvement rates.

### Unique Buildings

#### Madrasah (Replaces: University)
Provides +3 Faith in addition to normal yields. +1 Science from Flood Plains and +2 Science from Oases worked by this city. City must have a Library.

### Unique Units

#### Mamluk (Replaces: Knight)
Has the same statistics as the Knight, but is significantly better at attacking cities. The Mamluk can move after attacking.

---

---

## Aztec
**Leader**: Montezuma II

### Unique Ability: Sacrificial Captives
Gains Culture for the empire from each enemy unit killed. Whenever a unit is trained in a city, the borders of the city will grow.

### Unique Building

#### Floating Gardens (Replaces: Water Mill)
City must be built next to a River or Lake. +10% Food. Each worked Lake tile provides +1 Food.

### Unique Unit

#### Jaguar (Replaces: Warrior)
Replaces the Warrior. Stronger in forest and jungle terrain.

---

---

## Babylon
**Leader**: Nebuchadnezzar II

### Unique Ability: Cradle of Civilization
Receive a free Great Scientist when you discover Writing. All units pay just 1 movement point to enter any tile adjacent to a river.

### Unique Buildings

#### Walls of Babylon (Replaces: Library)
Replaces the Library. Provides additional defense and Science.

#### Babylon University (Replaces: University)
Replaces the University. Provides additional Science.

### Unique Unit

#### Bowman (Replaces: Archer)
Replaces the Archer. Stronger ranged unit.

---

---

## Belgium
**Leader**: Leopold II

### Unique Ability: New World Order
Adopting new Social Policies costs 10% less Culture.

### Unique Building

#### Stade (Replaces: Zoo)
Replaces the Zoo. Provides additional Happiness, Culture, and Gold. Requires no Gold maintenance and does not require a Colosseum in the city.

### Unique Unit

#### Force Publique (Replaces: Great War Infantry)
Belgian unique unit with stronger performance in rough terrain and against wounded enemies.

---

---

## Boers
**Leader**: Paul Kruger

### Unique Ability: Boer Commandos
+1 Food from non-freshwater Boer Farms. +1 Culture from non-freshwater Boer Farms upon discovering Acoustics; +1 Culture from freshwater Boer Farms upon discovering Fertilizer.

### Unique Improvement

#### Boer Farm
Can be built broadly on eligible land. Provides +2 Food on non-freshwater tiles and +1 Food on freshwater tiles, then also gains normal Farm yield scaling. Gains +1 Culture at Fertilizer.

### Unique Unit

#### Voortrekker (Replaces: Great War Infantry)
Marginally cheaper and can build farms faster. Gains defensive combat benefits and heals fully on kill.

---

---

## Bolivia
**Leader**: Manuel Isidoro Belzu

### Unique Ability: Revolución Nacional
Expending a Great Artist or unique Bolivian Great Musician improves the yield of Mines with +1 Production and expending a Great Writer improves them with +1 Food instead.

### Unique Units

#### Comparsa Folklórica (Replaces: Great Artist)
Unique Bolivian Great Artist.

#### Colorado (Replaces: Anti-Tank Rifle)
Weaker against armored units than the Anti-Tank Rifle it replaces, but has significantly higher base combat strength. +2 Combat Strength for every 5 excess Happiness in the empire.

---

---

## Brazil
**Leader**: Pedro II

### Unique Ability: Carnival
+100% Tourism and +100% Great Artist, Writer and Musician rates during a Golden Age.

### Unique Improvement

#### Brazilwood Camp
A Brazilwood Camp can only be built on a Jungle tile. It provides additional Production. Also provides +1 Gold once Guilds has been researched, +1 Production once Machinery has been researched, and +2 Culture once Acoustics has been researched.

### Unique Building

#### Pracinha (Replaces: Infantry)
Replaces the Infantry. Brazilian troops specially trained in jungle warfare.

---

---

## Brunei
**Leader**: (Leader information not available)

### Unique Ability: Austronesian Thalassocracy
Upon discovery of Optics, gain +3 Production from Lakes.

### Unique Building

#### BMPC Plant (Replaces: Oil Refinery)
Unique building for Brunei. Replaces the Oil Refinery. Requires no Oil resources nearby. Provides +3 Oil. +9 Production and +9 Gold from Oil.

### Unique Improvement

#### Kampong Ayer
Available at Optics. May be built on a water tile next to at least 1 land tile. Yields +1 Culture, +1 Gold, and +1 Food. +1 Production at Astronomy.

---

---

## Bulgaria
**Leader**: Simeon I

### Unique Ability: Cyrillic Script
Receive +3 Science from Writer Specialists. Receive +1 Culture from Libraries, +2 Culture from Universities, +3 Culture from Public Schools, and +4 Culture from Laboratories.

### Unique Building

#### Khambar (Replaces: Granary)
Replaces the Granary. Each Wheat, Banana, Deer, and Bison worked by the city provides +1 Food. Gains +1 Gold from Cattle and Wheat.

### Unique Unit

#### Konnitsa (Replaces: Knight)
Bulgarian unique unit that performs a ranged strike before its melee attack.

---

---

## Burma
**Leader**: Anawrahta

### Unique Ability: Pyu City States
+1 Happiness per City.

### Unique Buildings

#### Kyawwat (Replaces: Stone Works)
Each source of Marble, Obsidian, Stone, Salt and Iron worked by this city provides +1 Production.

### Unique Units

#### Aahkyayhkya Sai (Replaces: Settler)
40% cheaper to construct than a regular Settler, but removes a population from the city when finished.

#### Akyat Cannon (Replaces: Cannon)
Available earlier and receives +1 Range. Costs the same and has the same combat capabilities as a Trebuchet.

---

---

## Byzantium
**Leader**: Theodora

### Unique Ability: Theodosian Legacy
+10% Combat Strength bonus if within 2 tiles of a Fort. Great Generals spawn 50% faster and provide an additional 10% combat bonus.

### Unique Building

#### Hippodrome (Replaces: Amphitheater)
City must have a Monument. Replaces the Amphitheater. Provides extra Faith and Happiness.

### Unique Unit

#### Cataphract (Replaces: Knight)
Replaces the Knight. The Cataphract is a Byzantine unique unit, replacing the Horseman. Cataphracts are slower but more powerful than the Horseman unit, making them one of the most dangerous cavalry units until the arrival of the Knight. They can move after attacking. They are able to gain defensive bonuses, unlike the Horseman. Also their penalty for attacking cities is not as severe.

---

---

## California
**Leader**: John C. Frémont

### Unique Ability: Gold Rush
Each time the Capital grows, gain Golden Age points equal to its population. The Capital receives an additional 10% Food carryover during Golden Ages.

### Unique Buildings

#### Agricenter (Replaces: Grocer)
In addition to normal Grocer effects, provides extra Happiness and Production, plus boosted yields on several California-linked resources.

#### Silicon Valley (Replaces: National Epic)
Provides additional Gold and %Gold, then significant %Science and %Production bonuses later at Economics and Computers.

---

---

## Canada
**Leader**: Wilfrid Laurier

### Unique Ability: Canadian Fur Trade
+2 Gold from Camps. +2 Gold and +1 Culture from Lakes.

### Unique Building

#### Tim Horton's (Replaces: Bank)
Besides the regular effects of a Bank, provides +1 Culture from River tiles. City must have a Market.

### Unique Unit

#### Combat Engineer (Replaces: Rifleman)
Cheaper Rifleman replacement with +1 Movement that can also construct improvements and clear features.

---

---

## Carthage
**Leader**: Dido

### Unique Ability: Phoenician Heritage
The number of available Trade Routes is increased by 25% and Sea Trade Routes have a 50% Extended Range. Start with a Square Sail Ship.

### Unique Buildings

#### Cothon (Replaces: Lighthouse)
Replaces the Lighthouse. Cheaper to construct and provides an extra Production, Food and Gold.

#### Temple of Baal (Replaces: National Epic)
Unique National Wonder. Must have built a Monument in all Cities. Units trained in this city gain Hannibal's Charge. Permits training of African Forest Elephants in addition to the normal effects of a National Epic.

### Unique Unit

#### African Forest Elephant (Replaces: War Elephant)
Replaces the War Elephant. Stronger in hilly terrain.

---

---

## Celts
**Leader**: Boudicca

### Unique Ability: Druidic Lore
+1 Food per city with an adjacent Forest. Bonus increases to +2 Food in Cities with 3 or more adjacent Forest tiles.

### Unique Buildings

#### Silversmith (Replaces: Mint)
Replaces the Mint. Provides additional yields and does not require any improved resources nearby. Each source of Gold, Silver, and Copper worked by this City produces +2 Gold.

#### Hill Fort (Replaces: Castle)
Replaces the Castle. Provides additional defense on hills.

### Unique Unit

#### Pictish Warrior (Replaces: Swordsman)
Replaces the Swordsman. Bonuses in forests.

---

---

## Chile
**Leader**: Arturo Alessandri

### Unique Ability: By Reason or By Force
Fishing Boats and Dry Docks instantly claim all surrounding neutral tiles. Receive 2 Workers at Optics and a free Great Artist at Astronomy. Melee and Gunpowder units reduce nearby enemy Naval units' Combat Strength by 25%, and Naval Melee units reduce nearby enemy Land units' Combat Strength by 25%.

### Unique Buildings

#### Cooperative (Replaces: Factory)
Unique Chilean Replacement for the Factory. Unlike the Factory, it unlocks at Economics instead of Industrialization. +2 Happiness, and +2 Gold from Rubber.

### Unique Units

#### Cardoen (Replaces: Helicopter Gunship)
Unique Unit for Chile. Similar to the Helicopter Gunship it replaces, but receives a major combat bonus against ranged attacks (+100%).

---

---

## China
**Leader**: Wu Zetian

### Unique Ability: Scholars of the Jade Hall
+1 Science from the Palace, and +15% Production towards Science buildings. National Wonder techs give a copy of the prerequisite building in the Capital.

### Unique Buildings

#### Paper Maker (Replaces: Library)
Replaces the Library. +1 Science for every 2 Citizens in this City. +2 Gold.

#### Great Wall (Replaces: Wall)
Replaces the Wall. Extends to adjacent tiles and provides defensive bonuses.

### Unique Unit

#### Chu-Ko-Nu (Replaces: Crossbowman)
Replaces the Crossbowman. Can attack multiple times per turn.

---

---

## Cuba
**Leader**: Che Guevara

### Unique Ability: ¡Viva la Revolución!
For every other player on your team, receive +1 Culture in your Capital for every 3 Culture their Capital generates each turn. Receive 50% less Unhappiness from Ideology pressure.

### Unique Buildings

#### Dance Hall (Replaces: Opera House)
Cheaper than the Opera House and provides +15% Military Production. If the Great Work slot is filled, it additionally provides +1 Happiness, +4 Culture, and +15 XP for units trained in the city.

### Unique Units

#### Guerrillero (Replaces: Great War Infantry)
Unique unit for Cuba. Different from the standard Great War Infantry it replaces: slightly weaker, available earlier, significantly cheaper, and receives +1 Movement.

---

---

## Denmark
**Leader**: Christian IX

### Unique Ability: Viking Fury
Embarked units have +1 Movement and pay just 1 movement point to move from sea to land. Melee units pay no movement point cost to pillage. +1 Production from Fish.

### Unique Buildings

#### Rune (Replaces: Shrine)
Replaces the Shrine. Provides additional Faith.

#### Viking Longhouse (Replaces: Barracks)
Replaces the Barracks. Naval units receive additional experience.

### Unique Unit

#### Berserker (Replaces: Swordsman)
Strong, front-line land Unit of the Medieval Era that specializes in attacks from the sea. Only Denmark may build it. +1 Movement compared to the Longswordsman. Possesses Amphibious promotion, allowing it to attack onto land from a Coast tile with no penalty. Available after researching Metal Casting instead of Steel.

---

---

## Egypt
**Leader**: Ramesses II

### Unique Ability: Cult of Osiris
+1 Culture from all buildings that provide Culture.

### Unique Building

#### Burial Tomb (Replaces: Monument)
Requires no Gold maintenance. Expands borders by 2 tiles upon completion, without the associated Culture cost. Gives +1 Food.

### Unique Unit

#### Chariot Archer (Replaces: Heavy Chariot)
Fast ranged units, deadly on open terrain. Slightly more powerful than the Archer and can move twice the distance. Suffer a movement penalty when entering Forest, Jungle or Hill hexes (unless roads have been constructed in them). Vulnerable to Spearmen as a mounted unit.

---

---

## England
**Leader**: Elizabeth I

### Unique Ability: Sun Never Sets
+2 Movement for all naval units. Receives 1 extra Spy.

### Unique Building

#### Steam Mill (Replaces: Factory)
In addition to the effects of a Factory, the Steam Mill is cheaper and provides +1 Production for every 2 Population instead of +4 Production.

### Unique Units

#### Longbowman (Replaces: Crossbowman)
The Longbowman is the English unique unit, replacing the Crossbowman. The Longbowman has a greater range than the Crossbowman, allowing it to attack enemies three hexes away, often destroying them before they can strike back. Like other ranged units, Longbowmen are vulnerable to melee attack.

#### Ship of the Line (Replaces: Frigate)
The Ship of the Line is the English unique unit, replacing the Frigate. The Ship of the Line has a slightly higher Ranged Combat strength than the Frigate, and it's slightly cheaper to produce. It can see one hex farther than the Frigate, allowing it to spot enemies in a significantly larger section of ocean.

#### Huscarl (Replaces: Longswordsman)
The Huscarl is the Unique Unit for Anglo-Saxon England, replacing the Longswordsman. This Unit gains the Cover I and Bonus vs. Mounted (50) promotions for its ability to create shield walls when faced with attack.

---

---

## Ethiopia
**Leader**: Haile Selassie

### Unique Ability: Spirit of Adwa
Combat bonus (+20%) when fighting units from a Civilization with more Cities than Ethiopia.

### Unique Building

#### Stele (Replaces: Monument)
Unique National Wonder. Must have built a Monument in all Cities. Upon Completion, every Monument receives +1 Food, +1 Production, +1 Faith and +1 Gold.

### Unique Unit

#### Mehal Sefari (Replaces: Rifleman)
Replaces the Rifleman. Strong defensive unit of the Modern Era.

---

---

## Finland
**Leader**: Carl Gustaf Emil Mannerheim

### Unique Ability: Finnish Mobility
All Melee and Mounted units have a 50% increased flanking bonus. +1 Culture from unimproved Forest tiles. Cities receive +1 Local Happiness and +1 Culture for each neighbouring allied Civilization (touching borders).

### Unique Buildings

#### Sauna (Replaces: Monument)
Gives 2 Culture for every Lake tile worked by the city. Land units built in a city with Sauna heal +10 HP per turn within own borders. Costs no Maintenance.

### Unique Units

#### Sissi (Replaces: Machine Gun)
A Finnish Machine Gun replacement that ignores terrain cost and may pillage with no movement penalty. +33% strength against armor units.

---

---

## France
**Leader**: Napoleon Bonaparte

### Unique Ability: City of Light
+2 Culture in the Capital upon the discovery of Writing. +15 Culture upon the discovery of Acoustics. Museum and World Wonder theming bonuses are doubled in the capital.

### Unique Improvement

#### Chateau
A Chateau must be built adjacent to a Luxury resource. It may not be adjacent to another Chateau. It provides the same +50% defense bonus as a Fort. Must be built in French territory. When Flight is researched its Culture yield increases by 1 and its Gold output rises by 2.

### Unique Unit

#### Musketeer (Replaces: Musketman)
Replaces the Musketman. Combat bonus against mounted units.

---

---

## Franks
**Leader**: Charlemagne

### Unique Ability: Frankish Conquest
Units ignore terrain costs when moving into any tile with Hills and move faster along rivers.

### Unique Building

#### Mead Hall (Replaces: Colosseum)
Provides +1 Happiness and +1 Culture. Cannot provide more Happiness than there are Citizens in a city.

### Unique Unit

#### Seaxmann (Replaces: Swordsman)
Slightly higher Combat Strength than the Swordsman. Does not require Iron and starts with Amphibious (can attack from the ocean and across rivers without penalty).

---

---

## Gaul
**Leader**: Vercingetorix

### Unique Ability: Oppidum of Bibracte
Receive a Murus Gallicus in the Capital.

### Unique Buildings

#### Murus Gallicus (Replaces: Wall)
Increases city Defense Strength and Hit Points. Stronger and cheaper than normal Walls and provides extra Production. +1 Production after Metal Casting is researched.

### Unique Units

#### Noble Swordsman (Replaces: Longswordsman)
Slightly weaker than the Longswordsman it replaces, but receives a major bonus when fighting on Forests and when attacking. Cheaper to build.

---

---

## Germany
**Leader**: Bismarck

### Unique Ability: Precision German Engineering
+1 Production and +1 Science from Water Mills, Workshops, Windmills, Factories and Hydro Plants. Earn Great Engineers 33% Faster.

### Unique Building

#### Hanse (Replaces: Bank)
Replaces the Bank. Provides additional +2 Production. City must have a market.

### Unique Unit

#### Panzer (Replaces: Tank)
Replaces the Tank. Stronger armor and movement.

---

---

## Golden Horde
**Leader**: Batu Khan

### Unique Ability: Jarliq
Receive a Jarliq in the Capital upon discovering Philosophy.

### Unique Buildings

#### Jarliq (Replaces: Market)
Unique Market. Yields 2 Gold and +25% Gold. Also gives +1 Food on each Pasture, +1 Production on each Plantation, and +1 Culture on each Camp.

### Unique Units

#### Ulan (Replaces: Tank)
Weaker than the Tank it replaces, but receives a 25% combat bonus vs. Armor units.

---

---

## Goths
**Leader**: Alaric

### Unique Ability: Drauhtinon
+1 Culture from Horse tiles. Upon discovering Chivalry, a Horse tile is revealed in each city, and all Horse tiles yield +1 Food. All mounted and armor units receive +1 Movement.

### Unique Improvement

#### Harjis
Unique Goth improvement.

### Unique Units

#### Gadrauht (Replaces: Swordsman)
Slightly higher Combat Strength than the Swordsman. Does not require Iron resources. May move along enemy roads as if they were friendly roads.

---

---

## Greece
**Leader**: Alexander the Great

### Unique Ability: Hellenic League
Garrisioned units provide +1 Food, +1 Culture and +1 Gold once Bronze Working is researched.

### Unique Building

#### Odeon (Replaces: Amphitheater)
Replaces the Amphitheater. Gives additional Culture and +1 Writer slot. City must have a monument.

### Unique Unit

#### Hoplite (Replaces: Spearman)
Replaces the Spearman. Ancient Greek warrior specializing in phalanx formations.

---

---

## Hittites
**Leader**: Suppiluliuma I

### Unique Ability: Bronze and Iron
+1 Gold from Mines. Starts with Mining technology.

### Unique Buildings

#### Lion's Gate (Replaces: Wall)
Increases city Defense Strength. Also increases cultural border growth by 25% and provides +2 Gold.

### Unique Units

#### Heavy Chariot (Replaces: Chariot Archer)
Powerful Ancient melee unit strong in open terrain. Starts with the Shock I promotion.

---

---

## Hungary
**Leader**: Stephen I

### Unique Ability: Verszerzodes
+1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Walls, Castles, Arsenals and Military Bases.

### Unique Buildings

#### Orszaggyules (Replaces: Palace)
Replaces the Palace. A second Palace may be constructed to move the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital and it may be sold. Provides +25% <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great People generation, +10% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards buildings, and after Chivalry is researched grants +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production.

### Unique Units

#### Black Arquebusier (Replaces: Musketman)
Replaces the Musketman. Can perform both <img alt="Ranged Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/RangedStrength.png" width="16" height="16" /> Ranged and Melee attacks. Must be set up prior to firing. Has a combat bonus in open terrain.

---

---

## Huns
**Leader**: Attila

### Unique Ability: Scourge of God
Raze Cities at double speed. Borrow City names from other in-game Civs. Start with Animal Husbandry technology. +1 Production per Pasture.

### Unique Building

#### Qara (Replaces: Stable)
Hunnic replacement for the Stable. +15% Production when building Mounted Units. Each source of Horses, Sheep and Cattle worked by this City produce +1 Production. Also provides +2 Horses and +1 Faith from Horses. City must have at least one pasture resource improved with a Pasture.

### Unique Unit

#### Horse Archer (Replaces: Heavy Chariot)
Replaces the Heavy Chariot. Ranged mounted unit with high mobility.

---

---

## Inca
**Leader**: Pachacuti

### Unique Ability: Great Andean Road
Civilian units ignore terrain costs when moving into any tile with Hills. No maintenance costs for improvements in Hills; half cost elsewhere.

### Unique Improvement

#### Terrace Farm
The Terrace Farm can only be built on hills and does not need a source of fresh water to do so. If built next to a mountain it will provide 2 additional food and 1 additional culture.

### Unique Unit

#### Slinger (Replaces: Archer)
Replaces the Archer. Available earlier and effective in mountains.

---

---

## India
**Leader**: Mahatma Gandhi

### Unique Ability: Population Growth
20% less Unhappiness from Population.

### Unique Building

#### Mughal Fort (Replaces: Castle)
Replaces the Castle. Provides extra Culture and Happiness. Provides +2 Tourism after Flight is researched. City must have Walls.

### Unique Unit

#### War Elephant (Replaces: Knight)
Replaces the Knight. Stronger in forest and jungle.

---

---

## Indonesia
**Leader**: Gajah Mada

### Unique Ability: Spice Islanders
The capital Monument, the National Epic, and the National College provide 2 Cloves, 2 Nutmeg, and 2 Pepper respectively. Get +3 Food from the latter two buildings. Gunpowder and Melee units receive the Mystic Blade promotion.

### Unique Building

#### Candi (Replaces: Garden)
Unique Indonesian Garden replacement. +20% Great People generation in this City, and +2 Faith for each World Religion that has at least 1 follower in the city. Unlike the Garden the Candi does not have to be built next to a River or Lake.

### Unique Unit

#### Kris Swordsman (Replaces: Swordsman)
Replaces the Swordsman. The Kris Swordsman replaces the standard Swordsman. Try him out in combat as soon as possible to unlock the secret properties of his curvy Kris blade. Effective in jungle terrain.

---

---

## Ireland
**Leader**: Brian Boru

### Unique Ability: Gaelic Revival
+2 Happiness from National Wonders (excluding the Palace). +15% Production towards buildings required for National Wonders.

### Unique Buildings

#### Irish Pub (Replaces: Zoo)
No Maintenance. Provides +3 Food and +1 Production from Tea, Wine, Coffee, Sugar and Tobacco.

### Unique Units

#### Fenian (Replaces: Great War Infantry)
Much cheaper than the Great War Infantry it replaces.

---

---

## Iroquois
**Leader**: Hiawatha

### Unique Ability: The Great Warpath
Units move through Forest and Jungle in friendly territory as if they were Roads. These tiles can be used to establish City Connections upon researching The Wheel. Caravans move along Forest and Jungle as if they were Roads.

### Unique Building

#### Longhouse (Replaces: Workshop)
Replaces the Workshop. Cheaper to construct. +1 Production from each worked Forest and Jungle tile. Provides +1 Production from Hardwood.

### Unique Unit

#### Mohawk Warrior (Replaces: Warrior)
Replaces the Warrior. Stronger in forests.

---

---

## Israel
**Leader**: David Ben-Gurion

### Unique Ability: Holy Land
+1 Faith from Luxury Resources upon the discovery of Philosophy.

### Unique Buildings

#### Yeshiva (Replaces: Stable)
Replaces the Stable. Provides +1 Food and +1 Production, and also provides +1 Faith from Pasture resources. Available at Philosophy and does not require an improved Pasture.

### Unique Units

#### Merkava (Replaces: Landship)
Starts with the Mobility promotion and earns 100% of opponent strength as Faith.

---

---

## Italy
**Leader**: Vittorio Emanuele II

### Unique Ability: Rinascimento
+1 Culture from Specialists. Upon completing a policy tree, the empire immediately enters a Golden Age.

### Unique Unit

#### Pittore (Replaces: Great Artist)
Italian unique Great Artist replacement.

---

---

## Japan
**Leader**: Oda Nobunaga

### Unique Ability: Bushido
Units fight as though they were at full strength even when damaged. +1 Culture, +1 Food and +1 Faith from each Fishing Boat and +2 Culture from each Atoll.

### Unique Building

#### Terakoya (Replaces: University)
Unique University, available only to Japan. Provides 1 Production per each 4 Population in the city. Additionally provides +1 Culture from Luxuries.

### Unique Unit

#### Metal Gear (Replaces: Mech)
Replaces the Mech unit. Advanced war machine.

---

---

## Jerusalem
**Leader**: Solomon

### Unique Ability: The Good Fight
All Civilian and Naval units have +2 Movement in your own Territory. Your first 2 Expands receive +1 Population.

### Unique Buildings

#### Outremer (Replaces: Caravansary)
Replaces the Caravansary. In addition to the usual effects, provides +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith.

---

---

## Jurchen
**Leader**: Nurhaci

### Unique Ability: Eight Banners
All Manchu Mounted and Bomber units receive the Volley promotion (+50% <img alt="Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Strength.png" width="16" height="16" /> Combat strength vs fortified units and cities) and cost no maintenance. +100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production bonus towards Stables and they yield +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold.

### Unique Buildings

#### East India Company (Replaces: National Treasury)
Replaces the National Treasury. Increases <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold output and grants +1 Trade Route. Trade routes to this City yield +4 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold for the owner and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold for the trade route owner.

### Unique Units

#### Qianlong Cavalry (Replaces: Cavalry)
Replaces the Cavalry. Can move after attacking, ignores defensive bonuses, has a penalty against cities, and generates Great Generals faster.

---

---

## Khmer
**Leader**: Suryavarman II

### Unique Ability: Grand Baray of Angkor
Aqueducts are built 50% faster. Barays provide +2 Faith and +2 Food at Drama and Poetry.

### Unique Buildings

#### Baray (Replaces: Garden)
Replaces the Garden. +25% Great Person generation in this city and 10% of Food is carried over after a new Citizen is born. Provides +2 Food and +2 Faith after Drama and Poetry is researched.

### Unique Units

#### Ballista Elephant (Replaces: Trebuchet)
Replaces the Trebuchet. Available at Machinery. It is considered a ranged mounted unit. Has much higher Melee and Ranged Strength, receives no vision penalty and has the Feared Elephant promotion.

---

---

## Kilwa
**Leader**: Ali ibn al-Hassan

### Unique Ability: Swahili Trade Empire
Trade Route Gold bonus from Caravansaries and Harbors is doubled.

### Unique Building

#### Coral Port (Replaces: Workshop)
Replaces the Workshop. This Building provides +2 Production from Coral, +1 Culture from Fish, Pearls and Crab and +2 Gold from Whales. Also has +2 Food base.

### Unique Unit

#### Dhow (Replaces: Caravel)
Fast Medieval exploration Unit. Weaker, but available earlier, cheaper to produce and fights better against other naval units. Only Kilwa may build it.

---

---

## Kongo
**Leader**: Nzinga Mbemba

### Unique Ability: Heart of Africa
Completing a building provides a one-time +5 Food in that City.

### Unique Buildings

#### Slave Market (Replaces: Colosseum)
Unique Building replacing the Colosseum. Only Kongo may build it. Provides no Happiness and removes 1 Population from the city where it is built. Provides +4 Production and +5 Gold, and gains an additional +3 Production and +2 Gold after Industrialization is researched.

### Unique Units

#### Ngao Mbeba (Replaces: Swordsman)
Unique Kongo unit which replaces the Swordsman. Has a higher Combat Strength and has +100% defence against ranged attacks but cannot melee attack.

---

---

## Korea
**Leader**: Sejong

### Unique Ability: Righteous Army
Never eliminated from the game, even when they lose their last city. Periodically receive free units to retake their captured cities. These include Turtle Ships and Archers with the ability to withdraw before facing a melee attack.

### Unique Building

#### Seowon (Replaces: Public School)
In addition to the effects of a Public School, the Seowon provides +2 Science from Luxury Resources.

---

---

## Lexico
**Leader**: Antonio López de Santa Anna

### Unique Ability: Encomienda System
Receive a free Worker upon researching Pottery. Units are 50% more effective at tributing City-States. Gain +6 Influence per turn from City-States that you could demand tribute from but do not.

### Unique Building

#### Hacienda (Replaces: Windmill)
Additionally provides +1 Gold to Bonus Resources, +1 Production to Luxury Resources, and +1 Food to Strategic Resources.

### Unique Unit

#### Ranchero (Replaces: Settler)
Unlike the Settler it replaces, the Ranchero does not stop growth while being built.

---

---

## Lithuania
**Leader**: Vytautas

### Unique Ability: Baltic Mythology
Receive a Krivis at Engineering and whenever a policy tree is finished. Whenever a national wonder is built for the first time in a city, recieve a Krivis.

### Unique Buildings

#### Grand Cathedral of Vilnius (Replaces: Grand Temple)
Unique National Wonder. Doubles religious pressure emanating from this City and spawns a free Great Prophet. The cost is fixed to one city cost and it only requires a Temple in this city. Provides +8 Faith.

### Unique Units

#### Pestininkas (Replaces: Pikeman)
Unique unit which replaces the Pikeman. Much cheaper to construct.

---

---

## Macedon
**Leader**: Philip II

### Unique Ability: Macedonian Discipline
Barracks and Armories provide +1 Culture, +1 Happiness and +1 Food. Receive a free Great General at Horseback Riding.

### Unique Unit

#### Sarissophoroi (Replaces: Pikeman)
Macedonian unique Pikeman replacement.

---

---

## Malagasy
**Leader**: Andrianampoinimerina

### Unique Ability: Sacred Hills of Imerina
+1 Faith from hills upon discovery of Theology. Receive a Reformation upon enhancing a religion.

### Unique Building

#### Rova (Replaces: Walls)
Replaces Walls. Provides +2 Food and +2 Faith, and can be purchased with Faith.

---

---

## Maori
**Leader**: Te Rauparaha

### Unique Ability: Wayfinding
Can embark and move over Oceans immediately. +1 Sight, +1 <img alt="Movement" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Movement.png" width="16" height="16" /> Movement, and extra defense when embarked. +10% <img alt="Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Strength.png" width="16" height="16" /> Combat Strength bonus if within 2 tiles of a Moai.

### Unique Units

#### Maori Battalion (Replaces: Paratrooper)
Available earlier and is cheaper and weaker than the Paratrooper it replaces. Fights better the further it is from the Capital and fights better while Embarked. Inflicts Feared Opponent minus on nearby enemies. Only Maori may train it.

---

---

## Maurya
**Leader**: Ashoka

### Unique Ability: Inscriptions of the Dharma
Tile improvement construction rate doubled.

### Unique Building

#### Pillar of Ashoka (Replaces: Monument)
Replaces the Monument. Costs no <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold maintenance and costs half as much <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> to build.

### Unique Unit

#### Fast Worker (Replaces: Worker)
Ignores terrain cost and is 25% cheaper to build.

---

---

## Maya
**Leader**: Pacal

### Unique Ability: The Long Count
After researching Theology, receive a bonus Great Person at the end of every Maya Long Count calendar cycle (every 394 years). Each bonus person can only be chosen once.

### Unique Building

#### Pyramid (Replaces: Shrine)
The Pyramid is an Ancient-era building unique to the Maya, replacing the Shrine. It yields 2 Culture and 2 Faith.

### Unique Unit

#### Atlatlist (Replaces: Archer)
Replaces the Archer. Ancient ranged warrior using atlatl spear-thrower.

---

---

## Mexico
**Leader**: Antonio López de Santa Anna

### Unique Ability: Encomienda System
Receive a free Worker upon researching Pottery. Units are 50% more effective at tributing City-States. Gain +6 Influence per turn from City-States that you could demand tribute from but do not.

### Unique Buildings

#### Hacienda (Replaces: Windmill)
Additionally provides +1 Gold to Bonus Resources, +1 Production to Luxury Resources, and +1 Food to Strategic Resources.

### Unique Units

#### Ranchero (Replaces: Settler)
Unlike the Settler it replaces, the Ranchero does not stop growth while being built.

---

---

## Mongolia
**Leader**: Genghis Khan

### Unique Ability: Mongol Terror
Upon destroying a Barbarian encampment, the former camp guard joins your side.

### Unique Building

#### Ger (Replaces: Stable)
In addition to the effects of a Stable, the Ger is cheaper and provides +1 Food from the same resources.

### Unique Unit

#### Keshik (Replaces: Knight)
Replaces the Knight. Mounted archer from Genghis Khan's era.

---

---

## Moors
**Leader**: Abd-al-Rahman III

### Unique Ability: Glory of Al-Andalus
All Cities have a 30% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production bonus towards buildings (except Wonders) in the Medieval Era and a 15% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production bonus in the Renaissance Era.

### Unique Building

#### Alcazaba (Replaces: Castle)
In addition to normal Castle effects, provides extra Science and a +10% Food modifier.

### Unique Unit

#### Granadine Cavalry (Replaces: Lancer)
Ranged cavalry replacement with very high ranged strength and no city attack penalty, but cannot move after attacking.

---

---

## Morocco
**Leader**: Ahmad al-Mansur

### Unique Ability: Gateway to Africa
+3 Gold and +1 Culture for each Trade Route with a different civ or City-State, increasing by +1 Gold and +1 Culture each Era. Other civs gain +2 Gold for each Trade Route sent to Morocco.

### Unique Improvement

#### Kasbah
A Kasbah can only be built on Desert and Plains tiles. It provides 2 additional Food, one additional Production, and Gold. It also provides the same +50% defense bonus as a Fort. Must be built in Moroccan territory.

### Unique Unit

#### Berber Cavalry (Replaces: Cavalry)
Replaces the Cavalry. Bonuses in desert terrain.

---

---

## Mysore
**Leader**: Tipu Sultan

### Unique Ability: Brahmin Elite
Receive a free Mysore Walls in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital at the discovery of Masonry.

### Unique Buildings

#### Mysore Palace (Replaces: Hermitage)
Unique National Wonder. Only Mysore may build it. +50% <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture in this City. Must have built Walls in all Cities instead of Opera Houses. Provides more yields similar to the Palace in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital. Gives +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production to each specialist worked in the city. Starts a <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Age. The cost goes up the more cities there are in the empire.

#### Mysore Walls (Replaces: Walls)
In addition to the effects of normal Walls, Mysore Walls provide +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and give +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food for each specialist worked in the city.

### Unique Units

#### Rocket Corps (Replaces: Artillery)
Unique unit for the Mysoreans. Unlike the Artillery that it replaces, this unit does not have to be set-up prior to firing, has increased <img alt="Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Strength.png" width="16" height="16" /> Melee strength and has a +25% <img alt="Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Strength.png" width="16" height="16" /> Combat bonus against Melee and Gunpowder units.

---

---

## Nabatea
**Leader**: Obodas I

### Unique Ability: Spring of Moses
All units have a +10% Combat bonus against wounded units. Cities generate 25% more Culture during Golden Ages.

### Unique Buildings

#### Rock-Cut Tomb (Replaces: Circus)
Unique Building for Nabataea. Unlike the Circus that it replaces, it provides +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and has no requirements though is more expensive. In addition, every Trade Route Departing the city yields an additional <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food.

---

---

## Netherlands
**Leader**: William of Orange

### Unique Ability: Dutch East India Company
Each unique Luxury is worth +1 Happiness for the empire, and Luxury Resource tiles produce +1 Gold.

### Unique Improvement

#### Polder
A Polder can only be built on Flood Plains and Marsh. It boosts food output immediately. It also provides +1 Production and +2 Gold once Economics is researched.

### Unique Unit

#### Sea Beggar (Replaces: Privateer)
Replaces the Privateer. Dutch naval raider specializing in commerce disruption.

---

---

## New Zealand
**Leader**: Te Rauparaha

### Unique Ability: By Reason or By Force
Fishing Boats and Dry Docks instantly claim all surrounding Neutral Tiles. Receive 2 Workers at the Optics technology and a free Great Artist at the Astronomy technology. Melee and Gunpowder units reduce nearby enemy Naval units' Combat Strength, and Naval Melee units reduce nearby enemy Land units' Combat Strength.

### Unique Buildings

#### National War Memorial (Replaces: National Epic)
+25% Great People generation in this City. Must have built a Monument in all Cities. Units trained in this city get the Morale promotion. Upon completion, each Horse, Cow, and Sheep in the empire receives +1 Food.

#### Centre of Progress (Replaces: Center of Progress)
Culture from trade routes with City-States increases by 15%. Gain double yields from specialists.

### Unique Unit

#### Maori Battalion (Replaces: Paratrooper)
Available earlier and is cheaper and weaker than the Paratrooper it replaces. Fights better the further it is from the Capital and fights better while Embarked. Inflicts Feared Opponent minus on nearby enemies. Only New Zealand may train it.

---

---

## Normandy
**Leader**: William the Conqueror

### Unique Ability: Castle Builders
Swordsmen can construct the Motte and Bailey unique improvement in the same time it takes a Worker to build a Fort.

### Unique Units

#### Pedite (Replaces: Longswordsman)
Replaces the Longswordsman. Cheaper to produce and available at Metal Casting. However, this unit is much weaker, but less weak on flat lands. May construct Motte and Baileys if you also play as Normandy.

### Unique Improvements

#### Motte and Bailey
Motte and Baileys are buildiable on any terrain, but they're not allowed to be next to each other. Available at Construction, they provide +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and +25% defense. Additionally they gain an extra +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production on Machinery and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold at Flight.

---

---

## Norway
**Leader**: Harald Hardrada

### Unique Ability: Norse Sea Kings
Embarked units have +1 Movement and pay just 1 movement point to move from sea to land.

### Unique Building

#### Stave Church (Replaces: Temple)
The Stave Church increases the Faith of a city, speeding up the rate at which you can found and spread religions. The Stave Church has no maintenance cost, unlike the Temple it replaces, and does not require a Shrine. Additionally provides +1 Faith from Coastal Resources, +1 Faith from Tundra, +1 Food and +1 Faith from Snow.

### Unique Units

#### Ski Infantry (Replaces: Great War Infantry)
Norwegian unique Great War Infantry replacement.

---

---

## Nubia
**Leader**: Amanitore

### Unique Ability: Ta-Seti
The Capital receives an Iron node beneath it when settled. Start with an extra Apedemak's Bow.

### Unique Building

#### Blast Furnace (Replaces: Forge)
In addition to the regular effects of a Forge, provides +2 Culture from Iron and units trained in this city receive the Accuracy I promotion. Does not require a source of Iron nearby, unlike the Forge it replaces. Spawns an Iron tile in the city. +15% Production towards land units.

### Unique Units

#### Apedemak's Bow (Replaces: Scout)
Unique unit which replaces the Scout. It's a Ranged unit with 3 range.

---

---

## Oman
**Leader**: (Leader information not available)

### Unique Ability: Omani Merchants
+5% Food for every International Trade Route departing the city. +4 Gold from Internal Trade Routes.

### Unique Buildings

#### Minaa' (Replaces: Harbor)
Unique Building for Oman. Unlike the Harbor that it replaces, this building gives the City additional defense and causes damage (30) to enemy naval units ending their turn next to this city. It does not require that the city is coastal, and provides +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness. +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production for every Trade Route departing this city. Forms a <img alt="City Connection" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/CityConnection.png" width="16" height="16" /> City Connection with the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital over water (if they're not already <img alt="City Connection" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/CityConnection.png" width="16" height="16" /> connected by land). Sea trade routes originating from this city have a 50% increase in range and produce an additional 1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold when connecting to another civilization.

---

---

## Ottoman
**Leader**: Suleiman

### Unique Ability: Millets
-1 Food and +2 Production from Cattle tiles. These tiles receive an additional +2 Faith and +1 Culture at Theology. A Cattle tile is spawned in each city at Chivalry.

### Unique Buildings

#### Hammam (Replaces: Zoo)
Unique Zoo, only available to the Ottomans. It provides additional +4 Gold, but is much more expensive; it may be bought with 130 Faith or 250 Gold. Units trained in this city earn Faith from kills.

### Unique Unit

#### Janissary (Replaces: Musketman)
Replaces the Musketman. Stronger siege capability.

---

---

## People's Republic of China
**Leader**: Deng Xiaoping

### Unique Ability: Household Responsibility System
+25% Production toward buildings that may provide Food (Granary, Water Mill, Lighthouse, Aqueduct, Grocer, Stable, Hospital, Medical Lab, Supermarket).

### Unique Building

#### Township and Village Enterprise (Replaces: Factory)
Available at Architecture instead of Industrialization, and costs 270 Production instead of 360. Building four unlocks Ideology (XBuiltTriggersIdeologyChoice 4). In addition to normal Factory effects, provides +2 Production for each building in the city which is enabled by luxuries or is a Lighthouse (Stone Works, Mint, Gemcutter, Censer, Grocer, Brewery, Textile Mill, Lighthouse, Circus), with no cap. The bonus is a hidden building (BUILDING_TVE_LUXURY) whose count `UI/Civilizations/prc.lua` keeps equal to the number of luxury buildings.

### Unique Unit

#### Type 59 (Replaces: Tank)
Same as the Tank, but costs the same as a Landship (525 instead of 610) and upgrades to Modern Armor for free.

---

---

## Persia
**Leader**: Darius I

### Unique Ability: Achaemenid Legacy
Golden Ages last 50% longer.

### Unique Buildings

#### Satraps Court (Replaces: Bank)
City must have a Market. Trade routes other players make to a city with a Satraps Court generate an extra 1 Gold for the city owner, and the trade route owner gains an additional 1 Gold for the trade route. The Satrap's Court also increases the civilization's Happiness.

### Unique Unit

#### Immortal (Replaces: Swordsman)
Replaces the Swordsman. Receives healing bonuses.

---

---

## Philippines
**Leader**: Emilio Aguinaldo

### Unique Ability: The Good Fight
All Civilian and Naval units have +2 <img alt="Movement" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Movement.png" width="16" height="16" /> Movement in your own Territory. Your first 2 Expands Receive +1 <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Population.

### Unique Buildings

#### National Church (Replaces: Zoo)
Unique building for the Philippines. Unlike the Zoo that it replaces, it requires a Temple to be built instead of a Colosseum, is available at the Compass technology instead of the Printing Press technology and provides +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +4 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +15 xp to Units trained in this City.

### Unique Unit

#### Gerilya (Replaces: Marine)
Available earlier than the Marine, with +1 Movement and +3 additional Movement while embarked, but lower base strength.

---

---

## Phoenician
**Leader**: (Leader information not available)

### Unique Ability: Phoenician Heritage
The number of available Trade Routes is increased by 25% and Sea Trade Routes have a 50% Extended Range. Start with a Square Sail Ship.

### Unique Building

#### Trade Harbour (Replaces: Factory)
In Addition to the regular effects of the Factory, this building gives +15% Production when building Naval Units and +1 Production from Sea Resources worked by this City. City must be built on the coast.

---

---

## Poland
**Leader**: Casimir III

### Unique Ability: Solidarity
Culture cost of adopting new Policies reduced by 10%.

### Unique Building

#### Ducal Stable (Replaces: Stable)
Unique Polish Stable replacement. +15% Production and +15 XP for Mounted Units. Each Pasture worked by this City produces +1 Production and +1 Gold. Additionally provides +1 Food to Maize.

### Unique Unit

#### Winged Hussar (Replaces: Lancer)
The Winged Hussar is the Lancer replacement, and only the Polish may build it. Faster and more powerful than the Lancer, the Winged Hussar forces a defender to retreat when it inflicts more damage than it receives. A defender who cannot retreat instead takes extra damage.

---

---

## Polynesia
**Leader**: Kamehameha

### Unique Ability: Wayfinding
Can embark and move over Oceans immediately. +1 Sight, +1 Movement, and extra defense when embarked. +10% Combat Strength bonus if within 2 tiles of a Moai.

### Unique Improvement

#### Moai
Moai can only be built along rivers. Provides +1 Food at Civil Service and at Fertilizer. If built next to another Moai, it provides additional Culture. After the Flight technology is researched it also provides extra Gold.

### Unique Unit

#### Polynesian Canoe (Replaces: Galley)
Replaces the Galley. Faster ocean exploration.

---

---

## Portugal
**Leader**: Maria I

### Unique Ability: Mare Clausum
33% less Production cost for Caravans and Cargo Ships and resource diversity grants twice as much Gold for Portugal in Trade Routes.

### Unique Improvement

#### Feitoria
The Feitoria can be built along river networks and the coast. They can be built on any tile, but not adjacent, and will improve both strategic and luxuries. The improvement will add +1 Production along with the normal yields for improving the resource under it. It will receive +1 Gold at Physics and +1 Culture at Civil Service.

### Unique Building

#### Mercado do Bolhão (Replaces: National Treasury)
Unique National Wonder. Does not require markets. Gain 1 additional trade route slot and +25% Gold in the city in which it is built. The Mercado do Bolhão will generate an additional 1 Gold in the city each turn after being constructed.

### Unique Unit

#### Nau (Replaces: Caravel)
Replaces the Caravel. Stronger coastal exploration vessel.

---

---

## Prussia
**Leader**: Frederick

### Unique Ability: Army with a State
All Prussian-trained land units may choose Prussian Virtue promotions upon leveling up. +50% Food and Production from Internal Trade Routes.

### Unique Units

#### Landwehr (Replaces: Rifleman)
Prussian unique Rifleman replacement.

### Unique Buildings

#### Fabrik (Replaces: Factory)
Unique Building replacing the Factory. This building is cheaper; building three unlocks Ideology. City must have a Workshop.

---

---

## Romania
**Leader**: Vlad III

### Unique Ability: Vlad's Legacy
All units have a +10% Combat bonus against wounded units. Cities generate 25% more Culture during Golden Ages.

### Unique Building

#### Painted Monastery (Replaces: Garden)
Unique Building for Romania. +20% Great People Generation in this City. Unlike the Garden that it replaces, it is Cheaper, provides a Great Artist Point and generates Faith, Production and Culture. Does not require freshwater.

### Unique Unit

#### Vanator (Replaces: Gatling Gun)
Unique Romanian Gatling Gun. Has a lower Combat strength, but is cheaper and has 1 additional range.

---

---

## Rome
**Leader**: Augustus Caesar

### Unique Ability: The Glory of Rome
+25% Production towards any buildings that already exist in the Capital.

### Unique Building

#### Flavian Amphitheater (Replaces: Circus Maximus)
National Wonder. Must have built a Colosseum in all Cities. The cost goes up the more cities there are in the empire.

### Unique Unit

#### Legionary (Replaces: Swordsman)
Replaces the Swordsman. Can build roads and forts.

---

---

## Russia
**Leader**: Catherine the Great

### Unique Ability: Siberian Riches
Strategic Resources provide +1 Production and Horse, Iron and Uranium Resources provide double quantity.

### Unique Building

#### Krepost (Replaces: Library)
In addition to the normal effects of a Library, Culture and Gold costs of acquiring new tiles are reduced by 25% in this city.

### Unique Unit

#### Cossack (Replaces: Cavalry)
The Cossack is a Russian unique unit, replacing the Cavalry. They are the same strength as Cavalry and can also move after attacking. However, Cossack units get a strong combat bonus when battling damaged units. This makes Cossacks exceptionally strong at counter-attacking - let the enemy chew up the front-line peasants, then tear the weakened foe apart with a Cossack charge!

---

---

## Scotland
**Leader**: Robert the Bruce

### Unique Ability: Flower of Scotland
+2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Writer's, Artist's and Musician's Guilds. +33% <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great person generation in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.

### Unique Building

#### Ceilidh Hall (Replaces: Opera House)
In addition to providing more Culture, it also gives +3 Happiness. City must have an amphitheater.

### Unique Unit

#### Gallowglass (Replaces: Rifleman)
Unique Scottish Riflemen. Available earlier, cheaper but slightly weaker. Receives the Altitude Training Promotion for Free and receives a bonus when fighting against fortified units and Cities.

---

---

## Shoshone
**Leader**: Pocatello

### Unique Ability: Great Expanse
Founded cities start with 4 additional tiles.

### Unique Building

#### Hunting Grounds (Replaces: Granary)
Unique Granary available only to Shoshone. In addition to the usual effects of a granary, provides +1 Faith, and +1 Faith on Bison, Deer, and Fur.

### Unique Unit

#### Comanche Riders (Replaces: Cavalry)
Replaces the Cavalry. Native American mounted warriors renowned for horse archery.

---

---

## Siam
**Leader**: Ramkhamhaeng

### Unique Ability: Father Governs Children
City-State Influence degrades at two-thirds the usual rate and recovers 50% faster than normal.

### Unique Building

#### Wat (Replaces: University)
City must have a Library. +2 Science from Jungle tiles worked by this City.

### Unique Unit

#### Naresuan's Elephant (Replaces: Knight)
This is the Siamese unique unit, replacing the Knight. The Naresuan's Elephant unit is slower than a Knight but it is more powerful. Like the Knight the Naresuan's Elephant can move after attacking. Equipped with spears, the Elephant gets a significant combat bonus when attacking other mounted units.

---

---

## Sioux
**Leader**: Sitting Bull

### Unique Ability: Dwellers of the Prairie
+15% Combat Bonus in Plains.

### Unique Units

#### Buffalo Hunter (Replaces: Composite Bowman)
Replaces the Composite Bowman and uses its base stats. Can build the Tepe improvement.

---

---

## Songhai
**Leader**: Askia Muhammad

### Unique Ability: River Warlord
The Great General combat bonus is increased by 15%, and their spawn rate is increased by 50%.

### Unique Building

#### Mud Pyramid Mosque (Replaces: Writers Guild)
Replaces the Writers Guild. Requires no Gold maintenance. In addition to the normal effects of a Writer's Guild, it provides +1 Food from River tiles and +1 Production from Specialists.

### Unique Unit

#### Mandekalu Cavalry (Replaces: Knight)
This is a Songhai unique unit, replacing the Knight. This unit has the same statistics as the Knight, but it is significantly better at attacking cities. The Mandekalu Cavalry can move after attacking. Its speed makes it difficult for an enemy to build a defensive line before the Mandekalu Cavalry reaches the target.

---

---

## Spain
**Leader**: Isabella

### Unique Ability: Seven Cities of Gold
Gain 100 Gold whenever you discover a Natural Wonder. Culture, Happiness, and tile yields from Natural Wonders are doubled.

### Unique Building

#### Plaza de Toros (Replaces: Circus)
City must have an improved source of Horses, Ivory, or Cattle nearby. The Plaza de Toros increases a civilization's Happiness and Culture.

### Unique Unit

#### Tercio (Replaces: Musketman)
Replaces the Musketman. Spanish pike and shot formation unit.

---

---

## Sumer
**Leader**: Gilgamesh

### Unique Ability: Cradle of Civilization
When a city is conquered, gain a free Great Work if you have any available slots. This can only happen once per enemy city.

### Unique Buildings

#### Ziggurat (Replaces: Library)
Replaces the Library. Costs 1 less <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold maintenance and provides +5% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production.

### Unique Units

#### Phalanxx (Replaces: Spearman)
Replaces the Spearman. +50% combat bonus vs Mounted Units, +50% bonus to flanking, and is cheaper.

---

---

## Sweden
**Leader**: Gustavus Adolphus

### Unique Ability: Nobel Prize
Golden Ages last 50% longer.

### Unique Building

#### Falu Gruva (Replaces: Ironworks)
Unique National Wonder. Must have built a Workshop in all Cities. +1 Production for all hill tiles worked by this City. +6 Tourism once Flight is discovered. Cost does not scale with cities.

### Unique Unit

#### Carolean (Replaces: Rifleman)
Swedish replacement for the Rifleman, with one additional movement and the Drill and Charge promotions.

#### Hakkapeliitta (Replaces: Lancer)
Hakkapeliitta are the elite mounted units of the late Renaissance Swedish army. Stack a Great General with them if possible. The Great General receives the movement allowance of the Hakkapeliitta if they start the turn stacked. In addition, the Hakkapeliitta receive a 15% combat bonus when stacked with a Great General.

---

---

## Switzerland
**Leader**: William Tell

### Unique Ability: Swiss Banking
Merchant specialists provide +1 Production and +1 Science. Engineer specialists provide +1 Gold and +1 Science. Scientist specialists provide +1 Gold and +1 Production.

### Unique Buildings

#### Reisläufer Post (Replaces: Armory)
Replaces the Armory. Units trained in a City with a Reisläufer Post receive a combat and movement bonus while adjacent to Mountain tiles. Upon completion, a Reisläufer appears in the City. Costs no <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold maintenance.

#### Ski Resort (Replaces: Stadium)
Available earlier at Electricity. Provides extra Happiness and Culture, lower construction cost, no Gold maintenance, and no Colosseum/Zoo prerequisite.

### Unique Units

#### Reisläufer (Special Unit)
Cannot be constructed, instead available only as a bonus for completing a Reisläufer Post. Comparable in Strength to a Longswordsman, but moves further and generates Gold equal to twice the strength of defeated foes. Upgrades into Riflemen.

---

---

## Tibet
**Leader**: (Leader information not available)

### Unique Ability: Eightfold Path to Nirvana
Upon the Discovery of Drama and Poetry, receive a free Stupa in the Capital that provides +2 Culture, Science, Production, Food, Gold and Faith. Receive +1 of those yields at Education, Acoustics, Industrialization, Radio, Radar and Globalization.

### Unique Unit

#### Dalai Lama (Replaces: Prophet)
The Dalai Lama is the Tibetan replacement for the Prophet. It has 1 religion spread and 1 extra sight.

---

---

## Timur
**Leader**: Timur

### Unique Ability: Ulugh Beg's Observatory
+10% Production, +10% Science, +10% Culture, +10% Gold and +5 Combat Strength in the original Capital. This bonus is terminated if the Capital is captured.

### Unique Buildings

#### Serai (Replaces: Caravansary)
In addition to the regular effects of a Caravansary, provides +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold per 4 <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Citizens, increases the city's air unit capacity by 1 and allows airlift between cities with Serais.

### Unique Units

#### Anachronism (Replaces: Anti-Aircraft Gun)
Unique Anti-Aircraft Gun with 3 Intercept range.

---

---

## Tonga
**Leader**: 'Aho'eitu

### Unique Ability: None
Tonga has no unique ability. It has two unique buildings instead. (TRAIT_ISLANDS is kept as an empty trait.)

### Unique Buildings

#### Mala'e (Replaces: Granary)
+2 Food if the city is adjacent to at least three coastal tiles.

#### Langi (Replaces: Stone Works)
Needs no nearby Stone, Marble or Obsidian. No Happiness. Otherwise the same as the Stone Works (+1 Production, +1 Production from Stone, Marble and Obsidian). +2 Production if the city is adjacent to at least 3 Hills. The bonus is a hidden building (BUILDING_MC_LANGI_HILLS) that `UI/Civilizations/tonga.lua` sets on build, on sale and each turn.

### Unique Units

#### Matato'a (Replaces: Archer)
Unique Archer. Available immediately. Has 1 additional Movement and Sight. Only Tonga may build it.

---

---

## Turkey
**Leader**: Atatürk

### Unique Ability: Westernization
Amphitheaters, Opera Houses, Museums and Broadcast Towers are built 50% faster. These buildings and Great Works each provide +1 Science and +1 Production.

### Unique Buildings

#### Halkevleri (Replaces: Public School)
Besides the regular yields of a Public School, the Halkevleri provides additional Culture and costs less.

### Unique Units

#### Kuva-yi Milliye (Replaces: Great War Infantry)
This Unit replaces the Great War Infantry. It is weaker, but receives +1 Movement and a major combat bonus when near a Great General and when Attacking. May Upgrade for Free.

---

---

## UAE
**Leader**: (Leader information not available)

### Unique Ability: Yallah Habibi
Upon completing a National or Team Wonder, start a We Love The King Day and get +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture in the city where it is built. All Military Units gain 3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold per turn and +1 Experience on tiles with a Trading Route.

### Unique Buildings

#### Burj (Replaces: Opera House)
Cheaper Opera House replacement. Every non-Citadel Great Person Tile Improvement and Desert tile in the City yields +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture.

### Unique Units

#### Qasimi Raider (Replaces: Privateer)
Unique Unit for the U.A.E. Replaces the Privateer. +2 <img alt="Movement" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Movement.png" width="16" height="16" /> Movement and gains +100% <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold when pillaging enemy trade routes and Cities.

---

---

## Ukraine
**Leader**: Bohdan Khmelnytsky

### Unique Ability: Chumatskyi Shliah
Upon discovering Archery, cities receive +1 Food from Wheat, Maize, and Salt. +2 Gold from City Connections.

### Unique Buildings

#### Knyaz Court (Replaces: Market)
Unique Ukrainian market replacement. Provides +25% Gold, and an additional +2 Culture compared to a normal Market.

### Unique Units

#### Tachanka (Replaces: Gatling Gun)
Replaces the Gatling Gun. Considered a Mounted Ranged unit with 2 Range and 4 Movement, and gains a combat bonus against other mounted units. Loses all Movement upon entering Rough Terrain and has no defensive terrain benefits.

---

---

## Vatican
**Leader**: Urban II

### Unique Ability: The Sacred Levy
Whenever a player on your team expends Great People, receive some small yields in every city: +1 Science when a Scientist is expended, +1 Faith when a Prophet is expended, +1 Gold when a Merchant is expended, +1 Production when an Engineer is expended, +1 Culture when a Writer, Artist or Musician is used. These yields cap at the number of players on your team.

### Unique Building

#### St. Peter's Basilica (Replaces: Grand Temple)
Replaces the Grand Temple. Doubles religious pressure emanating from this City and provides a free Cathedral. Does not need to be founded in a holy city. The city must have built a Temple, but it does not require Temples in all cities.

### Unique Units

#### Swiss Guard (Replaces: Landsknecht)
Unlike the Landsknecht it replaces, does not require a policy and receives Medic, Medic II and Faith and Gold from kills.

---

---

## Venice
**Leader**: Enrico Dandolo

### Unique Ability: Serenissima
Cannot gain settlers nor annex cities. Double the normal number of trade routes available. A Merchant of Venice appears after researching Optics. May purchase in puppeted cities. Puppets do not produce less science, gold, and faith than normal. Conquistadors can only settle abroad.

### Unique Building

#### Tessitura (Replaces: Textile Mill)
Available at Currency, yields +10% Gold, and does not require textile tiles to be improved.

### Unique Units

#### Great Galleass (Replaces: Galleass)
The Great Galleass is the Galleass replacement, and only the Venetians may build it. Has a stronger ranged attack, is more resilient in battle, and is more costly than the base Galleass.

#### Venetian Merchant (Replaces: Merchant)
The Merchant of Venice is a unique Great Merchant replacement. Aside from the normal Great Merchant abilities, the Merchant of Venice can acquire a City-State outright, bringing it under Venetian control as a puppet. The Merchant of Venice is expended when used in this way.

---

---

## Vietnam
**Leader**: Trung Sisters

### Unique Ability: Tam Giáo
+2 Food and +1 Production from Marsh and +1 Faith from Jungle. All Units receive double Movement and a Combat bonus on Marsh and Jungle tiles.

### Unique Buildings

#### Vokhi (Replaces: Workshop)
In addition to the regular effects of a Workshop, provides +10% Production to all land military units, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Jungle, and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Marsh. Cheaper than a normal Workshop.

### Unique Units

#### Vietcong (Replaces: Infantry)
Unique Infantry replacement. Higher Combat Strength and a bonus against Aircraft.

---

---

## Wales
**Leader**: Owain Glyndwr

### Unique Ability: Rhyfelgyrch Gwyr Harlech
Sheep tiles yield +1 Food and +1 Gold.

### Unique Unit

#### Saethwyr (Replaces: Crossbowman)
The Saethwyr replaces the Crossbowmen. It can withstand attacks better and has a bonus when attacking units on a Hill. Ignores Terrain Difficulty when performing a ranged attack.

### Unique Building

#### Caer (Replaces: Castle)
Replaces the Castle. Provides stronger city defense and Great Work of Music capacity, with additional Culture and Tourism bonuses during Golden Ages.

---

---

## Zimbabwe
**Leader**: Nyatsimba Mutota

### Unique Ability: Great Zimbabwe
+25% Production towards buildings and military units in the Capital.

### Unique Building

#### Stone Mason (Replaces: Stone Works)
Unique building replacing the Stone Works. Provides no additional Happiness, but is cheaper to build and provides +2 Culture. Requires no nearby resources to be built.

### Unique Unit

#### Shona Warrior (Replaces: Warrior)
Replaces the Warrior. This unit is slightly stronger and may build farms and quarries.

---

---

## Zulu
**Leader**: Shaka

### Unique Ability: Iklwa
Roads can be constructed without The Wheel. City connected to the capital receive +1 Production and +1 Culture at The Wheel. Melee units cost 50% less maintenance. All units require 25% less experience to earn their next promotion.

### Unique Building

#### Ikanda (Replaces: Barracks)
Unique Zulu Barracks replacement. Grants unique promotions to pre-gunpowder melee units.

### Unique Unit

#### Impi (Replaces: Swordsman)
Replaces the Swordsman. Stronger melee combat.

---

---

## Notes

**Complete Civilization Documentation:**
- **Total Civilizations**: 107 fully documented

This documentation is now comprehensive and covers all playable civilizations in the GIT_SNOWVE mod. Each civilization includes leader names, unique abilities, and unique units/buildings where applicable.

**Data Source**: Extracted from CIV5Units.xml and CIV5Units_Mongol.xml files (109 civilization definitions processed).

**Last Updated**: March 2026 — Corrected against CIV5Units_Mongol.xml and CIV5Units.xml