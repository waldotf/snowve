-------------------------------------------------
-- Civs of the lobby drafter (UI/SnowveDrafter.lua): every playable civ's tier (S best to D) and power
-- rating (about 1 to 5; drafting By Rating draws the civs closest to a target rating). Maintained here.
-- When a civ is added or rebalanced, ask the mod's author for its tier and rating before changing its line;
-- tests/verify_xml.py fails while a playable civ has no line here or in SnowveNotDraftedCivs at the end
-- (check_draft_civs). Keep the tiers about the
-- same size: propose moves between neighbouring tiers to the author too (Claude.md, "Civ drafter").
-- Sorted by tier, then rating. Order matters only within this patch: the lobby stores drafted civs as
-- positions in this list, so every player needs the same list (the patch check warns otherwise). Between
-- equal ratings, the civ listed first is drawn first.
-------------------------------------------------
SnowveDraftCivs = {
	-- Tier S
	{ Type = "CIVILIZATION_MC_NABATEA", Tier = "S", Rating = 5.00 },	-- Nabataea
	{ Type = "CIVILIZATION_ZULU", Tier = "S", Rating = 5.00 },	-- Zulus
	{ Type = "CIVILIZATION_CB_AGUINALDOPH", Tier = "S", Rating = 4.94 },	-- Philippines
	{ Type = "CIVILIZATION_INCA", Tier = "S", Rating = 4.89 },	-- Inca
	{ Type = "CIVILIZATION_ROME", Tier = "S", Rating = 4.81 },	-- Rome
	{ Type = "CIVILIZATION_US_WALES", Tier = "S", Rating = 4.81 },	-- Wales
	{ Type = "CIVILIZATION_SIAM", Tier = "S", Rating = 4.67 },	-- Siam
	{ Type = "CIVILIZATION_MONGOL", Tier = "S", Rating = 4.56 },	-- Mongolia
	{ Type = "CIVILIZATION_BURMA", Tier = "S", Rating = 4.55 },	-- Burma
	{ Type = "CIVILIZATION_MC_MAURYA", Tier = "S", Rating = 4.53 },	-- Maurya
	{ Type = "CIVILIZATION_CALI", Tier = "S", Rating = 4.50 },	-- California
	{ Type = "CIVILIZATION_SPAIN", Tier = "S", Rating = 4.44 },	-- Spain
	{ Type = "CIVILIZATION_MC_LITE_MOOR", Tier = "S", Rating = 4.40 },	-- Moors
	{ Type = "CIVILIZATION_ENGLAND", Tier = "S", Rating = 4.39 },	-- England
	{ Type = "CIVILIZATION_GAUL", Tier = "S", Rating = 4.33 },	-- Gauls
	{ Type = "CIVILIZATION_CHINA", Tier = "S", Rating = 4.17 },	-- China
	{ Type = "CIVILIZATION_AMERICA", Tier = "S", Rating = 4.17 },	-- America
	{ Type = "CIVILIZATION_CARTHAGE", Tier = "S", Rating = 4.17 },	-- Carthage
	{ Type = "CIVILIZATION_MACEDON", Tier = "S", Rating = 4.13 },	-- Macedonia
	{ Type = "CIVILIZATION_NETHERLANDS", Tier = "S", Rating = 4.13 },	-- Netherlands
	{ Type = "CIVILIZATION_VATICAN", Tier = "S", Rating = 4.07 },	-- Papal States
	{ Type = "CIVILIZATION_HAN", Tier = "S", Rating = 4.00 },	-- Han
	{ Type = "CIVILIZATION_GERMANY", Tier = "S", Rating = 3.97 },	-- Germany
	-- Tier A
	{ Type = "CIVILIZATION_MAYA", Tier = "A", Rating = 3.95 },	-- Maya
	{ Type = "CIVILIZATION_BELGIUM", Tier = "A", Rating = 3.94 },	-- Belgium
	{ Type = "CIVILIZATION_ETHIOPIA", Tier = "A", Rating = 3.94 },	-- Ethiopia
	{ Type = "CIVILIZATION_FINNS", Tier = "A", Rating = 3.91 },	-- Finland
	{ Type = "CIVILIZATION_CROATIA", Tier = "A", Rating = 3.85 },	-- Croatia
	{ Type = "CIVILIZATION_ROC_QUEBEC", Tier = "A", Rating = 3.85 },	-- Quebec
	{ Type = "CIVILIZATION_HUNS", Tier = "A", Rating = 3.78 },	-- Huns
	{ Type = "CIVILIZATION_DENMARK", Tier = "A", Rating = 3.76 },	-- Denmark
	{ Type = "CIVILIZATION_HORDE", Tier = "A", Rating = 3.75 },	-- Golden Horde
	{ Type = "CIVILIZATION_RUSSIA", Tier = "A", Rating = 3.75 },	-- Russia
	{ Type = "CIVILIZATION_LITE_AKKAD", Tier = "A", Rating = 3.72 },	-- Akkad
	{ Type = "CIVILIZATION_CELTS", Tier = "A", Rating = 3.72 },	-- Celts
	{ Type = "CIVILIZATION_IRAN", Tier = "A", Rating = 3.72 },	-- Iran
	{ Type = "CIVILIZATION_LEXICO", Tier = "A", Rating = 3.69 },	-- Mexico
	{ Type = "CIVILIZATION_ARGENTINA", Tier = "A", Rating = 3.67 },	-- Argentina
	{ Type = "CIVILIZATION_VIET", Tier = "A", Rating = 3.63 },	-- Vietnam
	{ Type = "CIVILIZATION_MC_MAORI", Tier = "A", Rating = 3.63 },	-- Maori
	{ Type = "CIVILIZATION_MC_NEW_ZEALAND", Tier = "A", Rating = 3.63 },	-- New Zealand
	{ Type = "CIVILIZATION_GREECE", Tier = "A", Rating = 3.61 },	-- Greece
	{ Type = "CIVILIZATION_TIBET", Tier = "A", Rating = 3.55 },	-- Tibet
	{ Type = "CIVILIZATION_CHILE", Tier = "A", Rating = 3.53 },	-- Chile
	{ Type = "CIVILIZATION_ISRAEL", Tier = "A", Rating = 3.50 },	-- Israel
	-- Tier B
	{ Type = "CIVILIZATION_BRUNE", Tier = "B", Rating = 3.50 },	-- Brunei
	{ Type = "CIVILIZATION_AUSTRALIA", Tier = "B", Rating = 3.50 },	-- Australia
	{ Type = "CIVILIZATION_PRC", Tier = "B", Rating = 3.50 },	-- PRC
	{ Type = "CIVILIZATION_MC_TONGA", Tier = "B", Rating = 3.50 },	-- Tonga
	{ Type = "CIVILIZATION_FRANKS", Tier = "B", Rating = 3.50 },	-- Franks
	{ Type = "CIVILIZATION_MC_ZIMBABWE", Tier = "B", Rating = 3.50 },	-- Zimbabwe
	{ Type = "CIVILIZATION_KHMER", Tier = "B", Rating = 3.50 },	-- Khmer
	{ Type = "CIVILIZATION_ANGLICAN", Tier = "B", Rating = 3.46 },	-- Anglican England
	{ Type = "CIVILIZATION_INDIA", Tier = "B", Rating = 3.44 },	-- India
	{ Type = "CIVILIZATION_UC_CUBA_BATISTA", Tier = "B", Rating = 3.44 },	-- Cuba
	{ Type = "CIVILIZATION_BULGARIA", Tier = "B", Rating = 3.44 },	-- Bulgaria
	{ Type = "CIVILIZATION_LITHUANIA", Tier = "B", Rating = 3.40 },	-- Lithuania
	{ Type = "CIVILIZATION_VEGAS", Tier = "B", Rating = 3.40 },	-- Las Vegas
	{ Type = "CIVILIZATION_KOREA", Tier = "B", Rating = 3.38 },	-- Korea
	{ Type = "CIVILIZATION_SUMER", Tier = "B", Rating = 3.38 },	-- Sumeria
	{ Type = "CIVILIZATION_AYYUBID", Tier = "B", Rating = 3.35 },	-- Ayyubids
	{ Type = "CIVILIZATION_IROQUOIS", Tier = "B", Rating = 3.33 },	-- Iroquois
	{ Type = "CIVILIZATION_MC_OMAN", Tier = "B", Rating = 3.29 },	-- Oman
	{ Type = "CIVILIZATION_AKSUM", Tier = "B", Rating = 3.28 },	-- Aksum
	{ Type = "CIVILIZATION_POLAND", Tier = "B", Rating = 3.25 },	-- Poland
	{ Type = "CIVILIZATION_OTTOMAN", Tier = "B", Rating = 3.20 },	-- Ottomans
	{ Type = "CIVILIZATION_SHOSHONE", Tier = "B", Rating = 3.19 },	-- Shoshone
	{ Type = "CIVILIZATION_JURCHEN", Tier = "B", Rating = 3.19 },	-- Manchuria
	-- Tier C
	{ Type = "CIVILIZATION_AZTEC", Tier = "C", Rating = 3.17 },	-- Aztecs
	{ Type = "CIVILIZATION_EGYPT", Tier = "C", Rating = 3.17 },	-- Egypt
	{ Type = "CIVILIZATION_NUBIA", Tier = "C", Rating = 3.13 },	-- Nubia
	{ Type = "CIVILIZATION_UKRAINE", Tier = "C", Rating = 3.13 },	-- Ukraine
	{ Type = "CIVILIZATION_ITALY", Tier = "C", Rating = 3.06 },	-- Italy
	{ Type = "CIVILIZATION_MC_ROMANIA", Tier = "C", Rating = 2.94 },	-- Romania
	{ Type = "CIVILIZATION_SONGHAI", Tier = "C", Rating = 2.94 },	-- Songhai
	{ Type = "CIVILIZATION_SIOUX", Tier = "C", Rating = 2.93 },	-- Sioux
	{ Type = "CIVILIZATION_IRELAND", Tier = "C", Rating = 2.89 },	-- Ireland
	{ Type = "CIVILIZATION_HITTITE", Tier = "C", Rating = 2.78 },	-- Hittites
	{ Type = "CIVILIZATION_MODERN_JAPAN", Tier = "C", Rating = 2.70 },	-- Japan
	{ Type = "CIVILIZATION_PERSIA", Tier = "C", Rating = 2.69 },	-- Persia
	{ Type = "CIVILIZATION_JAPAN", Tier = "C", Rating = 2.67 },	-- Tokugawa Shogunate
	{ Type = "CIVILIZATION_NORSK", Tier = "C", Rating = 2.60 },	-- Norway
	{ Type = "CIVILIZATION_LEU_BOLIVIA_BELZU", Tier = "C", Rating = 2.59 },	-- Bolivia
	{ Type = "CIVILIZATION_MYSORE", Tier = "C", Rating = 2.56 },	-- Mysore
	{ Type = "CIVILIZATION_PRUSSIA", Tier = "C", Rating = 2.53 },	-- Prussia
	{ Type = "CIVILIZATION_MALAGASY", Tier = "C", Rating = 2.47 },	-- Madagascar
	{ Type = "CIVILIZATION_BYZANTIUM", Tier = "C", Rating = 2.41 },	-- Byzantium
	{ Type = "CIVILIZATION_TIMUR", Tier = "C", Rating = 2.40 },	-- Timurids
	{ Type = "CIVILIZATION_GOTH", Tier = "C", Rating = 2.39 },	-- Goths
	{ Type = "CIVILIZATION_HUNGARY", Tier = "C", Rating = 2.39 },	-- Hungary
	{ Type = "CIVILIZATION_ARMENIA", Tier = "C", Rating = 2.33 },	-- Armenia
	-- Tier D
	{ Type = "CIVILIZATION_BABYLON", Tier = "D", Rating = 2.33 },	-- Babylon
	{ Type = "CIVILIZATION_CANADA", Tier = "D", Rating = 2.33 },	-- Canada
	{ Type = "CIVILIZATION_NORM", Tier = "D", Rating = 2.31 },	-- Normandy
	{ Type = "CIVILIZATION_AUSTRIA", Tier = "D", Rating = 2.28 },	-- Austria
	{ Type = "CIVILIZATION_KONGO", Tier = "D", Rating = 2.19 },	-- Kongo
	{ Type = "CIVILIZATION_PHOENICIAN", Tier = "D", Rating = 2.13 },	-- Phoenicia
	{ Type = "CIVILIZATION_MOROCCO", Tier = "D", Rating = 2.13 },	-- Morocco
	{ Type = "CIVILIZATION_JER", Tier = "D", Rating = 2.07 },	-- Jerusalem
	{ Type = "CIVILIZATION_PORTUGAL", Tier = "D", Rating = 2.07 },	-- Portugal
	{ Type = "CIVILIZATION_ASSYRIA", Tier = "D", Rating = 2.06 },	-- Assyria
	{ Type = "CIVILIZATION_LEKBOERS", Tier = "D", Rating = 2.06 },	-- Boers
	{ Type = "CIVILIZATION_MC_SCOTLAND", Tier = "D", Rating = 2.06 },	-- Scotland
	{ Type = "CIVILIZATION_SWEDEN", Tier = "D", Rating = 2.06 },	-- Sweden
	{ Type = "CIVILIZATION_SWISS", Tier = "D", Rating = 1.94 },	-- Switzerland
	{ Type = "CIVILIZATION_ARABIA", Tier = "D", Rating = 1.89 },	-- Arabia
	{ Type = "CIVILIZATION_INDONESIA", Tier = "D", Rating = 1.88 },	-- Indonesia
	{ Type = "CIVILIZATION_UC_TURKEY", Tier = "D", Rating = 1.88 },	-- Turkey
	{ Type = "CIVILIZATION_FRANCE", Tier = "D", Rating = 1.83 },	-- France
	{ Type = "CIVILIZATION_VENEZ", Tier = "D", Rating = 1.80 },	-- Venice
	{ Type = "CIVILIZATION_MC_KILWA", Tier = "D", Rating = 1.67 },	-- Kilwa
	{ Type = "CIVILIZATION_CAMELOT", Tier = "D", Rating = 1.48 },	-- Camelot
	{ Type = "CIVILIZATION_BRAZIL", Tier = "D", Rating = 1.47 },	-- Brazil
	{ Type = "CIVILIZATION_UAE", Tier = "D", Rating = 1.14 },	-- The UAE
	{ Type = "CIVILIZATION_POLYNESIA", Tier = "D", Rating = 1.13 },	-- Polynesia
};

-- Playable civs the drafter leaves out on purpose (the author's call): never drafted, still pickable by hand.
-- The drafter doesn't read this; it tells tests/verify_xml.py that their missing tier is deliberate.
-- docs/Civilizations.md gives them "**Drafter tier**: not drafted".
SnowveNotDraftedCivs = {
	{ Type = "CIVILIZATION_ANTHROPIC" },	-- Anthropic
	{ Type = "CIVILIZATION_OREGON" },	-- Oregon
};
