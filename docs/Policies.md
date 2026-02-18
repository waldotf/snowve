# Policies and Ideologies Reference

Source of truth used: `Override/CIV5Units.xml` + `Override/CIV5Units_Mongol.xml` (last definition wins when duplicated in Mongol).

Notes:
- For requirements, this doc lists explicit policy prerequisites from `Policy_PrereqPolicies`.
- For ideologies, tenets are grouped by `Level` (Tier 1/2/3).

## Table of Contents
- [Tradition](#tradition)
- [Liberty](#liberty)
- [Honor](#honor)
- [Piety](#piety)
- [Patronage](#patronage)
- [Aesthetics](#aesthetics)
- [Commerce](#commerce)
- [Exploration](#exploration)
- [Rationalism](#rationalism)
- [Freedom](#freedom)
- [Order](#order)
- [Autocracy](#autocracy)

## Tradition
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Tradition grants 3 [ICON_CULTURE] Culture in the [ICON_CAPITAL] Capital. Unlocks building the Hanging Gardens.
- Finisher (complete tree): Adopting all Policies in the Tradition tree will grant +15% [ICON_FOOD] Growth and a free Aqueduct in your first 5 cities. It also gives +2 [ICON_PRODUCTION] Production and +1 [ICON_HAPPINESS_1] Happiness from National Wonders, and allows the purchase of one [ICON_GREAT_ENGINEER] Great Engineer or one [ICON_GREAT_GENERAL] Great General with [ICON_PEACE] Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Aristocracy** (`POLICY_ARISTOCRACY`)
  - Requirements: none
  - Effect: Aristocracy +33% [ICON_PRODUCTION] Production when building National Wonders and +1 [ICON_HAPPINESS_1] Happiness for every 9 [ICON_CITIZEN] Citizens in a City.
- **Landed Elite** (`POLICY_LANDED_ELITE`)
  - Requirements: POLICY_LEGALISM
  - Effect: Landed Elite +15% [ICON_FOOD] Growth and +2 [ICON_FOOD] Food in the [ICON_CAPITAL] Capital.
- **Legalism** (`POLICY_LEGALISM`)
  - Requirements: none
  - Effect: Legalism Provides a free culture building in your first 5 cities, and greatly expands the rate and reduces the cost of border growth in all cities. +3 [ICON_CULTURE] Culture from National Wonders. Provides a free Worker.
- **Monarchy** (`POLICY_MONARCHY`)
  - Requirements: POLICY_LEGALISM
  - Effect: Monarchy +1 [ICON_GOLD] Gold, +1 [ICON_CULTURE] Culture and -1 [ICON_HAPPINESS_4] Unhappiness for every 2 [ICON_CITIZEN] Citizens in the [ICON_CAPITAL] Capital.
- **Oligarchy** (`POLICY_OLIGARCHY`)
  - Requirements: none
  - Effect: Oligarchy +1 [ICON_FOOD] Food from Specialists. Garrisoned units cost no maintenance and cities with a garrison gain +50% [ICON_RANGE_STRENGTH] Ranged Combat Strength.

## Liberty
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Liberty will provide 1 [ICON_CULTURE] Culture per city. Unlocks building the Pyramids.
- Finisher (complete tree): Adopting all policies in the Liberty tree will grant a free [ICON_GREAT_PEOPLE] Great Person of your choice near the [ICON_CAPITAL] Capital. All cities gain +33% [ICON_PRODUCTION] Production towards National Wonders and +15% [ICON_PRODUCTION] Production towards any building required for a National Wonder.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Republic** (`POLICY_REPUBLIC`)
  - Requirements: none
  - Effect: Republic +1 [ICON_PRODUCTION] Production in every City and +5% [ICON_PRODUCTION] Production in cities when constructing Buildings.
- **Collective Rule** (`POLICY_COLLECTIVE_RULE`)
  - Requirements: POLICY_REPUBLIC
  - Effect: Collective Rule Speeds the training of Settlers by 50% in the [ICON_CAPITAL] Capital and a free Settler appears near the [ICON_CAPITAL] Capital.
- **Representation** (`POLICY_REPRESENTATION`)
  - Requirements: POLICY_CITIZENSHIP
  - Effect: Representation Each city you found will increase the [ICON_CULTURE] Culture cost of policies by 33% less than normal. Starts a [ICON_GOLDEN_AGE] Golden Age.
- **Citizenship** (`POLICY_CITIZENSHIP`)
  - Requirements: none
  - Effect: Citizenship Tile improvement construction rate increased by 25% and a Worker appears near the [ICON_CAPITAL] Capital.
- **Meritocracy** (`POLICY_MERITOCRACY`)
  - Requirements: POLICY_CITIZENSHIP
  - Effect: Meritocracy +1 [ICON_HAPPINESS_1] Happiness and +15% [ICON_GOLD] Gold income from [ICON_CONNECTED] City Connections. -5% [ICON_HAPPINESS_4] Unhappiness from [ICON_CITIZEN] Citizens in non-occupied Cities.

## Honor
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Honor grants +1 [ICON_CULTURE] Culture in the capital. +1 [ICON_PRODUCTION] Production from Citadels, and a free [ICON_GREAT_GENERAL] Great General. Newly founded cities start with a [ICON_GREAT_GENERAL] Great General. Unlocks building the Temple of Artemis.
- Finisher (complete tree): Adopting all policies in the Honor tree will cause Citadels provide +1 [ICON_PRODUCTION] Production and +1 [ICON_FOOD] Food. One [ICON_GREAT_GENERAL] Great General or [ICON_GREAT_ENGINEER] Great Engineer can be purchased with [ICON_PEACE] Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Military Tradition** (`POLICY_MILITARY_TRADITION`)
  - Requirements: POLICY_WARRIOR_CODE
  - Effect: Military Tradition +50% [ICON_PRODUCTION] towards building Colosseums. Colosseums provide +1 [ICON_FOOD] food and +1 [ICON_GOLD] gold. Courthouses provide +3 [ICON_FOOD] Food, +3 [ICON_PRODUCTION] Production, and +3 [ICON_GOLD] Gold and are built in half the usual time.
- **Warrior Code** (`POLICY_WARRIOR_CODE`)
  - Requirements: none
  - Effect: Warrior Code 4 units are maintenance free. Citadels provide +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold.
- **Discipline** (`POLICY_DISCIPLINE`)
  - Requirements: POLICY_WARRIOR_CODE, POLICY_PROFESSIONAL_ARMY
  - Effect: Discipline Citadels provide +1 [ICON_FOOD] Food. Provides a free [ICON_GREAT_GENERAL] Great General.
- **Professional Army** (`POLICY_PROFESSIONAL_ARMY`)
  - Requirements: none
  - Effect: Professional Army +100% [ICON_PRODUCTION] Towards Barracks; 50% Production Towards Armories and Military Academies. They each provide +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture.
- **Military Caste** (`POLICY_MILITARY_CASTE`)
  - Requirements: POLICY_PROFESSIONAL_ARMY
  - Effect: Military Caste +100% [ICON_PRODUCTION] towards building Heroic Epic and Circus Maximus and each provide +4 [ICON_GOLD] Gold, +4 [ICON_CULTURE] Culture, and +4 [ICON_PRODUCTION] Production. Each National Wonder provides +4 [ICON_HAPPINESS_1] Happiness.

## Piety
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Piety provides you with +1 [ICON_CULTURE] Culture and +1 [ICON_PEACE] Faith in the [ICON_CAPITAL] Capital and allows you to build Shrines and Temples in half the usual time. Unlocks building the Great Mosque of Djenne.
- Finisher (complete tree): Adopting all Policies in the Piety tree causes a Great Prophet to appear and provides +4 [ICON_HAPPINESS_1] from the Grand Temple. Holy Sites provide +1 [ICON_FOOD] Food and +3 [ICON_CULTURE] Culture. Provides a free garden in your first 32 cities.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Mandate of Heaven** (`POLICY_MANDATE_OF_HEAVEN`)
  - Requirements: none
  - Effect: Mandate of Heaven +1 [ICON_PEACE] Faith in the Capital and +1 [ICON_HAPPINESS_1] Happiness from each Temple. 20% discount on all purchases of religious units and buildings with [ICON_PEACE] Faith.
- **Reformation** (`POLICY_REFORMATION`)
  - Requirements: POLICY_ORGANIZED_RELIGION
  - Effect: Reformation +1 [ICON_FOOD] Food and +1 [ICON_PRODUCTION] Production from Temples. +1 [ICON_FOOD] Food from the Palace, +2 [ICON_FOOD] from the Holy City, and +6 [ICON_PRODUCTION] Production from the Grand Temple. If you founded a religion, gain a bonus Reformation belief.
- **Organized Religion** (`POLICY_ORGANIZED_RELIGION`)
  - Requirements: none
  - Effect: Organized Religion +1 [ICON_PEACE] Faith and +1 [ICON_CULTURE] Culture from Shrines and Temples. +4 [ICON_PEACE] Faith and +4 [ICON_CULTURE] Culture from the Grand Temple.
- **Religious Tolerance** (`POLICY_FREE_RELIGION`)
  - Requirements: POLICY_ORGANIZED_RELIGION
  - Effect: Religious Tolerance Cities with a majority religion also get the Pantheon belief bonus of that city's second most popular religion. +2 [ICON_RESEARCH] Science from each Temple. +25% [ICON_RESEARCH] Science from the Grand Temple.
- **Theocracy** (`POLICY_THEOCRACY`)
  - Requirements: none
  - Effect: Theocracy +1 [ICON_GOLD] Gold from each Shrine and Temple. Holy Sites provide +3 [ICON_GOLD] Gold. The Grand Temple boosts [ICON_GOLD] Gold output in its city by 33%.

## Patronage
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Patronage allows the construction of 2 Supermarkets and 1 Embassay. Unlocks building the Forbidden Palace.
- Finisher (complete tree): Adopting all policies in the Patronage tree will grant +10% [ICON_FOOD] Food, [ICON_PRODUCTION] Production, and [ICON_RESEARCH] Science in the [ICON_CAPITAL] Capital and the Embassay and allows purchasing of 1 [ICON_GREAT_PEOPLE] great person of every kind with exception to a scientist in the [ICON_CAPITAL] Capital.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Cultural Diplomacy** (`POLICY_CULTURAL_DIPLOMACY`)
  - Requirements: none
  - Effect: Cultural Diplomacy +2 [ICON_CULTURE] Culture and +2 [ICON_PEACE] Faith from Manufactories, Holy Sites, Citadels, Festivals, and Farmer's Markets, and a free [ICON_GREAT_MUSICIAN] Great Musician.
- **Philanthropy** (`POLICY_PHILANTHROPY`)
  - Requirements: POLICY_CULTURAL_DIPLOMACY
  - Effect: Philanthropy -12% [ICON_HAPPINESS_4] Unhappiness from [ICON_CITIZEN] Citizens in non-occupied Cities. Grants a free [ICON_GREAT_MERCHANT] Great Merchant.
- **Consulates** (`POLICY_CONSULATES`)
  - Requirements: POLICY_SCHOLASTICISM, POLICY_PHILANTHROPY
  - Effect: Consulates Grants a free [ICON_GREAT_PEOPLE] Great Patron, [ICON_GREAT_MUSICIAN] Great Musician, [ICON_GREAT_ENGINEER] Great Engineer, [ICON_GREAT_ARTIST] Great Artist, and Great Prophet.
- **Merchant Confederacy** (`POLICY_MERCHANT_CONFEDERACY`)
  - Requirements: none
  - Effect: Merchant Confederacy The rate at which [ICON_GREAT_PEOPLE] Great People are born in the capital is increased by 20%. The Embassy provides +10% [ICON_FOOD] Food, [ICON_PRODUCTION] Production, and [ICON_RESEARCH] Science. Provides a free [ICON_GREAT_PEOPLE] Great Patron.
- **Scholasticism** (`POLICY_SCHOLASTICISM`)
  - Requirements: POLICY_MERCHANT_CONFEDERACY, POLICY_CULTURAL_DIPLOMACY
  - Effect: Scholasticism +1 [ICON_PRODUCTION] Production, +1 [ICON_FOOD] Food, and +1 [ICON_RESEARCH] Science from Manufactories, Holy Sites, Festivals, and Farmer's Markets. Provides a free [ICON_GREAT_ENGINEER] Great Engineer.

## Aesthetics
- Era requirement: `ERA_CLASSICAL`
- Opener (adopt branch): Adopting Aesthetics allows you to earn [ICON_GREAT_WRITER] Great Writers, [ICON_GREAT_ARTIST] Artists and [ICON_GREAT_MUSICIAN] Musicians 25% faster; additionally, Writer's, Artist's, and Musician's Guilds each provide +3 [ICON_FOOD] Food. Unlocks building Uffizi.
- Finisher (complete tree): Adopting all policies doubles both the speed at which Archaeologists are trained and the theming bonus you receive from Museums and Wonders. It also reveals Hidden Antiquity Sites and and allows the purchase of Great Writers, Artists, or Musicians with [ICON_PEACE] Faith starting in the Industrial Era. Grants 1 free Social Policy upon completing the tree.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Cultural Exchange** (`POLICY_ETHICS`)
  - Requirements: POLICY_CULTURAL_CENTERS
  - Effect: Cultural Exchange A Great Writer appears. +1 [ICON_CULTURE] Culture from every Trading Post, Moai, Brazilwood Camp, Chateau, Caer, Entrepot, Kasbah, Motte and Bailey and Great Person tile improvement. Monuments, Amphitheaters, Opera Houses, Museums, and Broadcast Towers provide +1 [ICON_RESEARCH] Science.
- **Fine Arts** (`POLICY_FINE_ARTS`)
  - Requirements: POLICY_ETHICS
  - Effect: Fine Arts Provides a free Scriptorium, Gallery, and Conservatory in all cities. Amphitheaters, Opera Houses, Museums, and Broadcast Towers increase city [ICON_TOURISM] Tourism output by 20%.
- **Cultural Centers** (`POLICY_CULTURAL_CENTERS`)
  - Requirements: none
  - Effect: Cultural Centers + 100% [ICON_PRODUCTION] Production towards Amphiteaters, Opera Houses, Museums, and Broadcast Towers.
- **Artistic Genius** (`POLICY_ARTISTIC_GENIUS`)
  - Requirements: POLICY_CULTURAL_CENTERS
  - Effect: Artistic Genius A Great Artist appears. Great Works provide +3 [ICON_FOOD] Food and +3 [ICON_RESEARCH] Science and every Festival yields +2 [ICON_RESEARCH] Science
- **Flourishing of the Arts** (`POLICY_FLOURISHING_OF_ARTS`)
  - Requirements: POLICY_ARTISTIC_GENIUS
  - Effect: Flourishing of the Arts +1 [ICON_CULTURE] Culture and +1 [ICON_TOURISM] Tourism from every Great Work and World Wonder. The empire immediately enters a [ICON_GOLDEN_AGE] Golden Age. Each city you found will increase the [ICON_CULTURE] Culture cost of policies by 20% less than normal.

## Commerce
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Commerce allows you to earn [ICON_GREAT_MERCHANT] Great Merchants 33% faster and +25% [ICON_PRODUCTION] Production and [ICON_FOOD] Food from your internal trade routes. Unlocks building Big Ben.
- Finisher (complete tree): Adopting all Policies in the Commerce tree will grant you a free Great Merchants and double [ICON_GOLD] Gold from Great Merchant Trade Missions. It also provides +1 [ICON_GOLD] Gold from Trading Posts, Caers, Chateaus, Motte and Baileys, and Brazilwood Camps, gives 25% Internal Trade Route modifier, and allows the purchase of Great Merchants with [ICON_PEACE] Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Silk Road** (`POLICY_CARAVANS`)
  - Requirements: POLICY_ENTREPRENEURSHIP
  - Effect: Silk Road +1 [ICON_FOOD] Food from Trading Posts, Caers, Chateaus, Motte and Baileys, Kasbahs, Entrepot, and Brazilwood Camps. Maintenance paid on Roads and Railroads reduced by 50%.
- **Entrepreneurship** (`POLICY_ENTREPRENEURSHIP`)
  - Requirements: none
  - Effect: Entrepreneurship +2 [ICON_INTERNATIONAL_TRADE] Trade Routes. +1 [ICON_CULTURE] Culture from every Market, Bank, and Stock Exchange. +1 [ICON_HAPPINESS_1] Happiness from every Bank and Stock Exchange.
- **Protectionism** (`POLICY_PROTECTIONISM`)
  - Requirements: POLICY_ENTREPRENEURSHIP
  - Effect: Protectionism +1 [ICON_FOOD] Food and +4 [ICON_GOLD] Gold from every Customs House and Holy Site. +1 [ICON_FOOD] Food and +1 [ICON_GOLD] Gold from Citadels. +4 [ICON_PRODUCTION] Production, +4 [ICON_CULTURE] Culture, and +4 [ICON_HAPPINESS_1] Happiness from the East India Trade Company. +25% Internal Trade Route yield modifier.
- **Mercantilism** (`POLICY_MERCANTILISM`)
  - Requirements: POLICY_PROTECTIONISM
  - Effect: Mercantilism Purchasing items in Cities requires 20% less [ICON_GOLD] Gold, purchasing Buildings in Cities requires an additional 10% less [ICON_GOLD] Gold. Maintenance paid on Buildings reduced by 25%.
- **Mercenary Army** (`POLICY_TRADE_UNIONS`)
  - Requirements: none
  - Effect: Mercenary Army Allows the purchasing of Landsknechts at Civil Service and Foreign Legions at Replaceable Parts. +100%[ICON_PRODUCTION] towards Markets, Banks, and Stock Exchanges. +1 [ICON_RESEARCH] Science from every Market, Bank, and Stock Exchange.

## Exploration
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Exploration causes a free Great Admiral to appear and allows newly created work boats and Admirals to claim adjacent tiles when creating fishing boats and Drydocks. Unlocks building Great Lighthouse.
- Finisher (complete tree): Adopting all policies starts a Golden Age and causes a Great Admiral to appear. Also gives 1 [ICON_HAPPINESS_1] Happiness per Luxury. Great Admirals may be purchased with [ICON_PEACE] Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Maritime Infrastructure** (`POLICY_MARITIME_INFRASTRUCTURE`)
  - Requirements: none
  - Effect: Maritime Infrastructure +2 [ICON_FOOD] Food and [ICON_CULTURE] Culture from fishing boats and Drydocks.
- **Naval Tradition** (`POLICY_NAVAL_TRADITION`)
  - Requirements: POLICY_MARITIME_INFRASTRUCTURE
  - Effect: Naval Tradition +1 [ICON_HAPPINESS_1] Happiness and +2 [ICON_CULTURE] Culture for each Lighthouse, Harbor, and Seaport.
- **Treasure Fleets** (`POLICY_TREASURE_FLEETS`)
  - Requirements: POLICY_NAVIGATION_SCHOOL, POLICY_NAVAL_TRADITION
  - Effect: Treasure Fleets +2 [ICON_PRODUCTION] Production from Fishing Boats and Drydocks.
- **Fortified Ports** (`POLICY_MERCHANT_NAVY`)
  - Requirements: none
  - Effect: Fortified Ports +2 [ICON_PRODUCTION] production from coastal cities, Harbors and Seaports. Harbors and Seaports are constructed 50% faster.
- **Navigation School** (`POLICY_NAVIGATION_SCHOOL`)
  - Requirements: POLICY_MERCHANT_NAVY
  - Effect: Navigation Schools 1 free Great Admiral appears. +1 [ICON_RESEARCH] Science and +2 [ICON_GOLD] from Fishing Boats and Drydocks.

## Rationalism
- Era requirement: `ERA_RENAISSANCE`
- Opener (adopt branch): Adopting Rationalism allows you to earn [ICON_GREAT_SCIENTIST] Great Scientist 20% Faster. Unlocks building the Porcelain Tower.
- Finisher (complete tree): Adopting all Policies in the Rationalism tree will grant a free Great Scientist, and gives +10% [ICON_RESEARCH] Science.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Scientific Revolution** (`POLICY_SCIENTIFIC_REVOLUTION`)
  - Requirements: none
  - Effect: Scientific Revolution +4 [ICON_PRODUCTION] Production and +4 [ICON_CULTURE] Culture from National College and Oxford University. +4 [ICON_RESEARCH] Science from all National Wonders.
- **Sovereignty** (`POLICY_SOVEREIGNTY`)
  - Requirements: POLICY_HUMANISM, POLICY_FREE_THOUGHT, POLICY_SCIENTIFIC_REVOLUTION
  - Effect: Sovereignty +1 [ICON_FOOD] Food and +2 [ICON_GOLD] Gold from [ICON_RESEARCH] Science buildings.
- **Free Thought** (`POLICY_FREE_THOUGHT`)
  - Requirements: none
  - Effect: Free Thought +4 [ICON_RESEARCH] Science from every Customs House and Academy and +1 [ICON_RESEARCH] Science from every Citadel, Trading Post, Brazilwood Camp, Caer, Kasbah, Entrepot, Chateau, and Great Person tile.
- **Secularism** (`POLICY_SECULARISM`)
  - Requirements: POLICY_HUMANISM, POLICY_FREE_THOUGHT, POLICY_SCIENTIFIC_REVOLUTION
  - Effect: Secularism +2 [ICON_RESEARCH] Science from Specialists.
- **Humanism** (`POLICY_HUMANISM`)
  - Requirements: none
  - Effect: Humanism +50% [ICON_PRODUCTION] Production towards Libraries, Universities, Observatories, Public Schools, and Research Labs.

## Freedom
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Upon adopting Freedom, the rate at which [ICON_GREAT_PEOPLE] Great People are born is increased by 25%.
- Finisher (complete tree): Adopting all Policies in the Freedom tree will increase the base yield from Great Tile Improvements by 100% and length of [ICON_GOLDEN_AGE] Golden Ages increased by 50%.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier 1) Capitalism** (`POLICY_CAPITALISM`)
  - Requirements: none
  - Effect: Capitalism +1 [ICON_HAPPINESS_1] from Markets, Banks, and Stock Exchanges. +1 [ICON_PRODUCTION] from Banks, +2 [ICON_PRODUCTION] from Stock Exchanges.
- **(Tier 1) Captive Markets** (`POLICY_CAPTIVE_MARKET`)
  - Requirements: none
  - Effect: Captive Markets +1 [ICON_HAPPINESS_1] and +1 [ICON_PRODUCTION] from Mints, Breweries, Grocers, Censer Makers, Textile Mills, Circuses, Stone Works, and Lighthouses.
- **(Tier 1) Creative Expression** (`POLICY_CREATIVE_EXPRESSION`)
  - Requirements: none
  - Effect: Creative Expression +2 [ICON_CULTURE] Culture and +3 [ICON_GOLD] Gold from each Great Work.
- **(Tier 1) Economic Union** (`POLICY_ECONOMIC_UNION`)
  - Requirements: none
  - Effect: Economic Union 50% longer Golden Ages [ICON_GOLDEN_AGE]. +5% [ICON_FOOD] Food for each external and +5% [ICON_PRODUCTION] Production for each internal trade route departing that city.
- **(Tier 1) Free Mind** (`POLICY_FREE_MIND`)
  - Requirements: none
  - Effect: Free Mind +1 [ICON_HAPPINESS_1] Happiness from Monuments, Amphitheaters, Opera Houses.
- **(Tier 1) New Deal** (`POLICY_NEW_DEAL`)
  - Requirements: none
  - Effect: New Deal +1 [ICON_FOOD] [ICON_PRODUCTION] [ICON_CULTURE] [ICON_RESEARCH] [ICON_PEACE] from Landmarks and Great Person tile improvements, except Citadels and Farmer's Markets.
- **(Tier 1) Avant Garde** (`POLICY_OPEN_SOCIETY`)
  - Requirements: none
  - Effect: Avant Garde The rate at which [ICON_GREAT_PEOPLE] Great People are born is increased by 20%.
- **(Tier 1) Universal Suffrage** (`POLICY_UNIVERSAL_SUFFRAGE`)
  - Requirements: none
  - Effect: Universal Suffrage [ICON_GOLDEN_AGE] Golden Ages last 50% longer.
- **(Tier 2) Alternative Energy** (`POLICY_ALTERNATIVE_ENERGY`)
  - Requirements: none
  - Effect: Alternative Energy Build Hydro/Solar/Nuclear Plants at twice the rate. The latter two no longer have a technology requirement; the latter two also each provide an additional +10% [ICON_PRODUCTION] Production. Provides a free Uranium Enrichment Plant in the Capital.
- **(Tier 2) Arsenal of Democracy** (`POLICY_ARSENAL_DEMOCRACY`)
  - Requirements: none
  - Effect: Arsenal of Democracy +25% [ICON_PRODUCTION] Production towards Air Units, Helicopters; +50% toward Nukes. Air and Helicopter Units recieve +15 Experience.
- **(Tier 2) Civil Society** (`POLICY_CIVIL_SOCIETY`)
  - Requirements: none
  - Effect: Civil Society Each specialist yields +1 [ICON_FOOD] Food and half [ICON_HAPPINESS_3] Unhappiness.
- **(Tier 2) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_F`)
  - Requirements: none
  - Effect: Universal Healthcare +100% [ICON_PRODUCTION] Production towards Hospital/Medlab. Each gets +3 [ICON_CULTURE] Culture and +3 [ICON_RESEARCH] Science.
- **(Tier 2) Urbanization** (`POLICY_URBANIZATION`)
  - Requirements: none
  - Effect: Urbanization +2 [ICON_RESEARCH] Science and +2 [ICON_PRODUCTION] Production from Workshops and Factories. +3 of each from Windmills.
- **(Tier 3) Wealth of Nations** (`POLICY_NATION_WEALTH`)
  - Requirements: none
  - Effect: Wealth of Nations +1 [ICON_GOLD] Gold from Trading Posts, Chateaus, Entrepots, Kasbahs, Caers, Brazilwood Camps, and Mottes, +5 [ICON_GOLD] Gold from Customs Houses. Provides a free Great Merchant.
- **(Tier 3) Operation Paperclip** (`POLICY_PAPERCLIP`)
  - Requirements: none
  - Effect: Operation Paperclip Provides a free Great Merchant and Great Scientist.
- **(Tier 3) Specialization Centers** (`POLICY_SPECIALIZATION`)
  - Requirements: none
  - Effect: Specialization May buy up to 5 Specialization Centers. These buildings provide +1 [ICON_FOOD] Food, [ICON_PRODUCTION] Production, and [ICON_GOLD] Gold for each specialist worked in the city.

## Order
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Adopting Order will increase [ICON_HAPPINESS_1] Happiness by +1 per City.
- Finisher (complete tree): Adopting all Policies in the Order tree will grant +2 [ICON_FOOD] Food, [ICON_PRODUCTION] Production, [ICON_RESEARCH] Science, [ICON_GOLD] Gold, and [ICON_CULTURE] Culture per city.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier 1) Hero of the People** (`POLICY_HERO_OF_THE_PEOPLE`)
  - Requirements: none
  - Effect: Hero of the People The rate at which [ICON_GREAT_PEOPLE] Great People are born is increased by 20%.
- **(Tier 1) Party Leadership** (`POLICY_PARTY_LEADERSHIP`)
  - Requirements: none
  - Effect: Party Leadership +1 [ICON_FOOD] Food, +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture, +1 [ICON_RESEARCH] Science and +1 [ICON_GOLD] Gold per city.
- **(Tier 1) Patriotic War** (`POLICY_PATRIOTIC_WAR`)
  - Requirements: none
  - Effect: Patriotic War +15% attack bonus when fighting in friendly territory. Units gain 50% more experience from combat
- **(Tier 1) Resettlement** (`POLICY_RESETTLEMENT`)
  - Requirements: none
  - Effect: Resettlement New Cities start with an extra 4 [ICON_CITIZEN] Population.
- **(Tier 1) Socialist Realism** (`POLICY_SOCIALIST_REALISM`)
  - Requirements: none
  - Effect: Socialist Realism +2 [ICON_HAPPINESS_1] Local Happiness from Monuments. +100% [ICON_PRODUCTION] Production towards Monuments
- **(Tier 1) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_O`)
  - Requirements: none
  - Effect: Universal Healthcare +1 [ICON_HAPPINESS_1] Local Happiness from every National Wonder.
- **(Tier 1) Young Pioneers** (`POLICY_YOUNG_PIONEERS`)
  - Requirements: none
  - Effect: Young Pioneers +1 [ICON_HAPPINESS_1] Local Happiness from every Workshop, Factory, and Solar/Nuclear/Hydro Plant.
- **(Tier 2) Academy of Sciences** (`POLICY_ACADEMY_SCIENCES`)
  - Requirements: none
  - Effect: Academy of Sciences +1 [ICON_HAPPINESS_1] Local Happiness from every Observatory, Public School, and Research Lab.
- **(Tier 2) Five-Year Plan** (`POLICY_FIVE_YEAR_PLAN`)
  - Requirements: none
  - Effect: Five-Year Plan +2 [ICON_PRODUCTION] Production per City and +1 [ICON_PRODUCTION] Production for every Mine and Quarry.
- **(Tier 2) Great Leap Forward** (`POLICY_GREAT_LEAP`)
  - Requirements: none
  - Effect: Great Leap Forward Pastures and Plantations LOSE 1 [ICON_FOOD] Food and get +3 [ICON_PRODUCTION] Production.
- **(Tier 2) People's Army** (`POLICY_PEOPLE_ARMY`)
  - Requirements: none
  - Effect: People's Army +50% [ICON_PRODUCTION] Production towards Military Academies and Armories. Barracks provide +1 [ICON_RESEARCH] Science and +1 [ICON_CULTURE] Culture; Armories provide +2 of each of these yields, and Military Academies provide +3 of each of these yields.
- **(Tier 2) Skyscrapers** (`POLICY_SKYSCRAPERS`)
  - Requirements: none
  - Effect: Skyscrapers [ICON_GOLD] Gold cost of purchasing buildings reduced by 50%. +2 [ICON_GOLD] Gold from Industrial and later era buildings.
- **(Tier 2) Workers' Faculties** (`POLICY_WORKERS_FACULTIES`)
  - Requirements: none
  - Effect: Workers' Faculties Factories increase a City's [ICON_RESEARCH] Science output by 20%.
- **(Tier 3) Communism** (`POLICY_DICTATORSHIP_PROLETARIAT`)
  - Requirements: none
  - Effect: Communism Increased [ICON_RESEARCH] Science costs for number of cities reduced by 20%.
- **(Tier 3) Iron Curtain** (`POLICY_IRON_CURTAIN`)
  - Requirements: none
  - Effect: Iron Curtain Internal trade routes provide +12 more [ICON_FOOD] Food or [ICON_PRODUCTION] Production, and an additional +1 extra per era after Industrial.
- **(Tier 3) Spaceflight Pioneers** (`POLICY_SPACEFLIGHT_PIONEERS`)
  - Requirements: none
  - Effect: Spaceflight Pioneers A Great Engineer and a Great Scientist appear outside the [ICON_CAPITAL] Capital.

## Autocracy
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Adopting Autocracy reduces Unit [ICON_GOLD] Gold Maintenance costs by 33%, allowing an empire to field a larger military. Receive 10 [ICON_CULTURE] Culture as plunder for each point of [ICON_CULTURE] Culture produced in the captured city.
- Finisher (complete tree): Adopting all Policies in the Autocracy tree will grant a 25% attack bonus to all Military Units for 50 turns.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier -1) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_A`)
  - Requirements: none
  - Effect: Universal Healthcare +1 [ICON_HAPPINESS_1] Local Happiness from every National Wonder.
- **(Tier 1) Fascism** (`POLICY_FORTIFIED_BORDERS`)
  - Requirements: none
  - Effect: Fascism +12 [ICON_HAPPINESS_1] Global Happiness in the Empire.
- **(Tier 1) Four Year Plan** (`POLICY_FOUR_YEAR_PLAN`)
  - Requirements: none
  - Effect: Four Year Plan +50% [ICON_PRODUCTION] production to building buildings, however all buildings constructed with this bonus cost an additional -2 [ICON_GOLD] Gold maintenance. Workers improve tiles 50% faster.
- **(Tier 1) Iron Fist** (`POLICY_IRON_FIST`)
  - Requirements: none
  - Effect: Iron Fist All Units earn [ICON_GOLD] Gold, [ICON_CULTURE] Culture and [ICON_RESEARCH] Science from Kills.
- **(Tier 1) Nationalism** (`POLICY_NATIONALISM`)
  - Requirements: none
  - Effect: Nationalism Reduces Unit [ICON_GOLD] Gold Maintenance costs by 33%, and reduces Unit upgrade costs by 10%.
- **(Tier 1) Third Alternative** (`POLICY_THIRD_ALTERNATIVE`)
  - Requirements: none
  - Effect: Third Alternative Quantity of Strategic Resources produced is increased by 100%. +5 [ICON_FOOD] Food and +5 [ICON_RESEARCH] Science in [ICON_CAPITAL] Capital.
- **(Tier 1) United Front** (`POLICY_UNITED_FRONT`)
  - Requirements: none
  - Effect: United Front +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture from defensive buildings. +1 [ICON_PRODUCTION], +1 [ICON_CULTURE] from Citadels.
- **(Tier 2) Elite Forces** (`POLICY_ELITE_FORCES`)
  - Requirements: none
  - Effect: Elite Forces All Military Units have +10% [ICON_STRENGTH] increased Combat Strength and gain an extra 10 HP when healing.
- **(Tier 2) Military Expansionism** (`POLICY_EXPANSIONISM`)
  - Requirements: none
  - Effect: Military Expansionism Newly trained Military Units start with +15 XP. Barracks, Armories, and Military Academies each yield +1 [ICON_PRODUCTION] Production and +1 [ICON_CULTURE] Culture.
- **(Tier 2) Futurism** (`POLICY_FUTURISM`)
  - Requirements: none
  - Effect: Futurism Receive 250 [ICON_TOURISM] Tourism (on quick speed) immediately whenever a [ICON_GREAT_MUSICIAN] Musician, [ICON_GREAT_WRITER] Writer or [ICON_GREAT_ARTIST] Artist is born.
- **(Tier 2) Lightning Warfare** (`POLICY_LIGHTNING_WARFARE`)
  - Requirements: none
  - Effect: Lightning Warfare +1 [ICON_MOVES] Movement and +10% attack bonus for Great Generals, Mounted Units, Armored Units, Gunpowder Units and Workers.
- **(Tier 2) Militarism** (`POLICY_MILITARISM`)
  - Requirements: none
  - Effect: Militarism +2 [ICON_HAPPINESS_1] Local Happiness from every Barracks, Armory and Military Academy.
- **(Tier 2) Mobilization** (`POLICY_MOBILIZATION`)
  - Requirements: none
  - Effect: Mobilization [ICON_GOLD] Gold costs of purchasing units reduced by 25%.
- **(Tier 2) Total War** (`POLICY_TOTAL_WAR`)
  - Requirements: none
  - Effect: Total War +33% [ICON_PRODUCTION] Production when building Military Units.
- **(Tier 3) Cult of Personality** (`POLICY_CULT_PERSONALITY`)
  - Requirements: none
  - Effect: Cult of Personality Obtain a free Great General. Great Generals may be sacrificed to heal units in a 1-tile radius.
- **(Tier 3) Gunboat Diplomacy** (`POLICY_GUNBOAT_DIPLOMACY`)
  - Requirements: none
  - Effect: Gunboat Diplomacy Gain 6 more [ICON_INFLUENCE] Influence (at Standard speed) per turn with City-States you could demand tribute from. Your military forces are 50% more effective at intimidating City-States.
- **(Tier 3) Clausewitz's Legacy** (`POLICY_NEW_ORDER`)
  - Requirements: none
  - Effect: Clausewitz's Legacy Receive a 25% attack bonus to all Military Units. All Units earn [ICON_GOLD] Gold, [ICON_CULTURE] Culture and [ICON_RESEARCH] Science from Kills. Provides one [ICON_GREAT_GENERAL] Great General.
