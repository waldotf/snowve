# Changelog

## Unreleased

### Multiplayer

- Turn timer: cities can't be captured in the last 15 seconds of a turn. An attack that would take a city, ordered with 15 seconds or less on the timer, isn't made: the unit keeps its moves and its owner gets a message. Attacks that leave the city standing go through. (From Snowve.)
- Turn timer: a unit order or city attack with 1 second or less left adds half a second to the clock, so the turn doesn't end on it. (From Snowve.)
- Turn timer: when a player disconnects, the turn timer pauses until they are back in the game, unless it was paused or unpaused by hand meanwhile. (From Snowve.)

### Interface

- Replay graphs: new graph Time with Turn Ended: the seconds each player's turn sat ended while another player was still playing, as a running total (network games). (From Snowve.)

### Civilizations

- Golden State: Gold Rush gives Golden Age points equal to 5 times the Capital's new population (was the square of it: 50 instead of 100 when it grows to 10, 95 instead of 361 at 19), as in Snowve.

### Fixes

- Trade routes: a queued Caravan or Cargo Ship no longer vanishes from the queue in a turn when no new route is open (every destination taken, war, embargo or a blocked path). (From Snowve.)
- Religion: the Holy City always follows the religion founded there (before, pressure from another religion or the pantheon could keep its old majority). (From Snowve.)
- Helicopter Gunships can no longer end up embarked (after an upgrade at sea or a capture). (From Snowve.)
- Workers no longer stay embarked on land after building a Water Polder, Ayer or Pontoon Bridge on water. (From Snowve.)
- A guard against a crash when a script asks an empty player slot for its unique unit or building. (From Snowve.)
- Match statistics: a game in which a player left no longer loses its resync and fight check counts at the next resync.

### Lobby

- Reconnecting to a running game: Ready works only once you have a ping to every player in the game (was at once). Clicked earlier, it readies you up by itself as soon as you do, as in a new lobby.

## 8.5.3-B4.9

### Social policies

