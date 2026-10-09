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
- Opener (adopt branch): Adopting Tradition grants 3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital. Unlocks building the Hanging Gardens.
- Finisher (complete tree): Adopting all Policies in the Tradition tree will grant +15% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Growth and a free Aqueduct in your first 5 cities. It also gives +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from National Wonders, and allows the purchase of one <img alt="Great Engineer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Engineer.png" width="16" height="16" /> Great Engineer or one <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Aristocracy** (`POLICY_ARISTOCRACY`)
  - Requirements: none
  - Effect: Aristocracy +33% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production when building National Wonders and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness for every 9 <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Citizens in a City.
- **Landed Elite** (`POLICY_LANDED_ELITE`)
  - Requirements: POLICY_LEGALISM
  - Effect: Landed Elite +15% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Growth and +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **Legalism** (`POLICY_LEGALISM`)
  - Requirements: none
  - Effect: Legalism Provides a free culture building in your first 5 cities, and greatly expands the rate and reduces the cost of border growth in all cities. +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from National Wonders. Provides a free Worker.
- **Monarchy** (`POLICY_MONARCHY`)
  - Requirements: POLICY_LEGALISM
  - Effect: Monarchy +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and -1 <img alt="Unhappiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Malcontent.png" width="16" height="16" /> Unhappiness for every 2 <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Citizens in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **Oligarchy** (`POLICY_OLIGARCHY`)
  - Requirements: none
  - Effect: Oligarchy +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Specialists. Garrisoned units cost no maintenance and cities with a garrison gain +50% <img alt="Ranged Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/RangedStrength.png" width="16" height="16" /> Ranged Combat Strength.

## Liberty
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Liberty will provide 1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture per city. Unlocks building the Pyramids.
- Finisher (complete tree): Adopting all policies in the Liberty tree will grant a free <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great Person of your choice near the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital. All cities gain +33% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards National Wonders and +15% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards any building required for a National Wonder.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Republic** (`POLICY_REPUBLIC`)
  - Requirements: none
  - Effect: Republic +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production in every City and +5% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production in cities when constructing Buildings.
- **Collective Rule** (`POLICY_COLLECTIVE_RULE`)
  - Requirements: POLICY_REPUBLIC
  - Effect: Collective Rule Speeds the training of Settlers by 50% in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital and a free Settler appears near the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **Representation** (`POLICY_REPRESENTATION`)
  - Requirements: POLICY_CITIZENSHIP
  - Effect: Representation Each city you found will increase the <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture cost of policies by 33% less than normal. Starts a <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Age.
- **Citizenship** (`POLICY_CITIZENSHIP`)
  - Requirements: none
  - Effect: Citizenship Tile improvement construction rate increased by 25% and a Worker appears near the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **Meritocracy** (`POLICY_MERITOCRACY`)
  - Requirements: POLICY_CITIZENSHIP
  - Effect: Meritocracy +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +15% <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold income from <img alt="City Connection" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/CityConnection.png" width="16" height="16" /> City Connections. -5% <img alt="Unhappiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Malcontent.png" width="16" height="16" /> Unhappiness from <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Citizens in non-occupied Cities.

## Honor
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Honor grants +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture in the capital. +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Citadels, and a free <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General. Newly founded cities start with a <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General. Unlocks building the Temple of Artemis.
- Finisher (complete tree): Adopting all policies in the Honor tree will cause Citadels provide +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food. One <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General or <img alt="Great Engineer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Engineer.png" width="16" height="16" /> Great Engineer can be purchased with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Military Tradition** (`POLICY_MILITARY_TRADITION`)
  - Requirements: POLICY_WARRIOR_CODE
  - Effect: Military Tradition +50% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> towards building Colosseums. Colosseums provide +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> food and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> gold. Courthouses provide +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and +3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and are built in half the usual time.
- **Warrior Code** (`POLICY_WARRIOR_CODE`)
  - Requirements: none
  - Effect: Warrior Code 4 units are maintenance free. Citadels provide +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold.
- **Discipline** (`POLICY_DISCIPLINE`)
  - Requirements: POLICY_WARRIOR_CODE, POLICY_PROFESSIONAL_ARMY
  - Effect: Discipline Citadels provide +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food. Provides a free <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General.
