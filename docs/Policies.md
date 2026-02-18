# Policies and Ideologies Reference

Primary sources:
- `Override/CIV5Units.xml` (policy data tables, branches, prerequisites)
- `Override/CIV5Units_Mongol.xml` (localized/overridden policy text)

Notes:
- "Requirements" below means: branch unlocked + listed prerequisite policies in `Policy_PrereqPolicies`.
- For ideologies, `Tier` is taken from each policy `Level` field (Tier 1/2/3 tenets).

---

## Tradition
- Era requirement: `ERA_ANCIENT`
- Opener effect: Tradition is best for small empires. Adopting gives +3 Culture in the Capital and unlocks Hanging Gardens.
- Finisher effect: Completing the tree grants +15% Growth and a free Aqueduct in your first 5 cities, plus allows Faith-purchase of Great Engineers and one Great General from Industrial onward.

Policies in tree:
- **Aristocracy**  
	Requirements: none  
	Effect: +33% Production when building National Wonders and +1 Happiness for every 9 Citizens in a City.
- **Legalism**  
	Requirements: none  
	Effect: Free culture building in first 5 cities; faster/cheaper border growth; +3 Culture from National Wonders; free Worker.
- **Landed Elite**  
	Requirements: Legalism  
	Effect: +15% Growth and +2 Food in the Capital.
- **Monarchy**  
	Requirements: Legalism  
	Effect: +1 Gold, +1 Culture, and -1 Unhappiness for every 2 Citizens in the Capital.
- **Oligarchy**  
	Requirements: none  
	Effect: +1 Food from Specialists; garrisoned units cost no maintenance; cities with garrison gain +50% Ranged Combat Strength.

## Liberty
- Era requirement: `ERA_ANCIENT`
- Opener effect: Liberty is best for rapid expansion. Adopting gives +1 Culture per city and unlocks Pyramids.
- Finisher effect: Completing the tree grants a free Great Person of your choice near the Capital; all cities gain +33% Production toward National Wonders and +15% Production toward required buildings.

Policies in tree:
- **Republic**  
	Requirements: none  
	Effect: +1 Production in every City and +5% Production when constructing Buildings.
- **Collective Rule**  
	Requirements: Republic  
	Effect: +50% Settler production in Capital and a free Settler near Capital.
- **Citizenship**  
	Requirements: none  
	Effect: +25% tile improvement construction rate and a free Worker near Capital.
- **Representation**  
	Requirements: Citizenship  
	Effect: New cities increase policy Culture cost 33% less than normal; starts a Golden Age.
- **Meritocracy**  
	Requirements: Citizenship  
	Effect: +1 Happiness and +15% Gold from City Connections; -5% Unhappiness from Citizens in non-occupied cities.

## Honor
- Era requirement: `ERA_ANCIENT`
- Opener effect: +33% combat bonus vs Barbarians; gain Culture on enemy unit kills; unlocks Temple of Artemis.
- Finisher effect: Gain Science from enemy unit kills; Heroic Epic built twice as fast and gives +4 Culture/Production/Gold; all cities get +10% Food; Great Generals purchasable with Faith in Industrial.

Policies in tree:
- **Warrior Code**  
	Requirements: none  
	Effect: 4 units maintenance-free; Citadels give +1 Culture and +1 Gold.
- **Military Tradition**  
	Requirements: Warrior Code  
	Effect: +50% Production toward Colosseums; Colosseums +1 Food/+1 Gold; Courthouses +3 Food/+3 Production/+3 Gold and are built in half time.
- **Professional Army**  
	Requirements: none  
	Effect: +100% Production toward Barracks; +50% toward Armories/Military Academies; each gives +1 Production and +1 Culture.
- **Discipline**  
	Requirements: Warrior Code + Professional Army  
	Effect: Citadels +1 Food; free Great General.
- **Military Caste**  
	Requirements: Professional Army  
	Effect: +100% Production toward Heroic Epic/Circus Maximus; those wonders each give +4 Gold/+4 Culture/+4 Production; each National Wonder gives +4 Happiness.

## Piety
- Era requirement: `ERA_ANCIENT`
- Opener effect: +1 Culture and +1 Faith in Capital; +100% Production toward Shrines and Temples; unlocks Great Mosque of Djenne.
- Finisher effect: Free Great Prophet; Holy Sites gain +1 Food and +3 Culture; free Garden in first 4 cities; allows purchasing one GP of each type (except Scientist) in Capital.

Policies in tree:
- **Mandate of Heaven**  
	Requirements: none  
	Effect: +1 Faith in Capital, +1 Happiness from each Temple, 20% Faith purchase discount for religious units/buildings.