- Exchange: Waystations allow Production trade routes only to your own cities (were also to teammates' cities). Workshops still allow them to teammates.

### Multiplayer

- Fight check: after every fight the attacker's game tells the other players the result, and their games compare it with their own. If a fight ended differently, a desync report names that fight (`My Games\Sid Meier's Civilization 5\Logs\SkirmDesync`, section `[fightcheck]`). It corrects nothing yet. The match stats include the number of fights checked and of differences.
- Every fight and every pillage now uses its own random numbers, so fights of two players that arrive in a different order can no longer swap them. This concerns the damage of city attacks, interception, withdrawing, capturing units, pillage and capture Gold, buildings in captured cities and Tintagel's revival. The chances are the same; damage between land units was never random.
- Fewer crashes in the middle of a turn: interface scripts no longer use a unit that was just killed or upgraded, and the game's sync check no longer reads its list of units or cities while one is created or removed.
- Less lag while others play: another team's moves, heals and fights no longer make every player's game rebuild its unit panel.
- Less lag while others play: another team's cities only redraw their own banner, not every banner, the top panel and the civ list, and another team's resources no longer redraw the top panel.
- Quick Movement: a moving unit jumps to the end of its move at once instead of hopping from tile to tile.
- DirectX 9: a crash of the game itself after its graphics were reset (e.g. Alt+Tab out of fullscreen) is avoided: the game skips the broken graphics query and goes on.
- The game no longer pauses its own logic in the middle of a fight, a move or a unit's death for script events that no script in the mod uses. Snowve made the same change against crashes in the middle of a turn and lag in team games.

### Interface

- Streamer Panel: shows the beliefs of the religion most of your cities follow, or your pantheon (was always your own founded religion); another player's religion shows its founder's name.

### Fixes

- Trade routes: Auto-resend works: the trade unit is sent on the same route again each time it ends (the box did nothing).
- Christian Empire: the Pope can still plant a Holy Site after spreading the religion (it could not once it had spread).
- After loading a save (also after a resync or a rejoin) some civ bonuses were missing until the team's next technology. They now work right after the load:
  - Moors: the Production bonus towards buildings in the Medieval and Renaissance Era.
  - Ethiopia: the 20% Combat Strength for new units, and switching it on and off.
  - Commonwealth and Bengal: the Horses and Ivory under new cities. Bengal: the vision of enemy Trebuchets.
  - California: the Mining resources within 2 tiles of a new city.
  - Bolivia: the Mine bonus from expending a Great Artist or Great Writer.
- Multiplayer: the turn after a resync or a reload no longer runs the other players' queued unit orders over and over. This made that turn very slow and could bring the game out of sync again.
- Multiplayer: with lag, a promotion, upgrade or other command given right after a unit's move or attack could get lost on one player's computer only. It is now always carried out.
- Wonders: once a World Wonder is completed, no city can add it to its queue for the rest of that turn (cities already building it can still finish it that turn).

## 8.5.3-B4.8

### Civilizations

- Added six civilizations from Snowve: Nabataea (Aretas IV, S tier), Han (Liu Bang, S tier), Golden State (Jerry Brown, S tier), PRC (Deng Xiaoping, B tier), Anglican England (Henry VIII, B tier), Camelot (King Arthur). They play as in Snowve, except that the PRC's Lighthouse bonuses were removed. Camelot is not drafted for now and is listed as "zzCamelot" at the end of the civ list; it can still be picked freely.

### Multiplayer

- Desync reports: when a multiplayer game goes out of sync or is reloaded during play (resync, rejoin), the game saves a short report in `My Games\Sid Meier's Civilization 5\Logs\SkirmDesync`. The last 40 are kept. After a game with bad resyncs, please post the reports of that game in the Discord: comparing the files of two players shows what went out of sync.
- The match stats sent at the end of a game also include the mod version and how many desyncs and reloads the host saw.

### Wonders

- Tintagel Castle: when a Knight of the Round Table is killed, he has a 50% chance to return in the city with Tintagel Castle, with his promotions and XP, half his HP and no moves that turn. Tintagel Castle now costs 400 Production (was 600) and needs Chivalry (was Metallurgy).

### Fixes

- Multiplayer: after a reload or a rejoin the game reported a desync once a player had founded a city with a free building (e.g. Colonialism's Monument). Two counters behind it were not saved; they no longer change.
- Tokugawa Shogunate: the Shukuba now gives land trade routes +50% range and +2 Gold like the Caravansary it replaces.
- Shoshone: the Hunting Grounds tooltip now shows the +1 Faith from Deer, Bison and Furs (it showed the plain Granary text).
- Texts of unique buildings and units that showed the text of the building or unit they replace, or left out an effect (no gameplay change):
  - Khambar (Bulgaria): +1 Gold from Cattle and Wheat.
  - Divan (Afghanistan): allows Food trade routes.
  - Stave Church (Norway) and Vo Khi (Vietnam): 15% of Food is carried over after a new Citizen is born.
  - Pittore (Italy): its Golden Age lasts 50% longer.
  - Rock-Cut Tomb (Nabataea): land trade routes from the city have +50% range and +2 Gold.
  - Staatsmuseum (Boers), Hippodrome (Byzantium) and Hammam (Ottomans): own text with their bonus; they need no Amphitheater or Monument.
  - Baray (Khmer), Cabane à Sucre (Quebec) and Tribal Council (Blackfoot): the Civilopedia no longer shows the Aqueduct, Mint or National Epic text.
- Texts that contradicted the data now match it (no gameplay change):
  - Caer (Wales): 25% defense, Hills only; its yields need no tech.
  - Darbas (Armenia), Stade (Belgium), Stone Works and Forge (Germany), Tachanka (Ukraine): own text instead of the replaced building's or unit's; the German buildings need no resource nearby.
  - Grand Canal (Venice): two trade route slots, +8 Happiness, +20% Gold, 8/4 Gold from foreign trade routes.
  - Orszaggyules (Hungary): +4 Gold and +25% Great People in the city.
  - Mead Hall (Franks): +3 Happiness, +1 Culture.
  - Hetairoi (Macedonia): Combat Strength by era 14/22/28/37/65.
  - Skald: +33% military unit Production.
  - Kasbah (Morocco): Desert or Plains, 30% defense. Chateau (France): 30% defense.
  - Motte and Bailey (Normans): 30% defense, no damage to adjacent enemies, built by Workers and Pedites.
  - Entrepot (Portugal): next to a River, +1 Production, +1 Food on resources, +1 Gold on Luxuries.
  - Vo Khi (Vietnam): Marsh +3 Food and +1 Production, Jungle +1 Production, no Culture.
  - Longhouse, Crystal Forge and Field Hospital: allow Food trade routes too.
  - Spartan Barracks: +2% military unit Production per 5 Faith.
  - Floating Gardens (Aztecs): +10% Food.
  - Walls of Babylon: +10 Defense and +60 HP.
  - Water Mill and Garden (Palmyra): own text; they need no River or Lake, the Garden gives +20% Great People.
  - Tercio (Spain): +20% against mounted units.
  - Colorado (Bolivia): base Combat Strength 35, same +200% bonus against armored units as the Anti-Tank Rifle.
  - East India Company: +4 Gold and +20% Gold in its city (text said +10%).
- Bavaria: the Schloss now also gets +1 Production when Art of War is completed, like for every other tree (it was missing).

## 8.5.3-B4.7.1

### Fixes

- Tokugawa Shogunate: the Bakuhan bonuses (+1 Science with a Library, +1 Gold with a Market, +1 Production with a Workshop, +1 Culture with an Amphitheater) and the Shukuba's +2 Food or Production on internal routes did not apply at all.

## 8.5.3-B4.7

### Social policies

- Expansion – Fertile Rivers: land units +5% Combat Strength in friendly territory (own and allied, attacking and defending). +1 Food from river tiles as before.

### Religion

- Defender's Fervor: back to the original Malros version, with stronger Castles: +1 Production, +1 Culture and +1 Happiness from Walls, +4 Production from Castles (was +1 Food, +1 Production and +1 Gold in every city following this religion, +1 Happiness from Walls, +2 Production from Castles).
- Indulgences: +1 Production, Faith, Gold, Science and Food in cities following this religion (Culture removed).
- Sacred Sites: +1 Gold in cities with religious buildings (was +2). Production and Food unchanged.
- Church Property: +2 Gold for each city following this religion and +1 Gold from the Palace again (was +3 per city).

### Units

- Mounted ranged units (e.g. Chariot Archers, War Elephants, Granadine Cavalry, Tachanka) can no longer take Logistics, so they cannot move after attacking. The Keshik and the Camel Archer still can. Range and March stay.
- The Longswordsman becomes obsolete with Gunpowder again. Only the unique Longswordsmen (Berserker, Reisläufer, Razeshi, Greatsword, Uruk-hai) can be built until Rifling.

### Civilizations

- Olmec: no longer drafted; listed as "zzOlmec" at the end of the civ list like the other unused civs. It can still be picked freely.
- Added the Tokugawa Shogunate (Tokugawa Ieyasu, C tier) with Bakuhan, the Teppo Ashigaru and the Shukuba.
- The Christian Empire – Communion: the texts name Catholicism instead of Christianity and show the religion icons the bonuses depend on.
- The Christian Empire: Jesus' Civilopedia page shows its texts again (it showed raw text keys). Resurrection says it is for combat units and keeps their experience; Communion states its maintenance as 3 Gold (the Temple's is 2), as before.

### Interface

- Auto-promotions are now **Training Plans**. A plan applies to all cities, including new, captured and annexed ones; a city can still have its own. Promotions show with icons, grouped by line; entries can be moved up and down or removed one by one, and changes save on their own. The panel shows how much XP a unit from the city starts with and which entries it takes. Plans set earlier show again after loading a game. Open it from the city screen (button next to the city name), the Military Overview or with Shift+T.
- **New main menu backgrounds:** five oil paintings made for this mod: Rowboat crossing an icy river with the rocket scientists, two teams of leaders drafting civilizations at a congress table, the Christian Empire's Jesus and Pope above a kneeling crowd, rulers of all ages gambling for abilities at a Las Vegas table, and a steam tank leading a battle line towards a city with a half-built wonder. The starry sky stays; all other old backgrounds are gone.
- Replay graphs: Combat and Units entries, each with a second pulldown for the graph inside. Combat holds Fighting Ability, Damage Healed, Number of Killed Units and Number of Lost Units; Units holds Number of Trained Units, Gold Spent on Upgrades and Military Might.
- Fighting Ability graph: a running score in points of unit Production cost (was a ratio from -100 to 100). A kill scores the unit's Production cost, 100 HP of damage half of it and 100 HP healed a quarter; losses and damage taken count against you. Conquering a city scores its Population times an average unit, only the first time your team takes it; the old owner loses as much on every conquest. A Spoils of War tech scores its Science cost.
- Player Indicators: arrows can be up to 10 tiles long (was 6) and are drawn fainter, with smaller dots, so the map shows through.
- Victory Progress opens on a new Team Graphs tab: the replay graphs of you and your teammates up to this turn, without other teams. Its button is named Team Graphs.
- Replay graphs: a Team Totals checkbox under the legend draws one line per team, the sum of its players' values each turn. In team games, in the end game screen and on Team Graphs.
- Replay graphs: Killed Units Production and Lost Units Production in the Combat group, the Production cost of the units you killed and lost (an upgraded unit at its upgraded cost).
- Reload from Autosave and Save and Reload: two buttons for the host in the map options panel take everyone back to the main menu, and the host's game hosts a lobby with the previous turn's autosave, or with a save of the game as it is (nothing lost, for a desync or a stuck game). The others join that lobby from the main menu. The save screen (Ctrl+S) has both buttons for any player, who then leaves alone and hosts the save.
- Movement Outlines (map options): the flag outline of your military units shows what they can still do this turn: green unmoved, red moved, purple attacked, grey out of moves. Off unless ticked.
- Drafter: click a drafted civ to open it in the Civilopedia; hovering shows its tier.
- Lobby: closing the Civilopedia no longer lags: the lobby no longer rebuilds every player's civ list when it comes back.

### Fixes

- Tabor: its texts now say that it grants Logistics to all units on its tile, mounted ranged units included, as it already did.
- Fixed a crash when the game sent a notification to a player that cannot receive any (crash report from a B4.5 game).
- Rashidun's Mosques without the belief and the Estate's Happiness from worked Horses, Sheep and Cattle now come from the game data, as intended; until now they only worked through workarounds. No change in game.
- Hotkey manager: no longer writes hundreds of error lines to Lua.log at every game start.
- Replays: a player losing or recovering their original Capital now shows up as an event (the message was empty and missing).
- Messages with missing names or numbers: your own pantheon notification, "A unit was captured by …", "You have lost your Capital! … other players remain …", and "… regained their original Capital. You control the most …".
- Obsidian: the notification when a city gets it showed raw text keys.
- Public Opinion tooltip: no more raw text key at the end.
- Maori and Bolivia: their civilization emblem shows again on unit flags, in the score list and other small icons (it was blank).

### Technical notes

- Main menu backgrounds: the painted sources are in `tools/menu-bg/src/`; `python tools/menu-bg/build_backgrounds.py` scales each to cover 1920×1200, crops it (centered, the Christian Empire picture from the top so the figures stay clear of the logo) and writes uncompressed BGRA DDS files to `UI/Main Menu/`. Add new ones there and to `tValidBGs` in `UI/Main Menu/FrontEnd.lua`.

## 8.5.3-B4.6

### New civilizations

- **The Christian Empire** (Jesus, A) – When an enemy kills one of its units, 10% chance the unit returns in the original Capital with 10 HP and its promotions. Communion replaces the Temple. The Pope replaces the Great Prophet.
- **Anthropic** (Claude, experimental, not in the drafter) – All orders are given by prompting Claude in the Claude terminal; the rest of the interface cannot be clicked. The Civilopedia page explains the first prompts; Ctrl+Shift+F12 gives normal control if you got the civ by accident (everyone sees a chat line). The AI never plays it. Slop Machine replaces the Library: while you own one, +1 Science for every 5 Science and +1 Culture for every 5 Culture of your teammates. Death Bot replaces the Giant Death Robot: available with Combustion, 90 Combat Strength, +100% Combat Strength when attacking non-mechanized units.

### Social policies

- Art of War:
  - Epic Training: newly trained units get +5 XP for every Great Work in their city (was +8).
  - Rallying Cry: Great Works provide +2 Production, +2 Food and +2 Gold (was +2 Culture instead of Food).
- Expansion:
  - Fortified Cities: cities +20% Combat Strength (was +33%).
  - Fertile Rivers: no more +15% Combat Strength for land units when defending. +1 Food from river tiles as before.
- Exchange: the opener no longer gives +1 Production in the Capital. +1 Culture in the Capital as before.
- Art of War – War Heroes: the free Gallery gives newly trained units +3% Combat Strength per level (was +2%).
- Feudalism:
  - Three-Field System: +15 Culture whenever a city gains a Population (was +10).
  - Divine Right: also +4 Faith in every city with a majority religion.

### Units

- Longswordsmen and their unique replacements (Berserker, Reisläufer, Razeshi, Greatsword, Uruk-hai) can be built until Rifling (was Gunpowder, Berserker Metallurgy).

## 8.5.3-B4.5

### Social policies

- Liberty – Meritocracy: also -5% Unhappiness from Citizens in non-occupied cities (as in Snowve).
- Expansion:
  - Craft Guilds: +1 Culture and +1 Happiness in every city, and each city raises the Culture cost of policies 20% less (stacks with Representation). Was +1 Happiness and +1 Culture from Workshops, Windmills and Factories.
  - Fortified Cities: new: cities +33% Combat Strength. +1 Food and +2 Production in all cities and +1 Production from defensive buildings as before.
  - Fertile Rivers: new: land units +15% Combat Strength when defending. +1 Food from river tiles as before.
  - Finisher: a new Prefecture in every city (+1 Production, Food, Gold, Culture and Happiness, also in cities founded later). +2 Production, Food, Gold and Culture from Governor's Mansions (was +3). Allows the purchase of Great Engineers with Faith from the Renaissance Era (was Great Admirals).
  - Colonialism: unchanged. Newly founded cities still get the free Worker and the Governor's Mansion.
- Piety:
  - Religious Tolerance: also +1 Production and +1 Faith from Temples. No more +25 Faith when a city completes a Settler.
- Tradition – Oligarchy: +1 Happiness, +1 Gold and +1 Culture for every 7 Citizens in a city (was 8).

### Wonders

- Forbidden Palace: unlocked with Civil Service (was Chemistry), costs 300 Production (was 400). +2 Production from Workshops and +50% Production towards Workshops and Aqueducts in all cities (was +1 Production from Workshops, Windmills and Factories and +50% Production towards them).
- Althing, Tintagel Castle, Nine Garrisons, Via Appia and Huey Teocalli have their own 3D models in the city instead of the models of Petra, the Porcelain Tower and the Hanging Gardens, each with its own half-built state. Original low-poly models made for this mod (sources and build scripts in `tools/wonder-models/`), converted with Nexus Buddy 2 using the Mausoleum of Halicarnassus as the template, so each stands on a soft ground decal like Firaxis' own wonders.
- Technical: the game ignores wonder art defines registered in this package (the first attempt in November made the city disappear), so the art types are added to a copy of BNW's `Civ5ArtDefines_Expansion2_Wonders.xml` in `Mods/Skirmish Mod/Building Art/Wonders/`, which replaces the original. BNW's own wonders are unchanged.
- Unchanged: these wonders still show the completion image of Petra, the Porcelain Tower and the Hanging Gardens, and the Great Firewall still uses the Terracotta Army's model.

### Buildings

- Windmill: +20% Production towards buildings (was +10%). Also the Feline Empire's Catnip.
- Washington's Starbucks: Coffee Rush lasts 5 turns (was 7).
- Forge: +1 Iron. Also Nubia's Blast Furnace and Qin's Cast Iron Forge.

### Religion

- New enhancer belief Sanctified Innovations (from LEKMOD): Heroic Epic, National Epic, Grand Temple, National Treasury, Circus Maximus, National College, Ironworks, Oxford University and Hermitage can be purchased with Faith (200, +50 per city) and give +1 Faith, +1 Production and +1 Science.
- Sages and Analects: +2 Culture, +1 Faith and +1 Gold from Libraries (was +2 Culture and +1 Gold).
- Karma: +2 Science and +1 Culture from Libraries (was +1 Science and +1 Gold from Monuments and Amphitheaters).
- Goddess of Protection: also +2 Faith from Walls.
- Messenger of the Gods: +2 Gold and +1 Faith from City Connections (was +3 Gold).
- Vision Quests: +1 Happiness and +1 Faith from Shrines (was +1 Gold instead of Faith).
- Church Property: +3 Gold for each city following this religion (was +2, plus +1 Gold from the Palace).
- Evangelism: +2 Faith in each city following this religion, Missionaries 25% cheaper (was +1 Faith per following city and +1 Faith per foreign following city).
- Greed: also +1 Happiness from Markets.
- Hawk's Spirit: also +1 Happiness from Aqueducts.
- Obeisance: also +1 Culture from Colosseums.
- Yeshivas cost 150 Faith (was 200).
- Jesuit Education: Libraries, Universities, Observatories, Public Schools and Research Labs also give +1 Science.
- Liturgical Drama: +1 Production, +2 Science, +1 Gold and +1 Happiness from Amphitheaters, +3 Science and +2 Gold from Opera Houses (was +1 Production, +2 Science and +2 Gold from Amphitheaters, +1 Happiness, +3 Science and +1 Gold from Opera Houses).
- Defender's Fervor: +2 Production from Castles again.
- Choral Music: +3 Faith and +3 Culture from Temples (was +4 each), +1 Happiness as before.
- Kotel: +3 Happiness in each Capital following this religion, so teammates get it too (was +6 Happiness for the founder only).

### Civilizations

- **Sim City** – Simming to Space: +1 Science per building in the city, wonders no longer count (was per building and wonder).
- **Moors** – Granadine Cavalry: needs 1 Horse, like the Lancer.
- **Moldova** – Castel: unlocked with Machinery (was Chivalry).
- **Hittites** – Lion's Gate: costs 60 Production (was 75).
- **Wallachia** – House of Dracul: also, killing an enemy unit in or next to team territory gives Culture equal to its Combat Strength. Fortified Church: +1 Faith.
- Lobby tier list: Colombia B → A.

### Interface

- Map options: High Contrast Civ Colors shows the first six civs in six high-contrast colors (England, Russia, Greece, Jerusalem, Arabia, Babylon), only on your screen. Everyone who turns it on sees the same colors.
- Notifications: a "Dismiss all" button above the notifications, and Shift+D (rebindable in the hotkey manager), dismiss every notification except the research and production prompts.
- Unit list and Military Overview: a Promotions column shows the promotions each unit was given instead of the Status column (sortable by their number). The unit list also marks planes on intercept (and whether they already intercepted this turn), damaged units that will heal, and units that have not moved, and shows a colored Health column. Shift+F3 (rebindable in the hotkey manager) opens and closes the unit list.

### Multiplayer

- When every human has left a network game, the next turn is held (no AI turns, no new autosaves over the real saves) until a human takes a civ back.

- A network game loaded from a save starts with the Turn Timer paused. The pause button starts it.

- Turn timer speed: the host clicks the speed in the middle of the turn timer to make the timer run faster (1x, 1.5x, 2x, 4x, 8x, 16x). Every turn starts at 1x.

### Lobby

- Patch check: when a player joins, the host compares a fingerprint of the mod's files with theirs and tells the lobby in chat if they are on another build, and which folders differ. Players with other mods installed beside the Malros Mod in Assets\DLC get a warning too. Nobody is kicked.

- Ready works only once every slot has a player who is connected and has a ping. Clicked earlier, it shows a faded check and readies you up by itself as soon as everyone is there; the lobby sees a pulsing highlight on your row meanwhile. A player who disconnects sets the ready players back to waiting.

- Tech cost free cities (Advanced Options, 5 by default): each player's first cities, up to this number, don't make techs more expensive. Every city beyond them, puppets aside, adds 3% to the cost of every tech, as every city did before. The lobby's options summary shows the number.

- Click a player's civ icon or portrait, or right-click a civ in the civ list, to open it in the Civilopedia.

### Fixes

- Bavaria: the Schloss gets its +1 Production for Feudalism when the tree is completed, like for every other tree (was already with the opener).

## 8.5.3-B4.4

### Social policies

- Exchange finisher: +25% Food, Culture and Production from Trade Routes (was +50%). With Merchant Confederacy that is +75% (was +100%).

### Religion

- Defender's Fervor: +1 Food, +1 Production and +1 Gold in cities following this religion, +1 Happiness from Walls (was +1 Production, +1 Culture and +1 Happiness from Walls, +2 Production from Castles).

### Fixes

- Expansion – Colonialism: newly founded cities now always get the free Monument, the Governor's Mansion and its Worker. In multiplayer they could be missing after a while (seen after a reload), although the extra Population still came.
- Leaving a game no longer shows a checkered background while the main menu loads.

## 8.5.3-B4.3

### Wonders

- Hanging Gardens: costs 225 Production (was 260).

### Social policies

- Art of War – War Heroes: the free Gallery gives newly trained units +2% Combat Strength per level (was +3%).

### Religion

- Indulgences: +1 Production, Culture, Faith, Gold, Science and Food in cities following this religion (was no Science).
- The Covenant: +3 Faith, +1 Culture and +1 Gold from Luxury resources (was no Gold).
- Karma: +1 Science and +1 Gold from Monuments and Amphitheaters (was +8 Science from the Grand Temple).
- Sacred Sites: +2 Production, +2 Food and +2 Gold in cities with 1 religious building (was +1 Production, +1 Food). +3 Production, +3 Food and +2 Gold in cities with 2 or more (was +3 Production, +3 Food, and nothing with 3 or more).

### Buildings

- Opera House: unlocked with Banking (was Acoustics).

### Lobby

- Drafter: when one team gets a civ with a very strong unique unit in an era (such as the Janissaries) and the other team has nothing strong in that era, the drafter usually gives the other team a civ of the same tier that is strong in that era. The civs of a pair are also split between the two players so that both teams' strong eras match as well as possible. Every civ still comes up about as often as before.
- Lobby defaults: a new multiplayer lobby (Internet, LAN or Hot Seat) and the Defaults button in the game setup now start with the skirmish settings instead of the base game's: map Defiance Skirmish v7 with Frontline Distance 5 and Mirrored Map No (other map options as the map's own defaults), map size Small with 6 player slots (a 3v3, the map's own Land Size 30x28), no City-States, Quick speed, Classical era, no barbarians, turn timer on, quick combat and quick movement, simultaneous turns (Hot Seat keeps turns one after another) and no Diplomatic Victory. Without Defiance Skirmish v7 in the map list the map is Continents as before.
- Civ pick: players can pick any civ again, also one the drafter did not give them; the drafted civs are a suggestion. A host who wants the old rule (only your drafted civs, or your opponent's civ as a mirror) turns on the new game option **Draft Picks Only**, which replaces Free Civ Pick.

### Maps

- Map setup without the installer now works like Snowve's current one. The game data reload that lists the Defiance maps runs before the license screen instead of when the main menu opens, and the "Configuring Game Data" popup says "Updating the Malros Mod's maps" meanwhile. It reloads when the mod's maps changed since the map list was last updated (the DLL now writes a hash of the Maps folder) or a map folder is missing from the list, at most once per game launch. Before, it only reloaded on the one launch where the DLL had to copy files, once per DLL load.

### Fixes

- Natural Wonders: with the game option **Left vs. Right Map?** turned off (for example on a North vs. South map), the second team no longer loses the +1 Happiness of Natural Wonders it finds in the east half of the map. With the option on nothing changes: as before, each team gets no Happiness for finding a Natural Wonder on its own half.

## 8.5.3-B4.2.1

### New civilizations

- **Mughals** (Akbar, D) – Cities with a majority religion gain +5% Science, +10% Culture and +10% Gold. Zafarbaksh replaces the Cannon. Mansabdari Estate replaces the Caravansary.
- **Mali** (Mansa Musa, C) – The Palace provides +3 Gold and +2 local Happiness. Skirmisher replaces the Composite Bowman. Grand Treasury of Mali replaces the Bank.
- **Buganda** (Kabaka Muteesa I, D) – Embarked units gain +1 Movement. Abambowa replaces the Musketman. Workers can build Kabaka's Lake from Civil Service.

### Civilizations

- **The Empire** – Steam Tank has 40 Combat Strength (was 36). Adjacent enemy land units suffer -10% Combat Strength.
- **The Empire** – Sigmar's Heirs gives +1 Faith per building during Golden Ages (was +10% Combat Strength during Golden Ages).
- **The Empire** – Warrior Priest is a third unique unit. It replaces the Swordsman, can only be bought with Faith, needs no Iron, and killing an enemy unit gives Golden Age points equal to its Combat Strength.
- **The Empire** – Greatsword costs 135 Production (was 145) and gets +10% Combat Strength when adjacent to a friendly military unit.
- **The Ogre Kingdoms** – Irongut: 23 Combat Strength (was 22), 150 Production (was 165), requires 1 Horse. Costs 240 Faith on Quick (was 260).
- **Rohan** – Riders of the Riddermark gives mounted melee units +15% Combat Strength in open terrain (was +10%).
- **Gondor** – Citadel Guard costs 100 Production (was 110) and 160 Faith on Quick (was 180).
- **Mordor** – Morannon Orc has 14 Combat Strength (was 13).
- **Mordor** – Nazgûl: March (heals every turn, even after moving or attacking).
- **Isengard** – Uruk-hai costs 135 Production (was 145), has 3 Movement (was 2), and requires 1 Iron.
- **Isengard** – Warg Rider costs 85 Production (was 95). Pillaging costs no Movement and heals 40 HP instead of 20 outside friendly territory.
- **Atlantis** – Crossing a river does not end the River Guardian's movement.
- **Atlantis** – Atlantean Cargo Ship internal Food routes start at 7 Food (was 6.5). Production routes start at 6 Production (was 3 Production and 3 Food).
- **Atlantis** – City of Riches gives +1 Culture on internal routes and +1 Gold on River tiles from Civil Service. Internal routes lose the trait's +3 Food.
- **Olmec** – Triceratops Pikeman costs 110 Production (was 120). Dinosaur units from a city with an Obsidian Altar need 25% less experience for promotions.
- **Oregon** – Wagon Train internal routes to cities with 5 or fewer Population give +2 Food. Food routes start at 5.5 Food (was 3.5). Production routes start at 3 Production and 2 Food (was 3 Production).

## 8.5.3-B4.2

### Maps

- Defiance maps: when picking start positions, the map now rates the candidate tile itself (Hills and rivers on it count). Before, every candidate was rated with the same tile in the map corner.

### New civilizations

- **The Empire** (Karl Franz, D tier): Sigmar's Heirs gives all units +10% Combat Strength during Golden Ages. Greatsword replaces the Longswordsman (22 Combat Strength, 145 Production). Steam Tank replaces Cavalry (36 Combat Strength, 3 Moves, 300 Production, Armored, requires 1 Iron).
- **The Ogre Kingdoms** (Greasus, F tier): The Great Hunger gives +1 Food in a city for each of its trade routes to another civilization and doubles Gold from capturing cities and clearing Barbarian encampments. Irongut replaces the Knight (22 Combat Strength, 3 Moves, 165 Production, needs no Horses, heals 25 HP when it destroys an enemy unit). Maw Pit replaces the Temple and gives +1 Food from worked Cattle and Sheep.
- **Rohan** (Théoden, D tier): Riders of the Riddermark gives mounted melee units +10% Combat Strength in open terrain. Rohirrim replace Knights and have 5 Movement. Mearas Stables replace Stables and give +1 Culture from worked Horses.
- **Gondor** (Aragorn, D tier): Workers build improvements 25% faster. +50% Production towards Walls and Castles. Citadel Guard (Pikeman, bonus near the Capital), Ithilien Ranger (Composite Bowman, +1 Sight, double movement in Forest and Jungle).
- **Mordor** (Sauron, D tier): land combat units cost 25% less Gold maintenance. Morannon Orc (Swordsman, 13 Combat Strength, 70 Production, heals 25 HP after destroying an enemy unit), Nazgûl (fighting Great General, 14 Combat Strength before the Medieval Era, increasing in later eras; adjacent enemy land units suffer -10% Combat Strength).
- **Isengard** (Saruman, F tier): Industry of Isengard gives +10 Production from removing Forests, Jungles and Marshes and +1 Production from Lumber Mills. Uruk-hai replaces the Longswordsman (145 Production, requires no Iron). Warg Rider replaces the Horseman (95 Production, requires no Horses).
- Art: The Empire and the Ogre Kingdoms from RSJ-87's Workshop civilizations; Rohan, Gondor, Mordor and Isengard unit models and icons from Yenyang's Middle Earth Civilizations, with painted leader screens and leader icons made for this mod. See the [art credits](NATIVE-CIVS-ART-CREDITS.md).

### Civilizations

- Sweden – Swedish Arms gives 2 Caroleans (was 1, as its tooltip already said) and costs 248 Production (was 165).
- Bengal – Big Elephant Xbow (Crossbowman replacement) costs 150 Production (was 220).
- Wales – Saethwyr costs 135 Production, the same as the Crossbowman (was 155).
- Unique Warriors (Jaguar, Maori Warrior, Nelayan, Shona) become obsolete with Steel (was Metal Casting).
- R'lyeh – the Shoggoth no longer becomes obsolete (was with Gunpowder).
- Normandy – the Pedite's tooltip and Civilopedia text describe the Pedite (Shock I, Foraging, 100% faster experience, builds the Motte and Bailey) instead of the Roman Legion.
- Call of Duty – the 360 No-scoper has its own unit flag on the map (a crossbow inside a circular arrow) instead of the Crossbowman's.
- Lobby tier list: Papal States F → S, Lithuania F → A, Texas B → A, Wales S → A, Aztecs A → B, R'lyeh B → C, Ukraine and Golden Horde D → C, Skyrim C → D, Hormuz D → F.

### Wonders

- Hanging Gardens: +8 Food (was +6).

## 8.5.3-B4.1

### Maps

- The DLL copies the mod's map folder (`Maps\Defiance Map Pack v2.0.3`) into `Assets\Maps` when the game starts, so the Defiance maps show without the installer's map step (after unpacking the zip by hand, or when the copy in `Assets\Maps` was deleted or is out of date). On a launch where it had to copy something, the main menu reloads the game data once ("Configuring Game Data", a few seconds) so the maps are listed right away. Same approach as Snowve's. Not yet tested in the game.

### Social policies and beliefs

- Honor – Professional Army: newly trained and purchased land units get the Professional Army promotion (+50% Great General points from combat). It adds to Great Generals I on units that already have it.
- Piety opener: +1 Culture and +1 Faith in the Capital; the +1 Production is gone.
- Piety – Reformation: +1 of all yields from the Grand Temple (was +2).
- Tradition – Aristocracy: +25% Production towards National Wonders only; the +25% towards World Wonders is gone.
- Divine Inspiration (founder belief): +2 Faith and +1 Culture from National and World Wonders (was +3 Faith).
- Liberty – Republic, Honor – Discipline and Piety – Mandate of Heaven are back to their 8.5.3-B3.9 values: Republic gives +1 Production in every city (no Food), Discipline gives +4 Food, +4 Production and +4 Gold from Courthouses (no Production from Barracks), Mandate of Heaven gives +2 Food from Temples.

### Civilizations

- Argentina moves from S tier to A tier in the lobby's tier list.
- Soviet Union moves from A tier to S tier in the lobby's tier list.

### Unit art

- Terracotta Warrior: new unit icon (a photo of a real terracotta warrior instead of a render of the 3D model) and its own unit flag (a warrior with a halberd) instead of the Longswordsman's.

## 8.5.3-B4.0

Not yet tested in a live game.

### Hotkey manager (from Snowve)

- New screen **Hotkeys**, opened with the Hotkey Manager button at the top of the map options panel (next to the minimap). Every unit action, build, promotion, interface mode and game control can be given another key, with Ctrl, Alt and Shift. Per action: Reset to the default; Reset All Hotkeys resets everything. Promotions no unit can choose, internal and unused actions are hidden unless Show Hidden Actions is ticked.
- Before a key that another action already has is bound, the screen names those actions and asks. Actions that share a key on purpose (Sleep, Fortify and Wake on F; the variants of one build) move together.
- The Player Indicator key (city spot marks and arrows, G by default) is in the list too, under Malros. Its texts (mark tooltips, the panel's column icons, the limit messages) name the key that is set.
- Bindings are saved on this computer and apply in every game. They change only your own keys, nothing in the game rules, so players with different bindings can play together.
- Ported from Snowve: ashwintrisal's hotkey manager from Lekmod, the clash warning and the Player Indicator key by megawac. Not ported: Snowve's Dismiss All and Unit List keys (Malros has neither), and the unit panel's key labels.

### Lobby and Civilopedia

- The Ratings panel is removed from the lobby, with its Suggest teams button. UpdateRatings.cmd and UpdateRatings.ps1 are no longer in the mod folder.
- New Civilopedia page **Civilization Tiers** (Civilizations, below the category's home page; also found by the search): the civs of each drafter tier (S, A, B, C, D, F), then the civs the drafter never offers.
- Installer 1.3: no longer has the option to download the lobby ratings.
- The drafter's tiers and their order are unchanged, so a seed gives the same drafts as before.

### Leader art

- Atlantis, Olmec, Oregon, Tikal and Triumvirate: new painted leader icons (lobby, diplomacy, Civilopedia) instead of photos of statues and artefacts, and their own leader screens instead of the borrowed ones of Alexander, Montezuma, Washington, Pacal and Augustus.

### Wonders

- Forbidden Palace: +50% Production towards Workshops, Windmills and Factories in all cities again, on top of the +1 Production from each of them (B3.9 had replaced the +50% with the +1). Cost stays at 400.
- Terracotta Army: reworked. Now needs Metal Casting (was Construction) and costs 315 Production (was 260). Gives a free Armory in its city (no maintenance, no Barracks needed) and 1 Terracotta Warrior. It no longer duplicates trained land units, no longer adds +80% to their cost, no longer gives them -50% XP, and no longer yields +1 Culture. It keeps +1 Great Engineer point. Construction now has no World Wonder.
- New unit Terracotta Warrior: only from the Terracotta Army, cannot be built or bought, own unit class (every civilization gets the same unit). 20 Combat Strength, 2 Moves, melee, needs no Iron. Starts with March (heals every turn, even after moving or attacking). Upgrades to Musketman and keeps March. 3D model "Longswordsman China v2" from danrell's Civ5 Ancient Unit Pack 07: China (CivFanatics), with its own icon. Unit flag and strategic-view symbol are still the Longswordsman's.
- Wonders that borrow another wonder's 3D model now have their own quote and Civilopedia text. Before, Althing showed Petra's quote and Civilopedia text. Tintagel Castle, Nine Garrisons and Via Appia showed the Porcelain Tower's quote and had no Civilopedia text. Huey Teocalli's quote and Civilopedia text were just its name.
- Althing, Tintagel Castle, Nine Garrisons and Via Appia no longer play the narration of Petra or the Porcelain Tower when completed. They now play no narration, like Huey Teocalli.
- Unchanged: these wonders still use the 3D model and completion image of Petra, Porcelain Tower and Hanging Gardens, and the Great Firewall still uses the Terracotta Army's model.

### Social policies

- Commerce finisher: Markets (including unique replacements) provide +2 Gold and +2 Science (was +5 each). Banks and Stock Exchanges keep +5 Gold and +5 Science.
- Commerce finisher: the tooltip now names its -25% building maintenance, which it always had.
- Liberty – Republic: +1 Food in every city, in addition to the +1 Production. In the archived matches Liberty won clearly less often than the players' ratings predicted.
- Honor – Discipline: +1 Production from Barracks (including unique replacements). Courthouses no longer give +4 Food, +4 Production and +4 Gold; they are still built twice as fast.
- Piety – Mandate of Heaven: +1 Food from Temples (was +2). Shrines keep +1 Food.
- Commerce – Mercantilism: no longer speeds up Great Merchants by 50%. The tooltip never named this bonus; Entrepreneurship keeps its +50%.
- Feudalism and Art of War: the first line of the tree description now fits the tree (it still described Rationalism's Science and Aesthetics' Culture).
- Expansion: three policies are renamed to fit their effects, which do not change. Luxury Manufactory is now Fertile Rivers (+1 Food from river tiles), Military Schools is now Craft Guilds (Happiness and Culture from Workshops, Windmills and Factories), Grand Canals is now Skilled Labor (Production and Gold from Specialists).

### Defiance maps and Installer 1.3

- New map **Defiance Lanes v0.1**, next to the other Defiance maps, which are unchanged. Every player shares a lane with one opponent: one team starts in the west, the other in the east, and mountain walls two tiles thick separate the lanes. A wall is open only at the two back edges of the map (Back Door Width, 2 tiles), so the way into another lane leads around the back. Each lane is mirrored: both players of a lane have the same land.
- Defiance Lanes: starts are close to the middle. With Frontline Distance 3 and Start Zone Depth 4 a capital is 3 to 6 tiles from the middle of the map; Wall Distance 3 keeps it away from the walls. With Lanes and Land Size X on Auto the map sizes itself to the teams: 20x10, 28x22, 30x34 and 38x46 for 1v1 to 4v4 at Lane Height 10. The opponents of a lane are the players at the same place of the two teams in slot order (first against first, second against second); which lane a pair gets is random.
- With the new map the pack is **Defiance Map Pack v2.0.3** and belongs in Sid Meier's Civilization V\Assets\Maps\Defiance Map Pack v2.0.3; the build has it in Maps\Defiance Map Pack v2.0.3. Every player needs the new pack: in multiplayer the game finds a map by its folder, and a player with the maps in another folder (such as Defiance Map Pack v2.0.2-test, or Defiance Map Pack v2.0.2 from the 8.5.3-B3.8 installer) sees the map in red in the lobby.
- The installer leaves Defiance Map Pack v2.0.3 as it is if it has the same map scripts as the build, and installs it otherwise. Every other copy of the map pack (in Assets\Maps or Documents\My Games\Sid Meier's Civilization 5\Maps) goes to MalrosMapsBackup, whatever its version. Before, every copy went there, and the pack was installed as Defiance Map Pack v2.0.2. Download Installer 1.3.

### Civilizations

- Tikal – Ajaw: Range 3 (has the Range promotion instead of Logistics). It no longer attacks twice per turn or moves after attacking.
- Call of Duty – Tactical Insertion: a killstreak of 25 now gives a Nuclear Missile in the Capital. Before, it gave nothing: the Atomic Bomb it was meant to give does not exist in this mod.
- Skyrim – Dovahkiin, Fus Ro Dah: an enemy that survives the attack is always pushed back. Before, this happened only if the Dovahkiin dealt more damage than it took, which against Swordsmen almost never happened. If the enemy cannot retreat, the Dovahkiin still gets +50% Strength. Upgraded units keep Fus Ro Dah, now also stated in its description.

### Nuclear Missile

- The Nuclear Missile now does damage. Before, it did almost nothing: no damage to units, no Population loss, fallout only on the target tile.
- Units within 2 tiles take 70 damage, also inside Cities. Cities lose 70% of their Population and half of their remaining HP. Cities with fewer than 5 Citizens are destroyed, except original Capitals. Fallout appears on about half of the tiles and stays until a Worker removes it.

### Main menu

- The patch notes panel has a "Changes from Malros Mod" button. It lists where this mod differs from the original Malros Mod 8.5.3: new and changed civilizations, policies, religion, units, buildings, lobby and interface. The same list is in CHANGES-FROM-MALROS.md in the mod folder.

## 8.5.3-B3.9

Not yet tested in a live game. Everyone must reinstall this build and start a new game.

### AI options

- These game options now work; before, the DLL ignored them: AI Cannot Build Settlers, AI Cannot Build World Wonders, AI Cannot Spread Religion to Humans, AI Always Accepts White Peace.
- New game options: AI Cannot Vote In Congress, and No AI Start Advantage (AI players start without extra Units and Technologies; later start eras still give everyone their extra starting Units).
- In network multiplayer, AI Workers again react to immediate threats when they start a build. Before, this check was skipped for every player; it now stays skipped for human players only.
- Barbarians and City-States are unchanged: they stay inactive in network multiplayer, and the option AI Cannot Spread Religion to City-States was not added.

### Social policies

- Art of War – Epic Training: Newly trained units get +8 XP for every Great Work in their city (was +7).
- Art of War finisher: the free Military Academy goes to your first 3 cities only (was all cities). Works like Tradition's free Aqueducts: the first 3 cities in your city list when you finish the tree, and if you have fewer, your next founded cities (not conquered ones) until there are 3. A Military Academy already built in one of those cities is sold for the usual sell refund. DLL: new `Policies` column `FreeBuildingNumCities` limits `FreeBuildingAllCities` to that many cities.
- Commerce: Workers bought with Gold get a 70% discount (was 60%). They cost 50 Gold on Quick, 40 with Silk Road.
- Tradition – Aristocracy: +25% Production towards World Wonders as well (National Wonders stay at +25%). Added as a production modifier per wonder class for all 52 World Wonders. A World Wonder added later needs its own row.

### Wonders

- Forbidden Palace: costs 400 Production (was 600). +1 Production from every Workshop, Windmill and Factory in all cities (was +50% Production towards building them). Unique replacements of these buildings count too. The old bonus came at Chemistry, when most Workshops and Windmills were already built, and did nothing once the Factories stood.
- Terracotta Army: only land units trained in its city are duplicated. Units bought there with Gold or Faith no longer get a copy. The copy of a bought unit could move and attack on the turn it was bought, Faith purchases skipped the +80% cost, and Gold purchases came out about 22% cheaper per unit. DLL: the duplicate code is gone from the Gold and Faith purchase paths in `CvCity::Purchase`; trained units are unchanged.

### North Korea

- Moves from A tier to D tier in the lobby's tier list.

### Installer 1.2

- A copy of the Defiance Map Pack with the same map scripts as the build (in Assets\Maps or Documents\My Games\Sid Meier's Civilization 5\Maps, under any folder name, such as Defiance Map Pack v2.0.2-test) is left as it is, and the pack is not copied again. Only other copies, which are older versions, go to MalrosMapsBackup. Before, every copy went there, and a copy under another folder name was replaced by Defiance Map Pack v2.0.2. The installer keeps the version number 1.2; download it again.

## 8.5.3-B3.8

Not yet tested in a live game. Everyone must reinstall this build and start a new game.

### North Korea (new civilization)

- Leader Kim Il-sung, with a custom civ emblem, diplomacy screen, Dawn of Man illustration and portraits for the leader, Education Center and Tokwon. Tokwon uses Tibet's improvement model on the map.
- Kim Dynasty: +1 Food and +1 Production from Monuments, Amphitheaters, Opera Houses, Museums and Broadcast Towers. Every 20 turns the Supreme Leader dies and the empire mourns for 2 turns: no Production and no Culture (counted like the Anarchy after an ideology switch; a notification announces it).
- Education Center replaces the University: half the cost (95 Production, 145 Faith). Each Scientist working in it uses 2 citizens but counts as one specialist. Captured cities get a normal University.
- Tokwon (Chivalry): can only be built next to a Natural Wonder, not on resources. Yields the same as the adjacent Natural Wonder (the one with the highest total yield if there are several); nothing while pillaged.
- New DLL: `Traits.MourningInterval/MourningTurns`, `Buildings.SpecialistPopCost`, `Improvements.RequiresAdjacentNaturalWonder/AdjacentNaturalWonderYields`, Lua `Player:GetMourningTurns()`. Saves from older DLLs load with no mourning running.

### Assassin's Creed

- Shorter Behind Enemy Lines description. The ability is unchanged.

### Bingus Empire

- Moves from B tier to S tier in the lobby's tier list.

### Call of Duty

- 360 No-scoper no longer starts with Indirect Fire. It keeps +10% Combat Strength against Archer, Mounted Ranged and Siege units.
- The Call of Duty icons are smaller and now match the size of the other civilizations' icons.

### Defiance maps

- The Defiance Map Pack v2.0.2 (the maps fixed in 8.5.3-B3.7.2: no Citrus and no forest on desert) now comes with the mod, in Maps\Defiance Map Pack v2.0.2, so everyone with the same build has the same maps. It is installed like a downloaded map pack: the folder goes to Sid Meier's Civilization V\Assets\Maps, where the game lists the maps; the installer does this. Remove older copies of the map pack: they use the same file names, so the game could load the old scripts. The map names are unchanged.
- The first upload of this build declared the Maps folder in MPModsPack.Civ5Pkg instead, and the first Installer 1.2 moved the old map pack away: the Defiance maps were then missing from the list. Download the installer again (still 1.2) and install this build again, or copy Maps\Defiance Map Pack v2.0.2 to Assets\Maps.

### Installer 1.2

- Copies the Defiance Map Pack from the build to Assets\Maps. Older copies of the map pack (in Assets\Maps or Documents\My Games\Sid Meier's Civilization 5\Maps) go to MalrosMapsBackup next to the Documents Maps folder first; a pack folder left with only its readme goes there too. The final message says where the maps are and where the old files went.
- Clearer window in three steps. The main button says Install, Update to or Reinstall, depending on the installed build, and a line below it says what will happen.
- A download can be cancelled. If Civilization V is still running, the installer asks to close it and retry instead of stopping.
- After installing, it offers to start Civilization V. The log is hidden behind "Show details" and opens by itself on an error.
- Opening "Install Malros Mod.cmd" straight from the zip now explains that the zip has to be unpacked first.

### Olmec

- Triceratops Pikeman no longer starts with Cover I.
- Rex Rider no longer has Terror (-10% Combat Strength for adjacent enemy units).

### Pokemon

- New artwork in a Pokemon anime look: Poke Ball civilization icon and emblem, Ash leader icon, Pikachu icon and map flag, Pokemon Gym icon and a Dawn of Man with Pikachu, Bulbasaur, Charmander, Squirtle and Pidgey. Replaces the dark fantasy artwork.

### Quebec

- The leader is René Lévesque, also in the Civilopedia and the Dawn of Man text.
- The unique ability is now called Maîtres chez nous.
- A city gets +1 Culture and +1 Gold for every 100 Gold spent in it (was +1 Production and +1 Culture in all cities for every 100 Gold spent anywhere). Gold spent in a city is what you pay to buy units, buildings and projects there and tiles for it. Each city keeps its own count; a captured city starts at 0.
- New: +1 Food in cities whose borders touch the borders of another Quebec city.
- Cities whose borders touch another player's lose 1 Food, once, also next to city-states (was -1 Production, -1 Culture and +25 Science for each bordering civilization, city-states not counted).
- Cabane à Sucre: needs a Lumbermill on one of the city's tiles instead of Wine, Salt, Coffee or Tea nearby. Lumbermills give +1 Food and +1 Gold (no longer +1 Culture). Sugar also gives +2 Gold. Its description now also lists the +2 Gold and the +2 Gold from Wine, Coffee, Tea and Salt, which it already gave.
- Champlain: unchanged, its description now mentions that it ignores terrain costs.

### Skyrim

- Sovngarde: units trained in its city now actually get the Sovngarde promotion, so they give Faith when killed. Before, the promotion was never granted because no unit types were allowed to receive it.
- Dovahkiin: the combat preview no longer lists the enemy's Hills, Mountain or feature defense as a Terrain modifier. The combat itself already ignored it.

### Social policies

- Art of War – Epic Training: Newly trained units get +7 XP for every Great Work in their city (was +5).
- Feudalism – Landed Knights: +15% Production when building Mounted and Armored units.
- Commerce: Workers bought with Gold get a 60% discount (was 80%). They cost 70 Gold on Quick, 50 with Mercantilism.

### Workers

- Repairing a pillaged road or improvement takes the normal time again (was 1 turn).

## 8.5.3-B3.7.2

Not yet tested in a live game. Everyone must reinstall this build and start a new game.

### Sim City

- Rocket Scientists now appears with its icon among Sim City's uniques when choosing a civilization, on the loading screen and in the Civilopedia.
- With EUI, the spaceship parts' tooltip names Rocket Scientists as the requirement for Sim City.

## 8.5.3-B3.7.1

Fix for 8.5.3-B3.7. Not yet tested in a live game. Everyone must reinstall this build and start a new game.

### Sim City

- New leader: Cirria, First Citizen of Sim City.
- Rocket Scientists no longer also completes the Apollo Program.
- A team can complete only one of the two, once. Neither can be started while a teammate is building the other.
- The victory screen counts Rocket Scientists as the Apollo Program.
- Rocket Scientists has a new icon.
- At Rocketry, the tech tree shows only the project your civilization can build.

### Assassin's Creed

- Behind Enemy Lines: a notification now opens the revealed city. You must open it once before ending your turn and can reopen it until your next turn. Previously, opening the city was optional and worked through its banner.

### Bingus

- Bingus is now named Bingus Empire. The leader is still Bingus.

### Interface

- The mod works with EUI again: city banners no longer break the interface.
- City marks and arrows no longer cover unit flags, city banners, panels, chat or popups.
- Removed the leftover Gold-to-Science button from the policy screen.

## 8.5.3-B3.7

### New civilization: Sim City (A tier)

Not yet tested in a live game.

- Leader: the Mayor. America's city art, leader screen (Washington) and music. Original icons, map flag and Dawn of Man drawn for the mod.
- Simming to Space (UA): while not at war with any civilization or city-state, +100% Food and +100% Production in all cities (barbarians do not count). +1 Science in each city for every building and wonder in it.
- City Founder (replaces the Settler): same cost (119 Production) and abilities as the Settler. Each city it founds, including the capital, gives +10 Gold and +10 Golden Age points.
- Rocket Scientists (replaces the Apollo Program): 375 Production instead of 750. Unlocks the spaceship parts like the Apollo Program and gives +15% Science in all Sim City cities. If a teammate completes the Apollo Program first, Rocket Scientists can no longer be built.
- Native DLL rules (`tools/native-civs/simcity.mjs`), rebuilt DLL.

### Text encoding

- Special characters display correctly again in about 580 game texts, such as Jönköping, Die Walküre and typographic quotes and dashes. Since 8.5.3-B3.4 they appeared garbled (for example JÃ¶nkÃ¶ping) because the texts were stored double-encoded.

Not yet tested in a live game.

### Policy finishers

- The Liberty finisher now also gives +15% Production towards Monuments, Libraries, Temples, Barracks, Markets, Workshops, Colosseums, Universities, Opera Houses, Constables and Hotels (previously no bonus on these buildings). The +20% towards National Wonders stays unchanged.
- The Commerce finisher now gives: Markets, Banks and Stock Exchanges each give +5 Gold and +5 Science. The Gold-to-Science conversion is removed.

Not yet tested in a live game.

### Religion

- Houses of Worship (Reformation belief): Art Houses, Music Houses and Drama Houses now cost 80 Faith each on Quick speed, down from 100 (base Faith cost 120, down from 150).

Not yet tested in a live game.

### Call of Duty artwork

- Replaces generic civilization, Captain Price, 360 No-scoper, COD Lobby, Killstreak and promotion portraits with custom MW2-inspired artwork. Adds a monochrome civilization emblem, a static Captain Price diplomacy scene and a Dawn of Man illustration.

Not yet tested in a live game.

### Main menu

- Removes Dante, Artillery and KnightKitten from the background selection. Khan, Clermont and StarrySky remain available.

Not yet tested in a live game.

### New civilization: Assassin's Creed (B tier)

Not yet tested in a live game; requires the DLL rebuilt with `tools/native-civs/assassin.mjs`.

- Leader: Ezio Auditore. Own painted art: a dagger emblem, a hooded figure as leader icon and leader screen, a Dawn of Man over a domed city at dusk, and own unit and building icons. City art and music come from Venice.
- Behind Enemy Lines (UA): starting on turn 10, at the start of every turn divisible by 5 you get spy surveillance vision around one random city of a civilization you are at war with, until the start of your next turn. As with a spy in the city, its city screen can be opened by clicking its banner during that time. Without a war nothing is revealed.
- Assassin (replaces the Scout): deals 33% more damage (not Combat Strength) in melee combat against Ancient and Classical Era units, when attacking and when defending. Units without a required tech count as Ancient. 33 Production instead of 26. The combat preview shows the extra damage. Uses its own hooded 3D model instead of the Scout model.
- Stonemason's Temple (replaces the Temple): the Temple's +3 Faith. Units trained in its city get +5% Combat Strength for the turn when they start their turn next to one of your Assassins.

### Pokemon art

- New look in the civ colors (yellow on blue) instead of the dark Black Company look: a lightning bolt replaces the crowned skull as the civ emblem, the Pikachu icon shows a yellow mouse with a bolt on a blue disc, and the Pikachu model is yellow with blue instead of dark grey with blood red. Leader portrait, Pokemon Gym icon and Dawn of Man are unchanged. Not yet checked in a live game.

### Fixes

- Minecraft: the mod no longer replaces the notification panel. With an alternative interface such as EUI, this replacement disabled EUI's diplomacy panel (EUI shows the list of civilizations there). The Creative Mode notice now appears as a normal generic notification instead of with its own Minecraft icon; clicking it or the blocked End Turn button still opens the choice. Not yet tested in a live game.

### Player Indicators (from Snowve)

Taken over from Snowve's `snowve-dev` branch, which built these on top of the Skirm city spot marks. As in Snowve, the key is now G (previously Ctrl+K); the hex grid toggle moves from G to Ctrl+G.

- **Chat stays clean:** marking, clearing and syncing no longer show as team chat lines (previously e.g. "marked a city spot {SKP+12,34}") and do not ding.
- **Mark spots for teammates:** G on an empty tile marks it for you. Pressing G again on your mark within 5 seconds passes it to the next teammate, then the next, then removes it; a later press removes it. G on a teammate's mark clears it. The mark shows the civ symbol of the player it is for, and the setter's symbol small in the corner when that is someone else.
- **New look:** a gold outline with a light white fill for every mark (previously tinted and outlined in the setter's color).
- **Arrows:** hold G on a tile, drag to another tile within 6 tiles and release to draw an arrow in your color; a preview follows the mouse. At most 4 arrows per player. G tapped on an arrow's start or end clears the arrows there.
- **Player Indicators panel** (top left, while there are marks or arrows): each teammate's number of city spots and arrows, an X that clears them for the whole team, and an eye that hides them on your own screen only. A "Player Indicators panel" checkbox in the map options turns the panel off.
- The limit for city spot marks rises from 15 to 40 per player.

Not yet tested in a live game.

## 8.5.3-B3.6

Not yet tested in a live game.

### New civilization: Skyrim (C tier)

- Leader: the Dragonborn. Denmark's city art, leader screen (Harald) and music. City names are Skyrim's holds and towns (Whiterun, Solitude, Windhelm, ...).
- Dragonborn (UA): +1 Faith per turn in each city that is producing a unit. Melee units may move after attacking.
- Whenever a Skyrim unit is killed in combat by an enemy Archer, Composite Bowman or Crossbowman (including their unique replacements), the chat shows "[Skyrim] I used to be a/an <unit> like you, but then I took an arrow to the knee."
- Dovahkiin (replaces the Spearman): 11 Strength like the Spearman, 75 Production instead of 65. Fus Ro Dah: Heavy Charge, and the enemy it attacks gets no terrain defense from Hills, Mountains or features (Forest, Jungle, ...). Each successful push-back posts "[Skyrim] FUS RO DAH!" in the chat.
- Sovngarde (replaces the Shrine): the Shrine's +1 Faith plus +1 Culture and +1 Gold. Units trained in its city give Faith equal to half their base Combat Strength when an enemy kills them.

### New civilization: Call of Duty (A tier)

- Leader: Captain Price. Uses America's icons, leader screen, city art and music as placeholders. Cities are named after the Call of Duty titles in order of release.
- Tactical Insertion (UA): gunpowder units (including Paratroopers) have +50% Combat Strength, but are removed 10 turns after they were created. Upgrading does not restart the count. After 25 enemy units killed in combat in a row without losing a unit in combat, an Atomic Bomb appears in the Capital and the count starts again. Captured, upgraded or removed units do not count.
- COD Lobby (replaces the Monument): +1 Food and +1 Production in addition to the Monument's 2 Culture.
- 360 No-scoper (replaces the Crossbowman): starts with Indirect Fire and has +10% Combat Strength against Archer, Mounted Ranged and Siege units.

### Social policies

- Commerce finisher: Markets, Banks and Stock Exchanges (including unique replacements) each provide +5 Gold and +5 Science. The 1:1 Gold-to-Science conversion is removed.

Not yet tested in a live game.

## 8.5.3-B3.5

Not yet tested in a live game.

### Social policies

- Honor finisher: additionally grants +50% Production towards Armories, including unique replacements.
- Tradition finisher: increases Growth in every city by 25%, up from 20%.
- Legalism: additionally grants +1 Population in each of the first two founded cities after the Capital, whether founded before or after adopting the policy.

### Wallachia

- Fortified Church: replace +20% Defense and 10 adjacent-enemy HP damage with -10% Combat Strength for directly adjacent enemy units at war. Pillaged churches have no aura; multiple churches do not stack. Yields are unchanged.
- Viteaz: replace +25% Strength against fortified units with 15 additional HP healed when pillaging a non-route improvement (normally 35 instead of 20, capped at missing HP). Ignores ZOC and retains both unique abilities on upgrade.
- House of Dracul now grants +1 Culture and +1 Gold from each Market, Workshop and University, including unique replacements. Remove free pillaging movement, pillaged-tile unit Production/XP and accelerated Resistance/Razing.
- Restore the missing House of Dracul effect: Markets, Universities and Workshops each reduce population Unhappiness in their own city by 10%, up to 30%; unique replacements count. City-count Unhappiness is unchanged.
- Building a Fortified Church now removes Forest, Jungle and Marsh.

## 8.5.3-B3.4

Native civilizations, Creative Mode, Fortified Church and revised colors

Includes all twelve custom civilizations. The local recorder is not included.

Civilizations and gameplay
- Add Bingus, Minecraft, Pokemon and Wallachia to the release alongside Atlantis, Qin, Triumvirate, Tikal, Paraguay, Olmec, Oregon and R'lyeh.
- Move conditional civ gameplay into the paired native DLL, disabling the corresponding legacy Lua grants to avoid duplicate bonuses.
- Paraguay: movement surcharges are included in native movement and route costs.
- Bingus: river-city happiness and Colosseum +2 Production/+1 Food while no Granary-class building is present.
- Atlantis: river Gold begins at Civil Service; River Guardian's river bonus is calculated live; returning trade units keep their unique type.
- Triumvirate: 20% discount on all Gold unit purchases, +15 XP for military Gold purchases and +2 Gold per garrisoned city; no free-policy manipulation.
- Tikal: exact Ajaw ranged strengths by era: 12/19/25/32/43/75/120/200.
- Olmec and Oregon: native conditional movement, dinosaur promotion rules and returning Wagon Trains.
- R'lyeh: population-based Blood Shrine Science capped at +2, Cover restrictions and promotion cleanup on Shoggoth conversion.
- Qin: loss Culture is granted once from the native death path.
- Pokemon: native 33% upgrade discount and one Gym unit reward per city, retained across rebuilding/capture.
- Wallachia: native pillaged-tile effects and trained/purchased unit XP.

Minecraft
- Creative Mode uses a native calendar choice with Minecraft branding and icon, selection/OK confirmation and end-turn blocking while pending. Normal Maya choices stay separate.
- Remove the invalid unit-portrait request identified in the earlier Minecraft turn-change crash.
- Saved synchronized choice state rejects stale/duplicate choices. Each option once per cycle, unit last; yields grow by 5 and Engineer points by 2 per cycle; tile choice stays one tile.
- Steve can instantly build a valid resource improvement once on own land; gifting/capture removes the charge. Crafting Table consumption gives exactly 10 Production at every game speed.

Fortified Church tile improvement
- Replace Forest of the Impaled presentation with the original Oppidum models, JFD's Fortified Church name and church portrait.
- +20% Defense and 10 adjacent enemy damage. +1 base Production; +1 Gold at Guilds, +1 Culture at Chivalry, another +1 Production at Chemistry.
- Connects land resources without copying Mine/Plantation resource yields. Resource technology requirements remain.
- No two may be adjacent, including on resource tiles. Own-team territory only; existing terrain restrictions remain.
- Remove the unique city-building Temple replacement and its free Walls. Wallachia builds the normal Temple.

Colors
- Tikal: Maya blue / limestone; Olmec: jade / ivory; Wallachia: black / aged gold.
- Oregon: beaver brown / sage green; Paraguay: white / brighter blue; Pokemon: yellow / logo blue.
- Bingus, Atlantis, Qin, Triumvirate, R'lyeh and Minecraft retain their colors.

Lobby
- Choose two or three drafted civs per player. Keep draft picks stable across slot changes, player joins and lobby refreshes.

Validation and compatibility
- Native source/DLL hashes, exports, data and asset checks passed. XML has no nested rows.
- Native Creative state/cycle tests passed, including 45,000 packet round trips; staged Lua and Minecraft/Maya calendar tests passed.
- Full gameplay, 3D rendering and human multiplayer tests remain pending. Start a NEW game and use the complete matching build on every client; legacy save-state helpers are not migrated.
- Quebec is unchanged; its turn-only Gold investigation is not reported as fixed.

Art credits: Oppidum by TarcisioCM/Leugi; Wallachia name and church portrait from JFD/Janboruta. Detailed provenance is included.


## 8.5.3-B3.3

Not yet tested in a live game.

### New civilization: Atlantis

**Atlantis – Kingdom of the Shallow Sea**, led by Queen Amphitrite. Starts along a river. S tier in the drafter.

- **City of Riches:** internal trade routes provide +3 Food to their destination city and +1 Culture. After Civil Service, River tiles provide +1 Gold.
- **Atlantean Cargo Ship** (replaces the Caravan): same as the Caravan.
- **River Guardian** (replaces the Spearman): +1 Movement, moves at double speed through Marsh, +20% Combat Strength when fighting on a River tile, Amphibious (no penalty when attacking across a river or from the sea). All of these are kept on upgrade.

### New civilization: Qin

**Qin Empire**, led by Qin Shi Huang, capital Xi'an. B tier in the drafter.

- **Legalist Statecraft:** when one of your units is killed, you gain Culture equal to its base Combat Strength. Upgrading or disbanding a unit gives nothing.
- **Cast Iron Forge** (replaces the Forge): available with Engineering instead of Metal Casting and needs no Iron nearby. In addition to the Forge's effects, +20% Production towards melee units. Melee units trained or bought in its city get **Mass Produced**: -10% Combat Strength, kept on upgrade.
- **Nu Bing** (replaces the Composite Bowman): starts with Cover I and Ambush Formation I and keeps them on upgrade.

### New civilization: Triumvirate

**First Triumvirate**, led by Marcus Licinius Crassus, capital Roma. B tier in the drafter.

- **Amicitia et Clientela:** units purchased with Gold cost 20% less. This applies to all units, Settlers, Workers and Caravans included. Military units purchased with Gold start with 15 XP. +2 Gold in cities with a garrisoned unit.
- **Legio Mercenaria** (replaces the Swordsman): cannot be trained, only purchased with Gold. Same Combat Strength as the Legion (15) and, like it, builds Roads and Forts. Gains Gold equal to half the Combat Strength of each enemy unit it defeats.
- **Cohors Vigilum** (replaces the Workshop): the Workshop's effects without its Gold maintenance, plus +1 Gold for every 2 Citizens.

### New civilization: Tikal

**Kingdom of Tikal**, led by Chak Tok Ich'aak I, capital Mutal. Starts in or near Jungle. A tier in the drafter.

- **Mutal:** Jungle tiles provide +2 Production, also when they carry a Plantation or Trading Post.
- **K'uh Nah** (replaces the Shrine): the Shrine's effects; Jungle tiles worked by the city also provide +1 Faith and +1 Culture.
- **Ajaw** (replaces the Great General): cannot be trained, earned like a Great General and gives the same combat bonus to nearby units. Fights as a ranged unit (Range 2) with Logistics (attacks twice, moves after attacking) and March. Each enemy it kills gives Culture equal to that unit's Combat Strength. Ranged Combat Strength by era: Ancient 12, Classical 19, Medieval 25, Renaissance 32, Industrial 43, Modern 75, Atomic 120, Information 200. Combat Strength (defense): 8, from the Medieval era 16, Renaissance 21, Industrial 28, Modern 50. As a combat unit it cannot share a tile with another military unit.

### New civilization: Paraguay

**Republic of Paraguay**, led by Francisco Solano López, capital Asunción. B tier in the drafter.

- **Baluarte Guaraní:** enemy land units spend 1 extra Movement for each tile they enter in Paraguayan territory, like the Great Wall in the unmodded game. In return, Paraguayan land units spend 50% more Movement for each tile they enter in enemy territory. Both only apply between players at war, and never take more Movement than the unit has left.
- **Mbareté** (replaces the Lancer): 23 Combat Strength instead of 26, costs 190 Production instead of 210, +20% Combat Strength in friendly territory (27.6). The bonus is lost on upgrade.
- **Red de Estancias** (replaces the Stable): +1 Food and +1 Production from each Horses, Sheep, Cattle and Maize on top of the Stable's yields, so +1 Food and +2 Production from Horses, Sheep and Cattle and +2 Food and +1 Production from Maize.

### New civilization: Olmec

**Olmec Civilization**, led by Lo-Pok, capital San Lorenzo. Starts in or near Jungle. B tier in the drafter.

- **Jaguar Sun:** the Raptor Scout, Triceratops Pikeman and Rex Rider are Dinosaurs. Their Combat Strength does not grow with the era; they stay useful through their own promotions:
  - Dinosaurs have +1 Movement in Olmec territory.
  - The Dinosaur promotion line, built like the Zulu's Buffalo promotions: **Pack Hunter** (+25% flank attack bonus, +10% Combat Strength when attacking while another friendly Dinosaur stands on an adjacent tile), then **Thick Hide** (+25% Defense against Ranged attacks, +10% in open terrain), then **Apex Predator** (+20% Combat Strength when attacking wounded units, heals 15 HP for each enemy unit it destroys). Only Dinosaurs can take them, each after the one before. These are picked when a unit gains a level, one after the other, besides the normal promotions. Dinosaurs trained or bought in a city with an Obsidian Altar start with Pack Hunter.
  - The Triceratops Pikeman upgrades to the Lancer, the Rex Rider to the Cavalry. They are no longer Dinosaurs (no extra Movement), and the Rex Rider loses Terror. They keep the Dinosaur promotions they have earned, and the Triceratops Pikeman its Cover I, but cannot take further Dinosaur promotions. The Raptor Scout cannot be upgraded. Spearmen upgrade to the Triceratops Pikeman and Horsemen to the Rex Rider as usual; they become Dinosaurs and get Cover I or Terror, but a free Pack Hunter only comes with training or buying in a city with an Obsidian Altar.
- **Raptor Scout** (replaces the Scout): 7 Combat Strength instead of 5, costs 32 Production instead of 26 (95 Faith instead of 80).
- **Triceratops Pikeman** (replaces the Pikeman): the Pikeman's Combat Strength (16) and bonus against mounted units; costs 120 Production instead of 110 (300 Faith instead of 275). Starts with Cover I (+25% Defense against Ranged attacks). Can be trained until Rifling (the Pikeman until Metallurgy).
- **Rex Rider** (replaces the Knight): 26 Combat Strength instead of 20, costs 200 Production instead of 150 and requires Horses like the Knight. Starts with **Terror**: enemy land units on adjacent tiles have -10% Combat Strength. Can be trained until Combustion (the Knight until Military Science).
- **Obsidian Altar** (replaces the Shrine): +1 Faith and +1 Culture, no Gold maintenance. Only Dinosaur units trained or bought in its city receive the first Dinosaur promotion, Pack Hunter, for free.

### New civilization: Oregon

**Oregon Country**, led by John McLoughlin, capital Oregon City. B tier in the drafter.

- **Manifest Destiny:** Settlers have +1 Movement (3 instead of 2). Roads and Railroads cost 50% less Gold maintenance (all of them, not only those between your cities).
- **Wagon Train** (replaces the Caravan): costs 80 Production like the Caravan, with +25% Production towards it. Otherwise a Caravan: it can be plundered, and a route that ends gives back a regular Caravan.
- **Frontier Post** (unique improvement, built by Workers, needs Trapping): +1 Food and +1 Production, +1 Gold for each adjacent Frontier Post. Only on flat Grassland, Plains, Desert and Tundra without resources; Forest, Jungle and Marsh are removed first.

### New civilization: R'lyeh

**R'lyeh Empire**, led by Cthulhu, capital R'lyeh. B tier in the drafter and enabled in this release. Built from the Steam Workshop mod Cthulhu Civ by Charles Zhao (icons, Dawn of Man, map image, texts), balanced for this mod. It has two unique buildings and a unique Holy Site.

- **The Stars Are Right:** Holy Sites provide +1 Food and +1 Production. Great Prophets build the **R'lyeh Holy Site** instead of the Holy Site; it counts as a Holy Site in every respect (yields, beliefs, policies, these bonuses).
- **Shoggoth** (replaces the Longswordsman): same Combat Strength (21), costs 150 Production instead of 135 and needs no Iron. Builds Roads, Forts, Mines and Quarries as fast as a Worker, nothing else. It can rebuild a pillaged Road; other pillaged improvements need a Worker. **Amorphous:** +25% Combat Strength against melee, gunpowder and mounted units (also mounted ranged units and Paratroopers), but it cannot take Cover I or II; a Swordsman upgraded into a Shoggoth loses them and gets the levels back to choose other promotions. **Eldritch Terror:** enemy land units on adjacent tiles have -10% Combat Strength (does not add up with Haka War Dance or Terror). **Absorption:** heals 10 HP for each enemy unit it destroys. Upgrades to the Musketman and keeps these three promotions (and so the Cover ban), but not the ability to build.
- **Blood Shrine** (replaces the Shrine): the Shrine's +1 Faith, cost and maintenance; +1 Science for every 3 Citizens in the city, at most +2 (from 6 Citizens). The city's Science modifiers apply to it.
- **Temple of the Nameless City** (replaces the Temple): the Temple's +3 Faith, cost and maintenance, and like the Temple it needs a Shrine; Holy Sites worked by the city provide +2 Faith, +1 Gold and +1 Culture.

### Balance

- **Art of War – Epic Training:** Newly trained units get +5 XP for every Great Work in their city, instead of +10 (the tooltip said +8). The free Scriptorium (+50% flanking) stays.
- **Art of War – Finisher:** No longer grants a free Social Policy. Instead, every city gets a free Military Academy (+15 XP for newly trained units), without Military Science or an Armory, and without Gold maintenance. Cities founded or conquered later get one too. A Military Academy a city already built is sold for Gold and replaced by the free one. Empires with few cities and high Culture finish Art of War first, and the free policy sped them up even more.
- **Nine Garrisons:** +15% Military Production in its city (was +5% per Great Work in the city). A Culture capital with many Great Works was the best place to build units.
- **Apostolic Palace split into two Reformation beliefs.** Both still apply to the Grand Temple:
  - **Apostolic Palace:** +5 Food, +5 Gold, +5 Culture (was +5 Food, +5 Production, +5 Gold, +3 Science, +3 Culture).
  - **Holy See** (new): +5 Production, +5 Science.
- **Walayah removed.** The Reformation belief was hardly ever picked.
- **Prussia – Zielstrebigkeit:** can no longer be combined with Logistics or Blitz. Before, Prussian units could stack both extra attacks and attack three times per turn.
- **Religious buildings bought with Faith** (Quick speed): Mosques cost 80 Faith (was 100), Gurdwaras 80 (was 60), Shinsens 50 (was 100), Cathedrals 80 (was 120), Yeshivas 200 (was 250). Georgia builds them for half that in Production, as its ability says: Mosques 40 (was 50), Gurdwaras 40 (was 30), Shinsens 25 (was 50), Cathedrals 40 (was 60); Yeshivas stay at 100, now exactly half.
- **Piety – Mandate of Heaven:** +1 Food from every Shrine and +2 Food from every Temple, for as long as they stand. Before, it gave +1 Food only while a city was building a Shrine or Temple. The Production towards a Worker after building a Shrine stays.
- **Monasteries:** +2 Gold, and +1 Gold from each Luxury resource the city works (was +1 Faith and +1 Culture, and +1 Faith and +1 Culture from each Luxury resource).
- **Stupas:** +2 Food instead of +2 Faith. The +2 Happiness stays.
- **Feed the World:** Temples provide +3 Food (was +2).
- **Zakat:** +12 Gold from the Palace (was +10).
- **Zodiac:** Gem Cutters, Breweries, Grocers, Censer Makers and Textile Mills provide +1 Faith (was +3) and +1 Production. Their +1 Culture and +1 Food stay.
- **World Church:** +1 Culture and +1 Gold for every 3 followers in foreign cities (was 5).
- **Kotel:** a flat +6 Happiness (was +3 from the Palace and +1 from each of ten National Wonders).
- **Hawk's Spirit:** Aqueducts provide +3 Gold and +3 Food (was +7 Faith and +2 Food).
- **Archers** can no longer take Targeting I, II and III (+15% Combat Strength against naval units each). Naval ranged units and submarines keep them.
- **Siege units** can no longer take Range (+1 Range) and Logistics (1 additional attack per turn). A Khmer War Elephant or Tachanka that has them keeps them when it upgrades to the Cannon or Artillery.

### Effects that were only in the descriptions

These descriptions promised effects that the game never applied. The game now does what the texts say, except for the last three items.

- **Tibet:** +5 Faith on Mountain tiles now works in every city. The Stupa building that holds this bonus was never granted; Tibet only got the capital building with +1 of each yield.
- **Iceland:** a free Skald when researching Guilds.
- **Greenland:** land units get +5% Combat Strength in Tundra. The promotion was never linked to Greenland's ability. Its unlisted +20% Combat Strength everywhere is removed, so the promotion only does what its text says.
- **Feudalism – Affinity:** mounted and armored units earn experience 50% faster.
- **Autocracy – Lightning Warfare:** armored units get +15% Combat Strength when attacking, as the promotion says. The policy text now mentions it too.
- **Tradition finisher:** +20% Growth in every city.
- **Jaeger:** +20% Combat Strength when defending.
- **Swiss Guard:** starts with Medic and Medic II.
- **Reisläufer:** earns Gold equal to twice the Combat Strength of defeated enemies.
- **Pracinha:** +20% Combat Strength outside friendly territory.
- **Mehal Sefari:** new promotion Capital Guardian: +30% Combat Strength in or near the capital, 3% less for each tile away.
- **Sissi:** pillages without spending movement.
- **Field Hospital:** units trained in the city get Medic I.
- **Serai:** +1 air unit slot and Airlift to other cities with a Serai or an Airport.
- **Scriptorium, Gallery, Conservatory:** +1 Culture, +1 Happiness and +1 Tourism. Their texts no longer say that Fine Arts gives them to the first 4 cities; Epic Training, Rallying Cry and War Heroes give them to every city.
- **Red Fort:** defensive buildings in all cities of its team are 25% more effective. Before, it only added +0.25 Defense per city (see technical notes).
- **Chateau:** must be built next to a luxury resource.
- **Blast Furnace:** also gets the Forge's +1 Production from Coal and Aluminum. Its +10% Production in place of the Forge's +15% towards land units stays, as its text says.
- **Ulugh Beg's Observatory (exception, text only):** the building text promised +10% including Faith, while the Timurid ability text and the game give +15% without Faith. The building text now matches the ability. Faith percentage modifiers are not used anywhere in the data, and in the Lekmod code they do not apply to Faith, so adding one would probably have no effect.
- **Great Lighthouse (exception, text only):** naval units keep +1 Sight without +1 Movement. The wonder and promotion texts no longer promise the Movement.
- **Freedom – Economic Union (unchanged):** its +5% Gold per trade route with a City-State cannot apply, because the mod has no City-States. Its text was left as is.

### Bug fixes

- **Prussia – Fleiss:** Ranged units got +50% instead of +25% when attacking. The generic attack bonus already applies to ranged attacks, and the promotion added +25% open/rough terrain ranged bonuses on top. Fleiss now gives +25% to all units, as its description says.
- **Defiance maps – no Citrus on desert:** Citrus could be placed on Flood Plains, which are always desert. It now goes on forested or jungle hills instead, like Coconut and Rubber. Fixed in Defiance Skirmish v7, Ball, Donut, Seton's Clutch and North vs South.
- **Zimbabwe:** The trait gave the capital a building that does not exist, so the +25% Production towards buildings and military units in the capital never applied. It now gives the intended building.
- **Percival:** Got Medic II and III but not Medic I, because the promotion name was wrong.
- **Georgia – religious buildings:** The build list offered every religious building. Georgia can now only build those whose belief the city's religion has, the same rule as buying them with Faith. A city without a religion cannot build any of them. Rashidun still builds Mosques without a belief, as its trait says.
- **Tradition tooltip:** An unescaped "&" (added in 8.5.2) made `CIV5Units_Mongol.xml` invalid XML. It is now written as `&amp;` and still shows as "&" in game.
- **Defiance maps – no forest on desert:** The map script adds a forest under Deer, Fur, Citrus, Dye, Truffles and Cocoa, and is meant to skip desert tiles. A typo (`terrianType` instead of `terrainType` in `AddForestToResource`) disabled that check, so desert tiles got forests too. Fixed in both placement scripts.
- **Cathedral:** Its description read "Weed". It now lists the building's effects: +1 Happiness, +1 Faith, +3 Culture, an Artist slot and a slot for a Great Work of Art or Artifact.
- **Missing texts:** Some names and texts the game data refers to were never written, so the game showed raw `TXT_KEY_…` codes instead. The Landsknecht now has its name and a Civilopedia strategy text, which the Swiss Guard and Jashu share. The Honor opener's help works again; its text key had a typo (`TXT_KEY_POLICTY_HONOR_HELP`). Also added: the unit class names Great Prophet and Conquistador; the building class names Monument, Monastery, Stadium, Sydney Opera House, Parthenon, Ulugh Beg's Observatory, Center of Progress and Fur Trading Post; strategy texts for the Wealth and Research processes; and Civilopedia texts for the Synagogue, Siam's trait building, Epic Training, Rallying Cry and War Heroes. The Synagogue's help was blank and now names its +20% Production towards buildings.
- **Lobby drafter:** Some civs came up almost four times as often as others: in 20,000 simulated lobbies with A rank and 4 pairs, America was drafted 9,916 times and Wales 2,605 times (average 4,638). Now every civ comes up about equally often (4,513 to 4,774). A reroll showed a civ that another pair already had in more than half of the lobbies; now no civ is shown twice. In rare cases (S rank, 6 pairs) a pair showed civs of other tiers under its own tier; now all 4 civs always come from the named tier. When the host left the lobby, the new host rolled a new draft and set the lobby tier back to Random; now the draft stays. All drafts look different from before for the same seed.
- **Civilopedia in the lobby:** Opening the Civilopedia in the lobby cleared the chat. When it closed, the host's drafter rolled a new draft for everyone, and players who had changed teams were put back into their slot's default team. The chat, the draft and the teams now stay, and chat lines written while the Civilopedia is open show up when it closes.
- **Ireland – Fenian:** Since 5.2 the unique Rifleman named unit art that was not in the game data, which can crash the game when the unit appears on the map. Its art definition is back: the Rifleman model with the Fenian's own strategic view icon.
- **Reveal Sides and Reveal Wonders:** A player who rejoined a running game revealed their half of the map again, and with it refreshed what their game remembered about borders, roads and improvements there. Units entering a tile check those remembered borders, so the rejoined game could allow other moves than everyone else's and get out of sync. Only tiles that are not revealed yet are revealed now.

### Interface

- **City spot marks for the team:** Ctrl+K marks the tile under the mouse as a planned city spot. You and your teammates see the tile tinted and outlined in your color, with your civ symbol over it at the same size at every zoom level; its tooltip names who set it. Ctrl+K on a marked tile removes the mark, also one a teammate set. Each player can have at most 15 marks; a 16th shows a message instead. A mark goes away by itself when a player of the team founds a city within 2 tiles of it. Players of other teams never receive the marks. Every mark and removal shows up as a team chat line, for example "marked a city spot {SKP+12,34}". Marks are not saved: after loading a game they are gone, and a player who rejoins a running game gets them back from the teammates.
- **Ratings panel in the lobby:** The staging room shows each human player's ELO rating grouped by team, plus the team averages and the win chance. It uses the overall rating by default; 1v1, 2v2, 3v3 and 4v4 ratings can be selected. Players without rated games count as 1500. **Only the host needs the ratings: run `UpdateRatings.cmd` in the mod folder, then start or restart the game before hosting.** It downloads the match archive; run it again for newer ratings. The host's ratings are sent to everyone in the lobby, so all players see the same values as the team suggestion. If the host has none, each player sees their own, if they ran it.
- **Suggest teams (host only):** posts in the lobby chat which two equal teams of human players have the closest average rating in the selected mode, and who has to switch. It changes no teams; each player changes their own.
- **Default teams 1 and 2:** A player who joins the lobby or swaps slots starts in Team 1 in slots 1, 3, 5… and in Team 2 in slots 2, 4, 6…, so the drafter pairs (1 & 2, 3 & 4, …) play against each other. AI slots get the same teams. Teams 3, 4… can still be picked by hand and stay. Before, only the host's game set these teams, without sending them to the other players, and picking Team 3 in slot 3 (or Team 4 in slot 4) jumped back to Team 1 or 2.
- **Draft picks:** Each player picks one of the two civs the drafter gave them, or mirrors the civ their drafter opponent picked: with the default teams, slot 5 can take slot 6's civ and the other way round. The civ list shows only these civs, without Random. A player can only ready up with one of them, and is set back to not ready when a reroll, a team change or the opponent's new civ takes their pick away. AI players pick freely. The host can allow every civ with the new game option **Free Civ Pick**.
- **Drafter pairs follow the teams:** Pair 1 is the first player of Team 1 against the first player of Team 2, pair 2 the second against the second, and so on in slot order. With the default teams these are still slots 1 & 2, 3 & 4, …. After teams picked by hand, each pair still has one player per team, and the drafter shows the slots, for example "Pair 1 (1 & 4)". Before, the pairs were fixed slots, so a team change could put both players of a pair, with civs of the same tier, into one team. Settle the teams first, then pick civs: a team change can move players into another pair.
- **Patch notes on the main menu:** A panel on the right of the main menu lists this version's gameplay changes in short form. "Hide" collapses it into a "Patch Notes" button, and it opens again by itself when the notes change.
- **Own version name: Malros Mod 8.5.3-B3.3.** It appears as the lobby title and in the chat line every player sees at game start (both were "Malros Mod v8.5.3"), as the patch notes title, at the bottom of the main menu and in the package name. Each shows only the version, with no extra text, so the chat line at game start stays one short line per player. Players can tell this version apart from the original Malros Mod, and a player on a different version shows up at game start.
- **New main menu backgrounds:** Dante and Virgil in hell, World War I gunners, a khan in his yurt, a knight with a kitten in armor, Pope Urban II calling for the First Crusade at Clermont, and a starry sky over the sea. They replace the four previous backgrounds (Sail, Motherland Calls, Soldiers, Broadway), rotate at random and can be picked with the arrows.
- **New main menu music:** Tchaikovsky's 1812 Overture, performed by the Skidmore College Orchestra (public domain, provided by [Musopen](https://musopen.org), from [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Pyotr_Ilyich_Tchaikovsky_-_1812_overture.ogg)). It replaces Brave New World's menu theme and loops.
- **Installer:** a separate download, `Malros-Mod-Installer.zip`. Double-click `Install Malros Mod.cmd`, check the Civilization V folder (found through Steam), pick a build from the list and click Install. It downloads the build, moves older Malros Mod builds out of `Assets\DLC` into `MalrosBackup` next to `Assets`, installs the new one, clears the game cache and downloads the lobby ratings (UpdateRatings). Other mod packs such as LEKMOD stay; the installer lists them. Not yet tested on Windows.

### Technical notes

- City spot marks: the new context `UI/InGame/SkirmSettlePlans.lua` (with `.xml`), loaded from `InGame.lua`. The marks are no game state, so they cannot cause a desync: they are sent as team chat (`Network.SendChat( text, team, -1 )`) and read from `Events.GameMessageChat`; the codes are listed at the top of the file. Each mark is a `WorldAnchor` with the civ symbol (`CivIconHookup`, 64 px, `Scaling="False"`) plus the hex highlight styles `SkirmSettlePlan` (outline) and `SkirmSettlePlanFill` (tint), new in `UI/Core/Highlights.xml`; Lua passes the player color (`EUI.PrimaryColors`). The 15-mark limit is checked only by the player who sets a mark. To hide the chat lines, the base game's chat panel (`DiploCorner.lua`) would have to be added to the mod and skip lines with a `{SKP` code. Ctrl+K has no other hotkey in `Override/CIV5Units.xml`.
- The main menu patch notes are kept in `UI/Main Menu/SkirmPatchNotes.lua`, not generated from this file, so update them by hand for each release. Change `ID` whenever the texts change, so players who hid the panel see it again. The texts are plain English strings, not TXT_KEYs.
- Main menu backgrounds are listed in `tValidBGs` in `UI/Main Menu/FrontEnd.lua`. Each is a 1920×1200 uncompressed BGRA DDS in `UI/Main Menu/` (128-byte header copied from the old Sail background). The pictures were scaled to cover 1920×1200 and cropped in the center; a 1920×1080 screen also cuts 60 px at the top and bottom. The khan picture is only 1200×686 and was upscaled 1.75×, so it looks softer than the others; the Clermont picture (Francesco Hayez) is 1457×962 and was upscaled 1.32×. The four previous backgrounds stay in the folder, unused, so merges with upstream stay simple; to bring one back, add it to `tValidBGs` again.
- Default teams: each player's game sets their own team in `ApplyLocalDefaultTeam` (`StagingRoom.lua`) when they take a slot, and broadcasts it, so no host update can overwrite it. The game that switches a slot to AI or human sets that slot's team (`OnSlotType`, `OnEnable`). This replaces `EnsureDefaultSkirmishTeam` and `ApplyDefaultSkirmishTeams`, which ran only on the host, did not broadcast, and reset every team equal to the player number.
- Draft picks: the new `UI/StagingRoom/SkirmDraftPicks.lua`, included by `StagingRoom.lua`, gets the drafted civs from the new `GetSyncedTierDraftResults()`, the same ones the drafter shows, from the synced seed, rank and rerolls. Which players form a pair comes from `GetPairing` in that file: the slots of each of the two teams in slot order, human and AI players first, then open slots in their default team (closed and observer slots do not count). With other than two teams it falls back to the slot pairs 1 & 2, 3 & 4, …. The drafter panel uses the same pairing (`SkirmDraft.GetPairPlayers`) and redraws when it changes (`GetPairingKey` is part of its display key); `OnSelectTeam` now calls `UpdateDisplay` for this. Every player's game therefore computes the same picks. The drafter's names are only display texts, so `CIV_TYPES` in that file maps each to a civilization type. **A civ added to a tier list needs a line there too**; until then, its pair picks freely and the Lua log names the civ. Three drafter names differ from the game's civ names: Hawaii (Hawai'i), State of Israel (State Of Israel), Zulu (Zulus). The picks are checked in the civ pulldown (`UpdateCivPulldownPicks`), `CivSelected`, the ready check (`OnReadyCheck`, and `CheckLocalDraftPick` on every display update) and `CheckGameAutoStart`. The new game option `GAMEOPTION_FREE_CIV_PICK` (ID 48, multiplayer only) is in `Override/CIV5Units.xml`, its texts in `Override/CIV5Units_Mongol.xml`. The lobby chat code moved into `AddChatLine`, which `OnChat` and the new local notes (`AddLobbyNote`) share.
- Drafter random numbers: `CreateTierDraftRNG` used `state * 1103515245 + 12345`, which reaches 2.4·10^18. Civ V's Lua 5.1 stores numbers as doubles, exact only up to 2^53 ≈ 9·10^15, so the low bits were rounded away: 991 of 1,000 steps gave another number than intended, 99.8% of the numbers had the same parity, and the sequence repeated after 1,254 to 2,615 steps. It is now L'Ecuyer's combined generator (multipliers 40014 and 40692, moduli 2147483563 and 2147483399), whose products stay below 2^47 and are exact; a test that computed it the way Lua 5.1 does gave the same drafts as exact integers. Each pair and reroll draws from its own block of the seed's stream (`GetTierDraftRNGSkip`: block = pair + 16 × reroll, 16 numbers per block) instead of `seed + pair × 10007 + reroll × 7919`. `BuildTierDraftResults` first builds the reroll-0 drafts of all pairs (each without the civs of the pairs above it); a rerolled pair then leaves out the civs every other pair shows. `GeneratePairTierDraft` only picks tiers with at least 4 unused civs, weighted by those civs; if none has 4 left, it takes any allowed civs and shows "Mixed Tiers" (did not happen in 20,000 test lobbies). `g_HostLobbyDraftInitialized` is now reset when the staging room opens and set on clients, so a client who becomes host keeps the draft. Removed: `CopyUsedCivSet`, `MALROS_TIER_DRAFT_REROLL_SALT`. Not checked: the mod never calls `math.randomseed`, so if Civ V does not seed `rand()` either, the first lobby after each start would get the same seed.
- Logo: the game's `CivilzationV_Logo.dds` has "Brave New World" baked into the image, so `MainMenu` and `OtherMenu` (XML and Lua) now load `UI/Main Menu/SkirmLogo.dds`. It is drawn by `tools/logo/build_logo.py` (title and subtitle are constants at the top) with the font Cinzel, which is close to the original Trajan lettering; the font and its SIL Open Font License are in `tools/logo/`. Run `python3 tools/logo/build_logo.py` from the repo root after a change (needs Pillow). The texture is 630×200, the size of the Other menu's logo; the main menu's logo image was 630×160 and is now 630×200 too, so both show it at 1:1. The text only uses the top 160 rows.
- Main menu backgrounds are listed in `tValidBGs` in `UI/Main Menu/FrontEnd.lua`. Each is a 1920×1200 uncompressed BGRA DDS in `UI/Main Menu/` (128-byte header copied from the old Sail background). The pictures were scaled to cover 1920×1200 and cropped in the center; a 1920×1080 screen also cuts 60 px at the top and bottom. The khan picture is only 1200×686 and was upscaled 1.75×, so it looks softer than the others; the Clermont picture (Francesco Hayez) is 1457×962 and was upscaled 1.32×. The four previous backgrounds stay in the folder, unused, so merges with upstream stay simple; to bring one back, add it to `tValidBGs` again.
- Civilopedia in the lobby: the staging room is itself a popup (`PopupPriority.StagingScreen`, queued by `MainMenu.lua`), and the Civilopedia button queues the Civilopedia with `PopupPriority.HallOfFame`. The popup queue then hides the staging room and shows it again when the Civilopedia closes, and `ShowHideHandler` took that for leaving and opening a lobby: it destroyed the chat and reset `g_iLocalDefaultTeamSlot`, `g_HostLobbyDraftInitialized` and the shared ratings. `g_bPediaOpen` (set by the button; cleared on the next show, in `HandleExitRequest` and on game launch) now keeps the chat and skips these resets, the DLC activation and the SMTP prompt. `OnChat` and `AddLobbyNote` also add lines while it is set.
- Main menu music: the new `Override/Audio2DScriptsExpansion2.xml` replaces Brave New World's 2D sound scripts, the same way as the ffa branch (which plays the base game's Scramble for Africa music there). It points `AS2D_MUSIC_MAIN_MENU` to `SND_MUSIC_MAIN_MENU_SKIRM`, which `Override/AudioDefinesExpansion1.xml` maps to `Mods/Skirmish Mod/Audio/SkirmMenuTheme.mp3`. Like the ffa override, the file contains only the menu music and the caravan trade route sound. The MP3 was converted from the Commons recording (44.1 kHz, 192 kbit/s, 2.5 dB quieter so the peaks stay below 0 dBFS; the recording already ends with 1.5 s of silence for the loop); credits and license are in `SkirmMenuTheme.txt` next to it. The recording is public domain, but Musopen asks that derived works credit Musopen. At 16:38 the MP3 is 24 MB. A music test build confirmed that the game plays MP3 files shipped in this package.
- Switching the menu music with arrows, like the backgrounds, does not work: Lua can only start a sound (`Events.AudioPlay2DSound`), not stop one. In the test build, the background arrows also started a second track (Tobias Hume's Pavan No. 46), and both tracks then played at the same time. The test code and the second track were removed again.
- Versioning: releases are numbered `-B1`, `-B2`, … on top of the Malros Mod version they are based on. Bump the version in all five places: the lobby title `TXT_KEY_MULTIPLAYER_STAGING_ROOM` (`Override/CIV5Units_Mongol.xml`), the chat line in `OutputVersionChecker` (`UI/InGame/InGame.lua`), `ModVersion`, `ID` and `Subtitle` in `SkirmPatchNotes.lua`, the package name in `MPModsPack.Civ5Pkg`, and the heading of this file. The package GUID is unchanged, so the game still treats it as the same package.
- New Lua context `UI/InGame/SkirmPromotionRules.lua`, loaded from `InGame.lua`, hooks `GameEvents.CanHavePromotion` for the promotion restrictions above. It is the first gameplay rule written in Lua. It runs on every client, so it must stay deterministic.
- New Lua context `UI/InGame/SkirmBuildingRules.lua`, loaded from `InGame.lua`, hooks `GameEvents.CityCanConstruct` for the Georgia rule. The root cause is probably in the DLL: `Trait_BuildingCostOverride` makes these buildings buildable with Production without the religion check that Faith purchases use. Fixing it in the DLL would be cleaner.
- Removed 34 data rows and one trait entry that pointed to things no longer in the game, so none of them had an effect: Greenland, Tonga, Swedish Carolean, Shoshone Pathfinder, Formation I/II, God of Efficiency, the Skald/Arvenez/Egypt dummy buildings, the Maize AI flavor, Finland's leftover recon promotion, Israel's leftover free building, a misspelled Fertilizer bonus for Holy Site and Sacred Grove, and the unused Great Prophet unit `UNIT_MABA` with an invalid unit class. No gameplay change.
- `InGame.lua` no longer loads `skirmutilities`, which was deleted in 8.3.2.
- Known and left as is: tourism yields on Los Angeles' Beach and on Reformation's Grand Temple bonus (this DLL has no tourism yield); naval leftovers (Quinquereme, removed ships, Work Boat, God of the Sea); Cuba's Guerrillero requires `POLICY_DUMMY_CUBA`, which does not exist.
- Holy See (`BELIEF_APO2`) reuses Walayah's row in the Beliefs table (ID 529), so no belief IDs shift.
- The Zielstrebigkeit restriction is a balance call; the stacking may have been intended. To undo it, remove the `tExcludedBy` entries in `SkirmPromotionRules.lua` and the extra sentence in `TXT_KEY_PROMOTION_ZIELST_HELP`.
- Epic Training: `GreatWorkBuildingTrainedUnitXP` 10 → 5 (the tooltip said +8). The shipped DLL multiplies it by the number of Great Works in the city that trains or buys the unit (`CvCityBuildings::GetNumGreatWorks`: every filled slot of the city, wonders included) in `CvCity::getProductionExperience` (0x10046250), for every domain and without a cap (checked by disassembly). The column is read with `GetInt`, so it takes whole numbers only. Earlier B builds gave the promotion `PROMOTION_EPIC_TRAINING` (`DefenseMod` 10) instead; nothing gives it any more, but its row and texts stay at the end of `UnitPromotions` so the promotion IDs after it do not shift.
- Art of War finisher: `NumFreePolicies` 1 → 0, `FreeBuildingAllCities` `BUILDING_MILITARY_ACADEMY`, the column Epic Training, Rallying Cry and War Heroes use for their buildings. In the shipped DLL, adopting the policy raises a per-player free-building count and, when it goes from 0 to 1, calls `SetNumFreeBuilding(building, 1)` in every city (checked by disassembly, `CvPlayer` 0x1016d060). In the older source on `snowve`, `SetNumFreeBuilding` sells a real copy of the building (with refund) and skips the prerequisite checks, and only real buildings count towards Gold maintenance; this part was not checked in the shipped DLL. New cities (founded or conquered) get every building whose count is above 0 during city setup (the loop around 0x100662a5), also checked by disassembly.
- To watch in testing: the free Military Academy stacks with Barracks, Armory and Epic Training's Great Work XP; check how many promotions newly trained units start with.
- Nine Garrisons: `MilitaryProductionModifierPerGreatWork` 5 replaced by `MilitaryProductionModifier` 15, the column the Bohemia trait building uses.
- The Fleiss fix was checked against the shipped `CvGameCore_Expansion2.dll`: `CvUnit::GetMaxRangedCombatStrength` adds the unit's attack modifier whenever it attacks, in addition to the open/rough terrain ranged modifiers.
- Religious buildings: `FaithCost` Mosque 150 → 120, Gurdwara (`BUILDING_GUG`) 90 → 120, Shinsen 150 → 75, Cathedral 180 → 120, Yeshiva 375 → 300. Quick speed shows Faith costs at 67%, rounded down to a multiple of 10 (`GOLD_PURCHASE_VISIBLE_DIVISOR`; `CvCity` 0x10047360 in the shipped DLL): 80, 80, 50, 80, 200. Georgia's `Trait_BuildingCostOverride` Production costs are half the Faith cost, rounded up like the Hof's: Mosque 60, Gurdwara 60, Shinsen 38, Cathedral 60; the Yeshiva's 150 is now half its `FaithCost`. In the shipped DLL the override replaces the building's cost before the game speed is applied (`CvPlayer::getProductionNeeded`, 0x10152ad0: override, then `ConstructPercent`), so on Quick these show as 40, 40, 25, 40 and 100, half the shown Faith cost. Rashidun's Mosque stays at 75 Production (50 on Quick); its trait names no ratio. Georgia's Synagogue (225 Faith, 90 Production) was already not half and is unchanged.
- Monastery (`BUILDING_MONASTERYY`): its `Building_YieldChanges` rows Culture 1 and Faith 1 are one Gold 2 row, and its `Building_ResourceYieldChanges` give Gold 1 for each of the 40 luxuries (were Faith 1 and Culture 1 each). Stupa (`BUILDING_STUPAZZ`): `Building_YieldChanges` Faith 2 → Food 2. `Belief_BuildingClassYieldChanges`: Feed the World's Temple Food 2 → 3, Zakat's Palace Gold 10 → 12, Zodiac's Faith 3 → 1 plus a Production 1 row for each of its five buildings, Hawk's Spirit's (`BELIEF_HAWKS`) Aqueduct Faith 7 → Gold 3 and Food 2 → 3. World Church: both `Belief_YieldChangePerXForeignFollowers` rows `ForeignFollowers` 5 → 3. Kotel (`BELIEF_KOTELMA`): its eleven `Belief_BuildingClassHappiness` rows are gone, its `PlayerHappiness` is 6; the DLL counts `PlayerHappiness` for the player who founded the religion (`CvPlayer::GetHappinessFromReligion`, source on snowve).
- Archers: the three `UnitPromotions_UnitCombats` rows that linked `PROMOTION_TARGETING_1` to `_3` to `UNITCOMBAT_ARCHER` are removed.
- Siege units: the `UnitPromotions_UnitCombats` rows that linked `PROMOTION_RANGE` and `PROMOTION_LOGISTICS` to `UNITCOMBAT_SIEGE` are removed. Neither promotion is `LostWithUpgrade`, so `CvUnit::convert` passes them on: the Khmer War Elephant and the Tachanka (mounted ranged units, which can still take both) keep them as a Cannon or Artillery. No siege unit gets either for free.
- Mandate of Heaven: removed `FoodWhileConstructingShrineOrTemple` (a DLL column) and added two `Policy_BuildingClassYieldChanges` rows (Shrine +1 Food, Temple +2 Food), the same table Religious Tolerance uses for its Shrine yields. Its tooltip also had `[ICON_PRODUCITON]`, which showed no icon. It is now `[ICON_PRODUCTION]`.
- Updated texts: Epic Training, Art of War tree (finisher), Nine Garrisons, Apostolic Palace, Holy See, Zielstrebigkeit, Gurdwaras belief (price, and the typo "Gurdawaras"), Mandate of Heaven, the beliefs Mosques, Shinsens, Cathedrals, Yeshivas, Stupas, Monasteries, Feed the World, Zakat, Zodiac, World Church, Kotel and Hawk's Spirit, and the Monastery's help and strategy. New texts: `TXT_KEY_PROMOTION_EPIC_TRAINING` and `_HELP`.
- The Defiance Map Pack (v2.0.1, the version in use) is now in the repo under `Map Pack/`, so changes to the map scripts are versioned. Players still install the maps in their Maps folder. The `skirm/.vs` editor folder from the original zip was left out.
- The map file names are unchanged (for example `Defiance Skirmish v7.lua`), so every player needs the updated files. Bump the version in the file name if old and new copies could get mixed.
- Defiance Pangea uses the base game's resource placement, which is not part of the pack, and was not checked for desert Citrus.
- `GlobalDefenseMod` works differently in this DLL than in the base game: `CvTeam::processBuilding` adds it as flat building Defense (hundredths) to every city of the team, not as a percentage (checked by disassembling the shipped `CvGameCore_Expansion2.dll`). The Great Wall's 700 is the "+7 Defense Watch Tower" in all cities; the Red Fort's 25 only gave +0.25 Defense. No column sets the percentage modifier any more.
- Red Fort: `GlobalDefenseMod` set to 0. The new Lua context `UI/InGame/SkirmRedFort.lua`, loaded from `InGame.lua`, gives each city of a team that owns the Red Fort hidden copies of `BUILDING_RED_FORT_DEFENSE` (+0.25 Defense each), worth 25% of the city's building Defense (`City:GetBuildingDefense()`), rounded down. It updates on `GameEvents.PlayerDoTurn` and when the Red Fort or a building with Defense is completed. It runs on every client, so it must stay deterministic.
- Economic Union: the DLL has the `Buildings` column `CityStateTradeRouteGoldModifier` for this tenet (it is also in Lekmod's source), but no building sets it. `CIV5Units_Mongol.xml` still has texts for a hidden Trade Depot in every city (`TXT_KEY_BUILDING_T1_ECONOMIC_UNION_*`), with no building behind them. Should City-States ever be added, such a building with this column, given to every city through the policy's `FreeBuildingAllCities`, would make the tenet work. The DLL's tooltip line `TXT_KEY_GOLDMOD_YIELD_PER_MINOR_TRADE_ROUTE` would also need a text.
- Mehal Sefari: the new promotion `PROMOTION_CAPITAL_GUARDIAN` uses the base game's capital defense columns, `CapitalDefenseModifier` 30 and `CapitalDefenseFalloff` -3. The bonus applies when attacking and when defending, measured from the tile where the fight happens. The combat preview already shows this bonus (`TXT_KEY_EUPANEL_CAPITAL_DEFENSE_BONUS`).
- New rows are added at the end of their tables, so no IDs shift: `BUILDING_RED_FORT_DEFENSE`, its building class, and `PROMOTION_CAPITAL_GUARDIAN`.
- Other data changes for the list above: `TRAIT_POTALA` `FreeBuilding`/`FreeBuildingOnConquest` `BUILDING_STUPA`; `TRAIT_JFD_ICELAND_ARNARSON` `FreeUnit` `UNITCLASS_MUSICIAN` at `TECH_GUILDS` (Iceland's Musician is the Skald); 9 `Trait_FreePromotionUnitCombats` rows for `TRAIT_SENSHI_GREENLAND` and `PROMOTION_GREENLAND` `CombatPercent` 20 → 0, and its `PediaEntry` now points to its own name instead of "Heals 25 Damage If Kills a Unit" (Anti-Cover and the Ethiopia promotion still share that wrong entry); `Policy_FreePromotions` Affinity → `PROMOTION_MOUNTED_FASTER_EXPERIENCE`; `PROMOTION_LIGHTNING_WARFARE` `AttackMod` 15; `POLICY_TRADITION_FINISHER` `CityGrowthMod` 20; `Unit_FreePromotions` for Jaeger (`PROMOTION_GERMANY`), Swiss Guard, Pracinha (`PROMOTION_FOREIGN_LANDS`), Mehal Sefari and Sissi; `Unit_YieldFromKills` Reisläufer Gold 200; Field Hospital `TrainedFreePromotion`; Serai `Airlift` and `AirModifier` 1; Scriptorium +1 Culture, Gallery `Happiness` 1, Conservatory `TechEnhancedTourism` 1 (its `EnhancedYieldTech` was already Agriculture); Chateau `AdjacentLuxury`; two `Building_ResourceYieldChanges` rows for the Blast Furnace.
- In this DLL a building's `PolicyType` also lets it be built without its `PrereqTech` once the policy is adopted (Heroic Epic with Military Tradition, confirmed in game).
- Updated texts: Lightning Warfare (also the typo "Litning"), Scriptorium, Gallery, Conservatory, Ulugh Beg's Observatory, Great Lighthouse (`TXT_KEY_WONDER_GREAT_LIGHTHOUSE_HELP` and `TXT_KEY_PROMOTION_GREAT_LIGHTHOUSE_HELP`), and the "++20%" typo in `TXT_KEY_PROMOTION_GERMANY_HELP`. New texts: Red Fort Defense and Capital Guardian.
- Installer: `tools/installer/` (not part of the mod package): `MalrosInstaller.ps1` (Windows PowerShell 5.1, Windows Forms), started by `Install Malros Mod.cmd`, and `publish.py`, which uploads build zips, the list of builds (`versions.json`) and the installer to the generic package registry of the GitLab project `FevziVila/snowve-bingusslopification`. Malros builds are recognized by the GUID in `MPModsPack.Civ5Pkg`. Details and the publishing steps are in `tools/installer/README.md`. Our own code: the LEKMOD installer works alike, but its license does not allow passing on its code.
- Ratings are not shipped with the mod. Civ V's Lua cannot make HTTP requests, so `UpdateRatings.cmd` (double-click; it runs `UpdateRatings.ps1` with the PowerShell that comes with Windows) downloads the match archive (`/api/snapshots`) and saves it unchanged as `UI/StagingRoom/SkirmEloArchive.lua`. That file is in `.gitignore`. Civ V reads it at startup, so changes need a restart. The staging room rates the matches in Lua with the same rules as the archive website's `elo.js` (`UI/StagingRoom/SkirmEloRatings.lua`); without the file the panel shows "No rating data" and how to get it. The script does no rating itself, so the rules exist only once. Rating the archive as of 2026-10-20 (142 matches) gave the same values as the previous Python generator, which matched `elo.js`. `UpdateRatings.ps1` was not run on Windows yet.
- The host shares its ratings through game options, like the drafter its seed: `MALROS_ELO_DATE` (archive date as YYYYMMDD, 0 = the host shares none), `MALROS_ELO_MATCHES`, and per human slot `MALROS_ELO_NAME_<id>` (a check value of the player's name key) and `MALROS_ELO_<POOL>_<id>` (rating × 100000 + rated games, 0 = unrated; pools `OVERALL`, `1V1` … `4V4`). `SkirmElo.Refresh` compares with the values the host wrote in this lobby (`SkirmElo.NewLobby` clears them when the staging room opens), writes only changed ones before it draws the panel, and then calls `SendGameOptionChanged`, so the refresh this causes sends nothing. Unrated pools are written as 0, so every option a client reads for a lobby player exists. The host never reads the options back: the first version did, and in a 1v1 test on a Duel map the host's panel stayed empty, without a status line. The likely cause is that `PreGame.GetGameOption` fails for a name nobody set (the drafter only reads options after setting them); a simulation where such a read throws an error gave exactly that picture. Clients read through `pcall` and count a failed read as not set. Errors in the panel now show in its status line ("Ratings error: …", "Could not share the ratings: …") and go to Lua.log; the panel draws the local ratings even when sharing fails. Clients use the host's values while the date is set and the name check matches the slot's player; a player who just took a slot shows as unrated until the host's update arrives. Tested with a simulated host and client in Lua 5.4 (archive as of 2026-10-21: all five pools, the win chance, a player changing slots, a host without archive, unset options that throw an error or return -1); not tested in a real lobby. Not known: whether Civ V limits the number of game options (6 per human player plus 2), and whether the settings broadcast resets the players' ready status.
- Ratings panel height: on Duel maps the drafter panel is 148 px high, so the ratings panel's list had room for two and a half lines and the win chance overlapped it. The panel now grows to at least 292 px, enough for a 1v1 (two team lines, two player lines), but not below the top of the chat (`SkirmElo.ApplyLayout` takes that room as a fourth argument).
- Atlantis: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Atlantis -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is excluded from random UAs, because its river Gold and the Cargo Ship are not part of the trait itself.
- Atlantis art is in `Mods/Skirmish Mod/Civilization Art/Atlantis/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/atlantis/` (sources and licenses in `SOURCES.md` there). The leader screen is Alexander's, like the other Skirmish Mod civs: the game does not load leader scene XMLs from the mod pack and shows "Could not load font XML file" instead. The River Guardian and the Atlantean Cargo Ship use art from two Steam Workshop mods, credited in `SOURCES.md`. River Guardian: DTurner's Thalamako from Atlantean Civilization – New Atlantis Version (`thalamako.*` on the Spearman's animations, `ART_DEF_UNIT_ATLANTIS_RIVER_GUARDIAN` with the Spearman's combat settings, 6 figures in a Phalanx like the Hoplite it used before), its portrait (cell 3 of `ATLANTIS_ATLAS`), flag (`ATLANTIS_GUARDIAN_FLAG_ATLAS`) and strategic view icon. Atlantean Cargo Ship: Leugi's Minoan galea from MC's Minoans (`minoan_galea.*` on the Carthaginian Quinquereme's animations, at the Trireme's scale), its portrait (cell 2), flag (`ATLANTIS_GALEA_FLAG_ATLAS`) and strategic view icon; its art define `ART_DEF_UNIT_ATLANTIS_CARGO_SHIP` has no Sea domain, so the galley stands on land like the Cargo Ship model did (it has no land animation).
- Atlantis in Lua: the new context `UI/InGame/SkirmAtlantis.lua`, loaded from `InGame.lua`, gives every city of an Atlantis player the hidden `BUILDING_ATLANTIS_RIVER_GOLD` (`Building_RiverPlotYieldChanges` +1 Gold) once its team knows Civil Service, and adds `PROMOTION_ATLANTIS_RIVERBANK` (`CombatPercent` 20) to River Guardians while they stand on a River tile (`GameEvents.UnitSetXY`, checked again at turn start). It runs on every client, so it must stay deterministic.
- Atlantis, trade: City of Riches is two `Trait_InternalTradeRouteYieldChanges` rows, +3 Food and +1 Culture, like the Soviet Union's +2 Production. In the shipped DLL's machine code (`CvPlayerTrade::GetTradeConnectionValueTimes100` at 0x1020ec80) these trait yields are added to every internal route, Food and Production routes, land and sea, after the % modifiers (domain and `InternalTradeRouteYieldModifier`): a Caravan's Food route brings 3.5 + 3 = 6.5 Food at the start, a Production route 3 Production and 3 Food. The DLL computes the value itself, so the route chooser shows it without a Lua change. This replaces the earlier hidden `BUILDING_ATLANTIS_TRADE_FOOD` / `_PRODUCTION` copies that raised internal land routes to a Cargo Ship's yield; they, `UI/InGame/SkirmAtlantisTrade.lua` and the change to `ChooseInternationalTradeRoutePopup.lua` are gone. The Atlantean Cargo Ship is a plain Caravan replacement (class Caravan, `DOMAIN_LAND`). `Trait_YieldChangesIncomingTradeRoute` cannot replace the Food row: the DLL reads it only for international routes, and there for the origin player (`GetTradeConnectionOtherTraitValueTimes100`, source on snowve).
- Atlantis, returning Caravans: when a land trade route ends, the shipped DLL creates a plain `UNIT_CARAVAN` (`CvPlayerTrade::GetTradeUnit`, hardcoded) and right away orders it to set up the same route again if it still can (automatic renewal; machine code at 0x10217da0 checks the route and sends the unit a mission; the snowve source has no renewal). An earlier version replaced that Caravan with an Atlantean Cargo Ship in `GameEvents.UnitCreated`; the renewal order then hit a dying unit, and routes vanished or reopened and extra ships appeared. The Caravan now stays. Its routes get the trait yields like any internal route.
- Atlantis, still to check in game: whether `Trait_InternalTradeRouteYieldChanges` gives Culture (so far only Production is used, by the Soviet Union); how the galley looks on land and the Thalamako model in combat; whether internal routes show the +3 Food in the route chooser, the Trade Route Overview and the city; that routes renew normally.
- Atlantis, River Guardian: all its abilities sit on `PROMOTION_ATLANTIS_RIVER_GUARDIAN` (the +1 Movement as `MovesChange`; the unit itself has the Spearman's 2 Moves) and the Lua-added `PROMOTION_ATLANTIS_RIVERBANK`. Neither is `LostWithUpgrade`, so `CvUnit::convert` passes both on to the upgraded unit whatever its combat class (checked in the DLL source on the snowve branch): the Pikeman, the Lancer and later units of the line keep them. `SkirmAtlantis.lua` checks the promotion, not the unit type, so the Riverbank bonus works for them too. Amphibious is the promotion's `Amphib` (no `AMPHIB_ATTACK_MODIFIER`, -50%) and `River` (no `RIVER_ATTACK_MODIFIER`, -20%; `CvUnit` counts it as `RiverCrossingNoPenalty`), the same columns as `PROMOTION_AMPHIBIOUS`. It replaces the planned river crossing without movement cost, which this DLL cannot do (only `IgnoreTerrainCost`, for all terrain, or the player-wide trait `FasterAlongRiver` remove the crossing cost), so its column and DLL patch file are gone. Marsh costs 3 Movement in this mod; double move halves that to 1.5.
- Qin: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Qin -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is excluded from random UAs, because its effect is in Lua.
- Qin art is in `Mods/Skirmish Mod/Civilization Art/Qin/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/qin/` (sources and licenses in `SOURCES.md` there). The leader screen is Wu Zetian's (`Wu_Scene.xml`). The Nu Bing uses the Crossbowman's model with its own portrait (`QIN_ATLAS` cell 2, a Terracotta kneeling archer) and map flag (`QIN_FLAG_ATLAS`, built from `tools/civart/qin/flag.json`; `build_civ_art.py` got an optional `fill` for alpha atlases). The strategic view still shows the Crossbowman's symbol, which comes with the art define. The Cast Iron Forge uses the Forge's icon.
- Qin in Lua: the new context `UI/InGame/SkirmQin.lua`, loaded from `InGame.lua`, adds Culture in `GameEvents.UnitPrekill` when its last argument, the killing player, is another player. Units killed in combat or captured have a killer. Upgraded units (`CvUnit::convert` calls `kill(true)`), disbanded and expended units have none, and neither has the second `UnitPrekill` call when a unit killed in combat is finally removed (`doDelayedDeath` calls `kill(false)`); checked in the DLL source on the snowve branch. Missiles count as expended. The value is `Units.Combat`, so ranged units count with their melee strength (a Nu Bing gives 7, not 11). The Qin player also sees a floating "+X Culture" over the tile. It runs on every client, so it must stay deterministic.
- Qin, Cast Iron Forge: it has no `Building_LocalResourceAnds`/`Ors` rows, like Nubia's Blast Furnace, so it needs no Iron. The +20% is a `Building_UnitCombatProductionModifiers` row (as for Himeji Castle). Mass Produced is its `TrainedFreePromotion`. The DLL gives such promotions only to units whose combat class is listed for the promotion in `UnitPromotions_UnitCombats` (`CvCity::addProductionExperience`), so `PROMOTION_QIN_MASS_PRODUCED` is listed for `UNITCOMBAT_MELEE` only; bought units go through the same code. It is not `LostWithUpgrade`, so it stays when a melee unit upgrades, also to gunpowder units.
- Qin, Nu Bing: the design's "Ambush I" is `PROMOTION_AMBUSH_FORMATION_1` (+25% against Mounted and Armor), because this mod has no Ambush I promotion, only its texts. `CvUnit::convert` keeps every promotion of the old unit that is not `LostWithUpgrade`, even one the new unit could not pick (Ambush Formation is for melee, mounted, gunpowder and armor units). Archers can take Cover II next.
- Qin, still to check in game: the floating Culture text (`Events.AddPopupTextEvent` from a `GameEvents` handler).
- Triumvirate: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Triumvirate -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is excluded from random UAs, because its purchase discount is a policy given by Lua.
- Triumvirate art is in `Mods/Skirmish Mod/Civilization Art/Triumvirate/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/triumvirate/` (sources and licenses in `SOURCES.md` there; the emblem is drawn by `draw_emblem.py`). The leader screen is Augustus' (`Augustus_Scene.xml`). The Legio Mercenaria's model (`Longswordsman_Rome.*` by Danrell, on the Legion's animations and art defines with its Phalanx formation, as `ART_DEF_UNIT_TRIUMVIRATE_LEGIO_MERCENARIA`), icon (by DMS) and flag come from the Steam Workshop mod Rome (Julius Caesar) by JFD, where they are the Praetorian Guard's, credited in `SOURCES.md`; the Cohors Vigilum uses the Workshop's icon.
- Triumvirate, purchase discount: only `Policies.UnitPurchaseCostModifier` lowers the Gold cost of units, and `CvCity::GetPurchaseCost` applies it to every unit; a discount for military units only would need a DLL change. The new context `UI/InGame/SkirmTriumvirate.lua`, loaded from `InGame.lua`, gives each Triumvirate player the hidden `POLICY_TRIUMVIRATE_CLIENTELA` (-20) when they found a city, and at turn start for games that started without it. It has no branch, so `CanAdoptPolicy` refuses it and the policy screen skips it. `GetNextPolicyCost` counts every policy owned, minus the free policies ever received, so the script raises the number of free policies by one and sets it back with `SetNumFreePolicies`: that adds one free policy ever and leaves the cost unchanged (`ChangeNumFreePolicies` would also post a "free policy" notification). The policy still counts as owned elsewhere: in the score, and towards the Prora's happiness per 2 policies. The modifiers add up, so with Mobilization (-25%) units cost 45% less. Checked in the DLL source on the snowve branch. It runs on every client, so it must stay deterministic.
- Triumvirate, XP and garrison Gold: the trait's `FreeBuilding` and `FreeBuildingOnConquest` put the hidden `BUILDING_TRIUMVIRATE_CLIENTELA` in every city, as Sparta does with `BUILDING_SPARTA`. It has `GoldPurchasedUnitXP` 15 (like Hormuz' Bagdirs) and +2 Gold in `Building_GarrisonYieldChanges`. The XP goes to every unit bought with Gold in the city; civilians have no use for it. It adds to the +15 XP of Mercenary Army.
- Triumvirate, Legio Mercenaria: `PurchaseOnly` (like the Jashu) keeps it out of the production list (`CvCity::canTrain` without `bWillPurchase`). Upgrades are not affected: `CvUnit::CanUpgradeRightNow` does not check it, so Warriors still upgrade to the Legio Mercenaria. It has no Faith cost. `Unit_YieldFromKills` Gold 50 gives 50% of the higher of the defeated unit's Combat and Ranged Combat Strength (`CvPlayer::DoYieldBonusFromKill`; unit values have no cap).
- Triumvirate, still to check in game: that the next policy costs the same with the hidden policy; the purchase price of units (-20%) and buildings (unchanged); the XP and garrison Gold of the hidden building; that the Legio Mercenaria cannot be trained but can be bought and upgraded to; the Gold from its kills; its Praetorian model (moving, attacking, building roads).
- Tikal: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Tikal -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is pure XML and stays in the random UA pool.
- Tikal art is in `Mods/Skirmish Mod/Civilization Art/Tikal/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/tikal/` (sources and licenses in `SOURCES.md` there). The leader screen is Pacal's (`Maya_Pacal_Scene.xml`), the music the Aztecs'. The Ajaw has the Atlatlist's model; its icon (a Maya warrior), its map flag (a macuahuitl) and the K'uh Nah's icon (a Maya temple) come from the Steam Workshop mod MC and Leugi's Mayans (Lady Xoc), credited in `SOURCES.md`. The Hadzab model of that mod is a melee model without a ranged attack, so it is not used.
- Tikal, Mutal: `Trait_FeatureYieldChanges`, until now only used for Mountains. Checked in the shipped DLL: the plot yield code (0x10191dc2) adds the owner's trait value for the plot's feature without looking at the improvement, so a Plantation or Trading Post on Jungle keeps the +2. `Trait_UnimprovedFeatureYieldChanges` would lose it.
- Tikal, Ajaw: a Great General with `Combat` > 0 like Macedon's Hetairoi, so it is a combat unit (`CvUnit::IsCombatUnit`). `PROMOTION_ONLY_DEFENSIVE` stops melee attacks, `PROMOTION_LOGISTICS` gives the second attack and the move after attacking. Culture from kills is `Unit_YieldFromKills` 100 (% of the killed unit's strength, as for the Mehal Sefari). The melee era columns are the Hetairoi's; the shipped DLL reads them live in `CvUnit::GetBaseCombatStrength` (0x10234ab0, owner's current era, each used only when > 0), and there are no columns for the Classical, Atomic or Information eras. Ranged strength has no era columns (`GetBaseRangedCombatStrength`, 0x1022bef0, returns `RangedCombat`) and Lua cannot set it, so `UI/InGame/SkirmTikal.lua` gives each Ajaw exactly one of `PROMOTION_TIKAL_AJAW_ERA_1`–`7` (`RangedAttackModifier` +58, +108, +167, +258, +525, +900, +1567 on 12) in `GameEvents.UnitCreated`, `TeamSetEra` (fired after the era is set) and `PlayerDoTurn`. The unit panel shows 12; the combat preview and the promotion show the real value.
- Tikal, still to check in game: that the Ajaw can ranged-attack and that the AI uses it; the Atlatlist model's attack animation; the era promotions after an era change; the Jungle yields with and without improvements.
- Paraguay: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Paraguay -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is excluded from random UAs, because its effect is Lua.
- Paraguay art is in `Mods/Skirmish Mod/Civilization Art/Paraguay/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/paraguay/` (sources and licenses in `SOURCES.md` there; the emblem is drawn by `draw_emblem.py`). The leader screen is Pedro II's (`Brazil_Pedro_Scene.xml`). The Mbareté's model (`aca_caraya.*`, on the Cavalry's animations and art defines as `ART_DEF_UNIT_PARAGUAY_MBARETE`), icon and flag come from the Steam Workshop mod Paraguay Civilization [BNW] by Leugi, JanBoruta and Viregel, credited in `SOURCES.md`; the Red de Estancias uses the Stable's icon.
- Paraguay, Baluarte Guaraní: the Great Wall's old effect (`Buildings.BorderObstacle`) cannot be used. The shipped DLL still reads the column and counts it per team, but only `Team:IsBorderObstacle()` in Lua reads the count; the movement code for it is commented out ("NQMP GJS - Great Wall fix" in `CvUnitMovement.cpp` on the snowve branch; no other caller in the shipped DLL's machine code). So the new context `UI/InGame/SkirmParaguay.lua`, loaded from `InGame.lua`, takes the extra Movement in `GameEvents.UnitSetXY`: `CvUnit::move` deducts the step's cost with `changeMoves` before `setXY` fires the event. Enemy units lose 60 (1 Movement) per tile entered; Paraguayan units lose half of the step's cost. `Plot:MovementCost` cannot give that cost: its binding (`BasicLuaMethod`) reads the unit and plot arguments with `lua_tointeger` (checked in the shipped DLL), so the DLL would get null pointers. The script repeats `CvUnitMovement::GetCostsForMove` for land steps instead (terrain or feature cost, hills, `GetExtraMoveDiscount`, double move, `IgnoreTerrainCost`, `FlatMovementCost`, routes with `GetRouteChange`; enemy roads only with `IsEnemyRoute`). Steps that use up all Movement (rough terrain for units that stop there, river crossings, Zone of Control, embarking) leave nothing to take. Each unit's last plot is kept in a table, rebuilt from the map when the script loads, so it equals the current positions on every client. Steps between non-adjacent plots (airlift, rebase, being moved out of a territory) are not charged. The pathfinder, the path preview and the AI do not know about the extra cost: units stop earlier than the preview shows. It runs on every client, so it must stay deterministic.
- Paraguay, still to check in game: the extra Movement of enemy and Paraguayan units, also after a melee unit advances into a captured tile and after loading a save; the Mbareté's bonus in friendly territory and its Acá Carayá model (moving, attacking, dying); the Red de Estancias' yields.
- Olmec: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Olmec -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait has no columns of its own (its effects are the units' promotions), so it is excluded from random UAs.
- Olmec art is in `Mods/Skirmish Mod/Civilization Art/Olmec/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/olmec/` (sources and licenses in `SOURCES.md` there; the emblem is drawn by `draw_emblem.py`). The leader screen is Montezuma's (`Montezuma_Scene.xml`), the music the Aztecs'. The dinosaur models and animations (`velociraptor*`, `raptor_*_anim`, `triceratops*`, `trex*`) and unit icons come from the Steam Workshop mod Wildlife (Reborn), copied unchanged with its art define values (`ART_DEF_UNIT_OLMEC_RAPTOR`, `_TRICERATOPS`, `_REX`). Its sounds are not used: the mod empties `Audio_Sounds`, so the models' sound triggers stay silent. The map flags are PhyloPic silhouettes; `build_civ_art.py` now fits wide flag shapes to the cell width.
- Olmec, promotions: `PROMOTION_OLMEC_DINOSAUR` marks the Dinosaurs; it has no effect of its own (the 33% extra XP of earlier test builds, `ExperiencePercent` 33, is gone). The Dinosaur line copies the Zulu's: `PROMOTION_OLMEC_PACK_HUNTER`, `PROMOTION_OLMEC_THICK_HIDE` (`PromotionPrereq` Pack Hunter) and `PROMOTION_OLMEC_APEX_PREDATOR` (`PromotionPrereq` Thick Hide) are listed in `UnitPromotions_UnitCombats` for recon, melee and mounted units; `GameEvents.CanHavePromotion` in `SkirmOlmec.lua` allows all three only for units with the Dinosaur promotion, each only after the one before, so other units of these classes never reach the line; a Dinosaur upgraded to a Lancer or Cavalry keeps the ones it has but can take no further ones. The free Pack Hunter is not the Obsidian Altar's `TrainedFreePromotion`: that would reach every unit of the listed combat classes, and Pack Hunter opens the line. `SkirmOlmec.lua` gives it in `GameEvents.CityTrained`, which the DLL fires for training and for Gold and Faith purchases, to units with the Dinosaur promotion in a city with the Altar. Terror (`PROMOTION_OLMEC_TERROR`) is `NearbyEnemyCombatMod` -10 with range 1 and `GiveDomain` land, like Feared Elephant and the Haka War Dance; `CvUnit::GetReverseGreatGeneralModifier` uses the first such unit it finds, so they do not add up. Apex Predator's heal is `HPHealedIfDestroyEnemy` 15.
- Olmec, upgrades: the Raptor Scout has no `Unit_ClassUpgrades` row; the Triceratops Pikeman upgrades to `UNITCLASS_LANCER` (like the Pikeman in this mod), the Rex Rider to `UNITCLASS_CAVALRY`. `PROMOTION_OLMEC_DINOSAUR`, `PROMOTION_OLMEC_HOME_TERRITORY` and `PROMOTION_OLMEC_TERROR` are `LostWithUpgrade`; the Dinosaur line and the Triceratops Pikeman's `PROMOTION_COVER_1` are not, so `CvUnit::convert` passes them on. Units upgraded into a Dinosaur get its `Unit_FreePromotions` (Dinosaur, and Cover I or Terror) like any new unit; the free Pack Hunter is only given in `CityTrained`. The Rex Rider needs 1 Horses (`Unit_ResourceQuantityRequirements`, like the Knight).
- Olmec, Home Territory: `PROMOTION_OLMEC_HOME_TERRITORY` (`MovesChange` 1, added at the end of `UnitPromotions` so no promotion IDs shift) is given by `SkirmOlmec.lua` to the Dinosaurs of an Olmec player while they stand on a tile their owner owns, checked at the same events as Pack Hunter's +10% below. A unit that has not moved yet gets the new maximum moves right away (`SetMoves`); a unit that already moved keeps its moves. So a Dinosaur that starts its turn in Olmec territory has +1 Movement for that turn, also after it leaves; one that enters gets it from its next turn.
- Olmec, Pack Hunter's +10%: the DLL's `AdjacentMod` counts every friendly unit, so `SkirmOlmec.lua` gives each unit with Pack Hunter the hidden `PROMOTION_OLMEC_PACK_HUNTER_BONUS` (`AttackMod` 10, `LostWithUpgrade`) while a friendly unit with `PROMOTION_OLMEC_DINOSAUR` stands next to it. Checked for all units of the owner in `UnitSetXY`, `UnitCreated`, `UnitUpgraded`, `UnitPrekill` (the dying unit no longer counts), `CityTrained` and `PlayerDoTurn`.
- Olmec, still to check in game: that Dinosaurs from a city with an Obsidian Altar start with Pack Hunter (also when bought with Gold or Faith) and others do not; Pack Hunter in the promotion list of Dinosaurs only, Thick Hide and Apex Predator only after Pack Hunter and Thick Hide; Terror in the combat preview; the +1 Movement in Olmec territory (at turn start, after moving in and out, after borders change and after upgrades); the three dinosaur models (moving, attacking, dying, size next to other units); the map flags; Pack Hunter's +10% appearing and disappearing as Dinosaurs move and die; that Spearmen and Horsemen upgrade into the Triceratops Pikeman and the Rex Rider and get Dinosaur and Cover I or Terror; that the Triceratops Pikeman and the Rex Rider upgrade to the Lancer and the Cavalry, lose Dinosaur (and Terror), keep Cover I and are no longer offered Dinosaur promotions.
- Oregon: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- Oregon -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is excluded from random UAs, because the Settler bonus is Lua.
- Oregon art is in `Mods/Skirmish Mod/Civilization Art/Oregon/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/oregon/` (sources and licenses in `SOURCES.md` there; the emblem, a covered wagon, is drawn by `draw_emblem.py`). The leader screen is Washington's (`Washington_Scene.xml`). Two Steam Workshop mods, credited in `SOURCES.md`, provide the rest: from Oregon State, the Wagon Train's icon, flag silhouette and strategic view icon and Wolfdog's SupplyTrain model (`SupplyTrain.*`, an ox wagon on the Chariot Archer's animations, `ART_DEF_UNIT_OREGON_WAGON_TRAIN`, 2 members in the ChariotElephant formation as in that mod; no era variation, unlike the Caravan); from Oregon by Sir Ocean, DJSHenninger's Fur Trading Post (`FTP*.fxsxml`, `FTP*.gr2`, `iroquese*_cm.dds`; under construction, built and pillaged, `ART_DEF_IMPROVEMENT_OREGON_FRONTIER_POST` in `ArtDefine_Landmarks`, like Scotland's Clan Castle), its icon and strategic view icon. The Frontier Post's build button uses its icon. The flag is built by `tools/civart/oregon/flag.json`.
- Oregon, Manifest Destiny: Settlers have no unit combat type, so the trait tables for unit combats cannot reach them. `UI/InGame/SkirmOregon.lua`, loaded from `InGame.lua`, gives each Settler of an Oregon player `PROMOTION_OREGON_SETTLER` (`MovesChange` 1) in `GameEvents.UnitCreated`, at the start of the owner's turn and when the script loads (for the starting Settler). The road discount is the trait column `ImprovementMaintenanceModifier` (-50): `CvPlayer::init` adds it to `RouteGoldMaintenanceMod`, which `CvTreasury::GetImprovementGoldMaintenance` applies to all route maintenance (DLL source on the snowve branch; the column is in the shipped DLL). The +25% Production for Caravans is the Wagon Train's lower cost (80 / 1.25 = 64), because the Caravan class is replaced anyway.
- Oregon, Wagon Train: the design said "cannot be plundered", which this DLL cannot do. `CvUnit::canPlunderTradeRoute` only checks the attacker (combat unit, not embarked, at war, enemy trade unit on the plot); the only exception, the trait column `SeaTradeRoutesArePlunderImmune` in the snowve source, is for sea routes and is missing in the shipped DLL, and there is no Lua hook for plundering. A trade unit on its route is no longer a unit, so unit columns and promotions do not matter either.
- Oregon, Wagon Train cost: one `Unit_ProductionTraits` row (`TRAIT_OREGON`, 25), which the DLL adds to the production modifier for this unit while the player has the trait (`CvPlayer::getProductionModifier`, source on snowve). Earlier test builds lowered the cost to 64 instead.
- Oregon, Frontier Post: the Gold for adjacent Frontier Posts is a row in `Improvement_AdjacencyYield` (as the Moai's Culture). Not buildable on resources (`BuildableOnResources` false).
- Oregon, still to check in game: the starting Settler's 3 Movement on turn 1 and the Movement of newly trained or bought Settlers; the halved road maintenance; the Frontier Post's yields and adjacency Gold; whether the AI builds Wagon Trains and Frontier Posts; how the SupplyTrain model and the Fur Trading Post look on the map (size, animations, pillaged state).
- R'lyeh: all data rows are added at the end of their tables in `Override/CIV5Units.xml` and marked `<!-- R'lyeh -->`; the texts are at the end of `Override/CIV5Units_Mongol.xml`. The trait is data only (`Trait_ImprovementYieldChanges`), so it stays in the pool of random UAs. The drafter name is "R'lyeh" and is enabled in `StagingRoom.lua`; its short name and patch-notes entry are active. The `CIV_TYPES` line in `SkirmDraftPicks.lua` maps it to the civilization type. No start bias: the Skirmish maps have no coast. The cities use Arabia's art (`ARTSTYLE_MIDDLE_EAST`, `_AFRI`).
- R'lyeh Holy Site: `IMPROVEMENT_RLYEH_HOLY_SITE` (only for R'lyeh, `SpecificCivRequired`) is built by `BUILD_RLYEH_HOLY_SITE`, which Great Prophets (and the Dalai Lama) get next to `BUILD_HOLY_SITE`; `Trait_NoBuildImprovement` (in the shipped DLL, used by Argentina for Farms and Pastures) keeps R'lyeh from building the Holy Site itself. Every row that names `IMPROVEMENT_HOLY_SITE` or `BUILD_HOLY_SITE` (48 rows in 13 tables: yields, tech yields, terrains, resources, features removed, beliefs, Piety and New Deal, the Vatican's and R'lyeh's traits, the Temple of the Nameless City) is copied for it by the script that adds R'lyeh, marked `<!-- R'lyeh: copies of the Holy Site rows ... -->`; a new row for the Holy Site needs a copy too. Its art define `ART_DEF_IMPROVEMENT_RLYEH_HOLY_SITE` shows the big crypt of the Workshop mod Touhou - Evil Spirits by BouncyMischa (`CryptBig.gr2`, its `ART_DEF_IMPROVEMENT_CRYPT_BIG` rows: `CryptBig.fxsxml` built, `CryptBig_PL.fxsxml` pillaged with the Fort's smoke). Its `.fxsxml` files list the Fort's textures; the textures the compressed mesh uses cannot be read from it, so all four `Undead*.dds` textures of that mod's crypts are copied along, and `no_gloss.dds` (16×16, black: no gloss), which the first test build lacked: the crypt showed red and white, the game's look for a missing texture.
- R'lyeh art is in `Mods/Skirmish Mod/Civilization Art/Rlyeh/`, built by `tools/civart/build_civ_art.py` from the sources in `tools/civart/rlyeh/` (sources and licenses in `SOURCES.md` there). The civ symbol, Cthulhu's portrait, the Shoggoth and Blood Shrine icons, the alpha icon, the Dawn of Man and the map image (`Rlyeh_Map.dds`, copied unchanged) come from the Steam Workshop mod Cthulhu Civ by Charles Zhao; the Temple of the Nameless City's icon (a dark temple over misty water) from Supernatural Civilizations by Opusegg; the R'lyeh Holy Site's crypt model from Touhou - Evil Spirits by BouncyMischa. Cthulhu Civ has its own leader scene (a still picture), but the package cannot load leader scenes, so Cthulhu uses Attila's (`Huns_Attila_Scene.xml`); the music is Indonesia's. Cthulhu Civ gave the Shoggoth the WW2 Infantry's model; here it uses a Beholder model from the Workshop mod Fantasy Army - Wandering Monsters by sman1975 (`FAWM_Beholder_02.gr2` with its purple texture, on the base game's Horseman animations), whose map flag (cell 21 of its flag atlas) is `RlyehShoggothFlag_32.dds`. `Rlyeh_Shoggoth.fxsxml` is that mod's `FAWM_Beholder_02.fxsxml` with the effect triggers of `FAWM_Beholder_04` (a religious glow instead of fire breath).
- R'lyeh, Blood Shrine: `Building_YieldChangesPerPop` has no cap, so `UI/InGame/SkirmRlyeh.lua` (loaded from `InGame.lua`) gives every city with a Blood Shrine, whoever owns it, min(2, Citizens / 3) copies of the hidden `BUILDING_RLYEH_BLOOD_SHRINE_SCIENCE` (+1 Science each) and none to other cities. Updated in `SetPopulation`, `CityConstructed` and `CitySoldBuilding` (for the Blood Shrine), `CityCaptureComplete` (the copies are `NeverCapture`, the Blood Shrine may survive) and at the start of each turn of every player. As building yields the copies count before the city's Science modifiers.
- R'lyeh, Eldritch Terror: `NearbyEnemyCombatMod` -10 with `NearbyEnemyCombatRange` 1 needs `GiveDomain` (`DOMAIN_LAND`): `CvUnit::GetReverseGreatGeneralModifier` (DLL source on the snowve branch; Haka War Dance and Terror have it too) only applies it to enemies of that domain, and returns the first such unit it finds, so several of these effects do not add up. The original mod's promotion had no `GiveDomain` and would have done nothing here.
- R'lyeh, Amorphous: the bonus is `UnitPromotions_UnitCombatMods` (+25 against `UNITCOMBAT_MELEE`, `_GUN`, `_PARADROPPER`, `_MOUNTED`, `_MOUNTED_RANGED`; counts when attacking and defending). `SkirmRlyeh.lua` returns false in `GameEvents.CanHavePromotion` for Cover I and II on units with `PROMOTION_RLYEH_AMORPHOUS`. Cover a unit brings along is taken away with one level back per promotion (`SetLevel`, then `SetPromotionReady` as `CvUnit::testPromotionReady` does), so it can choose again: `CvUnit::DoUpgrade` fires `UnitUpgraded` before `convert` copies the promotions and then kills the old unit (DLL source on the snowve branch), so this runs in the old unit's `UnitPrekill` for the units on its plot; goody hut upgrades convert before `UnitUpgraded`, which is handled too; and the start of each turn checks all units of the player. Only other civs' unique units get Cover for free, so every Cover of an R'lyeh unit was bought with a level.
- R'lyeh, Shoggoth builds: `BUILD_REPAIR` is left out on purpose. It repairs any pillaged improvement, and this DLL has no Lua hook to limit a build to some improvements (no `PlayerCanBuild`), while `CvPlot::canBuild` does not allow the same improvement to be built again on a pillaged one. A Road can be built over a pillaged Road (an existing route only blocks a new one while it is not pillaged), so the Shoggoth repairs Roads that way; over a pillaged Railroad it would lay a Road.
- R'lyeh, design changes from Cthulhu Civ: the Shoggoth replaced the Infantry there (with the Worker's abilities, March and heal on kill); its trait added a third of the Faith per turn to the capital's Science and doubled Holy Site yields; the Blood Shrine gave +3 Faith, +1 Faith per 4 Citizens and +1 Food from sea tiles. The Science from Faith was dropped as too strong, the sea food because the Skirmish maps have no coast.
- R'lyeh, still to check in game: the Blood Shrine's Science as the city grows (also after building or buying it, selling it and losing the city); the Holy Site yields with and without the Temple of the Nameless City; that R'lyeh's Great Prophets show only the R'lyeh Holy Site, how the crypt looks (textures, size, pillaged smoke) and that beliefs such as Piety's finisher show on it; the Arabian city look; the Shoggoth's four build actions, its +25% and the -10% on adjacent enemies in the combat preview, that Cover is missing from its promotion choice and that an upgraded Swordsman with Cover can choose new promotions (also with a promotion still pending), and how the Beholder model looks and moves (size, floating height, attacks, death) and its map flag.
- Players are matched by name (trimmed, A–Z case-insensitive), so a renamed player shows as unrated.
- Lobby code: `UI/StagingRoom/SkirmEloLobby.lua` (panel and team suggestion), hooked into `StagingRoom.lua` and `StagingRoom.xml`. Suggest teams only posts a chat line: the earlier Balance teams set other human players' teams from the host with `PreGame.SetTeam`, which vanilla never does (each player sets their own team, the host only AI slots), and is suspected of causing crashes (not confirmed). The panel sits to the right of the main window, mirroring the Lobby Tier and Drafter panels. It was first built on the branch `skirm-elo`. `tools/` is not part of the mod package.