- **Professional Army** (`POLICY_PROFESSIONAL_ARMY`)
  - Requirements: none
  - Effect: Professional Army +100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Towards Barracks; 50% Production Towards Armories and Military Academies. They each provide +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture.
- **Military Caste** (`POLICY_MILITARY_CASTE`)
  - Requirements: POLICY_PROFESSIONAL_ARMY
  - Effect: Military Caste +100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> towards building Heroic Epic and Circus Maximus and each provide +4 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +4 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, and +4 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production. Each National Wonder provides +4 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness.

## Piety
- Era requirement: `ERA_ANCIENT`
- Opener (adopt branch): Adopting Piety provides you with +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital and allows you to build Shrines and Temples in half the usual time. Unlocks building the Great Mosque of Djenne.
- Finisher (complete tree): Adopting all Policies in the Piety tree causes a Great Prophet to appear and provides +4 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> from the Grand Temple. Holy Sites provide +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture. Provides a free garden in your first 32 cities.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Mandate of Heaven** (`POLICY_MANDATE_OF_HEAVEN`)
  - Requirements: none
  - Effect: Mandate of Heaven +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith in the Capital and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from each Temple. 20% discount on all purchases of religious units and buildings with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith.
- **Reformation** (`POLICY_REFORMATION`)
  - Requirements: POLICY_ORGANIZED_RELIGION
  - Effect: Reformation +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Temples. +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from the Palace, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> from the Holy City, and +6 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from the Grand Temple. If you founded a religion, gain a bonus Reformation belief.
- **Organized Religion** (`POLICY_ORGANIZED_RELIGION`)
  - Requirements: none
  - Effect: Organized Religion +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Shrines and Temples. +4 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +4 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the Grand Temple.
- **Religious Tolerance** (`POLICY_FREE_RELIGION`)
  - Requirements: POLICY_ORGANIZED_RELIGION
  - Effect: Religious Tolerance Cities with a majority religion also get the Pantheon belief bonus of that city's second most popular religion. +2 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from each Temple. +25% <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from the Grand Temple.
- **Theocracy** (`POLICY_THEOCRACY`)
  - Requirements: none
  - Effect: Theocracy +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from each Shrine and Temple. Holy Sites provide +3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold. The Grand Temple boosts <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold output in its city by 33%.

## Patronage
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Patronage allows the construction of 2 Supermarkets and 1 Embassay. Unlocks building the Forbidden Palace.
- Finisher (complete tree): Adopting all policies in the Patronage tree will grant +10% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital and the Embassay and allows purchasing of 1 <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> great person of every kind with exception to a scientist in the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Cultural Diplomacy** (`POLICY_CULTURAL_DIPLOMACY`)
  - Requirements: none
  - Effect: Cultural Diplomacy +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Manufactories, Holy Sites, Citadels, Festivals, and Farmer's Markets, and a free <img alt="Great Musician" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Musician.png" width="16" height="16" /> Great Musician.
- **Philanthropy** (`POLICY_PHILANTHROPY`)
  - Requirements: POLICY_CULTURAL_DIPLOMACY
  - Effect: Philanthropy -12% <img alt="Unhappiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Malcontent.png" width="16" height="16" /> Unhappiness from <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Citizens in non-occupied Cities. Grants a free <img alt="Great Merchant" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Merchant.png" width="16" height="16" /> Great Merchant.
- **Consulates** (`POLICY_CONSULATES`)
  - Requirements: POLICY_SCHOLASTICISM, POLICY_PHILANTHROPY
  - Effect: Consulates Grants a free <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great Patron, <img alt="Great Musician" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Musician.png" width="16" height="16" /> Great Musician, <img alt="Great Engineer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Engineer.png" width="16" height="16" /> Great Engineer, <img alt="Great Artist" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Artist.png" width="16" height="16" /> Great Artist, and Great Prophet.
- **Merchant Confederacy** (`POLICY_MERCHANT_CONFEDERACY`)
  - Requirements: none
  - Effect: Merchant Confederacy The rate at which <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great People are born in the capital is increased by 20%. The Embassy provides +10% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science. Provides a free <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great Patron.
- **Scholasticism** (`POLICY_SCHOLASTICISM`)
  - Requirements: POLICY_MERCHANT_CONFEDERACY, POLICY_CULTURAL_DIPLOMACY
  - Effect: Scholasticism +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, and +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from Manufactories, Holy Sites, Festivals, and Farmer's Markets. Provides a free <img alt="Great Engineer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Engineer.png" width="16" height="16" /> Great Engineer.