- **Organized Religion**  
	Requirements: none  
	Effect: +1 Faith and +1 Culture from Shrines and Temples; Grand Temple +4 Faith/+4 Culture.
- **Reformation**  
	Requirements: Organized Religion  
	Effect: Temples +1 Food/+1 Production; Palace +1 Food; Holy City +2 Food; Grand Temple +6 Production; bonus Reformation belief if you founded a religion.
- **Religious Tolerance**  
	Requirements: Organized Religion  
	Effect: Cities with majority religion also get the second-most-popular religion’s Pantheon; +2 Science from each Temple; Grand Temple +25% Science.
- **Theocracy**  
	Requirements: none  
	Effect: +1 Gold from each Shrine/Temple; Holy Sites +3 Gold; Grand Temple city gets +33% Gold output.

## Patronage
- Era requirement: `ERA_MEDIEVAL`
- Opener effect: Resting Influence with City-States increased by 20; unlocks Forbidden Palace.
- Finisher effect: Allied City-States may gift Great People; Friendly/Allied gifts of Food/Culture/Faith increased by 50%; Militaristic City-States send two units per gift.

Policies in tree:
- **Cultural Diplomacy**  
	Requirements: none  
	Effect: +2 Culture/+2 Faith from Manufactories, Holy Sites, Citadels, Festivals, and Farmer’s Markets; free Great Musician.
- **Merchant Confederacy**  
	Requirements: none  
	Effect: +20% Great Person generation in Capital; Embassy gives +10% Food/Production/Science; free Great Patron.
- **Scholasticism**  
	Requirements: Merchant Confederacy + Cultural Diplomacy  
	Effect: +1 Production/+1 Food/+1 Science from Manufactories, Holy Sites, Festivals, and Farmer’s Markets; free Great Engineer.
- **Philanthropy**  
	Requirements: Cultural Diplomacy  
	Effect: -12% Unhappiness from Citizens in non-occupied cities; free Great Merchant.
- **Consulates**  
	Requirements: Scholasticism + Philanthropy  
	Effect: Free Great Patron, Great Musician, Great Engineer, Great Artist, and Great Prophet.

## Aesthetics
- Era requirement: `ERA_CLASSICAL`
- Opener effect: +25% Great Writer/Artist/Musician generation; Writers’/Artists’/Musicians’ Guilds each +3 Food; unlocks Uffizi.
- Finisher effect: Archaeologists train twice as fast; Museum/Wonder theming bonus doubled; reveals Hidden Antiquity Sites; allows Faith-purchase of Writers/Artists/Musicians from Industrial; grants 1 free Social Policy.

Policies in tree:
- **Cultural Centers**  
	Requirements: none  
	Effect: +100% Production toward Amphitheaters, Opera Houses, Museums, and Broadcast Towers.
- **Cultural Exchange**  
	Requirements: Cultural Centers  
	Effect: Free Great Writer; +1 Culture from many tile improvements (including Trading Post/Great Person improvements); Monuments/Amphitheaters/Opera Houses/Museums/Broadcast Towers +1 Science.
- **Artistic Genius**  
	Requirements: Cultural Centers  
	Effect: Free Great Artist; Great Works +3 Food/+3 Science; each Festival +2 Science.
- **Fine Arts**  
	Requirements: Cultural Exchange  
	Effect: Free Scriptorium/Gallery/Conservatory in all cities; Amphitheater/Opera House/Museum/Broadcast Tower +20% city Tourism output.
- **Flourishing of the Arts**  
	Requirements: Artistic Genius  
	Effect: +1 Culture and +1 Tourism from each Great Work and World Wonder; immediate Golden Age; new cities increase policy cost 20% less than normal.

## Commerce
- Era requirement: `ERA_MEDIEVAL`
- Opener effect: Great Merchants earned 33% faster; unlocks Big Ben.
- Finisher effect: 2 free Great Merchants; Great Merchant Trade Mission Gold doubled; +1 Food from Trading Posts/Caers; Great Merchants purchasable with Faith from Industrial.

Policies in tree:
- **Entrepreneurship**  
	Requirements: none  
	Effect: +2 Trade Routes; +1 Culture from Market/Bank/Stock Exchange; +1 Happiness from Bank and Stock Exchange.
- **Silk Road**  
	Requirements: Entrepreneurship  
	Effect: +1 Food from Trading Posts/Caers/Chateaus/Motte and Bailey/Kasbah/Entrepot/Brazilwood Camps; Road/Rail maintenance reduced 50%.
