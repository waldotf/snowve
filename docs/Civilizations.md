# Skirmish Mod - Civilizations

Every civilization you can play in the Skirmish Mod: its leader, unique ability, unique units, buildings and improvements, and its tier in the lobby's civ drafter.

**This page is generated** from the game's data (`Override/*.xml`) and the drafter's tier lists (`UI/StagingRoom/SkirmCivTiers.lua`) by `tools/gen_civ_docs.py`. Do not edit it by hand; run `python tools/gen_civ_docs.py` after changing a civ or a tier.

**Drafter tier** is the list the drafter draws the civ from: S strongest, then A, B, C, D and F. A civ that is in none of them can still be picked by hand, but the drafter never offers it.

**Unit stats** show the unique unit's values, with the unit it replaces in brackets where they differ. Costs are before game speed.

**162 civilizations** (S: 27, A: 34, B: 28, C: 31, D: 24, F: 18).

## Table of Contents

1. [Afghanistan](#afghanistan) (A)
2. [Akkad](#akkad) (C)
3. [Aksum](#aksum) (D)
4. [America](#america) (A)
5. [Anglican England](#anglican-england) (B)
6. [Arabia](#arabia) (B)
7. [Argentina](#argentina) (A)
8. [Armenia](#armenia) (D)
9. [Assassin's Creed](#assassins-creed) (B)
10. [Assyria](#assyria) (F)
11. [Atlantis](#atlantis) (S)
12. [Australia](#australia) (D)
13. [Austria](#austria) (F)
14. [Ayyubids](#ayyubids) (A)
15. [Aztecs](#aztecs) (B)
16. [Babylon](#babylon) (C)
17. [Bavaria](#bavaria) (D)
18. [Belgium](#belgium) (C)
19. [Bengal](#bengal) (A)
20. [Bingus Empire](#bingus-empire) (S)
21. [Blackfoot](#blackfoot) (F)
22. [Boers](#boers) (F)
23. [Bohemia](#bohemia) (C)
24. [Bolivia](#bolivia) (B)
25. [Brazil](#brazil) (C)
26. [Brunei](#brunei) (A)
27. [Buganda](#buganda) (D)
28. [Bulgaria](#bulgaria) (C)
29. [Burma](#burma) (S)
30. [Byzantium](#byzantium) (S)
31. [California](#california) (B)
32. [Call of Duty](#call-of-duty) (A)
33. [Canada](#canada) (F)
34. [Canada 2](#canada-2) (A)
35. [Carthage](#carthage) (B)
36. [Celts](#celts) (B)
37. [China](#china) (S)
38. [Christian Empire](#christian-empire) (A)
39. [Colombia](#colombia) (A)
40. [Commonwealth](#commonwealth) (S)
41. [Cuba](#cuba) (A)
42. [Denmark](#denmark) (A)
43. [Egypt](#egypt) (F)
44. [England](#england) (S)
45. [Ethiopia](#ethiopia) (D)
46. [Finland](#finland) (F)
47. [France](#france) (B)
48. [Franks](#franks) (C)
49. [Gauls](#gauls) (S)
50. [Georgia](#georgia) (A)
51. [Germany](#germany) (C)
52. [Golden Horde](#golden-horde) (C)
53. [Golden State](#golden-state) (S)
54. [Gondor](#gondor) (D)
55. [Goths](#goths) (S)
56. [Greece](#greece) (A)
57. [Greenland](#greenland) (D)
58. [Han](#han) (S)
59. [Hawai'i](#hawaii) (S)
60. [Hittites](#hittites) (D)
61. [Hormuz](#hormuz) (F)
62. [Hungary](#hungary) (B)
63. [Huns](#huns) (S)
64. [Iceland](#iceland) (F)
65. [Inca](#inca) (D)
66. [India](#india) (F)
67. [Indonesia](#indonesia) (F)
68. [Ireland](#ireland) (C)
69. [Iroquois](#iroquois) (B)
70. [Isengard](#isengard) (F)
71. [Israel](#israel) (F)
72. [Italy](#italy) (D)
73. [Japan](#japan) (D)
74. [Jerusalem](#jerusalem) (C)
75. [Khmer](#khmer) (C)
76. [Kongo](#kongo) (B)
77. [Korea](#korea) (A)
78. [Las Vegas](#las-vegas) (C)
79. [Latvia](#latvia) (A)
80. [Lithuania](#lithuania) (A)
81. [Livonian Order](#livonian-order) (S)
82. [Los Angeles](#los-angeles) (A)
83. [Macedonia](#macedonia) (S)
84. [Madagascar](#madagascar) (A)
85. [Mali](#mali) (C)
86. [Manchuria](#manchuria) (C)
87. [Maori](#maori) (A)
88. [Maurya](#maurya) (S)
89. [Maya](#maya) (C)
90. [Mexico](#mexico) (C)
91. [Minecraft](#minecraft) (S)
92. [Missouri](#missouri) (A)
93. [Moldova](#moldova) (C)
94. [Mongolia](#mongolia) (C)
95. [Moors](#moors) (C)
96. [Mordor](#mordor) (D)
97. [Morocco](#morocco) (C)
98. [Mughals](#mughals) (D)
99. [Mysore](#mysore) (F)
100. [Nabataea](#nabataea) (S)
101. [Nebraska](#nebraska) (A)
102. [Netherlands](#netherlands) (B)
103. [Nigeria](#nigeria) (S)
104. [Normandy](#normandy) (B)
105. [North Korea](#north-korea) (D)
106. [Norway](#norway) (B)
107. [Nubia](#nubia) (S)
108. [Oregon](#oregon) (B)
109. [Ottomans](#ottomans) (B)
110. [Palmyra](#palmyra) (D)
111. [Papal States](#papal-states) (S)
112. [Paraguay](#paraguay) (B)
113. [Persia](#persia) (B)
114. [Philippines](#philippines) (A)
115. [Pokemon](#pokemon) (A)
116. [Poland](#poland) (C)
117. [Polynesia](#polynesia) (A)
118. [Portugal](#portugal) (A)
119. [PRC](#prc) (B)
120. [Prussia](#prussia) (C)
121. [Qin](#qin) (B)
122. [Quebec](#quebec) (B)
123. [R'lyeh](#rlyeh) (C)
124. [Rashidun](#rashidun) (A)
125. [Romania](#romania) (C)
126. [Rome](#rome) (S)
127. [Russia](#russia) (S)
128. [Scotland](#scotland) (F)
129. [Shoshone](#shoshone) (D)
130. [Siam](#siam) (B)
131. [Sim City](#sim-city) (A)
132. [Sioux](#sioux) (A)
133. [Skyrim](#skyrim) (D)
134. [Songhai](#songhai) (B)
135. [Soviet Union](#soviet-union) (S)
136. [Spain](#spain) (C)
137. [Sparta](#sparta) (S)
138. [State Of Israel](#state-of-israel) (A)
139. [Sumeria](#sumeria) (D)
140. [Sweden](#sweden) (F)
141. [Switzerland](#switzerland) (C)
142. [Teutonic Order](#teutonic-order) (S)
143. [Texas](#texas) (A)
144. [The Empire](#the-empire) (D)
145. [The Ogre Kingdoms](#the-ogre-kingdoms) (F)
146. [Tibet](#tibet) (D)
147. [Tikal](#tikal) (A)
148. [Timurids](#timurids) (B)
149. [Tokugawa Shogunate](#tokugawa-shogunate) (C)
150. [Triumvirate](#triumvirate) (B)
151. [Turkey](#turkey) (F)
152. [Ukraine](#ukraine) (C)
153. [Umayyads](#umayyads) (C)
154. [United Kingdom](#united-kingdom) (D)
155. [Uruguay](#uruguay) (S)
156. [Vandals](#vandals) (D)
157. [Venice](#venice) (C)
158. [Wales](#wales) (A)
159. [Wallachia](#wallachia) (B)
160. [Washington](#washington) (D)
161. [Zimbabwe](#zimbabwe) (B)
162. [Zulus](#zulus) (A)

---

## Afghanistan

**Leader**: Ahmad Shah Durrani  
**Drafter tier**: A

### Unique Ability: Graveyard of Empires

+1 Production from Luxury Resources in cities which are at least 5 Citizen Population.

### Unique Unit

#### Jezailchi (replaces Cavalry)

*Combat Strength 28 (34), Ranged Strength 32, Moves 4, Cost 275, needs Military Science*

Performs a 2 range ranged attack instead of a melee attack.

### Unique Building

#### Divan (replaces Caravansary)

*Cost 90, needs Horseback Riding*

+1 Horse resource.

Allows Food to be moved from this city along trade routes inside your civilization.

---

## Akkad

**Leader**: Sargon  
**Drafter tier**: C

### Unique Ability: The Great Unification

Chops yield both Production and Food.

### Unique Unit

#### Laputtu (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 65, needs Bronze Working*

Replaces the Spearmen. Unique to Akkad. This unit gains an extra Movement.

### Unique Building

#### Akkadian Library (replaces Library)

*Cost 60 (75), needs Writing*

Replaces the Library. Unique to Akkad. Provides an additional +1 Science and does not require Gold maintenance. Costs 20% less Production to construct.

---

## Aksum

**Leader**: Ezana of Axum  
**Drafter tier**: D

### Unique Ability: Saint Elesbaan's Blessing

All your cities instantly follow your Religion upon founding one.

### Unique Building

#### King Ezana's Stele (replaces National Epic)

*Cost 150 (125), needs Drama and Poetry*

Unique National Wonder (only a specific civ may build one)

Unique to Aksum. The cost goes up the more cities there are in the empire. Must have built a Monument in all cities. Provides +4 Culture and +4 Faith in addition to its base yields. All Monuments in the empire provide an additional +1 Food, +1 Production, +1 Faith, and +1 Gold.

### Unique Improvement

#### Rock-Hewn

Can only be built on Hills or on Quarry resources. Provides extra Production and Faith.

---

## America

**Leader**: Washington  
**Drafter tier**: A

### Unique Ability: Manifest Destiny

All land military units have +1 sight. 50% discount when purchasing tiles.

### Unique Units

#### Pioneer (replaces Settler)

*Combat Strength 7, Moves 2, Cost 112 (119)*

Ignores terrain costs and has combat strength compared to a regular settler.

#### Minuteman (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

One of the first gunpowder units of the game. Only the Americans may build it. Replaces the Musketman. This Unit may move through rough ground as though it were flat, receives a bonus when fighting in rough terrain, and earns points toward a Golden Age when it defeats an enemy.

---

## Anglican England

**Leader**: Henry VIII  
**Drafter tier**: B

### Unique Ability: Book of Common Prayer

Great Writers give 50% more Culture when they write a Political Treatise, including Great Writers you are gifted.

### Unique Unit

#### Mark IV (replaces Landship)

*Combat Strength 65 (60), Moves 4, Cost 450, needs Combustion*

Unique Landship for Anglican England. Stronger than the Landship (65 Combat Strength instead of 60), and every tile costs it only 1 movement point, except that crossing a river still ends its move.

### Unique Building

#### Canterbury Cathedral (replaces Grand Temple)

*Cost 125, needs Philosophy*

Unique Grand Temple for Anglican England. Needs neither a religion nor Temples. When built, destroys all your Temples, and Temples can no longer be built or bought in your cities. +16 Faith, +4 Happiness and 2 Great Musician points. Costs 125 Production, plus 30 for each Temple in your empire (before game speed). Each city that lost a Temple, including Temples in cities you capture later, gets +3 Production and +3 Food.

---

## Arabia

**Leader**: Harun al-Rashid  
**Drafter tier**: B

### Unique Ability: Desert Caliphate

+1 Food from Desert Tiles. Your trade routes spread the home city's religion four times as effectively.

### Unique Unit

#### Camel Archer (replaces Knight)

*Combat Strength 13 (20), Ranged Strength 17, Moves 4, Cost 165 (150), needs Chivalry*

Fast Medieval ranged Unit, weak to Pikemen. Only the Arabians may build it. It is a ranged unit, unlike the Knight which it replaces.

### Unique Building

#### Bazaar (replaces Market)

*Cost 100, needs Currency*

Provides 1 extra copy of each improved luxury resource near this City. Each source of Oil and each Oasis provides +2 Gold. Trade routes other players make to a city with a Bazaar will generate an extra 1 Gold for the city owner and the trade route owner gains an additional 1 Gold for the trade route.

---

## Argentina

**Leader**: Eva Perón  
**Drafter tier**: A

### Unique Ability: Pride of the People

Build Pastures and Farms twice as fast.

### Unique Unit

#### Gaucho (replaces Knight)

*Combat Strength 20, Moves 5 (4), Cost 135 (150), needs Chivalry*

Unique Unit replacing the Knight. Has a massively increased flanking combat bonus (200%). It may also withdraw from melee combat (50%) and can build farms and pastures.

### Unique Building

#### Ocupada estable (replaces Stable)

*Cost 100, needs Horseback Riding*

+15% Production when building Mounted Units.

Each source of Horses Sheep and Cow Cattle worked by this City produce +1 Food and +1 Production.

Additionally provides +1 Food and +1 Production to Maize

City must have at least one of these resources improved

---

## Armenia

**Leader**: Artaxias I  
**Drafter tier**: D

### Unique Ability: Splendor of the Caucasus

+1 Food and +3 Production from Mountains.

### Unique Unit

#### Sparapet (replaces Horseman)

*Combat Strength 17 (12), Moves 4, Cost 115 (85), needs Horseback Riding*

Fast and powerful early game Mounted Unit. Weak to Spearmen.

### Unique Building

#### Darbas (replaces Observatory)

*Cost 175 (200), needs Education*

Replaces the Observatory. +3 Science and +2 Culture. +2 Science and +2 Culture on Mountain tiles. No Science from Tundra tiles.

---

## Assassin's Creed

**Leader**: Ezio Auditore  
**Drafter tier**: B

### Unique Ability: Behind Enemy Lines

From turn 10, every 5 turns you get spy vision of a random city of a civilization you are at war with, until your next turn.

### Unique Unit

#### Assassin (replaces Scout)

*Combat Strength 5, Moves 2, Cost 33 (26)*

33% more melee damage against Ancient and Classical Era units. Costs 33 Production.

### Unique Building

#### Stonemason's Temple (replaces Temple)

*Cost 100, needs Philosophy*

+3 Faith. Units trained here get +5% Combat Strength when starting their turn next to an Assassin.

---

## Assyria

**Leader**: Ashurbanipal  
**Drafter tier**: F

### Unique Ability: Siege Warfare

Siege units receive 1 extra Movement. Receive a free Great Writer after researching Philosophy.

### Unique Unit

#### Siege Tower (replaces Catapult)

*Combat Strength 11 (7), Moves 2, Cost 80, needs Mathematics*

Powerful melee siege unit which grants a city attack bonus to nearby units when next to an enemy city. May only be built by the Assyrians.

### Unique Building

#### Royal Library (replaces Library)

*Cost 75, needs Writing*

Unique Assyrian Library replacement. +1 Science for every 2 Citizens in this City. Also has a slot for a Great Work of Writing which, when filled, gives 15 extra XP to trained Units.

---

## Atlantis

**Leader**: Amphitrite  
**Drafter tier**: S

### Unique Ability: City of Riches

Internal Trade Routes provide +1 Culture. River tiles provide +1 Gold after researching Civil Service.

### Unique Units

#### River Guardian (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 65, needs Bronze Working*

Ancient Era Unit which specializes in defeating Mounted Units. Only Atlantis may build it. This Unit moves faster, moves at double speed through Marsh, fights better on River tiles and has no penalty when attacking across a river or from the sea, unlike the Spearman which it replaces. Crossing a river does not end its movement.

#### Atlantean Cargo Ship (replaces Caravan)

*Moves 1, Cost 80, needs Animal Husbandry*

Internal land Food and Production routes yield as much as a Cargo Ship's.

---

## Australia

**Leader**: Edmund Barton  
**Drafter tier**: D

### Unique Ability: Dreamtime

+5 Faith from Natural Wonders.

### Unique Unit

#### Ngangkari (replaces Worker)

*Moves 3 (2), Cost 59*

Improves Food Production and Gold by constructing Improvements on map tiles outside of Cities.

### Unique Building

#### Convict Penitentiary (replaces Caravansary)

*Cost 120 (90), needs Machinery*

Reduces enemy spy stealing rate by 25%.

---

## Austria

**Leader**: Maria Theresa  
**Drafter tier**: F

### Unique Ability: Austrian Classics

+1 Culture from Culture buildings.

### Unique Unit

#### Hussar (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 275, needs Military Science*

A fast Mounted Unit used for scouting and hit-and-run attacks. Especially deadly with flank attacks. Only the Austrians may build it.

### Unique Building

#### Coffee House (replaces Windmill)

*Cost 175 (200), needs Printing Press*

+25% Great People generation in this City.

---

## Ayyubids

**Leader**: Saladin  
**Drafter tier**: A

### Unique Ability: Justice of Saladin

Receive a free Burial Tomb in each City you conquer. Workers construct improvements +25% faster.

### Unique Unit

#### Mamluk (replaces Knight)

*Combat Strength 20, Moves 4, Cost 150, needs Chivalry*

Powerful Medieval Mounted Unit, weak to Pikemen.

### Unique Building

#### Madrasah (replaces University)

*Cost 160 (190), needs Theology*

+1 Faith from Flood Plains, +2 Faith from Oasis tiles, and +2 Science from Jungle tiles worked by this City.

City must have a Temple.

---

## Aztecs

**Leader**: Montezuma  
**Drafter tier**: B

### Unique Ability: Sacrificial Captives

Gains Culture for the empire from each enemy unit killed.

### Unique Unit

#### Jaguar (replaces Warrior)

*Combat Strength 8, Moves 2, Cost 40*

Fairly weak early-game military Unit. Only the Aztecs may build it. This Unit fights more effectively in Jungle and heals damage when it kills an enemy Unit, unlike the Warrior which it replaces.

### Unique Building

#### Floating Gardens (replaces Water Mill)

*Cost 75, needs The Wheel*

+10% Food. Each worked Lake tile provides +2 Food.

City must be built next to a River or Lake.

---

## Babylon

**Leader**: Nebuchadnezzar II  
**Drafter tier**: C

### Unique Ability: Ingenuity

Earn Great Scientists 30% faster. Receive a free Great Scientist at Philosophy.

### Unique Unit

#### Bowman (replaces Composite Bowman)

*Combat Strength 6 (7), Ranged Strength 10 (11), Moves 2, Cost 80, needs Construction*

this Babylonian Unique Unit replaces the Composite Bowman. The Bowman is a bit weaker than the Composite Bowman it replaces, but has an extra range which IS NOT retained on upgrade.

### Unique Building

#### Walls of Babylon (replaces Walls)

*Cost 65 (75), needs Masonry*

Replaces Walls. Costs 65 instead of 75 Production. +10 Combat Strength Defense and +60 HP (Walls: +5 and +50).

---

## Bavaria

**Leader**: Ludwig II  
**Drafter tier**: D

### Unique Ability: The Swan King

+4 Culture from Mountains. Receieve a Culture boost equal to 25% of the production cost of a wonder upon its completion.

### Unique Unit

#### Hartschier (replaces Lancer)

*Combat Strength 26, Moves 2 (4), Cost 160 (210), needs Metallurgy*

The Hartachier is the unique Lancer replacement for Bavaria. This unit does not operate like the standard Lancer. It is an unmounted anti-mounted unit like the Pikeman.

### Unique Improvement

#### Schloss

---

## Belgium

**Leader**: Leopold II  
**Drafter tier**: C

### Unique Ability: Colonialist Riches

+1 Production from Plantations. +1 Gold from Strategic Resources.

### Unique Unit

#### Force Publique (replaces Rifleman)

*Combat Strength 36 (33), Moves 2, Cost 245, needs Rifling*

An infantry unit that specializes fighting in rough terrain and against wounded units. Only the Belgians can build it.

### Unique Building

#### Stade (replaces Zoo)

*Cost 175 (200), needs Physics*

Replaces the Zoo. +2 Food and +3 Gold, no Gold maintenance. It cannot provide more Happiness than there are Citizens in a city. Does not need a Colosseum in the city.

---

## Bengal

**Leader**: The All Seeing Elephant  
**Drafter tier**: A

### Unique Ability: Paradise of Nations

All newly founded cities spawn a Ivory tile on the city plot. Has vision of all enemy Trebuchets.

### Unique Units

#### BIGGER ELEPHANT (replaces Knight)

*Combat Strength 20, Moves 4, Cost 120 (150), needs Chivalry*

Knight replacement available to Bengal. 20% cheaper to build. +100% Combat Strength when attacking Trebuchets

#### BIG ELEPHANT XBOW (replaces Crossbowman)

*Combat Strength 13, Ranged Strength 18, Moves 2, Cost 150 (135), needs Machinery*

Crossbowman replacement available to Bengal. Costs more Production to train. Performs a preliminary ranged attack when attacking a unit. +100% Combat Strength when attacking Trebuchets

#### OMEGA ELEPHANT (replaces Cavalry)

*Combat Strength 36 (34), Moves 3 (4), Cost 275, needs Military Science*

Cavalry replacement available to Bengal. Has 1 less Movement, but +2 Combat Strength. +100% Combat Strength when attacking Trebuchets

---

## Bingus Empire

**Leader**: Bingus  
**Drafter tier**: S

### Unique Ability: Bingus

+1 Happiness from cities on rivers

### Unique Unit

#### Bingus Worker (replaces Worker)

*Moves 2, Cost 44 (59)*

Builds Improvements. Only Bingus may build it. This Unit is cheaper and has no Gold maintenance, unlike the Worker, which it replaces.

### Unique Building

#### Bingus Colosseum (replaces Colosseum)

*Cost 75 (100), needs Construction*

Unique Bingus Colosseum replacement. +2 Production and +1 Food while the City has no Granary.

---

## Blackfoot

**Leader**: Crowfoot  
**Drafter tier**: F

### Unique Ability: To Speak For The Children

Spreading religion to cities reduces Citizen Population by 2, cities with religion generate 25% more Gold and Culture.

### Unique Unit

#### Tree Hugger (replaces Worker)

*Moves 2, Cost 59*

May plant Forests. Constructs Lumbermills and Camps twice as fast.

### Unique Building

#### Tribal Council (replaces National Epic)

*Cost 100 (125), needs Pottery*

National Epic replacement for the Blackfoot Civilization. The Tribal Council is available at Pottery and costs significantly less Production. Instead of increasing Great person generation, it provides +1 Faith and Culture to Forest tiles in the city in which it is built.

---

## Boers

**Leader**: Stephanus Johannes Paulus Kruger  
**Drafter tier**: F

### Unique Ability: The Great Trek

+1 Food from non-freshwater farms.

### Unique Unit

#### Voortrekker (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 245, needs Rifling*

Basic Infantry Unit of the Modern Era.

### Unique Building

#### Staatsmuseum (replaces Opera House)

*Cost 150 (175), needs Guilds*

Replaces the Opera House. +2 Production and 1 Musician specialist slot. Does not need an Amphitheater in the city.

---

## Bohemia

**Leader**: Vaclav II  
**Drafter tier**: C

### Unique Ability: The Hussite Wars

Choose a Reformation belief upon enhancing a religion.

### Unique Unit

#### Tabor (replaces Great General)

*Moves 4*

Unique Great General replacement for Bohemia. The Tabor grants the Logistics promotion to all units it finishes the turn under, mounted ranged units included, for that turn only. The Tabor does not have the ability to construct citadels.

### Unique Building

#### Crystal Forge (replaces Workshop)

*Cost 122, needs Metal Casting*

Spawns a Glass resource, if available, on an unimproved tile within 2 tiles of the city.

Allows Food and Production to be moved from this city along trade routes inside your civilization.

---

## Bolivia

**Leader**: Manuel Belzu  
**Drafter tier**: B

### Unique Ability: Revolución Nacional

Expending a Great Artist improves the yield of Mines with +1 Production and expending a Great Writer improves them with +1 Food instead.

### Unique Units

#### Colorado (replaces Anti-Tank Rifle)

*Combat Strength 35 (30), Moves 2, Cost 350, needs Dynamite*

Unique Anti-Tank Rifle replacement for Bolivia. This unit is unlocked at Dynamite technology and gains +2 Combat Strength for every 5 Happiness the Empire has.

#### Comparsa Folklórica (replaces Great Musician)

*Moves 4*

Unique unit for Bolivia. This unit may be used to Either start a Golden age, to generate culture in addition to the usual abilities of the Great Musician that it replaces.

---

## Brazil

**Leader**: Pedro II  
**Drafter tier**: C

### Unique Ability: Carnival

+100% Tourism and +100% Great Artist, Writer, and Musician rates during a Golden Age.

### Unique Unit

#### Pracinha (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 245, needs Rifling*

Modern Era infantry unit that earns points toward a Golden Age when it defeats an enemy and has a combat bonus outside of friendly territory. May only be built by Brazil.

### Unique Improvement

#### Brazilwood Camp

can only be built on a Jungle and Forest tiles. May be constructed on resources and does improve them (i.e. A Brazilwood Camp on a Silk forest tile grants a Silk). +1 Production at Steel; +1 Gold at Metal Casting and Guilds; +1 Culture at Acoustics.

---

## Brunei

**Leader**: Bolkiah  
**Drafter tier**: A

### Unique Ability: Austronesian Thalassocracy

+2 Production from Lakes. Starts with 1 Nelayan.

### Unique Unit

#### Nelayan (replaces Warrior)

*Combat Strength 9 (8), Moves 2, Cost 40*

Brunei unique Warrior replacement. Gain 100% of a defeated enemy's Combat Strength as Gold. May construct Ayers.

### Unique Improvement

#### Kampong Ayer

The Kampong Ayer is a unique Improvement for the Bruneian Civilization. It provides a lot of Food, but may only be constructed along rivers. +1 Faith when built adjacent to a city. +1 Food at Civil Service. +1 Gold at Printing Press. +1 Culture from the Ethics policy.

---

## Buganda

**Leader**: Kabaka Muteesa I  
**Drafter tier**: D

### Unique Ability: War Canoes

Embarked units gain +1 Movement.

### Unique Unit

#### Abambowa (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

Musketman replacement. No penalty for attacking across rivers or from water. +100% embarked defense. Heals up to 40 HP when pillaging improvements outside friendly team territory.

### Unique Improvement

#### Kabaka's Lake

+2 Food and +1 Gold. Build on flat land in friendly team territory by the coast, a river or fresh water. Cannot be built next to another Kabaka's Lake.

---

## Bulgaria

**Leader**: Asparukh Khan  
**Drafter tier**: C

### Unique Ability: Cyrillic Script

Receive +3 Science from Writer Specialists. +1 Culture from Libraries, +2 Culture from Universities and Observatories, +3 Culture from Public Schools, and +4 Culture from Research Labs.

### Unique Unit

#### Konnitsa (replaces Knight)

*Combat Strength 20, Moves 4, Cost 150, needs Chivalry*

Powerful Medieval Mounted Unit, weak to Pikemen.

### Unique Building

#### Khambar (replaces Granary)

*Cost 55 (60), needs Pottery*

Each source of Wheat, Bananas, Deer, and Bison worked by this City produce +1 Food. Each source of Cow Cattle and Wheat worked by this City produce +1 Gold.

Allows Food to be moved from this city along trade routes inside your civilization.

---

## Burma

**Leader**: Anawrahta  
**Drafter tier**: S

### Unique Ability: Pyu City States

+1 Happiness from Cities.

### Unique Unit

#### Akyat Cannon (replaces Cannon)

*Combat Strength 14, Ranged Strength 20 (22), Moves 2, Cost 210, needs Chemistry*

Powerful Renaissance Era Siege Unit. Must set up prior to firing.

### Unique Building

#### Kyawwat (replaces Stone Works)

*Cost 75, needs Calendar*

Each source of Marble, Stone, Salt and Iron worked by this city provides +1 Production.

---

## Byzantium

**Leader**: Theodora  
**Drafter tier**: S

### Unique Ability: Patriarchate of Constantinople

Choose one more Belief than normal when you found a Religion.

### Unique Unit

#### Cataphract (replaces Horseman)

*Combat Strength 14 (12), Moves 3 (4), Cost 85, needs Horseback Riding*

Fast and powerful early game Mounted Unit. Weak to Spearmen. Only the Byzantines may build it. This Unit has a higher Combat Strength, defends better, and attacks cities more effectively than the Horseman which it replaces.

### Unique Building

#### Hippodrome (replaces Amphitheater)

*Cost 75, needs Mathematics*

Replaces the Amphitheater. +2 Faith. Does not need a Monument in the city.

---

## California

**Leader**: William B. Ide  
**Drafter tier**: B

### Unique Ability: Eureka

Expand to Mining resources within 2 tiles when a city is founded.

### Unique Units

#### 49er (replaces Worker)

*Moves 2, Cost 59*

Constructs Mines twice as fast. Constructing a Mine on a resource tile yields 5 Gold.

#### California 100 (replaces Mechanized Infantry)

*Combat Strength 45 (90), Moves 5 (3)*

Mounted Unit capable of fighting toe-to-toe with contemporary infantry units.

---

## Call of Duty

**Leader**: Captain Price  
**Drafter tier**: A

### Unique Ability: Tactical Insertion

Gunpowder units have +50% Combat Strength, but are removed 10 turns after they were created; upgrading does not restart the count. After 25 enemy units killed in combat in a row without losing a unit in combat, a Nuclear Missile appears in the Capital.

### Unique Unit

#### 360 No-scoper (replaces Crossbowman)

*Combat Strength 13, Ranged Strength 18, Moves 2, Cost 135, needs Machinery*

Ranged unit of the Medieval Era. Only Call of Duty may build it. Unlike the Crossbowman, which it replaces, it has +10% Combat Strength against ranged units.

### Unique Building

#### COD Lobby (replaces Monument)

*Cost 40*

Unique Call of Duty Monument replacement. +1 Food and +1 Production.

---

## Canada

**Leader**: Rob Ford  
**Drafter tier**: F

### Unique Ability: Canadian Fur Trade

+1 Food and +1 Gold from Camps. +3 Culture from Lakes.

### Unique Unit

#### Combat Engineer (replaces Rifleman)

*Combat Strength 33, Moves 3 (2), Cost 245, needs Rifling*

May construct, remove, and repair roads and forts.

### Unique Building

#### Hudson Bay Company (replaces East India Company)

*Cost 125, needs Guilds*

Canadian replacement for East India Company. In addition to its regular effects, Hudson Bay Company provides +4 Happiness and +1 Gold from river tiles. Trade routes other players make to a city with an Hudson Bay Company will generate an extra 4 Gold for the city owner and the trade route owner gains an additional 2 Gold for the trade route.

---

## Canada 2

**Leader**: Justin Trudeau  
**Drafter tier**: A

### Unique Ability: Canuck Fightin' Spirit

Units receive an additional +10% Combat Strength per turn from fortifying, maxing out at +20% Combat Strength.

### Unique Unit

#### Drunk Sapper (replaces Musketman)

*Combat Strength 29 (24), Moves 2, Cost 170, needs Gunpowder*

Unique Musketman available to the Canada 2. Has a much greater Combat Strength, but suffers a -1 Movement penalty.

### Unique Building

#### Fort Izawa (replaces Walls)

*Cost 75, needs Masonry*

Unique Walls available to The Canadian Dominion. Fort Izawa provides many base yields at the cost of -1 Happiness.

---

## Carthage

**Leader**: Dido  
**Drafter tier**: B

### Unique Ability: Pheonician Heritage

Units may cross mountains, taking 25 HP damage if they end a turn on a mountain.

### Unique Unit

#### African Forest Elephant (replaces Horseman)

*Combat Strength 14 (12), Moves 3 (4), Cost 95 (85), needs Horseback Riding*

Powerful early game Mounted Unit. Weak to Spearmen. Only the Carthaginians may build it. This Unit has a higher Combat Strength than the Horseman which it replaces and strikes fear into nearby enemy units. Helps produce Great Generals more quickly.

### Unique Building

#### Cothon (replaces Water Mill)

*Cost 60 (75), needs The Wheel*

Only the Carthaginians may built it. May be built on all freshwater, including lakes. Compared to the Watermill it costs less Production, costs no Gold maintenance, and Provides +1 Culture.

---

## Celts

**Leader**: Boudicca  
**Drafter tier**: B

### Unique Ability: Druidic Lore

+1 Faith per city with an adjacent Forest/Jungle, +2 Faith in Cities with 3 or more adjacent Forest/Jungle tiles.

### Unique Unit

#### Pictish Warrior (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 65, needs Bronze Working*

Only the Celts may build this unit. Can pillage enemy improvements at no additional movement cost. Earns 100% of opponents' strength as Faith for kills.

### Unique Building

#### Silversmith (replaces Mint)

*Cost 85 (100), needs Currency*

Replaces the Mint. Provides additional yields and does not require any improved resources nearby. Each source of Gold, Silver, and Copper worked by this City produces +2 Gold.

---

## China

**Leader**: Wu Zetian  
**Drafter tier**: S

### Unique Ability: Imperial Mandate

+1 Production for cities on river.

### Unique Unit

#### Chu-Ko-Nu (replaces Crossbowman)

*Combat Strength 12 (13), Ranged Strength 14 (18), Moves 2, Cost 155 (135), needs Machinery*

Medieval ranged infantry Unit. Only the Chinese may build it. This Unit may fire twice in one turn, unlike the Crossbowman which it replaces.

### Unique Building

#### Paper Maker (replaces Library)

*Cost 75, needs Writing*

+1 Science for every 2 Citizens in this City. +2 Gold.

---

## Christian Empire

**Leader**: Jesus  
**Drafter tier**: A

### Unique Ability: Resurrection

When an enemy kills one of your combat units, 10% chance it returns in your original Capital with 10 HP, its experience and its promotions.

### Unique Unit

#### The Pope (replaces Great Prophet)

*Moves 4*

Great Prophet replacement. Costs 10% more Faith. +1 Happiness each time one is born. Spreads religion once and is not consumed. Can still build a Holy Site.

### Unique Building

#### Communion (replaces Temple)

*Cost 100, needs Philosophy*

+3 Faith. 3 Gold maintenance. By the icon of the city's majority religion: +3 Food for Catholicism, +2 Production for Protestantism, +4 Gold for Judaism, +2 Science for Islam. Requires a Shrine.

---

## Colombia

**Leader**: Simón Bolívar  
**Drafter tier**: A

### Unique Ability: Independence of the People

+1 Food and +1 Gold from Lumbermills. This bonus is increased by an additional +1 Science upon the discovery of Chemistry.

### Unique Unit

#### Llanero (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 275, needs Military Science*

Unique Unit for Colombia. Receives Defensive Terrain combat bonuses and may fortify.

### Unique Building

#### Cacicazgo (replaces Granary)

*Cost 66 (60), needs Pottery*

Replaces the Granary. In addition to the usual effects, this building yields +1 Production, +1 Gold and allows the sending of Production Trade Routes. It is slightly more expensive.

---

## Commonwealth

**Leader**: Sigismund II  
**Drafter tier**: S

### Unique Ability: Noble Republic

All Newly Founded Cities spawn a Horse Tile on the city plot.

### Unique Unit

#### Winged Hussar (replaces Lancer)

*Combat Strength 26, Moves 5 (4), Cost 210, needs Metallurgy*

Heavy Mounted Unit specialized in defeating enemy mounted units. This unit is faster and more powerful than the Lancer, which it replaces. Forces defenders to retreat when it inflicts more damage than it receives. May only be built by the Polish.

### Unique Building

#### Estate (replaces Market)

*Cost 100, needs Currency*

Each source of Horses Sheep and Cow Cattle worked by this City produce +1 Gold. +1 Happiness Local Happiness for each different type of these resources improved and worked by the city.

---

## Cuba

**Leader**: Fidel Castro  
**Drafter tier**: A

### Unique Ability: ¡Viva la Revolución!

For every other Civilization you have met, receive +1 Culture for every 5 Culture their Capital generates each turn.

### Unique Unit

#### Guerrillero (replaces Rifleman)

*Combat Strength 30 (33), Moves 3 (2), Cost 200 (245), needs Military Science*

Unique unit for Cuba. Available at Military Science, it is weaker but significantly cheaper and gains +1 movement over the the Rifleman it replaces.

### Unique Building

#### Dance Hall (replaces Amphitheater)

*Cost 75, needs Drama and Poetry*

Unique building for Cuba. Replaces the Amphitheater. It is Cheaper. When a Great Work of Writing slot is filled, this building yields an additional +1 Happiness, +4 Culture and +15% Production Military Production.

---

## Denmark

**Leader**: Harald Bluetooth  
**Drafter tier**: A

### Unique Ability: Nordic Saga

+1 Production on tiles which yield at least 4 base Production.

### Unique Unit

#### Berserker (replaces Longswordsman)

*Combat Strength 21, Moves 2, Cost 135, needs Metal Casting*

Strong, front-line land Unit of the Medieval Era that specializes in attacks from the sea. Only Denmark may build it. Replaces the Longswordsman, but is available earlier.

### Unique Building

#### Runic Altar (replaces Shrine)

*Cost 40, needs Pottery*

Gains an additional +1 Production after the Metal Casting technology has been researched.

---

## Egypt

**Leader**: Ramesses II  
**Drafter tier**: F

### Unique Ability: Monument Builders of the Nile River

+20% Production towards Wonder construction.

### Unique Unit

#### War Chariot (replaces Chariot Archer)

*Combat Strength 6, Ranged Strength 10, Moves 5 (4), Cost 65, needs The Wheel*

A fast Ranged Unit. Only the Egyptians may build it. This Unit does not require Horses to be built, unlike the Chariot Archer which it replaces.

### Unique Building

#### Burial Tomb (replaces Temple)

*Cost 100, needs Philosophy*

Requires no Gold maintenance.

Should this city be captured, the amount of Gold plundered by the enemy is doubled.

---

## England

**Leader**: Elizabeth  
**Drafter tier**: S

### Unique Ability: Pax Britannica

Civilian units receive +1 Movement.

### Unique Unit

#### Longbowman (replaces Crossbowman)

*Combat Strength 11 (13), Ranged Strength 16 (18), Moves 2, Cost 135, needs Machinery*

Medieval ranged infantry Unit. Only the English may build it. This Unit is much weaker, but has 1 additional range compared to the Crossbowman, which it replaces.

### Unique Building

#### Steam Mill (replaces Factory)

*Cost 250 (330), needs Economics*

In addition to the effects of a Factory, the Steam Mill is cheaper and provides +1 Production for every 4 Citizen Population.

---

## Ethiopia

**Leader**: Haile Selassie  
**Drafter tier**: D

### Unique Ability: Spirit of Adwa

Military units receive a 20% Combat Strength bonus when Ethiopia has the least military strength on their team.

### Unique Unit

#### Mehal Sefari (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 245, needs Dynamite*

Strong, front-line land Unit that specializes in fighting in rough terrain and defending near the Ethiopian capital. Only the Ethiopians may build it.

### Unique Building

#### Stele (replaces Monument)

*Cost 40*

The Stele is an Ancient-era building unique to Ethiopia, replacing the Monument. It increases the Culture and Faith of a city, speeding the growth of the city's territory and the civilization's acquisition of Social Policies and Religions.

---

## Finland

**Leader**: Mannerheim  
**Drafter tier**: F

### Unique Ability: Finnish Mobility

All Melee and Mounted Units have a 50% increased flanking bonus. +1 Culture from unimproved forest tiles.

### Unique Unit

#### Sissi (replaces Crossbowman)

*Combat Strength 13, Ranged Strength 17 (18), Moves 2, Cost 135, needs Machinery*

A Finnish Crossbowman replacement that ignores terrain cost and may pillage with no movement penalty.

### Unique Building

#### Sauna (replaces Shrine)

*Cost 40, needs Pottery*

Finnish unique building replacing the Shrine. The Sauna gives 2 Culture for every Lake tile worked by the city. Land units built in a city with Sauna heal +10 HP per turn within own borders. Costs no Gold Maintenance.

---

## France

**Leader**: Napoleon  
**Drafter tier**: B

### Unique Ability: City of Light

Receive a free Artist at Guilds. +2 Culture in the Capital.

### Unique Unit

#### Musketeer (replaces Musketman)

*Combat Strength 28 (24), Moves 2, Cost 170, needs Gunpowder*

One of the first gunpowder units of the game. Only the French may build it. This Unit has a higher Combat Strength than the Musketman, which it replaces.

### Unique Improvement

#### Chateau

A Chateau must be built adjacent to a Luxury resource. It may not be adjacent to another Chateau. It provides a 30% Combat Strength Defense modifier. Must be built by the French.

---

## Franks

**Leader**: Charlemagne  
**Drafter tier**: C

### Unique Ability: Holy Roman Empire

+1 Faith from Farms. Frankish Units receive +25% additional movement when traveling along friendly and neutral Roads and Railroads.

### Unique Unit

#### Seaxman (replaces Longswordsman)

*Combat Strength 21, Moves 2, Cost 135, needs Chivalry*

Strong, front-line land Unit, which can only be built by the Franks. This Unit has a higher Combat Strength than the Swordsman, which it replaces. It starts with the Amphibious promotion.

### Unique Building

#### Mead Hall (replaces Colosseum)

*Cost 90 (100), needs Construction*

The Colosseum increases a civilization's Happiness. It cannot provide more Happiness than there are Citizens in a city.

---

## Gauls

**Leader**: Vercingetorix  
**Drafter tier**: S

### Unique Ability: Oppidum of Bibracte

Receive a Murus Gallicus in the Capital.

### Unique Unit

#### Noble Swordsman (replaces Longswordsman)

*Combat Strength 20 (21), Moves 2, Cost 135, needs Steel*

Strong, front-line land unit of the Classical Era. Only the Gauls may build it. This unit is slightly weaker than the longswordsmen which it replaces, but receives a major bonus when fighting on Forest and when attacking. It is also cheaper.

### Unique Building

#### Murus Gallicus (replaces Walls)

*Cost 66 (75), needs Masonry*

Murus Gallicus increases city's Defense Strength and Hit Points, making the city more difficult to capture. Besides providing extra Production the Murus Gallicus is stronger and cheaper than normal Walls which it replaces.

+1 Production after Metal Casting is researched.

---

## Georgia

**Leader**: Tamar  
**Drafter tier**: A

### Unique Ability: Ecclesiastical Architecture

Buildings unlocked by religious beliefs (with the exception of Art Houses) can only be built using Production (cost equal to half of the otherwise required Faith); these buildings provide +1 Production.

### Unique Unit

#### Khevsur (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 80, needs Guilds*

Unique Unit for Georgia. Available at Guilds (instead of Iron Working). Receives a significant Combat Bonus during Golden Ages and also ignores terrain movement penalties as a Scout may.

### Unique Building

#### Tsikhe (replaces Walls)

*Cost 75, needs Masonry*

Unique building for Georgia. In addition to the typical defensive perks, provides +1 Culture from Strategic Resource tiles. Units trained in Cities with a Tsikhe will generate points towards the next Golden Age equal to the strength of defeated foes.

---

## Germany

**Leader**: Bismarck  
**Drafter tier**: C

### Unique Ability: Wirtschaftswunder

Stoneworks, Workshops, Windmills, Factories, and Forges may be constructed in any city regardless of that building's requirements. These buildings grant a burst of Culture when completed equal to a eighth of their Production cost.

### Unique Unit

#### Jaeger (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

Begins with Scouting 1, Survivalism 1, and +20% Combat Strength when defending

### Unique Buildings

#### Hanse (replaces Bank)

*Cost 200, needs Banking*

Unique German Bank replacement. Trade routes other players make to a city with a Hanse will generate an extra 2 Gold for the city owner and the trade route owner gains an additional 2 Gold for the trade route.

#### Stone Works (replaces Stone Works)

*Cost 75, needs Calendar*

Each source of Marble, Stone and Obsidian worked by this City produces +1 Production.

Unlike the Stone Works, it needs none of these resources near the City.

#### Forge (replaces Forge)

*Cost 122, needs Metal Casting*

+1 Iron resource.

+15% Production when building Land Units.

Each source of Iron, Coal and Aluminum worked by this City produces +1 Production.

Unlike the Forge, it needs no Iron near the City.

---

## Golden Horde

**Leader**: Batu Khan  
**Drafter tier**: C

### Unique Ability: Ulus of jochi

+1 Gold from Pastures. Mounted Melee units heal +10 HP whenever it kills a unit

### Unique Unit

#### Ulan (replaces Pikeman)

*Combat Strength 17 (16), Moves 4 (2), Cost 125 (110), needs Civil Service*

Is a mounted unit with 4 Movement, unlike the Pikeman it replaces. Has no defensive bonuses but no penalties against cities and can move after attacking.

### Unique Building

#### Jarliq (replaces Monument)

*Cost 40, needs Animal Husbandry*

The Monument increases the Culture of a city, speeding the growth of the city's territory and the civilization's acquisition of Social Policies.

---

## Golden State

**Leader**: Jerry Brown  
**Drafter tier**: S

### Unique Ability: Gold Rush

Each time the Capital grows, gain Golden Age points equal to the square of its population (100 when it grows to 10). The Capital receives an additional 10% Food carryover during Golden Ages. +2 Production from Breweries, Censer Makers, Mints, Grocers, Textile Mills and Gemcutters. Starts the game with a Pioneer instead of a Settler.

### Unique Buildings

#### Silicon Valley (replaces National Epic)

*Cost 125, needs Drama and Poetry*

Unique building for the Golden State. Replaces the National Epic, but has no Great Work of Writing slot.

+25% Great People generation, +4 Gold and +10% Gold in this City. Gain an additional trade route slot. Trade routes other players make to this City generate an extra 4 Gold for the city owner and the trade route owner gains an additional 2 Gold.

At Economics: +20% Science and +20% Production in this City. At Computers: another +30% of each.

Must have built a Monument in all Cities. The cost goes up the more cities there are in the empire.

#### Hollywood (replaces Hermitage)

*Cost 125, needs Guilds*

National Wonder (each player may build one)

Unique building for the Golden State. Replaces the Hermitage. +50% Culture in this City. Has 1 slot for an Artist specialist.

Must have built an Amphitheater in all Cities. Unlike the Hermitage, the cost does not go up with the number of cities.

---

## Gondor

**Leader**: Aragorn  
**Drafter tier**: D

### Unique Ability: Númenórean Builders

Workers build improvements 25% faster. +50% Production towards Walls and Castles.

### Unique Units

#### Citadel Guard (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 100 (110), needs Civil Service*

Replaces the Pikeman. Costs 100 Production. +30% Combat Strength in or near the Capital. The bonus falls by 3 percentage points per tile from the Capital.

#### Ithilien Ranger (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 11, Moves 2, Cost 80, needs Construction*

Replaces the Composite Bowman. +1 Sight. Double movement in Forest and Jungle.

---

## Goths

**Leader**: Alaric I  
**Drafter tier**: S

### Unique Ability: Drauhtinon

Melee and Gunpowder Receive +1 Movement.

### Unique Unit

#### Gadrauht (replaces Longswordsman)

*Combat Strength 22 (21), Moves 2, Cost 120 (135), needs Steel*

Strong, front-line land Unit, which can only be built by the Goths is cheaper than a normal longsword. May use enemy roads.

### Unique Improvement

#### Harjis

---

## Greece

**Leader**: Pericles  
**Drafter tier**: A

### Unique Ability: 12 Olympian Gods

+1 Faith and +1 Culture from strategic resources.

### Unique Unit

#### Hoplite (replaces Spearman)

*Combat Strength 13 (11), Moves 2, Cost 65, needs Bronze Working*

Ancient Era Unit which specializes in defeating Mounted Units. Only the Greeks may build it. This Unit has a higher Combat Strength than the Spearman which it replaces.

### Unique Building

#### Odeon (replaces Amphitheater)

*Cost 75, needs Drama and Poetry*

Replaces the Amphitheater. Gives additional Culture and +1 Great People Writer slot.

City must have a monument.

---

## Greenland

**Leader**: Hans Egede  
**Drafter tier**: D

### Unique Ability: I am the Walrus

+1 Production from Tundra. +5% Combat Strength in Tundra.

### Unique Unit

#### Walrus Rider (replaces Horseman)

*Combat Strength 14 (12), Moves 3 (4), Cost 85, needs Metal Casting*

Fast and powerful early game Mounted Unit. Weak to Spearmen.

### Unique Improvement

#### Polar Bear Free Zone

---

## Han

**Leader**: Liu Bang  
**Drafter tier**: S

### Unique Ability: Silk Road

+1 Food and +1 Gold for every land connection to another city (including other players' cities), up to 3. A city doesn't count if a shortest road to it passes through or next to another city. Once Railroad is discovered, this is replaced by +1 Production for every connection to another city that is railroad all the way, up to 3.

+10 Culture, +10 Gold and +10 Faith for each enemy unit killed in or next to Han territory.

### Unique Unit

#### Zhuge Nu (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 11, Moves 2, Cost 56 (80), needs Construction*

Unique Composite Bowman for the Han. 30% cheaper, and starts with Logistics: it may attack twice per turn and move after attacking. Cannot be upgraded.

### Unique Improvement

#### Border Tribe

Available at Construction; a Worker takes 8 turns on Quick speed. Can only be built on an unowned tile next to the territory of the Han or a teammate. When finished it becomes a barbarian encampment guarded by a barbarian Warrior, and from then on it is an ordinary encampment: it spawns barbarian units, pays the usual gold when cleared, and disappears if borders grow over it. Works even with barbarians turned off: its camps are then the only ones.

---

## Hawai'i

**Leader**: Lili'uokalani  
**Drafter tier**: S

### Unique Ability: Aloha 'Oe

The Capital city begins with 3 Citizen Population and receives +2 Food.

### Unique Unit

#### Koa (replaces Longswordsman)

*Combat Strength 22 (21), Moves 2, Cost 135, needs Steel*

Stronger Longswordsmen replacement. Does not require Iron. Begins with the Amphibious promotion. Only the Polynesians may build it.

### Unique Building

#### 'Imiloa (replaces Constabulary)

*Cost 65 (175)*

Spawns a Settler. May only be constructed once per city and only one may be constructed at a time. Costs significantly less production, may be constructed at 1 Citizen Population, and does not pause growth. Receives a +15% Production boost with Collective Rule.

---

## Hittites

**Leader**: Muwatallis  
**Drafter tier**: D

### Unique Ability: Bronze and Iron

+1 Gold from mines. Mines adjacent to at least 3 other owned mines receive an additional +1 Gold.

### Unique Unit

#### Heavy Chariot (replaces Chariot Archer)

*Combat Strength 7 (6), Ranged Strength 10, Moves 3 (4), Cost 65, needs The Wheel*

Powerful Ancient Melee Unit, strong in open terrain. Possesses the Shock I promotion. Only the Hittites may build it. Replaces the Chariot Archer.

### Unique Building

#### Lion's Gate (replaces Walls)

*Cost 60 (75), needs Masonry*

Walls increase a city's Defense Strength by 5 and Hit Points by 50, making the city more difficult to capture. Walls are quite useful for cities located along a civilization's frontier.

---

## Hormuz

**Leader**: Turan Shah V  
**Drafter tier**: F

### Unique Ability: Strait Toll

+3 Gold in the Capital and +1 Gold in other cities for each trade route passing through them.

### Unique Unit

#### Jashu (replaces Landsknecht)

*Combat Strength 16, Moves 2, Cost 84, needs Civil Service*

Unique Landsknecht available to Hormuz. This unit does not require the Mercenary army policy and may paradrop up to 5 tiles when in friendly territory.

### Unique Building

#### Bagdirs (replaces Market)

*Cost 100, needs Currency*

Unique Market available to Hormuz. Units purchased with Gold in a city with a Bagdirs receive +15XP.

---

## Hungary

**Leader**: Ondrej II  
**Drafter tier**: B

### Unique Ability: Verszerzodes

+1 Production and +1 Culture from Walls, Castles, Arsenals and Military Bases.

### Unique Unit

#### Black Arquebusier (replaces Musketman)

*Combat Strength 24, Ranged Strength 20, Moves 2, Cost 160 (170), needs Gunpowder*

First gunpowder Unit of the game. Fairly cheap and powerful.

### Unique Building

#### Orszaggyules (replaces Palace)

*Cost 100 (-1), needs Mathematics*

Indicates this City is the Capital of the empire. Contains 1 slot for a Great Work of Art.

Connecting other Cities to the Capital by Road will produce additional Gold.

+3 Production, +3 Science, +4 Gold, +1 Culture. +25% Great People generation in this City.

---

## Huns

**Leader**: Attila  
**Drafter tier**: S

### Unique Ability: Scourge of God

+1 Production per Pasture. Raze Cities at double speed.

### Unique Unit

#### Horse Archer (replaces Chariot Archer)

*Combat Strength 6, Ranged Strength 10, Moves 4, Cost 65, needs The Wheel*

A fast Ranged Unit used for hit-and-run attacks. Only the Huns may build it.

### Unique Building

#### Qara U'y (replaces Stable)

*Cost 100, needs Horseback Riding*

Hunnic replacement for the Stable. In addition to the regular effects of a stable, provides +2 Horses and +1 Faith from Stable resources besides Maize.

---

## Iceland

**Leader**: Ingolfur Arnarson  
**Drafter tier**: F

### Unique Ability: The Coming Storm

Cities get +5% Production for each other city building the same building; they get -5% Production for each other city building the same military unit. Receive a free Skald when you research Guilds.

### Unique Units

#### Skald (replaces Great Musician)

*Moves 4*

May be expended to hurry production. Stationing the Skald in a city provides the city with +33% Military unit Production.

#### Gunnar (replaces Spearman)

*Combat Strength 10 (11), Moves 2, Cost 65, needs Bronze Working*

Ancient Era Unit which specializes in defeating Mounted Units.

---

## Inca

**Leader**: Pachacuti  
**Drafter tier**: D

### Unique Ability: Great Andean Road

Civilian Units pay no extra movement cost to cross hills. Pay no Gold maintenance for tiles constructed on hills.

### Unique Unit

#### Slinger (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 11, Moves 2, Cost 75 (80), needs Construction*

One of the first available ranged Units, this Incan Unique Unit replaces the Archer. The Slinger is no more powerful than the Archer, and is even more fragile if subjected to a melee attack. However it possesses a promotion that gives it a good chance to withdraw to the rear before an enemy melee attack can occur.

### Unique Improvement

#### Terrace Farm

The Terrace Farm can only be built on hills and does not need a source of fresh water to do so. If built next to a mountain it will provide +1 additional Food and +1 Culture.

---

## India

**Leader**: Gandhi  
**Drafter tier**: F

### Unique Ability: Population Growth

Unhappiness from number of Cities increased by 66%, Unhappiness from number of Citizens halved.

### Unique Unit

#### War Elephant (replaces Chariot Archer)

*Combat Strength 9 (6), Ranged Strength 11 (10), Moves 3 (4), Cost 75 (65), needs Horseback Riding*

A fast Ranged Unit highly effective on flat ground. Only the Indians may build it. This Unit has a higher Combat and Ranged Strength than the Chariot Archer, which it replaces.

### Unique Building

#### Mughal Fort (replaces Castle)

*Cost 175, needs Chivalry*

Provides +2 Tourism after Flight is researched.

City must have Walls.

---

## Indonesia

**Leader**: Gajah Mada  
**Drafter tier**: F

### Unique Ability: Spice Islanders

First 3 cities including the Capital will receive Nutmeg Luxury.

### Unique Unit

#### Kris Swordsman (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 80, needs Iron Working*

Classical Era Melee unit that has greatly increased attack for penalty on defense. May only be build by Indonesia.

### Unique Building

#### Candi (replaces Garden)

*Cost 85 (95), needs Drama and Poetry*

Unique Indonesian Garden replacement. +25% Great People generation in this City,

---

## Ireland

**Leader**: Michael Collins  
**Drafter tier**: C

### Unique Ability: Gaelic Revival

+2 Happiness from National Wonders (excluding the Palace). Production output towards buildings required for National Wonders increased by 15%

### Unique Unit

#### Fenian (replaces Rifleman)

*Combat Strength 37 (33), Moves 2, Cost 245, needs Rifling*

Unique Unit for the Irish. This unit is cheaper and is much stronger than the Rifleman that it replaces.

### Unique Building

#### Irish Pub (replaces Zoo)

*Cost 150 (200), needs Gunpowder*

Unique Irish Zoo replacement. Does not require any maintenance and provides +3 Food. The Irish Pub is available earlier and is significantly cheaper to construct than the Zoo.

---

## Iroquois

**Leader**: Hiawatha  
**Drafter tier**: B

### Unique Ability: The Great Warpath

Units move through Forest and Jungle in friendly territory as if they were Roads and be used to establish City Connections upon researching The Wheel.

### Unique Unit

#### Mohawk Warrior (replaces Swordsman)

*Combat Strength 15 (14), Moves 2, Cost 80, needs Iron Working*

Strong, front-line land Unit of the Classical Era. Only the Iroquois may build it. This Unit receives a major bonus when fighting on Forest and Jungle, unlike the Swordsman which it replaces.

### Unique Building

#### Longhouse (replaces Workshop)

*Cost 82 (122), needs Metal Casting*

+1 Production from each worked Forest and Jungle tile.

Allows Food and Production to be moved from this city along trade routes inside your civilization.

---

## Isengard

**Leader**: Saruman  
**Drafter tier**: F

### Unique Ability: Industry of Isengard

+10 Production from removing Forests, Jungles and Marshes. +1 Production from Lumber Mills.

### Unique Units

#### Uruk-hai (replaces Longswordsman)

*Combat Strength 21, Moves 3 (2), Cost 135, needs Steel*

Replaces the Longswordsman. +1 Movement.

#### Warg Rider (replaces Horseman)

*Combat Strength 12, Moves 4, Cost 85, needs Horseback Riding*

Replaces the Horseman. Requires no Horses. Pillaging costs no Movement and heals 40 HP instead of 20 outside friendly territory.

---

## Israel

**Leader**: David  
**Drafter tier**: F

### Unique Ability: Promised Land

+1 Culture from Pastures.

### Unique Unit

#### Maccabee (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 75 (80), needs Iron Working*

Replaces the Swordsmen. Is marginally cheaper and earns 100% of the opponents strength as Faith.

### Unique Building

#### King Solomon's Temple (replaces National College)

*Cost 125, needs Philosophy*

Unique National Wonder (only a specific civ may build one)

Unique to Israel. Replaces the National College. In addition, this building yields an additional +5 Faith and +50% Culture. Does not require a Library in all cities.

---

## Italy

**Leader**: Vittorio Emmanuel III  
**Drafter tier**: D

### Unique Ability: Rinascimento

+2 Culture from Specialists.

### Unique Units

#### Pittore (replaces Great Artist)

*Moves 4*

Unique Italian Great Artist. The Golden Age it starts lasts 50% longer.

#### Latin Knight (replaces Knight)

*Combat Strength 21 (20), Moves 3 (4), Cost 150, needs Chivalry*

Powerful Medieval Mounted Unit, weak to Pikemen.

---

## Japan

**Leader**: Oda Nobunaga  
**Drafter tier**: D

### Unique Ability: Bushido Code

Units fight as though they were at full strength even when damaged.

### Unique Unit

#### Samurai (replaces Longswordsman)

*Combat Strength 22 (21), Moves 2, Cost 135, needs Steel*

Powerful Medieval infantry Unit. Only the Japanese may build it. This Unit fights more effectively and helps produce Great Generals more quickly than the Longswordsman, which it replaces. Embarked Samurai can build Fishing Boats in one turn without being consumed (which makes them useful even in times of peace).

### Unique Building

#### Dojo (replaces Barracks)

*Cost 75, needs Bronze Working*

+15 XP for all Units. +2 Food in the City.

---

## Jerusalem

**Leader**: Fulk V  
**Drafter tier**: C

### Unique Ability: Holy Crusades

Luxury Resources provide +1 Faith.

### Unique Unit

#### Crusader (replaces Longswordsman)

*Combat Strength 21, Moves 2, Cost 135, needs Theology*

Unique Longswordsman replacement. Only Jerusalem may build it. Purchaseable with Faith. Available at Theology and receives bonus Combat Strength in foreign lands.

### Unique Building

#### Outremer (replaces Courthouse)

*Cost 75 (70), needs Mathematics*

Unique Courthouse for Jerusalem. In addition to the typical effects of a Courthouse, the Outremer costs no maintenance and provides +2 Faith, +2 Culture, and +2 Happiness.

---

## Khmer

**Leader**: Suryavarman II  
**Drafter tier**: C

### Unique Ability: Grand Baray of Angkor

Receive a Free Baray in the Capital.

### Unique Unit

#### Ballista Elephant (replaces Trebuchet)

*Combat Strength 19 (12), Ranged Strength 17 (16), Moves 3 (2), Cost 155 (135), needs Physics*

Replaces the Trebuchet. Available at Machinery. Has a much Higher Melee and Ranged strength, receives an additional Movement, no vision penalty and has the Feared Elephant promotion. However, it has a weaker combat bonus against Cities and is more expensive to train.

### Unique Building

#### Baray (replaces Garden)

*Cost 95, needs Philosophy*

15% of Food is carried over after a new Citizen is born. A garden replacement that costs less production to build and does not have to be on freshwater.

---

## Kongo

**Leader**: Nzinga Mbemba  
**Drafter tier**: B

### Unique Ability: Heart of Africa

20% faster Border Expansion.

### Unique Unit

#### Ngao Mbeba (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 80, needs Iron Working*

Strong, front-line land Unit of the Classical Era.

### Unique Building

#### Kusadila Bantu Ya Makanda (replaces Colosseum)

*Cost 125 (100), needs Construction*

Subtracts a Citizen Population from every city in the empire upon construction. +4 Production at Industrialization.

---

## Korea

**Leader**: Sejong  
**Drafter tier**: A

### Unique Ability: Scholars of the Jade Hall

+1 Science in the Capital. +15% Production towards Science buildings. National Wonder techs give a copy of the prerequisite building in the Capital.

### Unique Unit

#### Hwach'a (replaces Trebuchet)

*Combat Strength 11 (12), Ranged Strength 25 (16), Moves 2, Cost 145 (135), needs Physics*

Anti-personnel rocket unit of the Medieval Era. Strong against land units, but weak against cities. Only Korea may build it. Replaces the Trebuchet.

### Unique Building

#### Jiphyeonjeon (replaces Stadium)

*Cost 100 (500), needs Philosophy*

+1 Science in the Capital. +15% Production towards Science buildings. National Wonder techs give a copy of the prerequisite building in the Capital.

---

## Las Vegas

**Leader**: Bugsy Siegel  
**Drafter tier**: C

### Unique Ability: Beating the Odds

On game start, receive a random existing UA, UB, and UU.

### Unique Buildings

#### Stadium (replaces Bomb Shelter)

*Cost 500 (300), needs Refrigeration*

It cannot provide more Happiness than there are Citizens in a city. City must have a Zoo.

#### Recycling Center (replaces Spaceship Factory)

*Cost 500 (360), needs Ecology*

Provides 2 Aluminum. Maximum of 5 of these buildings in your empire.

---

## Latvia

**Leader**: Karlis Ulmanis  
**Drafter tier**: A

### Unique Ability: The Forest Brothers

Units receive double movement when starting their turn on a forest in their own territory. Enemy units standing on a Forest tile within Latvian territory take 15 attrition damage.

### Unique Buildings

#### The Epic of Bearslayer (replaces Heroic Epic)

*Cost 125, needs Iron Working*

Unique Heroic Epic available to Latvia. Provides extra Culture. Also, in addition to the Morale promotion, units trained within this city receive the The Spirit of Bearslayer Promotion, which provides a (non stacking) -10% Combat Strength to adjacent enemy units.

#### Butter Plant (replaces Stable)

*Cost 100, needs Horseback Riding*

Unique Stable available to Latvia. In addition to the normal effects of a Stable, spawns a Cow Cattle on a random tile near the city, increased to two Cattle tiles if the city has at least 5 Citizen Population, maxxing out at 3 if the city has at least 10 Citizen Population.

Cattle provide an additional +2 Gold and Culture.

---

## Lithuania

**Leader**: Vytautas  
**Drafter tier**: A

### Unique Ability: Baltic Mythology

May not spawn Great Prophets. Receive a free Krivis at Philosophy.

### Unique Units

#### Pestininkas (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 95 (110), needs Civil Service*

Specialized in defeating Knights and other mounted Units.

#### Krivis (replaces Great Prophet)

*Moves 4*

Generating or receiving a Great Prophet will result in acquiring a Krivis as Lithuania. The Krivis cannot found religion or spread it, but it can construct Lithuania's unique improvement, the Sacred Grove.

### Unique Building

#### Grand Cathedral of Vilnius (replaces Grand Temple)

*Cost 125, needs Philosophy*

In addition to the benefits of the regular Grand Temple, +2 Food, Production, Gold, Faith, and Science than a normal Grand Temple. Provides a free Garden in the city it is built.

### Unique Improvement

#### Sacred Grove

The Sacred Grove provides +1 Food, Production, Culture, Faith and Science. Those yields are increased by 1 upon discovering Philosophy, Theology, Architecture, and Replaceable Parts for a total of 4 of each yield.

---

## Livonian Order

**Leader**: Wolter von Plettenberg  
**Drafter tier**: S

### Unique Ability: Divided Administration

Whenever a city grows, gain +10 Production towards a random available building.

### Unique Units

#### Ritterbrüder (replaces Knight)

*Combat Strength 20, Moves 4, Cost 165 (150), needs Chivalry*

Unique Knight available to the Livonian Order. Costs slightly more Production, but starts with the Cover I promotion and gives the same combat bonus aura as a Great General.

#### Graumäntler (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 100 (110), needs Civil Service*

Unique Pikeman available to the Livonian Order. Costs slightly less Production and this unit's flanking bonus is increased by 50%.

---

## Los Angeles

**Leader**: Tom Bradley  
**Drafter tier**: A

### Unique Ability: Traffic

Units that start the turn touching 3 or more other friendly units gain 2 Movement and 1 Combat Strength that turn.

### Unique Unit

#### Lifeguard (replaces Swordsman)

*Combat Strength 14, Moves 3 (2), Cost 80, needs Iron Working*

Unique Swordsman available to Los Angeles. Receives the Amphibious promotion and +1 Movement.

### Unique Improvement

#### Beach

The Beach is a unique Improvement for the Los Angelo Civilization. It may be constructed on any tile touching a River, Lake, or Coast. Receives +3 Tourism after researching Flight. Also receives +1 Food from the Stock Speculation policy.

---

## Macedonia

**Leader**: Alexander  
**Drafter tier**: S

### Unique Ability: Generalship of Alexander

Barracks and Armories provide +1 Food, +1 Culture, and +1 Happiness in the City.

### Unique Units

#### Hetairoi (replaces Great General)

*Combat Strength 14, Moves 4*

Unique Great General. Only Macedonia may earn it. Base Combat Strength scales with era.

Ancient and Classical = 14

Medieval = 22

Renaissance = 28

Industrial = 37

Modern and later = 65

#### Companion Cavalry (replaces Horseman)

*Combat Strength 14 (12), Moves 5 (4), Cost 95 (85), needs Horseback Riding*

Fast and powerful early game Mounted Unit. Weak to Spearmen. Only the Greeks may build it. This Unit is faster, has a higher Combat Strength and helps produce Great Generals more quickly than the Horseman which it replaces.

---

## Madagascar

**Leader**: Ralambo  
**Drafter tier**: A

### Unique Ability: Sacred Hills of Imerina

+1 Faith from Hills

### Unique Unit

#### Mpiambina (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 12 (11), Moves 2, Cost 80, needs Construction*

Heals an additional 10 and is stronger and more expensive to build than the composite bowman it replaces.

### Unique Building

#### Rova (replaces Walls)

*Cost 75, needs Masonry*

Walls increase a city's Defense Strength by 5 and Hit Points by 50, making the city more difficult to capture. Walls are quite useful for cities located along a civilization's frontier.

---

## Mali

**Leader**: Mansa Musa  
**Drafter tier**: C

### Unique Ability: Golden Hajj

The Palace provides +3 Gold and +2 local Happiness.

### Unique Unit

#### Skirmisher (replaces Composite Bowman)

*Combat Strength 8 (7), Ranged Strength 11, Moves 2, Cost 80, needs Construction*

Composite Bowman replacement. 8 Combat Strength. Can move after attacking with remaining Movement.

### Unique Building

#### Grand Treasury of Mali (replaces Bank)

*Cost 180 (200), needs Banking*

+2 Gold, +25% Gold and +2 Faith. One Merchant slot. Incoming foreign trade routes give +1 Gold to each side. Units bought here with Gold gain +10 XP. Requires a Market.

---

## Manchuria

**Leader**: Nurhaci  
**Drafter tier**: C

### Unique Ability: Eight Banners

Mounted units cost no maintenance and all trained Mounted and Gunpowder Units receive 25% attack bonus in open terrain.

### Unique Unit

#### Qianlong Cavalry (replaces Cavalry)

*Combat Strength 34, Moves 5 (4), Cost 275, needs Military Science*

Mounted Unit capable of fighting toe-to-toe with contemporary infantry units.

### Unique Building

#### Canton Factory (replaces Bank)

*Cost 160 (200), needs Gunpowder*

City must have a Market.

---

## Maori

**Leader**: Te Rauparaha  
**Drafter tier**: A

### Unique Ability: Mana of Tumatauenga

During the first 5 turns, all non-recon and non-air units receive +2 Movement and +1 Sight (besides the starting Settler). After this, they receive +2 Movement during the first turn they appear.

### Unique Unit

#### Maori Warrior (replaces Warrior)

*Combat Strength 9 (8), Moves 2, Cost 40*

Ancient Era unit that strikes fear into nearby enemies making them less effective in combat. Only Polynesia may build it. Replaces the Warrior.

### Unique Improvement

#### Pa

Provides a 25% Combat Strength Defensive bonus to units which are stationed on the tile. May only be built on a hill, and may not be built next to another Pa.

---

## Maurya

**Leader**: Ashoka  
**Drafter tier**: S

### Unique Ability: Inscriptions of the Dharma

Nothing!

### Unique Unit

#### Fast Worker (replaces Worker)

*Moves 2, Cost 51 (59)*

Unique Unit for the Mauryans. Unlike the worker that it replaces, it ignores terrain cost and is 25% cheaper

### Unique Building

#### Pillar of Ashoka (replaces Monument)

*Cost 20 (40), needs Pottery*

Unique building for the Mauryans. Unlike the Monument that it replaces, this building costs no Gold maintenance and costs twice as little Production to build, but is only available from the discovery of the Pottery Technology

---

## Maya

**Leader**: Pacal  
**Drafter tier**: C

### Unique Ability: The Long Count

After researching Theology, receive a bonus Great Person at the end of every Maya Long Count calendar cycle (every 394 years). Each bonus person can only be chosen once.

### Unique Unit

#### Atlatlist (replaces Composite Bowman)

*Combat Strength 2 (7), Ranged Strength 17 (11), Moves 2, Cost 80, needs Construction*

Only the Maya may build this unit. It is cheaper and available sooner than the Archer, which it replaces.

### Unique Building

#### Pyramid (replaces Shrine)

*Cost 40, needs Pottery*

The Pyramid is an Ancient-era building unique to the Maya, replacing the Shrine. It increases the Science and Faith of a city, speeding Research and the civilization's acquisition of Religions.

---

## Mexico

**Leader**: Benito Juarez  
**Drafter tier**: C

### Unique Ability: Encomienda System

Receive a free Worker upon researching Construction. +3 Food in the Capital.

### Unique Unit

#### Ranchero (replaces Settler)

*Moves 2, Cost 117 (119)*

Unlike the Settler it replaces, the Ranchero does not stop growth while being built.

### Unique Building

#### Hacienda (replaces Windmill)

*Cost 200, needs Banking*

Additionally provides +1 Gold to Bonus Resources, +1 Production to Luxury Resources, and +1 Food to Strategic Resources. +1 Production from Lakes and Oases.

---

## Minecraft

**Leader**: Steve  
**Drafter tier**: S

### Unique Ability: Creative Mode

Each turn, choose a bonus for the original Capital: +2 Food, +2 Production, +10 Gold, +2 Culture, +5 Faith, +10 Golden Age Points, +1 Great Engineer Point, 1 tile, or the weakest land Unit unlocked by the most recently researched technology that unlocks a land Unit. The bonus is granted immediately.

Each bonus can be chosen once per round. The Unit must be chosen last. After each round, yield bonuses increase by 5 and the Great Engineer Point bonus increases by 2. If a turn is forced to end without a choice, that turn's reward is lost; after a second missed choice, a random bonus is granted. This ability is active only while you control your original Capital.

### Unique Units

#### Steve (replaces Worker)

*Moves 2, Cost 63 (59)*

Builds Improvements. Only Minecraft may build it. This Unit costs more than the Worker which it replaces and can instantly improve a resource tile in your own territory once. It loses this ability if captured or gifted. It cannot work in other civilizations' territory. It can also be consumed in a City with a Crafting Table to provide 10 Production.

#### Creeper (replaces Catapult)

*Combat Strength 7, Ranged Strength 9, Moves 2, Cost 80, needs Mathematics*

Siege Unit that does major damage from a distance, but must set up prior to firing. Only Minecraft may build it. This Unit deals 10 damage to enemy Units on or next to its tile when it dies, unlike the Catapult, which it replaces.

### Unique Building

#### Crafting Table (replaces Workshop)

*Cost 122, needs Metal Casting*

Unique Minecraft Workshop replacement. Steve can be consumed in this City to add 10 Production.

---

## Missouri

**Leader**: Harry Truman  
**Drafter tier**: A

### Unique Ability: Rough Livin'

Cities may not lose stored Food and may not starve. Starving cities gain +10% Production.

### Unique Unit

#### Frontiersman (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 110, needs Civil Service*

Unique Pikeman replacement for Missouri. In addition to the normal effects of a Pikeman, The Frontiersman doubles its movement when starting its turn along a river. Gains +10% Combat Strength when built out of a starving city.

### Unique Building

#### Rowboat Private Practice (replaces Granary)

*Cost 60, needs Agriculture*

Unique Granary available to Missouri. In addition to its base yields, all units trained in a city with a Rowboat Private Practice receive the March promotion, but also may not gain any experience from combat. +1 Food from Wheat, Deer, Bison, and Bananas.

---

## Moldova

**Leader**: Stefan the Great  
**Drafter tier**: C

### Unique Ability: Homeland Defense

+12% Combat Strength in friendly territory.

### Unique Unit

#### Razeshi (replaces Longswordsman)

*Combat Strength 22 (21), Moves 2, Cost 135, needs Steel*

Unique Longswordsman Replacement for Moldova. +1 Combat Strength. 30% of a city's excess Food is added to Production while constructing this unit. Gain 50% of a defeated enemy's Combat Strength as Culture when it is defeated in friendly territory.

### Unique Building

#### Castel (replaces Castle)

*Cost 105 (175), needs Machinery*

Unique Castle Replacement for Moldova. 40% cheaper to build. Provides +2 Food and +2 Production from Strategic resources. +1 Culture, +2 Faith, and +3 Gold after discovering Printing Press.

---

## Mongolia

**Leader**: Genghis Khan  
**Drafter tier**: C

### Unique Ability: Mongolian Steppe Nomads

+1 Food from Pastures. +1 Culture from Horses.

### Unique Units

#### Khan (replaces Great General)

*Moves 7 (4)*

This Mongolian Unique Great Person replaces the Great General. While providing the same combat bonuses as a normal Great General, the Khan moves at an increased rate and can heal adjacent units.

#### Keshik (replaces Knight)

*Combat Strength 15 (20), Ranged Strength 18, Moves 4, Cost 150, needs Chivalry*

This Mongolian Unique Unit replaces the standard Knight. It possesses a strong ranged attack, increased movement rate, and earns promotions 50% faster. Unit battles also contribute double the amount of points towards earning a Great General.

---

## Moors

**Leader**: Abd-ar-Rahman III  
**Drafter tier**: C

### Unique Ability: Glory of Al-Andalus

All Cities have a 30% Production bonus towards buildings (except Wonders) in the Medieval Era and a 15% Production bonus in the Renaissance Era.

### Unique Unit

#### Granadine Cavalry (replaces Lancer)

*Combat Strength 25 (26), Ranged Strength 29, Moves 4, Cost 210, needs Metallurgy*

Unique Unit for the Moors. Unlike the Lancer that it replaces, this Unit is considered a Ranged Unit with a very high Ranged Combat Strength, sees not Combat Bonus against other Mounted units and may not move after it attacked. However, this unit also does not have a Combat Penalty against Cities.

### Unique Building

#### Alcazaba (replaces Castle)

*Cost 175, needs Chivalry*

Unique Building for the Moors. In the addition of the usual effects of the Castle that it replaces, it provides +3 Science and +10% Food.

City must have Walls.

---

## Mordor

**Leader**: Sauron  
**Drafter tier**: D

### Unique Ability: Gather All Evil

Land combat units cost 25% less Gold maintenance.

### Unique Units

#### Morannon Orc (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 70 (80), needs Iron Working*

Replaces the Swordsman. 14 Combat Strength, 70 Production. Heals 25 HP after destroying an enemy unit.

#### Nazgûl (replaces Great General)

*Combat Strength 14, Moves 4*

Replaces the Great General. 14 Combat Strength before the Medieval Era, increasing in later eras. Adjacent enemy land units suffer -10% Combat Strength. Has March and heals every turn, even after moving or attacking.

---

## Morocco

**Leader**: Ahmad al-Mansur  
**Drafter tier**: C

### Unique Ability: Gateway to Africa

+1 Gold Gold and +1 Culture from internal Trade Routes, increasing by +1 Gold Gold and +1 Culture each Era.

### Unique Unit

#### Berber Cavalry (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 275, needs Military Science*

Mounted unit that specializes in Desert warfare and protecting Moroccan lands. Receives combat bonuses when fighting both in Desert tiles and Moroccan territory. May only be built by Morocco.

### Unique Improvement

#### Kasbah

A Kasbah can only be built on a Desert or Plains tile. It provides one additional Food, Production, and Gold. It also provides a 30% Combat Strength Defense modifier. Must be built in Moroccan territory.

---

## Mughals

**Leader**: Akbar  
**Drafter tier**: D

### Unique Ability: Diverse Administrators

Cities with a majority religion gain +5% Science, +10% Culture and +10% Gold.

### Unique Unit

#### Zafarbaksh (replaces Cannon)

*Combat Strength 16 (14), Ranged Strength 22, Moves 3 (2), Cost 210, needs Chemistry*

Cannon replacement. 16 Combat Strength, 22 Ranged Combat Strength and 3 Movement. Must set up to fire. Indirect fire and +200% Combat Strength against cities.

### Unique Building

#### Mansabdari Estate (replaces Caravansary)

*Cost 90, needs Currency*

+2 Gold and +1 Culture. Land trade routes from this city have +50% range and earn +2 Gold when trading with another civilization.

---

## Mysore

**Leader**: Hyder Ali  
**Drafter tier**: F

### Unique Ability: Brahmin Elite

Specialists provide +1 Production, +1 Food, +1 Gold, and +1 Science but also 50% more Unhappiness.

### Unique Unit

#### Rocket Corps (replaces Artillery)

*Combat Strength 23 (21), Ranged Strength 28, Moves 2, Cost 290, needs Dynamite*

Unique unit for the Mysoreans. Unlike the Artillery that it replaces, this unit does have to be set-up prior to firing and has increased Combat Strength Melee strength.

### Unique Building

#### Mysore Palace (replaces Hermitage)

*Cost 125, needs Chivalry*

Unique National Wonder (only a specific civ may build one)

Replaces the Hermitage. Only the Mysore may build it. +50% Culture in this City.

Must have built Walls in all Cities instead of Opera Houses. Provides more yields similar to the Palace in the Capital. Starts a Golden Age. The cost goes up the more cities there are in the empire.

---

## Nabataea

**Leader**: Aretas III  
**Drafter tier**: S

### Unique Ability: Spring of Moses

Receive a free Rock-Cut Tomb in your capital.

### Unique Building

#### Rock-Cut Tomb (replaces Circus)

*Cost 100 (75), needs Trapping*

Unique Building for Nabataea. Unlike the Circus that it replaces, it provides +2 Food and has no requirements though is more expensive. In addition, every Trade Route Departing the city yields an additional Food. Land trade routes from this city have +50% range and +2 Gold.

---

## Nebraska

**Leader**: J. S. Morton  
**Drafter tier**: A

### Unique Ability: The Homestead Act.

Automatically constructs Homesteads on farm resources adjacent to the city when founded.

### Unique Unit

#### Pawnee Horseman (replaces Horseman)

*Combat Strength 12, Moves 4, Cost 85, needs Horseback Riding*

Fast and powerful early game Mounted Unit. Weak to Spearmen.

### Unique Improvement

#### Homestead

---

## Netherlands

**Leader**: William  
**Drafter tier**: B

### Unique Ability: Dutch East India Company

Each unique Luxury is gives +1 Happiness for the empire, and Luxury Resource tiles produce +1 Gold.

### Unique Unit

#### Sea Beggar (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 100 (170), needs Gunpowder*

Naval Unit that specializes in attacking coastal cities to earn gold and capturing enemy ships. Only the Dutch can build it.

### Unique Improvement

#### Polder

A Polder can only be built on Flood Plains and Marsh. It boosts food output immediately. It also provides +1 Production and +2 Gold once Printing Press is researched.

---

## Nigeria

**Leader**: Awolowo  
**Drafter tier**: S

### Unique Ability: National Youth Service Corps

Civilian units receive +2 Movement when starting their turn in friendly territory. Your first 2 expands receive +1 Citizen Population.

### Unique Units

#### Oloja (replaces Great Merchant)

*Moves 4*

Unique Great Merchant available to Nigeria. Receive a burst of Gold when upgrading a friendly unit based on the Production difference, does not die when all charges are used, and may always construct a Customs House.

#### Yan Lifida (replaces Knight)

*Combat Strength 20, Moves 4, Cost 150, needs Chivalry*

Unique Knight available to Nigeria. Is slightly weaker than the Knight. Pays no movement to pillage tiles, heals twice the amount HP from pillaging than normal, and receives Culture equal to the Gold gained from pillaging tiles.

---

## Normandy

**Leader**: William the Conqueror  
**Drafter tier**: B

### Unique Ability: Castle Builders

+10% Combat Strength while fighting outside of friendly territory. All cities have +5 Combat Strength Strength.

### Unique Unit

#### Pedite (replaces Swordsman)

*Combat Strength 14, Moves 2, Cost 80, needs Iron Working*

Front-line land Unit of the Classical Era. Only Normandy may build it. Unlike the Swordsman it replaces, it starts with Shock I and Foraging, earns experience 100% faster and can build the Motte and Bailey.

### Unique Improvement

#### Motte and Bailey

Built by Workers and Pedites. Provides a 30% Combat Strength Defense modifier. +1 Production; +1 Food and +1 Gold with Guilds, +1 Culture with Chivalry. Can be built on resources; two may not be adjacent.

---

## North Korea

**Leader**: Kim Il-sung  
**Drafter tier**: D

### Unique Ability: Kim Dynasty

+1 Food and +1 Production from Monuments, Amphitheaters, Opera Houses, Museums and Broadcast Towers. Every 20 turns the Supreme Leader dies and the empire mourns for 2 turns: no Production and no Culture.

### Unique Building

#### Education Center (replaces University)

*Cost 95 (190), needs Education*

+2 Science from Jungle tiles worked by this City. Allows Archaeologists to be built in this city. Each Scientist working here uses 2 Citizens.

City must have a Library.

### Unique Improvement

#### Tokwon

Can only be built next to a Natural Wonder and not on resources. Yields the same as the adjacent Natural Wonder.

---

## Norway

**Leader**: Harald Hardrada  
**Drafter tier**: B

### Unique Ability: Viking Despoilers

Melee units heal 10 HP additional outside friendly territory and pay no movement point cost to pillage. +1 Food in every City.

### Unique Unit

#### Norwegian Ski Infantry (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 245, needs Rifling*

Strong, front-line land Unit of the mid-game that specializes in operating in Snow, Tundra and Hills. Only Denmark may build it. Replaces the Rifleman.

### Unique Building

#### Stave Church (replaces Temple)

*Cost 100, needs Philosophy*

The Stave Church increases the Faith of a city. The city must contain a Shrine before the Stave Church can be constructed. +1 Faith from Silver Mining Luxuries, and Iron. 15% of Food is carried over after a new Citizen is born.

---

## Nubia

**Leader**: Amanitore  
**Drafter tier**: S

### Unique Ability: Ta-Seti

+20% Production towards ranged and recon units, +1 Production from Flood Plains.

### Unique Unit

#### Apedemak's Bow (replaces Archer)

*Combat Strength 5, Ranged Strength 6 (7), Moves 2, Cost 40*

Excellent at exploring, this Unit is not slowed by rough terrain, but is vulnerable to attack.

### Unique Building

#### Blast Furnace (replaces Forge)

*Cost 107 (122), needs Metal Casting*

In addition to the regular effects of a Forge, provides +2 Culture from Iron and ranged units trained in this city receive additional +15 XP. Does not require a source of Iron nearby, unlike the Forge it replaces. Gives 10% Production instead of only while building units.

---

## Oregon

**Leader**: John McLoughlin  
**Drafter tier**: B

### Unique Ability: Manifest Destiny

Settlers have +1 Movement. Roads and Railroads cost 50% less Gold maintenance.

### Unique Unit

#### Wagon Train (replaces Caravan)

*Moves 1, Cost 80, needs Animal Husbandry*

Internal land Food and Production routes give +2 Food to cities with 5 or fewer Population. +25% Production towards the Wagon Train.

### Unique Improvement

#### Frontier Post

A Frontier Post can only be built on flat Grassland, Plains, Desert or Tundra tiles without a resource. It provides +1 Food and +1 Production, and +1 Gold for each adjacent Frontier Post. Building it removes Forest, Jungle and Marsh. Can only be built by Oregon.

---

## Ottomans

**Leader**: Suleiman  
**Drafter tier**: B

### Unique Ability: The Janissary System

Units receive +1xp when trained per 2 Faith per turn of the city which trained them.

### Unique Unit

#### Janissary (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

One of the first gunpowder units of the game. Only the Ottomans may build it. This Unit is cheaper to train, stronger on offense and heals when it kills an enemy, unlike the Musketman which it replaces.

### Unique Building

#### Hammam (replaces Amphitheater)

*Cost 75, needs Engineering*

Replaces the Amphitheater. +2 Happiness. Does not need a Monument in the city.

---

## Palmyra

**Leader**: Zenobia  
**Drafter tier**: D

### Unique Ability: Pearl of the Desert

Cities provide freshwater to all adjacent tiles. Gardens and watermills do not have terrain requirements.

### Unique Unit

#### Clibanarii (replaces Horseman)

*Combat Strength 14 (12), Moves 4, Cost 85, needs Horseback Riding*

Unique Unit for Palmyra. Replaces Horsemen. Stronger than its counterpart and, when initiating combat, will force foes to retreat if they take more damage than this Unit, dealing additional damage to defenders incapable of retreat.

### Unique Buildings

#### Palmyrene Theater (replaces Amphitheater)

*Cost 75, needs Drama and Poetry*

Unique building for Palmyra. Replaces the Amphitheater. In addition to the typical perks, provides +1 Production, Culture and Gold to Oasis tiles and +1 Production from Lake tiles. Costs no Gold maintenance.

#### Water Mill (replaces Water Mill)

*Cost 75, needs The Wheel*

Replaces the Water Mill. Unlike the Water Mill, the City does not need to be next to a River.

#### Garden (replaces Garden)

*Cost 95, needs Drama and Poetry*

Replaces the Garden. +20% Great People generation in this City (Garden: +25%). Unlike the Garden, the City does not need to be next to a River or Lake.

---

## Papal States

**Leader**: Urban II  
**Drafter tier**: S

### Unique Ability: The Holy See

+3 Gold, Faith, and Culture from every Holy Site.

### Unique Unit

#### Swiss Guard (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 80 (110), needs Civil Service*

Unlike the Landsknecht it replaces, does not require a policy and receives Medic, Medic II and Faith and Gold from kills.

### Unique Building

#### St. Peter's Basilica (replaces Grand Temple)

*Cost 125, needs Philosophy*

In addition to the benefits of the regular Grand Temple, receive a free Great Prophet. Provides a free Cathedral in the city it is built.

---

## Paraguay

**Leader**: Francisco Solano López  
**Drafter tier**: B

### Unique Ability: Baluarte Guaraní

Enemy land units spend 1 extra Movement for each tile they enter in Paraguayan territory. Paraguayan land units spend 50% more Movement for each tile they enter in enemy territory. Only applies between players at war.

### Unique Unit

#### Mbareté (replaces Lancer)

*Combat Strength 23 (26), Moves 4, Cost 190 (210), needs Metallurgy*

Mounted Unit specialized in defeating enemy Mounted Units. Only Paraguay may build it. This Unit is cheaper and has a lower Combat Strength than the Lancer, which it replaces, but receives +20% Combat Strength in friendly territory.

### Unique Building

#### Red de Estancias (replaces Stable)

*Cost 100, needs Horseback Riding*

Unique Paraguayan Stable replacement. +15% Production when building Mounted Units.

Each source of Horses, Sheep and Cow Cattle worked by this City produces +2 Production and +1 Food. Each source of Maize produces +2 Food and +1 Production.

City must have at least one of these resources improved.

---

## Persia

**Leader**: Darius I  
**Drafter tier**: B

### Unique Ability: Achaemenid Legacy

Golden ages last 50% longer. Units receive a 10% combat strength bonus while in a Golden Age.

### Unique Unit

#### Immortal (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 65, needs Bronze Working*

Ancient Era Unit which specializes in defeating Mounted Units. Only the Persians may build it. This Unit has a higher Combat Strength and heals more quickly than the Spearman, which it replaces.

### Unique Building

#### Satrap's Court (replaces Market)

*Cost 100, needs Currency*

City must have a Market. Trade routes other players make to a city with a Satraps Court will generate an extra 1 Gold for the city owner and the trade route owner gains an additional 1 Gold for the trade route.

---

## Philippines

**Leader**: Emilio Aguinaldo  
**Drafter tier**: A

### Unique Ability: Pearl of the Orient

Gain additional Food, Culture or Faith on tiles which has 4 of the yield. +15 experience in the Capital.

### Unique Unit

#### Katipunero (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

Musketman replacement. It has promotions giving it combat bonus for attacking in friendly lands and adjacent units.

### Unique Building

#### Simbahan (replaces Temple)

*Cost 100, needs Philosophy*

Simbahan is a replacement for the Temple which gives 15 XP to units trained in this city.

---

## Pokemon

**Leader**: Ash Ketchum  
**Drafter tier**: A

### Unique Ability: Evolution

Upgrading units costs 33% less Gold.

### Unique Unit

#### Pikachu (replaces Crossbowman)

*Combat Strength 13, Ranged Strength 18, Moves 2, Cost 135, needs Machinery*

Medieval ranged infantry Unit. Only Pokemon may build it. This Unit has +1 Movement, is stronger against melee Units and weaker against Cities, unlike the Crossbowman which it replaces.

### Unique Building

#### Pokemon Gym (replaces Colosseum)

*Cost 100, needs Construction*

Unique Pokemon Colosseum replacement. When completed, provides a random melee, ranged or siege Unit, the most advanced of its kind available. Only once per City.

---

## Poland

**Leader**: Casimir III  
**Drafter tier**: C

### Unique Ability: Peasant's King

Policies cost 15% less Culture.

### Unique Unit

#### Voivode (replaces Great General)

*Moves 4*

Unique Polish Great General. Station in a city to increase the amount of Food carried over in that city when a new Citizen is born. Grants a boost of Culture when born.

### Unique Building

#### Ducal Stable (replaces Stable)

*Cost 85 (100), needs Horseback Riding*

Unique Polish Stable replacement. +15% Production and +15 XP for Mounted Units.

Each Pasture worked by this City produces +1 Production and +1 Gold.

---

## Polynesia

**Leader**: Kamehameha  
**Drafter tier**: A

### Unique Ability: Finders of the Way

Receive a free Settler in the Capital after researching Construction.

### Unique Unit

#### Matato'a (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 11, Moves 2, Cost 80, needs Construction*

Unique Composite Bowman available to Polynesia. In addition to the regular attributes of a Composite Bowman, the Matato'a receives +1 Sight and +1 Movement.

### Unique Improvement

#### Moai

Adds a Moai (+1 Culture) to the tile. May only be built along rivers. May be built on all resources but does NOT connect them. +1 Culture per adjacent Moai. +1 Food at Civil Service.

---

## Portugal

**Leader**: Maria I  
**Drafter tier**: A

### Unique Ability: Mare Clausum

Double the Strategic Resources. Resource diversity grants twice as much Gold for Portugal in Trade Routes.

### Unique Building

#### Feitoria (replaces Water Mill)

*Cost 75, needs Construction*

City must be built next to a River.

### Unique Improvement

#### Entrepot

Can only be built next to a River, also on resources, which it connects. Two Entrepots may not be adjacent. +1 Production; +1 Food on resource tiles and +1 Gold on Luxury resources. +1 Food with Civil Service, +1 Culture with Acoustics. Provides a 15% Combat Strength Defense modifier. Can only be built by the Portuguese.

---

## PRC

**Leader**: Deng Xiaoping  
**Drafter tier**: B

### Unique Ability: Household Responsibility System

+25% Production toward Granary, Water Mill, Aqueduct, Grocer, Stable, Hospital and Medical Lab.

### Unique Unit

#### Type 59 (replaces Tank)

*Combat Strength 75, Moves 5, Cost 450 (540), needs Combined Arms*

Unique Tank for the PRC. Cheaper than the Tank (it costs the same as a Landship), and it upgrades to Modern Armor for free.

### Unique Building

#### Township and Village Enterprise (replaces Factory)

*Cost 250 (330)*

Unique Factory for the PRC which is cheaper than a Factory. Like the Factory, one is needed in every city for the Center of Progress, which unlocks Ideology. City must have a Workshop.

It needs no technology: each Renaissance era technology you know allows one, and each Industrial era technology three more. In addition to the usual effects of a Factory, it provides +2 Production for each building in the city which is enabled by luxuries.

---

## Prussia

**Leader**: Frederick  
**Drafter tier**: C

### Unique Ability: Army with a State

All Prussian-trained land units receive Golden Age Points Golden Age from kills and may choose Prussian Virtue promotions upon leveling up.

### Unique Units

#### Landwehr (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 245, needs Dynamite*

Receives more experience, unlike the Rifleman it replaces.

#### Totenkopf Hussar (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 275, needs Military Science*

Receives a 25 HP Heal Upon killing a unit.

---

## Qin

**Leader**: Qin Shi Huang  
**Drafter tier**: B

### Unique Ability: Legalist Statecraft

When one of your units is killed, gain Culture equal to its base Combat Strength.

### Unique Unit

#### Nu Bing (replaces Composite Bowman)

*Combat Strength 7, Ranged Strength 11, Moves 2, Cost 80, needs Construction*

Classical ranged infantry Unit. Only the Qin may build it. This Unit starts with the Cover I and Ambush Formation I promotions and keeps them when upgraded, unlike the Composite Bowman which it replaces.

### Unique Building

#### Cast Iron Forge (replaces Forge)

*Cost 122, needs Engineering*

Unique Qin Forge replacement. +1 Iron resource. +15% Production when building Land Units and +20% when building Melee Units.

Each source of Iron worked by this City produces +1 Production.

Melee Units created in the city start with the Mass Produced promotion.

---

## Quebec

**Leader**: René Lévesque  
**Drafter tier**: B

### Unique Ability: Maîtres chez nous

+1 Culture and +1 Gold in a city for every 100 Gold spent in it. +1 Food in cities whose borders touch another of your cities. -1 Food in cities whose borders touch another player's.

### Unique Unit

#### Champlain (replaces Scout)

*Combat Strength 5, Moves 2, Cost 26*

Ignores terrain costs. The tile it stands on costs 50% less Gold to buy.

### Unique Building

#### Cabane à Sucre (replaces Brewery)

*Cost 100, needs Engineering*

Unique Brewery available to Quebec. Available at Engineering, only in a city with a Lumbermill. +2 Gold, +1 Happiness. +2 Gold from Wine, Coffee, Tea, Sugar and Salt. +1 Food and +1 Gold from each Lumbermill.

---

## R'lyeh

**Leader**: Cthulhu  
**Drafter tier**: C

### Unique Ability: The Stars Are Right

Holy Sites provide +1 Food and +1 Production.

### Unique Unit

#### Shoggoth (replaces Longswordsman)

*Combat Strength 21, Moves 2, Cost 150 (135), needs Steel*

Powerful Medieval infantry Unit. Only R'lyeh may build it. This Unit needs no Iron, can construct Roads, Forts, Mines and Quarries, is stronger against melee, gunpowder and mounted Units, weakens adjacent enemy Units and heals when it destroys an enemy Unit, unlike the Longswordsman which it replaces. Cannot take Cover.

### Unique Buildings

#### Blood Shrine (replaces Shrine)

*Cost 40, needs Pottery*

Unique R'lyeh Shrine replacement. +1 Science for every 3 Citizens in the city, at most +2 Science.

#### Temple of the Nameless City (replaces Temple)

*Cost 100, needs Philosophy*

Unique R'lyeh Temple replacement. Holy Sites worked by this city provide +2 Faith, +1 Gold and +1 Culture.

### Unique Improvement

#### R'lyeh Holy Site

---

## Rashidun

**Leader**: Umar  
**Drafter tier**: A

### Unique Ability: Founders of Islam

May build Mosques with production, without any religious beliefs.

### Unique Units

#### Zhaban (replaces Horseman)

*Combat Strength 11 (12), Moves 5 (4), Cost 85, needs Horseback Riding*

Unique Horseman available to Rashidun. Gains the Charge promotion and +1 Movement.

#### Mubarizun (replaces Swordsman)

*Combat Strength 14, Moves 3 (2), Cost 80, needs Iron Working*

Unique Swordsman available to Rashidun. +1 Movement and +100% Combat Strength when attacking into a tile with a Great General.

---

## Romania

**Leader**: Carol I  
**Drafter tier**: C

### Unique Ability: Nihil Sine Deo

All units have a +10% Combat bonus against wounded units. Cities generate 25% Culture more Culture during Golden Ages.

### Unique Unit

#### Vanator (replaces Gatling Gun)

*Combat Strength 23 (22), Ranged Strength 29 (28), Moves 2, Cost 245, needs Industrialization*

Unique Romanian Gatling Gun. Has a higher Combat strength, is cheaper and has 1 additional range.

### Unique Building

#### Painted Monastery (replaces Garden)

*Cost 85 (95), needs Drama and Poetry*

Unique Building for Romania. +20% Great People Generation in this City. Unlike the Garden that it replaces, it is Cheaper, provides an Great People Artist Point and yields +2 Faith and +1 Production. Does not require freshwater.

---

## Rome

**Leader**: Augustus Caesar  
**Drafter tier**: S

### Unique Ability: The Glory of Rome

+25% Production towards any buildings that already exist in the Capital.

### Unique Units

#### Legion (replaces Swordsman)

*Combat Strength 15 (14), Moves 2, Cost 80, needs Iron Working*

Strong, front-line land Unit of the Classical Era. Only the Romans may build it. This Unit has a higher Combat Strength than the Swordsman, which it replaces.

#### Ballista (replaces Catapult)

*Combat Strength 8 (7), Ranged Strength 11 (9), Moves 2, Cost 80, needs Mathematics*

Siege Unit that does major damage from a distance, but must set up prior to firing. Only the Romans may build it. This Unit has a higher Ranged Combat Strength than the Catapult, which it replaces.

---

## Russia

**Leader**: Catherine  
**Drafter tier**: S

### Unique Ability: Siberian Riches

Strategic Resources provide +1 Production.

### Unique Unit

#### Cossack (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 275, needs Military Science*

Mounted Unit capable of fighting toe-to-toe with contemporary infantry units.

Only the Russians may build it. This Unit has a combat bonus when fighting enemies that have already taken damage.

### Unique Building

#### Krepost (replaces Barracks)

*Cost 70 (75), needs Bronze Working*

+15 XP for all Units. Culture and Gold costs of acquiring new tiles reduced by 25% in this city.

---

## Scotland

**Leader**: Robert I Bruce  
**Drafter tier**: F

### Unique Ability: Flower of Scotland

+2 Production, +2 Science and +2 Culture from Writer's, Artist's and Musician's Guilds. +33% Great person generation in the Capital.

### Unique Unit

#### Gallowglass (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

Unique Scottish Riflemen. Available earlier, cheaper but slightly weaker. Receives the Altitude Training Promotion for Free and receives a bonus when fighting against fortified units and Cities.

### Unique Building

#### Ceilidh Hall (replaces Zoo)

*Cost 175 (200), needs Printing Press*

The Ceilidh Hall is a Renaissance-era building unique to the Celts, replacing the Opera House. It increases the city's Culture and Happiness.

---

## Shoshone

**Leader**: Pocatello  
**Drafter tier**: D

### Unique Ability: Sosoni Newe

Founded cities start with additional territory.

### Unique Unit

#### Comanche Riders (replaces Cavalry)

*Combat Strength 34, Moves 4, Cost 240 (275), needs Military Science*

Mounted unit that specializes in quick attacks. May only be built by the Shoshone.

### Unique Building

#### Hunting Grounds (replaces Granary)

*Cost 60, needs Pottery*

Each source of Wheat, Bananas, Deer, and Bison worked by this City produce +1 Food. Each source of Deer, Bison, and Furs worked by this City produce +1 Faith.

Allows Food to be moved from this city along trade routes inside your civilization.

---

## Siam

**Leader**: Ramkhamhaeng  
**Drafter tier**: B

### Unique Ability: Father Governs Children

+1 Food from tiles adjacent to rivers in the Capital.

### Unique Unit

#### Naresuan's Elephant (replaces Knight)

*Combat Strength 23 (20), Moves 3 (4), Cost 150, needs Chivalry*

Powerful Medieval Mounted Unit, weak to Pikemen. Only the Siamese may build it. This Unit receives a bonus against other mounted Units and has a higher Combat Strength than the Knight, which it replaces.

### Unique Building

#### Wat (replaces University)

*Cost 190, needs Education*

+2 Science from Jungle tiles worked by this City.

City must have a Library.

---

## Sim City

**Leader**: Rowboat  
**Drafter tier**: A

### Unique Ability: Simming to Space

While not at war with any civilization or city-state, +100% Food and +100% Production in all cities. +1 Science in each city for every building in it.

### Unique Unit

#### City Founder (replaces Settler)

*Moves 2, Cost 119*

Sim City Settler replacement. When it founds a city, you receive +10 Gold and +10 Golden Age points.

---

## Sioux

**Leader**: Sitting Bull  
**Drafter tier**: A

### Unique Ability: Seven Council Fires

+1 Food and Faith from Wheat.

### Unique Unit

#### Buffalo Hunter (replaces Composite Bowman)

*Combat Strength 8 (7), Ranged Strength 12 (11), Moves 2, Cost 80, needs Construction*

Classical ranged infantry Unit.

### Unique Improvement

#### Tipi

+1 Food, +1 Faith, and +1 Gold. May only be built on flat plains adjacent to a luxury resource. +1 Culture when adjacent to a city. +1 Food at Civil Service, +1 Faith at Theology, +1 Production at Steel.

---

## Skyrim

**Leader**: The Dragonborn  
**Drafter tier**: D

### Unique Ability: Dragonborn

+1 Faith per turn in each city that is producing a unit. Melee units may move after attacking.

### Unique Unit

#### Dovahkiin (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 75 (65), needs Bronze Working*

Skyrim Spearman replacement. Has Fus Ro Dah: an enemy that survives its attack is always pushed back, or takes extra damage if it cannot retreat, and it ignores the terrain defense of the enemy it attacks. Upgraded units keep Fus Ro Dah. Costs 75 Production instead of 65.

### Unique Building

#### Sovngarde (replaces Shrine)

*Cost 40, needs Pottery*

+1 Culture and +1 Gold. Units trained in a city with Sovngarde gain Faith equal to half their base Combat Strength when they are killed by an enemy in combat.

---

## Songhai

**Leader**: Askia  
**Drafter tier**: B

### Unique Ability: Ruler of the Niger River

Civilian units may cross rivers without paying extra movement cost.

### Unique Unit

#### Mandekalu Cavalry (replaces Knight)

*Combat Strength 20, Moves 4, Cost 135 (150), needs Chivalry*

Powerful Medieval Mounted Unit, weak to Pikemen. Only the Songhai may build it. This Unit is not penalized when attacking Cities, unlike the Knight which it replaces.

### Unique Building

#### Mud Pyramid Mosque (replaces Temple)

*Cost 100, needs Calendar*

Requires no Gold maintenance.

---

## Soviet Union

**Leader**: Mikhail Gorbachev  
**Drafter tier**: S

### Unique Ability: Industrial Relocation

When a city is captured, 50% of the Production cost of all buildings in the city is redistributed evenly as Production among all remaining cities. Workshops, Windmills, and Factories instead refunded 90% of their Production cost. Internal Trade Routes provide +2 Production.

### Unique Unit

#### Narodnoe Opolcheniye (replaces Rifleman)

*Combat Strength 33, Moves 2, Cost 184 (245), needs Rifling*

Unique Rifleman available to The Soviet Union. 25% cheaper to produce. Upon death, deals 10 damage to enemy units on or adjacent to this unit's death tile.

### Unique Building

#### State Workshop (replaces Workshop)

*Cost 85 (122), needs Metal Casting*

30% cheaper to construct. Provides +3 Production instead of +2.

---

## Spain

**Leader**: Isabella  
**Drafter tier**: C

### Unique Ability: Seven Cities of Gold

Doubles yield from Natural Wonders.

### Unique Unit

#### Tercio (replaces Musketman)

*Combat Strength 26 (24), Moves 2, Cost 170, needs Gunpowder*

Dominant military Unit of the Renaissance Era. Only Spain may build it. This Unit has a higher Combat Strength than the Musketman which it replaces, as well as the +20% Combat Strength bonus vs mounted units. However it is also more expensive to build.

### Unique Building

#### Plaza de Toros (replaces Circus)

*Cost 75, needs Trapping*

City must have an improved source of Horses, Ivory, or Cows nearby.

---

## Sparta

**Leader**: Leonidas  
**Drafter tier**: S

### Unique Ability: Agoge

+1 Food, +1 Culture, and +1 Gold in cities with a garrisoned unit.

### Unique Unit

#### Spartiate (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 65, needs Bronze Working*

Unique Spearman replacement. Only the Spartans may build it. Gains a 20% Combat Strength bonus when defending. Gains +2 Combat Strength when it moves adjacent to 3 enemy units and +5 Combat Strength when it moves adjacent to at least 4 enemy units.

### Unique Building

#### Spartan Barracks (replaces Barracks)

*Cost 75, needs Bronze Working*

Unique Barracks replacement. Only the Spartans may build it. Spawns a free Helot unit in its city upon finishing construction. Provides +2% Military Unit Production for every 5 Faith per turn this city generates.

---

## State Of Israel

**Leader**: David Ben-Gurion  
**Drafter tier**: A

### Unique Ability: Aliyah

Gain one Citizen Population in the Holy City when a foreign city converts to your religion for the first time.

### Unique Unit

#### Chalutz (replaces Settler)

*Moves 2, Cost 119*

Unique Settler available to the State of Israel. When the Chalutz founds a city, it will claim all first ring territory, even if another civilization owns it.

### Unique Improvement

#### Kibbutz

---

## Sumeria

**Leader**: Gilgamesh  
**Drafter tier**: D

### Unique Ability: Cradle of Civilization

+2 Culture in each city after researching Drama and Poetry.

### Unique Unit

#### Phalanx (replaces Spearman)

*Combat Strength 11, Moves 2, Cost 61 (65), needs Mining*

The Phalanx has a +50% combat bonus (instead of 25%) vs Mounted Units and a 50% bonus to flanking.

### Unique Building

#### Ziggurat (replaces Temple)

*Cost 90 (100), needs Philosophy*

In addition to the regular effects of a temple, the Ziggurat costs no maintenance and provides +2 Gold.

---

## Sweden

**Leader**: Gustavus Adolphus  
**Drafter tier**: F

### Unique Ability: Lion of the North

+25% Great Person points in all Cities. May build Swedish Arms in a City to spawn 2 Caroleans once per city at Chivalry.

### Unique Unit

#### Carolean (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

First gunpowder Unit of the game. Fairly cheap and powerful.

### Unique Buildings

#### Falu Gruva (replaces Ironworks)

*Cost 125, needs Machinery*

National Wonder (each player may build one)

Does not require to have built a Workshop in all Cities. The cost does not goes up the more cities there are in the empire. +1 Production and Food from Mines worked by this City.

#### Swedish Arms (replaces Eightfold Path to Nirvana)

*Cost 248 (-1), needs Chivalry*

Receive 2 Caroleans

---

## Switzerland

**Leader**: Henri Dufour  
**Drafter tier**: C

### Unique Ability: Swiss Banking

Merchant Specialists yield +2 Production, +2 Science, and +1 Culture.

### Unique Unit

#### Reisläufer (replaces Longswordsman)

*Combat Strength 20 (21), Moves 3 (2), Cost 135, needs Steel*

Unique unit for Switzerland. Cannot be constructed, instead available only as a bonus for completing a Reisläufer Post. Comparable in Combat Strength Strength to a Longswordsman, but moves further and generates Gold equal to twice the strength of defeated foes. Upgrades into Riflemen.

### Unique Building

#### Reisläufer Post (replaces Armory)

*Cost 175, needs Steel*

Unique building for Switzerland. Replaces the Armory. In addition to the typical perks, units trained in a City with a Reisläufer Post receive a combat and movement bonus while adjacent to Mountain tiles. Upon completion, a Reisläufer appears in the City. Costs no Gold maintenance.

---

## Teutonic Order

**Leader**: Konrad von Jungingen  
**Drafter tier**: S

### Unique Ability: Holy Castles

Gain a free Ordensburg in the Capital after researching Engineering. May Faith purchase walls and castles.

### Unique Unit

#### Komtur (replaces Great General)

*Moves 4*

Unique Great General available to The Teutonic Order. In addition to the normal effects of a Great General, the Komtur may spread its civilization's founded religion 2 times and not be expended.

### Unique Building

#### Ordensburg (replaces Castle)

*Cost 87 (175), needs Engineering*

Unique Castle available to The Teutonic Order. Unlocks at Engineering instead of Chivalry, is 50% cheaper to produce, and provides a base of +2 Production and +6 Faith.

---

## Texas

**Leader**: Mirabeau B. Lamar  
**Drafter tier**: A

### Unique Ability: Onwards! To the Rio Grande!

+2 Culture from cities settled on a river.

### Unique Unit

#### Texas Ranger (replaces Cavalry)

*Combat Strength 32 (34), Moves 4, Cost 250 (275), needs Metallurgy*

Unique Cavalry available to Texas. Slightly weaker, but unlocked at Metallurgy instead of Military Science.

Has access to a mission in which it may consume workers in friendly land to instantly heal this unit by +25hp for the cost of -1 Movement.

### Unique Building

#### The Alamo (replaces Shrine)

*Cost 37 (40), needs Pottery*

Unique Shrine available to Texas. Costs no Gold maintenance, is a bit cheaper to construct, and provides +1 Gold and +2 Faith. Additionally provides +1 Combat Strength to this city.

---

## The Empire

**Leader**: Karl Franz  
**Drafter tier**: D

### Unique Ability: Sigmar's Heirs

During a Golden Age, every building gives +1 Faith.

### Unique Units

#### Steam Tank (replaces Cavalry)

*Combat Strength 40 (34), Moves 3 (4), Cost 300 (275), needs Military Science*

Armored unit that replaces Cavalry. Stronger and slower. Requires 1 Iron. Adjacent enemy land units suffer -10% Combat Strength.

#### Greatsword (replaces Longswordsman)

*Combat Strength 22 (21), Moves 2, Cost 135, needs Steel*

Replaces the Longswordsman. 22 Combat Strength. +10% Combat Strength when adjacent to a friendly military unit.

#### Warrior Priest (replaces Swordsman)

*Combat Strength 14, Moves 2, needs Iron Working*

Replaces the Swordsman. Can only be bought with Faith. Requires no Iron. Killing an enemy unit gives Golden Age points equal to its Combat Strength.

---

## The Ogre Kingdoms

**Leader**: Greasus  
**Drafter tier**: F

### Unique Ability: The Great Hunger

+1 Food in a city for each of its trade routes to another civilization. Double Gold from capturing cities and clearing Barbarian encampments.

### Unique Unit

#### Irongut (replaces Knight)

*Combat Strength 23 (20), Moves 3 (4), Cost 150, needs Chivalry*

Replaces the Knight. 23 Combat Strength, 3 Movement, 150 Production. Requires 1 Horse. Heals 25 HP when it destroys an enemy unit.

### Unique Building

#### Maw Pit (replaces Temple)

*Cost 100, needs Philosophy*

+1 Food from worked Cow Cattle and Sheep. Requires a Shrine.

---

## Tibet

**Leader**: Ngawang Lobsang Gyatso  
**Drafter tier**: D

### Unique Ability: Eightfold Path to Nirvana

+1 Food, Production, Gold, Faith, Culture, and Science in the Capital. +5 Faith on Mountain Tiles.

### Unique Unit

#### Dalai Lama (replaces Great Prophet)

*Moves 4*

The Dalai Lama is the Tibetan replacement for the Great Prophet. It has 1 additional religion spread and can be expended to start a 9 turn Golden Age as long as you have founded a Religion.

### Unique Improvement

#### Monastery

---

## Tikal

**Leader**: Chak Tok Ich'aak I  
**Drafter tier**: A

### Unique Ability: Mutal

Jungle tiles provide +2 Production.

### Unique Unit

#### Ajaw (replaces Great General)

*Combat Strength 8, Ranged Strength 12, Moves 4*

Great Person unit that provides a combat bonus to nearby units. Only Tikal may build it. This Unit can make ranged attacks (Range 3) and earns Culture for each enemy unit it kills, unlike the Great General which it replaces.

### Unique Building

#### K'uh Nah (replaces Shrine)

*Cost 40, needs Pottery*

Unique Tikal Shrine replacement. Jungle tiles worked by this city provide +1 Faith and +1 Culture.

---

## Timurids

**Leader**: Timur  
**Drafter tier**: B

### Unique Ability: Ulugh Beg's Observatory

+15% Food, Production, Gold, Culture, Science and +5 Combat Strength in the Capital.

### Unique Unit

#### Marathi Rider (replaces Knight)

*Ranged Strength 19, Moves 4, Cost 150, needs Chivalry*

Unique Knight available to the Timurids. Functions as a short range bomber unit.

### Unique Building

#### Serai (replaces Market)

*Cost 100, needs Currency*

In addition to the regular effects of a Market, the Serai provides +1 Gold per 3 Citizens, increases the city's air unit capacity by 1 and allows units to fast travel between other cities with Serais with the Airlift function.

---

## Tokugawa Shogunate

**Leader**: Tokugawa Ieyasu  
**Drafter tier**: C

### Unique Ability: Bakuhan

Each Trade Route between your cities gives the destination +1 Science with a Library, +1 Gold with a Market, +1 Production with a Workshop and +1 Culture with an Amphitheater. Routes to other players give the origin 2 less Gold, to a minimum of 0.

### Unique Unit

#### Teppo Ashigaru (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 160 (170), needs Gunpowder*

Cheaper than the Musketman. +15% Combat Strength in friendly territory.

### Unique Building

#### Shukuba (replaces Caravansary)

*Cost 90, needs Horseback Riding*

Internal Food and Production Trade Routes from this city deliver +2 Food or +2 Production of the route’s yield. Land trade routes from this city have +50% range and +2 Gold. +2 Gold, +1 Culture and +1 Horse.

---

## Triumvirate

**Leader**: Marcus Licinius Crassus  
**Drafter tier**: B

### Unique Ability: Amicitia et Clientela

Units purchased with Gold cost 20% less. Military units purchased with Gold start with 15 XP. +2 Gold in cities with a garrisoned unit.

### Unique Unit

#### Legio Mercenaria (replaces Swordsman)

*Combat Strength 15 (14), Moves 2, Cost 80, needs Iron Working*

Strong, front-line land Unit of the Classical Era. Only the Triumvirate may build it. This Unit can only be purchased with Gold. It has a higher Combat Strength, can construct Roads and Forts and earns Gold from defeated enemies, unlike the Swordsman which it replaces.

### Unique Building

#### Cohors Vigilum (replaces Workshop)

*Cost 122, needs Metal Casting*

Unique Triumvirate Workshop replacement. Allows Production to be moved from this city along trade routes inside your civilization. +1 Gold for every 2 Citizens in the city. Requires no Gold maintenance.

---

## Turkey

**Leader**: Ataturk  
**Drafter tier**: F

### Unique Ability: Westernization

Amphitheaters and Opera Houses built 50% faster. These buildings provide +1 Science and +1 Production. Great Works provide +3 Production and +2 Science.

### Unique Unit

#### Mehmetçik Corps. (replaces Rifleman)

*Combat Strength 28 (33), Moves 2, Cost 225 (245), needs Acoustics*

Available at Acoustics, this unit is weaker and takes more damage than the Rifleman, which it replaces. Gains a bonus attacking and heals upon killing a unit.

### Unique Building

#### Altin Yolu Kervansarayi (replaces Caravansary)

*Cost 90, needs Horseback Riding*

+10% Great Person generation for each Caravan departing this city.

---

## Ukraine

**Leader**: Yaroslav I  
**Drafter tier**: C

### Unique Ability: Kyivan Rus

+1 Food from Strategic Resources. +1 Gold from Granaries and Watermills

### Unique Unit

#### Tachanka (replaces Cannon)

*Combat Strength 14, Ranged Strength 21 (22), Moves 4 (2), Cost 190 (210), needs Gunpowder*

Mounted ranged unit of the Renaissance Era. Unlike the Cannon it replaces, it does not need to set up before firing and has 4 Movement, but it has no bonus against Cities and cannot fire over obstacles.

### Unique Building

#### Knyaz Court (replaces Barracks)

*Cost 75, needs Construction*

Compared to a normal Barracks, it has a merchant slot, no maintenance and +2 Gold.

---

## Umayyads

**Leader**: Abd al-Malik  
**Drafter tier**: C

### Unique Ability: Diversified Armies

+4% Combat Strength for each adjacent unit of a different type.

### Unique Unit

#### Berber Horseman (replaces Horseman)

*Combat Strength 12, Moves 4, Cost 85, needs Horseback Riding*

Unique Horseman available to Umayyads. Receives +50% Combat Strength vs. Cities.

### Unique Building

#### Maktaba (replaces Library)

*Cost 75, needs Writing*

Unique Library available to Umayyads. Receives +2 Faith and +2 Culture

---

## United Kingdom

**Leader**: George V  
**Drafter tier**: D

### Unique Ability: She's My Queen

+10% Production and +1 Culture in cities celebrating 'We Love the King Day'.

### Unique Unit

#### Royal Marine (replaces Musketman)

*Combat Strength 24, Moves 2, Cost 170, needs Gunpowder*

Receive Blitz if trained during a WLTKD.

### Unique Building

#### Field Hospital (replaces Workshop)

*Cost 122, needs Metal Casting*

Provides all units trained in this city the Medic 1 promotion. Constructed 50% faster if the the city constructing it is undergoing a WLTKD.

Allows Food and Production to be moved from this city along trade routes inside your civilization.

---

## Uruguay

**Leader**: José Batlle  
**Drafter tier**: S

### Unique Ability: Defence of Joy

-1 Food and +2 Production from Cow Cattle. A node of Cow Cattle will spawn on a random tile around every current city after you have researched Chivalry.

### Unique Unit

#### Blandengue (replaces Knight)

*Combat Strength 20, Moves 4, Cost 150, needs Chivalry*

Unique Uruguayan replacement for the Knight. In addition to the normal effects of the Knight, receives the Blitz promotion.

### Unique Building

#### Saladero (replaces Granary)

*Cost 60, needs Pottery*

Unique Uruguayan replacement for the Granary. Provides +1 Production to Wheat, Deer, Bison, and Banana.

---

## Vandals

**Leader**: Genseric  
**Drafter tier**: D

### Unique Ability: North African Riches

After capturing a city for the first time, enter a 6 turn Golden Age. All units receive the Amphibious promotion.

### Unique Unit

#### Alani Horseman (replaces Horseman)

*Combat Strength 12, Moves 4, Cost 85, needs Horseback Riding*

Unique Horseman available to the Vandals. Receives no combat penalty and steals enemy Gold when attacking cities.

### Unique Building

#### Vandal Warcamp (replaces Barracks)

*Cost 75, needs Bronze Working*

Unique Barracks available to the Vandals. Gains a base +2 Faith and units trained during a Golden Age gain an additional +15XP.

---

## Venice

**Leader**: Enrico Dandolo  
**Drafter tier**: C

### Unique Ability: Serenissima

+1 Gold from Specialists and +2 Gold from each City Connection. Receive a free Great Merchant upon the discovery of Guilds.

### Unique Unit

#### Da Vinci's Tank (replaces Knight)

*Combat Strength 24 (20), Moves 3 (4), Cost 150, needs Chivalry*

First gunpowder Unit of the game. Fairly cheap and powerful.

### Unique Building

#### Grand Canal of Venice (replaces East India Company)

*Cost 125, needs Guilds*

National Wonder (each player may build one)

Must have built a Market in all Cities. The cost goes up the more cities there are in the empire. Gain two additional trade route slots, +8 Happiness and +20% Gold in the city in which it is built. Trade routes other players make to this city generate an extra 8 Gold for the city owner, and the trade route owner gains an additional 4 Gold.

---

## Wales

**Leader**: Owain Glyndwr  
**Drafter tier**: A

### Unique Ability: Rhyfelgyrch Gwyr Harlech

Sheep tiles yield +1 Food and +1 Gold.

### Unique Unit

#### Saethwyr (replaces Crossbowman)

*Combat Strength 13, Ranged Strength 17 (18), Moves 2, Cost 135, needs Machinery*

The Saethwyr replaces the Crossbowmen. It comes with the Indirect Fire promotion at the cost of 1 ranged combat strength.

### Unique Improvement

#### Caer

Must be built on Hills. Provides a 25% Combat Strength Defense modifier. +3 Gold, +1 Culture and +1 Production. +1 Culture with Acoustics.

---

## Wallachia

**Leader**: Vlad III Tepes  
**Drafter tier**: B

### Unique Ability: House of Dracul

Markets, Workshops and Universities each provide +1 Culture and +1 Gold and reduce population Unhappiness in their own city by 10% (30% with all three). Unique replacements count. Killing an enemy unit in or next to team territory gives Culture equal to its Combat Strength.

### Unique Unit

#### Viteaz (replaces Knight)

*Combat Strength 20, Moves 4, Cost 150, needs Chivalry*

Wallachian Knight replacement. Ignores enemy Zones of Control and heals 15 additional HP when pillaging a non-route improvement (35 HP instead of the normal 20, up to missing HP). Keeps both abilities on upgrade.

### Unique Improvement

#### Fortified Church

Unique Wallachian tile improvement. Enemy units at war with its owner have -10% Combat Strength while directly adjacent to an unpillaged Fortified Church; multiple churches do not stack. +1 Production and +1 Faith; +1 Gold with Guilds, +1 Culture with Chivalry, +1 additional Production with Chemistry. Built in team territory, on flat land or Hills, including resources (connects them without adding other improvements' yields). No two may be adjacent. Construction removes Forest, Jungle and Marsh. Pillaging disables its effects until repaired.

---

## Washington

**Leader**: Bill Gates  
**Drafter tier**: D

### Unique Ability: Chopping Down the Old Growths

Chopping Forests/Jungles/Marshes provides extra Production.

### Unique Buildings

#### Costco (replaces Market)

*Cost 100, needs Currency*

In addition to the regular effects of a Market, provides +1 Food and +1 Happiness.

#### Starbucks (replaces Caravansary)

*Cost 100 (90), needs Civil Service*

Unique Caravansary available to Washington. Unlocked at Civil Service instead of Horseback Riding and costs a bit more Production. Upon finishing construction, all Bonus resources part of this city will be converted to Coffee. +1 Gold from Coffee. Additionally, all units trained in this city receive the Coffee Rush promotion for 5 turns after they are trained.

---

## Zimbabwe

**Leader**: Nyatsimba Mutota  
**Drafter tier**: B

### Unique Ability: Great Zimbabwe

+25% Production towards buildings and military units in the Capital

### Unique Unit

#### Shona Warrior (replaces Warrior)

*Combat Strength 9 (8), Moves 2, Cost 40*

Replaces the Warrior. This unit is slightly stronger and may build farms and quarries

### Unique Building

#### Stone Mason (replaces Stone Works)

*Cost 75, needs Calendar*

Replaces the Stone Works. In addition to the typical perks, provides +1 Culture to Quarry resources. Provides no Happiness.

---

## Zulus

**Leader**: Shaka  
**Drafter tier**: A

### Unique Ability: Iklwa

Melee units cost 50% less maintenance. All units require 25% less experience to earn their next promotion.

### Unique Unit

#### Impi (replaces Pikeman)

*Combat Strength 16, Moves 2, Cost 110, needs Civil Service*

Specialized in defeating Knights and other mounted units. Only the Zulu may build it. Also performs a first-strike ranged attack before combat.

### Unique Building

#### Ikanda (replaces Barracks)

*Cost 75, needs Bronze Working*

Unique Zulu Barracks replacement. Grants unique promotions to pre-gunpowder melee units.

---

## Unused civilizations

Still in the game's data, but named "zz..." (listed last in the lobby) and never drafted: Anthropic, Barbarians, Camelot, Feline Empire, Galax, Olmec, Vietnam.