## Aesthetics
- Era requirement: `ERA_CLASSICAL`
- Opener (adopt branch): Adopting Aesthetics allows you to earn <img alt="Great Writer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Writer.png" width="16" height="16" /> Great Writers, <img alt="Great Artist" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Artist.png" width="16" height="16" /> Artists and <img alt="Great Musician" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Musician.png" width="16" height="16" /> Musicians 25% faster; additionally, Writer's, Artist's, and Musician's Guilds each provide +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food. Unlocks building Uffizi.
- Finisher (complete tree): Adopting all policies doubles both the speed at which Archaeologists are trained and the theming bonus you receive from Museums and Wonders. It also reveals Hidden Antiquity Sites and and allows the purchase of Great Writers, Artists, or Musicians with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith starting in the Industrial Era. Grants 1 free Social Policy upon completing the tree.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Cultural Exchange** (`POLICY_ETHICS`)
  - Requirements: POLICY_CULTURAL_CENTERS
  - Effect: Cultural Exchange A Great Writer appears. +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from every Trading Post, Moai, Brazilwood Camp, Chateau, Caer, Entrepot, Kasbah, Motte and Bailey and Great Person tile improvement. Monuments, Amphitheaters, Opera Houses, Museums, and Broadcast Towers provide +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science.
- **Fine Arts** (`POLICY_FINE_ARTS`)
  - Requirements: POLICY_ETHICS
  - Effect: Fine Arts Provides a free Scriptorium, Gallery, and Conservatory in all cities. Amphitheaters, Opera Houses, Museums, and Broadcast Towers increase city <img alt="Tourism" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/ResourcePortraits/Tourism.png" width="16" height="16" /> Tourism output by 20%.
- **Cultural Centers** (`POLICY_CULTURAL_CENTERS`)
  - Requirements: none
  - Effect: Cultural Centers + 100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Amphiteaters, Opera Houses, Museums, and Broadcast Towers.
- **Artistic Genius** (`POLICY_ARTISTIC_GENIUS`)
  - Requirements: POLICY_CULTURAL_CENTERS
  - Effect: Artistic Genius A Great Artist appears. Great Works provide +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +3 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and every Festival yields +2 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science
- **Flourishing of the Arts** (`POLICY_FLOURISHING_OF_ARTS`)
  - Requirements: POLICY_ARTISTIC_GENIUS
  - Effect: Flourishing of the Arts +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Tourism" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/ResourcePortraits/Tourism.png" width="16" height="16" /> Tourism from every Great Work and World Wonder. The empire immediately enters a <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Age. Each city you found will increase the <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture cost of policies by 20% less than normal.

## Commerce
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Commerce allows you to earn <img alt="Great Merchant" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Merchant.png" width="16" height="16" /> Great Merchants 33% faster and +25% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from your internal trade routes. Unlocks building Big Ben.
- Finisher (complete tree): Adopting all Policies in the Commerce tree will grant you a free Great Merchants and double <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Great Merchant Trade Missions. It also provides +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Trading Posts, Caers, Chateaus, Motte and Baileys, and Brazilwood Camps, gives 25% Internal Trade Route modifier, and allows the purchase of Great Merchants with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Silk Road** (`POLICY_CARAVANS`)
  - Requirements: POLICY_ENTREPRENEURSHIP
  - Effect: Silk Road +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Trading Posts, Caers, Chateaus, Motte and Baileys, Kasbahs, Entrepot, and Brazilwood Camps. Maintenance paid on Roads and Railroads reduced by 50%.
- **Entrepreneurship** (`POLICY_ENTREPRENEURSHIP`)
  - Requirements: none
  - Effect: Entrepreneurship +2 <img alt="Trade Route" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/ResourcePortraits/Trade%20Route.png" width="16" height="16" /> Trade Routes. +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from every Market, Bank, and Stock Exchange. +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from every Bank and Stock Exchange.
- **Protectionism** (`POLICY_PROTECTIONISM`)
  - Requirements: POLICY_ENTREPRENEURSHIP
  - Effect: Protectionism +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +4 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from every Customs House and Holy Site. +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Citadels. +4 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +4 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, and +4 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from the East India Trade Company. +25% Internal Trade Route yield modifier.