- **Protectionism**  
	Requirements: Entrepreneurship  
	Effect: +1 Food/+4 Gold from Customs House and Holy Site; +1 Food/+1 Gold from Citadels; East India Trade Company +4 Production/+4 Culture/+4 Happiness; +25% internal trade route yield modifier.
- **Mercantilism**  
	Requirements: Protectionism  
	Effect: -20% Gold cost for purchases, and an additional -10% for buildings; building maintenance -25%.
- **Mercenary Army**  
	Requirements: none  
	Effect: Can purchase Landsknechts and Foreign Legions; +100% Production toward Markets/Banks/Stock Exchanges; +1 Science from each.

## Exploration
- Era requirement: `ERA_MEDIEVAL`
- Opener effect: Free Great Admiral; new Work Boats and Admirals can claim adjacent tiles when creating Fishing Boats and Drydocks; unlocks Great Lighthouse.
- Finisher effect: Starts a Golden Age and grants a Great Admiral; +1 Happiness per Luxury; Great Admirals purchasable with Faith in Industrial.

Policies in tree:
- **Maritime Infrastructure**  
	Requirements: none  
	Effect: +2 Food and Culture from Fishing Boats and Drydocks.
- **Fortified Ports**  
	Requirements: none  
	Effect: +2 Production from coastal cities, Harbors, and Seaports; Harbors/Seaports built 50% faster.
- **Naval Tradition**  
	Requirements: Maritime Infrastructure  
	Effect: +1 Happiness and +2 Culture for each Lighthouse, Harbor, and Seaport.
- **Navigation School**  
	Requirements: Fortified Ports  
	Effect: Free Great Admiral; +1 Science and +2 Gold from Fishing Boats and Drydocks.
- **Treasure Fleets**  
	Requirements: Navigation School + Naval Tradition  
	Effect: +2 Production from Fishing Boats and Drydocks.

## Rationalism
- Era requirement: `ERA_RENAISSANCE`
- Opener effect: Great Scientists earned 20% faster; unlocks Porcelain Tower.
- Finisher effect: +10% Science while empire is Happy.

Policies in tree:
- **Scientific Revolution**  
	Requirements: none  
	Effect: National College and Oxford University gain +4 Production/+4 Culture; all National Wonders +4 Science.
- **Free Thought**  
	Requirements: none  
	Effect: +4 Science from each Customs House and Academy; +1 Science from several tile improvements (Citadel, Trading Post, Brazilwood Camp, Caer, Kasbah, Entrepot, Chateau, etc.).
- **Humanism**  
	Requirements: none  
	Effect: +50% Production toward Libraries, Universities, Observatories, Public Schools, and Research Labs.
- **Secularism**  
	Requirements: Humanism + Free Thought + Scientific Revolution  
	Effect: +2 Science from Specialists.
- **Sovereignty**  
	Requirements: Humanism + Free Thought + Scientific Revolution  
	Effect: +1 Food and +2 Gold from Science buildings.

## Freedom (Ideology)
- Era requirement: `ERA_INDUSTRIAL`
- Opener effect (ideology adoption): +25% Great Person generation rate.
- Finisher effect (all tenets): Great tile improvement base yield +100%; Golden Age length +50%; may purchase Great Artists with Faith.

Tenets:
- **Tier 1:** Capitalism, Captive Markets, Creative Expression, Economic Union, Free Mind, New Deal, Avant Garde, Universal Suffrage.
- **Tier 2:** Alternative Energy, Arsenal of Democracy, Civil Society, Universal Healthcare (F), Urbanization.
- **Tier 3:** Wealth of Nations, Operation Paperclip, Specialization Centers.

Requirements per tenet:
- Must be in Freedom ideology and meet tenet Tier requirement.
- No additional explicit per-tenet prerequisite policies are listed in `Policy_PrereqPolicies` for Freedom.

Effects summary:
- Capitalism: Happiness from Markets/Banks/Stock Exchanges; extra Production from Banks/Stock Exchanges.
- Captive Markets: Happiness/Production from several economic utility buildings.
- Creative Expression: +2 Culture and +3 Gold per Great Work.
- Economic Union: Golden Ages +50%; city bonuses scaling with outgoing internal/external routes.
- Free Mind: Happiness from Monument/Amphitheater/Opera House.
- New Deal: Extra yields on most Great Person tile improvements.
- Avant Garde: +20% Great Person generation.
- Universal Suffrage: Golden Ages +50% longer.
- Alternative Energy: Faster Hydro/Solar/Nuclear Plant construction and boosted effects.
- Arsenal of Democracy: Air/Helicopter/Nuke production and XP boosts.
- Civil Society: Specialists give +1 Food and half Unhappiness.
- Universal Healthcare (F): Faster Hospital/Medlab construction and added Culture/Science.
- Urbanization: Workshop/Factory/Windmill Science/Production boosts.
- Wealth of Nations: Gold on economic improvements + free Great Merchant.
- Operation Paperclip: Free Great Merchant + Great Scientist.
- Specialization Centers: Can buy up to 5 Specialization Centers with specialist-scaling yields.