- **Mercantilism** (`POLICY_MERCANTILISM`)
  - Requirements: POLICY_PROTECTIONISM
  - Effect: Mercantilism Purchasing items in Cities requires 20% less <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, purchasing Buildings in Cities requires an additional 10% less <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold. Maintenance paid on Buildings reduced by 25%.
- **Mercenary Army** (`POLICY_TRADE_UNIONS`)
  - Requirements: none
  - Effect: Mercenary Army Allows the purchasing of Landsknechts at Civil Service and Foreign Legions at Replaceable Parts. +100%<img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> towards Markets, Banks, and Stock Exchanges. +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from every Market, Bank, and Stock Exchange.

## Exploration
- Era requirement: `ERA_MEDIEVAL`
- Opener (adopt branch): Adopting Exploration causes a free Great Admiral to appear and allows newly created work boats and Admirals to claim adjacent tiles when creating fishing boats and Drydocks. Unlocks building Great Lighthouse.
- Finisher (complete tree): Adopting all policies starts a Golden Age and causes a Great Admiral to appear. Also gives 1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness per Luxury. Great Admirals may be purchased with <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith starting in the Industrial Era.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Maritime Infrastructure** (`POLICY_MARITIME_INFRASTRUCTURE`)
  - Requirements: none
  - Effect: Maritime Infrastructure +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from fishing boats and Drydocks.
- **Naval Tradition** (`POLICY_NAVAL_TRADITION`)
  - Requirements: POLICY_MARITIME_INFRASTRUCTURE
  - Effect: Naval Tradition +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture for each Lighthouse, Harbor, and Seaport.
- **Treasure Fleets** (`POLICY_TREASURE_FLEETS`)
  - Requirements: POLICY_NAVIGATION_SCHOOL, POLICY_NAVAL_TRADITION
  - Effect: Treasure Fleets +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Fishing Boats and Drydocks.
- **Fortified Ports** (`POLICY_MERCHANT_NAVY`)
  - Requirements: none
  - Effect: Fortified Ports +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> production from coastal cities, Harbors and Seaports. Harbors and Seaports are constructed 50% faster.
- **Navigation School** (`POLICY_NAVIGATION_SCHOOL`)
  - Requirements: POLICY_MERCHANT_NAVY
  - Effect: Navigation Schools 1 free Great Admiral appears. +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> from Fishing Boats and Drydocks.

## Rationalism
- Era requirement: `ERA_RENAISSANCE`
- Opener (adopt branch): Adopting Rationalism allows you to earn <img alt="Great Scientist" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great Scientist 20% Faster. Unlocks building the Porcelain Tower.
- Finisher (complete tree): Adopting all Policies in the Rationalism tree will grant a free Great Scientist, and gives +10% <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science.
- Policy requirements: branch must be unlocked and any listed prerequisite policies must already be taken.

### Policies in this tree
- **Scientific Revolution** (`POLICY_SCIENTIFIC_REVOLUTION`)
  - Requirements: none
  - Effect: Scientific Revolution +4 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +4 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from National College and Oxford University. +4 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from all National Wonders.
- **Sovereignty** (`POLICY_SOVEREIGNTY`)
  - Requirements: POLICY_HUMANISM, POLICY_FREE_THOUGHT, POLICY_SCIENTIFIC_REVOLUTION
  - Effect: Sovereignty +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science buildings.
- **Free Thought** (`POLICY_FREE_THOUGHT`)
  - Requirements: none
  - Effect: Free Thought +4 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from every Customs House and Academy and +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from every Citadel, Trading Post, Brazilwood Camp, Caer, Kasbah, Entrepot, Chateau, and Great Person tile.
- **Secularism** (`POLICY_SECULARISM`)
  - Requirements: POLICY_HUMANISM, POLICY_FREE_THOUGHT, POLICY_SCIENTIFIC_REVOLUTION
  - Effect: Secularism +2 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from Specialists.
- **Humanism** (`POLICY_HUMANISM`)
  - Requirements: none
  - Effect: Humanism +50% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Libraries, Universities, Observatories, Public Schools, and Research Labs.

## Freedom
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Upon adopting Freedom, the rate at which <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great People are born is increased by 25%.
- Finisher (complete tree): Adopting all Policies in the Freedom tree will increase the base yield from Great Tile Improvements by 100% and length of <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Ages increased by 50%.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier 1) Capitalism** (`POLICY_CAPITALISM`)
  - Requirements: none
  - Effect: Capitalism +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> from Markets, Banks, and Stock Exchanges. +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> from Banks, +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> from Stock Exchanges.
- **(Tier 1) Captive Markets** (`POLICY_CAPTIVE_MARKET`)
  - Requirements: none
  - Effect: Captive Markets +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> from Mints, Breweries, Grocers, Censer Makers, Textile Mills, Circuses, Stone Works, and Lighthouses.
- **(Tier 1) Creative Expression** (`POLICY_CREATIVE_EXPRESSION`)
  - Requirements: none
  - Effect: Creative Expression +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from each Great Work.
- **(Tier 1) Economic Union** (`POLICY_ECONOMIC_UNION`)
  - Requirements: none
  - Effect: Economic Union 50% longer Golden Ages <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" />. +5% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food for each external and +5% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production for each internal trade route departing that city.
- **(Tier 1) Free Mind** (`POLICY_FREE_MIND`)
  - Requirements: none
  - Effect: Free Mind +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Monuments, Amphitheaters, Opera Houses.
- **(Tier 1) New Deal** (`POLICY_NEW_DEAL`)
  - Requirements: none
  - Effect: New Deal +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> from Landmarks and Great Person tile improvements, except Citadels and Farmer's Markets.
- **(Tier 1) Avant Garde** (`POLICY_OPEN_SOCIETY`)
  - Requirements: none
  - Effect: Avant Garde The rate at which <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great People are born is increased by 20%.
- **(Tier 1) Universal Suffrage** (`POLICY_UNIVERSAL_SUFFRAGE`)
  - Requirements: none
  - Effect: Universal Suffrage <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Ages last 50% longer.
- **(Tier 2) Alternative Energy** (`POLICY_ALTERNATIVE_ENERGY`)
  - Requirements: none
  - Effect: Alternative Energy Build Hydro/Solar/Nuclear Plants at twice the rate. The latter two no longer have a technology requirement; the latter two also each provide an additional +10% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production. Provides a free Uranium Enrichment Plant in the Capital.
- **(Tier 2) Arsenal of Democracy** (`POLICY_ARSENAL_DEMOCRACY`)
  - Requirements: none
  - Effect: Arsenal of Democracy +25% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Air Units, Helicopters; +50% toward Nukes. Air and Helicopter Units recieve +15 Experience.
- **(Tier 2) Civil Society** (`POLICY_CIVIL_SOCIETY`)
  - Requirements: none
  - Effect: Civil Society Each specialist yields +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and half <img alt="Unhappiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Malcontent.png" width="16" height="16" /> Unhappiness.
- **(Tier 2) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_F`)
  - Requirements: none
  - Effect: Universal Healthcare +100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Hospital/Medlab. Each gets +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +3 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science.
- **(Tier 2) Urbanization** (`POLICY_URBANIZATION`)
  - Requirements: none
  - Effect: Urbanization +2 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Workshops and Factories. +3 of each from Windmills.
- **(Tier 3) Wealth of Nations** (`POLICY_NATION_WEALTH`)
  - Requirements: none
  - Effect: Wealth of Nations +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Trading Posts, Chateaus, Entrepots, Kasbahs, Caers, Brazilwood Camps, and Mottes, +5 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Customs Houses. Provides a free Great Merchant.
- **(Tier 3) Operation Paperclip** (`POLICY_PAPERCLIP`)
  - Requirements: none
  - Effect: Operation Paperclip Provides a free Great Merchant and Great Scientist.
- **(Tier 3) Specialization Centers** (`POLICY_SPECIALIZATION`)
  - Requirements: none
  - Effect: Specialization May buy up to 5 Specialization Centers. These buildings provide +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold for each specialist worked in the city.

## Order
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Adopting Order will increase <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness by +1 per City.
- Finisher (complete tree): Adopting all Policies in the Order tree will grant +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science, <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, and <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture per city.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier 1) Hero of the People** (`POLICY_HERO_OF_THE_PEOPLE`)
  - Requirements: none
  - Effect: Hero of the People The rate at which <img alt="Great People" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Scientist.png" width="16" height="16" /> Great People are born is increased by 20%.
- **(Tier 1) Party Leadership** (`POLICY_PARTY_LEADERSHIP`)
  - Requirements: none
  - Effect: Party Leadership +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold per city.
- **(Tier 1) Patriotic War** (`POLICY_PATRIOTIC_WAR`)
  - Requirements: none
  - Effect: Patriotic War +15% attack bonus when fighting in friendly territory. Units gain 50% more experience from combat
- **(Tier 1) Resettlement** (`POLICY_RESETTLEMENT`)
  - Requirements: none
  - Effect: Resettlement New Cities start with an extra 4 <img alt="Citizen" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/StatIcons/Population.png" width="16" height="16" /> Population.
- **(Tier 1) Socialist Realism** (`POLICY_SOCIALIST_REALISM`)
  - Requirements: none
  - Effect: Socialist Realism +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from Monuments. +100% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Monuments
- **(Tier 1) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_O`)
  - Requirements: none
  - Effect: Universal Healthcare +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from every National Wonder.