## Order (Ideology)
- Era requirement: `ERA_INDUSTRIAL`
- Opener effect (ideology adoption): +1 Happiness per city.
- Finisher effect (all tenets): +2 Food/Production/Science/Gold/Culture per city; may purchase Great Engineers with Faith.

Tenets:
- **Tier 1:** Hero of the People, Party Leadership, Patriotic War, Resettlement, Socialist Realism, Universal Healthcare (O), Young Pioneers.
- **Tier 2:** Academy of Sciences, Five-Year Plan, Great Leap Forward, People’s Army, Skyscrapers, Workers’ Faculties.
- **Tier 3:** Communism, Iron Curtain, Spaceflight Pioneers.

Requirements per tenet:
- Must be in Order ideology and meet tenet Tier requirement.
- No additional explicit per-tenet prerequisite policies are listed in `Policy_PrereqPolicies` for Order.

Effects summary:
- Hero of the People: +20% Great Person generation.
- Party Leadership: +1 Food/Production/Culture/Science/Gold per city.
- Patriotic War: +15% attack in friendly territory; +50% combat XP.
- Resettlement: New cities start with +4 Population.
- Socialist Realism: Monument local Happiness and faster Monument production.
- Universal Healthcare (O): +1 local Happiness from every National Wonder.
- Young Pioneers: +1 local Happiness from Workshop/Factory/Solar/Nuclear/Hydro.
- Academy of Sciences: +1 local Happiness from Observatory/Public School/Research Lab.
- Five-Year Plan: +2 Production per city; +1 Production on Mines/Quarries.
- Great Leap Forward: Pastures/Plantations shift from Food into Production.
- People’s Army: Military building production bonuses and added Science/Culture yields on Barracks/Armory/Military Academy.
- Skyscrapers: Building purchase cost -50%; +2 Gold from Industrial+ buildings.
- Workers’ Faculties: Factories provide +20% city Science output.
- Communism: Reduced science cost scaling from number of cities.
- Iron Curtain: Strongly boosted internal trade routes.
- Spaceflight Pioneers: Free Great Engineer + Great Scientist.

## Autocracy (Ideology)
- Era requirement: `ERA_INDUSTRIAL`
- Opener effect (ideology adoption): -33% unit maintenance and Culture plunder on city capture.
- Finisher effect (all tenets): +25% attack bonus to all military units for 50 turns; may purchase Great Generals and Great Admirals with Faith.

Tenets:
- **Tier 1:** Fascism, Four Year Plan, Iron Fist, Nationalism, Third Alternative, United Front.  
- **Tier 2:** Elite Forces, Military Expansionism, Futurism, Lightning Warfare, Militarism, Mobilization, Total War.  
- **Tier 3:** Cult of Personality, Gunboat Diplomacy, Clausewitz’s Legacy.  
- **Special/edge entry:** Universal Healthcare (A) appears in data with `Tier:-1`.

Requirements per tenet:
- Must be in Autocracy ideology and meet tenet Tier requirement.
- No additional explicit per-tenet prerequisite policies are listed in `Policy_PrereqPolicies` for Autocracy.

Effects summary:
- Fascism: +12 global Happiness.
- Four Year Plan: +50% building production, with added maintenance tradeoff; workers improve tiles faster.
- Iron Fist: Units earn Gold/Culture/Science from kills.
- Nationalism: Unit maintenance -33%; upgrade costs -10%.
- Third Alternative: Strategic resources +100%; Capital +5 Food/+5 Science.
- United Front: Defensive buildings and Citadels gain Production/Culture.
- Elite Forces: +10% combat strength and stronger healing.
- Military Expansionism: +15 XP to new military units; military building yield boosts.
- Futurism: Instant Tourism bursts when Great Writer/Artist/Musician is born.
- Lightning Warfare: +1 Movement and +10% attack for selected military classes and workers.
- Militarism: +2 local Happiness from Barracks/Armory/Military Academy.
- Mobilization: Unit purchase Gold cost -25%.
- Total War: +33% military unit production.
- Cult of Personality: Free Great General; Great Generals can be sacrificed to heal nearby units.
- Gunboat Diplomacy: Strong passive Influence with intimidatable City-States.
- Clausewitz’s Legacy: +25% attack bonus, kill-yield bonuses, and free Great General.