- **(Tier 1) Young Pioneers** (`POLICY_YOUNG_PIONEERS`)
  - Requirements: none
  - Effect: Young Pioneers +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from every Workshop, Factory, and Solar/Nuclear/Hydro Plant.
- **(Tier 2) Academy of Sciences** (`POLICY_ACADEMY_SCIENCES`)
  - Requirements: none
  - Effect: Academy of Sciences +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from every Observatory, Public School, and Research Lab.
- **(Tier 2) Five-Year Plan** (`POLICY_FIVE_YEAR_PLAN`)
  - Requirements: none
  - Effect: Five-Year Plan +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production per City and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production for every Mine and Quarry.
- **(Tier 2) Great Leap Forward** (`POLICY_GREAT_LEAP`)
  - Requirements: none
  - Effect: Great Leap Forward Pastures and Plantations LOSE 1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and get +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production.
- **(Tier 2) People's Army** (`POLICY_PEOPLE_ARMY`)
  - Requirements: none
  - Effect: People's Army +50% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Military Academies and Armories. Barracks provide +1 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture; Armories provide +2 of each of these yields, and Military Academies provide +3 of each of these yields.
- **(Tier 2) Skyscrapers** (`POLICY_SKYSCRAPERS`)
  - Requirements: none
  - Effect: Skyscrapers <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold cost of purchasing buildings reduced by 50%. +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Industrial and later era buildings.
- **(Tier 2) Workers' Faculties** (`POLICY_WORKERS_FACULTIES`)
  - Requirements: none
  - Effect: Workers' Faculties Factories increase a City's <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science output by 20%.
- **(Tier 3) Communism** (`POLICY_DICTATORSHIP_PROLETARIAT`)
  - Requirements: none
  - Effect: Communism Increased <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science costs for number of cities reduced by 20%.
- **(Tier 3) Iron Curtain** (`POLICY_IRON_CURTAIN`)
  - Requirements: none
  - Effect: Iron Curtain Internal trade routes provide +12 more <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food or <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and an additional +1 extra per era after Industrial.
- **(Tier 3) Spaceflight Pioneers** (`POLICY_SPACEFLIGHT_PIONEERS`)
  - Requirements: none
  - Effect: Spaceflight Pioneers A Great Engineer and a Great Scientist appear outside the <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.

## Autocracy
- Era requirement: `ERA_INDUSTRIAL`
- Opener (adopt branch): Adopting Autocracy reduces Unit <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold Maintenance costs by 33%, allowing an empire to field a larger military. Receive 10 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture as plunder for each point of <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture produced in the captured city. Workers ignore terrain movement costs.
- Finisher (complete tree): Adopting all Policies in the Autocracy tree will grant a 25% attack bonus to all Military Units for 50 turns.
- Policy/tenet requirements: must have adopted this ideology and have enough ideology tenets to unlock the target tier.

### Policies in this tree
- **(Tier -1) Universal Healthcare** (`POLICY_UNIVERSAL_HEALTHCARE_A`)
  - Requirements: none
  - Effect: Universal Healthcare +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from every National Wonder.
- **(Tier 1) Fascism** (`POLICY_FORTIFIED_BORDERS`)
  - Requirements: none
  - Effect: Fascism +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +5% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards units for each National Wonder in a City.
- **(Tier 1) Fascist Art** (`POLICY_FASCIST_ART`)
  - Requirements: none
  - Effect: Fascist Art Whenever you gain a <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General, a free <img alt="Great Musician" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Musician.png" width="16" height="16" /> Great Musician appears in your <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **(Tier 1) Four Year Plan** (`POLICY_FOUR_YEAR_PLAN`)
  - Requirements: none
  - Effect: Four Year Plan +50% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> production to building buildings, however all buildings constructed with this bonus cost an additional -2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold maintenance. Workers improve tiles 50% faster.
- **(Tier 1) Iron Fist** (`POLICY_IRON_FIST`)
  - Requirements: none
  - Effect: Iron Fist All Units earn <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from Kills.
- **(Tier 1) Nationalism** (`POLICY_NATIONALISM`)
  - Requirements: none
  - Effect: Nationalism Reduces Unit <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold Maintenance costs by 33%, and reduces Unit upgrade costs by 10%.
- **(Tier 1) Third Alternative** (`POLICY_THIRD_ALTERNATIVE`)
  - Requirements: none
  - Effect: Third Alternative Quantity of Strategic Resources produced is increased by 100%. +5 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +5 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science in <img alt="Capital" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Capital.png" width="16" height="16" /> Capital.
- **(Tier 1) United Front** (`POLICY_UNITED_FRONT`)
  - Requirements: none
  - Effect: United Front +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from defensive buildings. +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" />, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> from Citadels.
- **(Tier 2) Elite Forces** (`POLICY_ELITE_FORCES`)
  - Requirements: none
  - Effect: Elite Forces All Military Units have +10% <img alt="Strength" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Strength.png" width="16" height="16" /> increased Combat Strength and gain an extra 10 HP when healing.
- **(Tier 2) Military Expansionism** (`POLICY_EXPANSIONISM`)
  - Requirements: none
  - Effect: Military Expansionism Newly trained Military Units start with +15 XP. Barracks, Armories, and Military Academies each yield +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture.
- **(Tier 2) Futurism** (`POLICY_FUTURISM`)
  - Requirements: none
  - Effect: Futurism Receive 3 turns of <img alt="Golden Age" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitActionPortraits/StartGoldenAge.png" width="16" height="16" /> Golden Age immediately whenever a <img alt="Great Musician" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Musician.png" width="16" height="16" /> Musician, <img alt="Great Writer" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Writer.png" width="16" height="16" /> Writer or <img alt="Great Artist" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20Artist.png" width="16" height="16" /> Artist is born.
- **(Tier 2) Lightning Warfare** (`POLICY_LIGHTNING_WARFARE`)
  - Requirements: none
  - Effect: Lightning Warfare +1 <img alt="Movement" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Movement.png" width="16" height="16" /> Movement and +10% attack bonus for Great Generals, Mounted Units, Armored Units, Gunpowder Units and Workers.
- **(Tier 2) Militarism** (`POLICY_MILITARISM`)
  - Requirements: none
  - Effect: Militarism +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Local Happiness from every Barracks, Armory and Military Academy.
- **(Tier 2) Mobilization** (`POLICY_MOBILIZATION`)
  - Requirements: none
  - Effect: Mobilization <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold costs of purchasing units reduced by 25%.
- **(Tier 2) Total War** (`POLICY_TOTAL_WAR`)
  - Requirements: none
  - Effect: Total War +33% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production when building Military Units.
- **(Tier 3) Cult of Personality** (`POLICY_CULT_PERSONALITY`)
  - Requirements: none
  - Effect: Cult of Personality Obtain a free Great General. Great Generals may be sacrificed to heal units in a 1-tile radius.
- **(Tier 3) Gunboat Diplomacy** (`POLICY_GUNBOAT_DIPLOMACY`)
  - Requirements: none
  - Effect: Gunboat Diplomacy Gain 6 more <img alt="Influence" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/OtherIcons/Diplomacy.png" width="16" height="16" /> Influence (at Standard speed) per turn with City-States you could demand tribute from. Your military forces are 50% more effective at intimidating City-States.
- **(Tier 3) Clausewitz's Legacy** (`POLICY_NEW_ORDER`)
  - Requirements: none
  - Effect: Clausewitz's Legacy Receive a 25% attack bonus to all melee attacks. All Units earn <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from Kills. Provides one <img alt="Great General" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/UnitPortraits/Great%20General.png" width="16" height="16" /> Great General.