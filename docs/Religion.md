# Religious Beliefs Documentation
## GIT_SNOWVE Mod - Civilization V

This document provides a comprehensive overview of all religious beliefs available in the GIT_SNOWVE mod. The mod has heavily modified the vanilla religion system, removing many standard beliefs and adding custom ones.

Effects are the in-game belief texts; Faith costs are on Quick speed, as the game shows them. Audited on 2026-10-26 against the game's compiled database built from this repo. Keep this file in sync when a belief changes (see `Claude.md`).

---

## Table of Contents
- [Pantheon Beliefs](#pantheon-beliefs)
- [Follower Beliefs](#follower-beliefs)
- [Founder Beliefs](#founder-beliefs)
- [Enhancer Beliefs](#enhancer-beliefs)
- [Reformation Beliefs](#reformation-beliefs)

---

## Pantheon Beliefs

Pantheon beliefs are the first religious choices available to civilizations and provide early-game bonuses.

### Resource-Based Pantheons

#### **God of the Sea** (BELIEF_GOD_SEA)
- **Effect**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Fish, Whales, Crab, Pearls, Coral, and Atolls

#### **Tears of the Gods** (BELIEF_TEARS_OF_NOOBS)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Perfume, Silk, Dyes, Gems, Amber, Lapis Lazuli and Jade

#### **Goddess of Festivals** (BELIEF_GOD_FESTIVALS)
- **Effect**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Silk, Dyes, Perfume, Incense, Sugar, Wine, Spices, and Tobacco

#### **Goddess of the Fields** (BELIEF_WIND)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> from Tobacco, Wine, Sugar, Spices, Cotton, Incense, Tea and Coffee

#### **Sun God** (BELIEF_SUN_GOD)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Gems, Bananas, Citrus, Olives and Cocoa

#### **Spirit Animals** (BELIEF_SPIRIT_ANIMALS)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith for each Deer, Bison, Sheep, Cow, Ivory, Truffles and Furs

#### **Religious Idols** (BELIEF_FORMAL_LITURGY)
- **Effect**: +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> from Furs, Ivory, Truffles, Obsidian, Copper, Silver, and Gold

#### **Ritual Sacrifice** (BELIEF_RITUAL_SACRIFICE)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Amber, Jade, Lapis Lazuli, Ivory, Furs and Truffles

#### **Earth Mother** (BELIEF_EARTH_MOTHER)
- **Effect**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from improved Mining Resources

#### **Council of Shepherds** (BELIEF_COUNCIL_OF_SHEPHERDS)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Sheep

#### **Sacred Path** (BELIEF_SACRED_PATH)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Jungles and Forests tiles. +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Hardwood.

#### **Spirit Trees** (BELIEF_SACRED_PATHS)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Lumbermills. +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> from Hardwood.

#### **Seafood Rituals** (BELIEF_SEAFOOD)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Fish

### Improvement-Based Pantheons

#### **Goddess of the Hunt** (BELIEF_GODDESS_HUNT)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Camps, and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Granaries

#### **God of the Open Sky** (BELIEF_OPEN_SKY)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Pastures

#### **Oral Tradition** (BELIEF_ORAL_TRADITION)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Plantations

#### **Stone Circles** (BELIEF_STONE_CIRCLES)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Quarries.

#### **Ocean's Bounty** (BELIEF_OCEANS_BOUNTY)
- **Effect**: +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Fishing Boats and Atolls

#### **Work Spirituals** (BELIEF_WORK_SPIRITUALS)
- **Effect**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Plantations

### Terrain-Based Pantheons

#### **Desert Folklore** (BELIEF_DESERT_FOLKLORE)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Desert

#### **Dance of the Aurora** (BELIEF_DANCE_AURORA)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Tundra tiles

#### **Rite of Spring** (BELIEF_SPRING)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Deer and Bison, and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from them once the tile has any improvement (Great Person improvements included). Uses the Snowve table `Belief_ImprovedResourceYieldChanges` (needs the DLL rebuild).

#### **Rain Dancing** (BELIEF_RAIN_DANCING)
- **Effect**: +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Lakes and Oases

### City & Building-Based Pantheons

#### **God-King** (BELIEF_GOD_KING)
- **Effect**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science, <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from the Palace

#### **Ancestor Worship** (BELIEF_ANCESTOR_WORSHIP)
- **Effect**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Monuments, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Granaries.

#### **Altars of Worship** (BELIEF_MONUMENT_GODS)
- **Effect**: +20% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production towards Ancient, Classical, and Medieval Wonders

#### **Goddess of Protection** (BELIEF_PROTECC)
- **Effect**: +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Barracks

#### **Goddess of Love** (BELIEF_GODDESS_LOVE)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from cities with at least 6 Citizens.

#### **Vision Quests** (BELIEF_VISION_QUESTS)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Shrines

#### **Religious Settlements** (BELIEF_RELSET)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from cities and +25% border expansion rate in cities.

#### **God of Craftsmen** (BELIEF_GOD_CRAFTS)
- **Effect**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production in every city with population 2+.

#### **Fertility Rites** (BELIEF_FERTILITY_RITES)
- **Effect**: 5% faster <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Growth Rate. +10 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith whenever a city grows.

### Special Pantheons

#### **Messenger to the Gods** (BELIEF_ALT)
- **Effect**: +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from City Connections

#### **Harvest Festival** (BELIEF_HARVEST)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Wheat and Maize

#### **God of War** (BELIEF_WAR)
- **Effect**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Barracks

#### **Sages and Analects** (BELIEF_ANALECT)
- **Effect**: +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> from Libraries

#### **God of Luck** (BELIEF_GOD_OF_LUCK)
- **Effect**: +3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Salt, Cotton, Tea, Coffee, Copper, Silver, and Gold

---

## Follower Beliefs

Follower beliefs provide bonuses to cities that follow your religion.

### Religious Buildings

These beliefs allow the construction of special <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> faith buildings in cities:

#### **Cathedrals** (BELIEF_CATHEDRALS)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 180
- **Effects**: +5 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness

#### **Mosques** (BELIEF_MOSQUES)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 100
- **Effects**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +4 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith

#### **Pagodas** (BELIEF_PAGODA)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 120
- **Effects**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +10% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food is carried over after a new citizen is born.

#### **Synagogues** (BELIEF_SYNAGOGUES)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 130
- **Effects**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +15% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production when constructing Buildings

#### **Mandirs** (BELIEF_MAN)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 250
- **Effects**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" />, <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" />, <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" />, and +1 of each of those yields from each Luxury Resource

#### **Viharas** (BELIEF_VIHARAS)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 130
- **Effects**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +15% <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, 1 Merchant Slot

#### **Churches** (BELIEF_CHURCH)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 120
- **Effects**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness

#### **Shinsen** (BELIEF_SHINSEN)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 120
- **Effects**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture. +1 Population and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness in the City when purchased.

#### **Jinjas** (BELIEF_JINJAS)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 150
- **Effects**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, 15 Experience

#### **Hofs** (BELIEF_HOF)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 90
- **Effects**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness

#### **Kivas** (BELIEF_KIVA)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 80
- **Effects**: +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture

#### **Stupas** (BELIEF_STUPA)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 130
- **Effects**: +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith

#### **Huaca** (BELIEF_HUACA)
- **<img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith Cost**: 80
- **Effects**: +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold

### Building Enhancement Beliefs

#### **Feed the World** (BELIEF_FEED_WORLD)
- **Effect**: +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Shrines, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +4 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Temples.
- **Note**: Cannot be picked with Choral Music or Religious Center

#### **Choral Music** (BELIEF_CHORAL_MUSIQ)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from shrines; +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Temples.
- **Note**: Cannot be picked with Feed the World or Religious Center

#### **Religious Center** (BELIEF_RELIGIOUS_CENTER)
- **Effect**: Temples provide +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, and +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production.
- **Note**: Cannot be picked with Choral Music or Feed the World

#### **Liturgical Drama** (BELIEF_LITURGICAL_DRAMA)
- **Effect**: +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Amphitheaters and Opera Houses. +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Opera Houses

#### **Sacred Waters** (BELIEF_SACRED_WATERS)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Water Mills and Lighthouses.

### Specialist-Based Beliefs

#### **Servants of God** (BELIEF_SERVANTS)
- **Effect**: +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, and +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> gold in cities working any Specialist

### Special Follower Beliefs

#### **Devout Performers** (BELIEF_DEVOUT_PERFORMERS)
- **Effect**: +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Circuses, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Colosseums and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the Zoos.

#### **Devoted Elite** (BELIEF_DEVOTED_ELITE)
- **Effect**: +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, and 1 Unhappiness in Cities with at least 6 Population

#### **Refined Crafts** (BELIEF_REFINED_CRAFTS)
- **Effect**: +3 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, and +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Mints, Gem Cutters, Breweries, Groceries, Censer Makers and Textile Mills.

#### **Clergy** (BELIEF_CLERGY)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Writer's, Artist's and Musician's Guild

#### **Anointed Defenders** (BELIEF_ANOINTED_DEFENDERS)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Walls. +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Castles.

#### **Creative Disciples** (BELIEF_CREATIVE_DISCIPLES)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Stables. +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness and +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Forges.

#### **Peace Gardens** (BELIEF_PEACE_GARDEN)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, and +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Gardens

#### **Blessed Armaments** (BELIEF_BLESSED_ARM)
- **Effect**: Barracks provide +4 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, and +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness.

#### **Zodiac** (BELIEF_ZODIAC)
- **Effect**: +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Stoneworks, Circuses, Lighthouses, Mints, Gem Cutters, Breweries, Groceries, Censer Makers and Textile Mills.

#### **Fukujin** (BELIEF_FUKUJIN)
- **Effect**: +2 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Caravansaries.
- **Note**: Cannot be picked with Wikala

#### **Wikala** (BELIEF_WFUK2)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Caravansaries.
- **Note**: Cannot be picked with Fukujin

#### **Greed** (BELIEF_GREED)
- **Effect**: +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food from Markets and Banks. +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Banks.

#### **Hawk's Spirit** (BELIEF_HAWKS_SPIRIT)
- **Effect**: +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Aqueducts and Granaries.

---

## Founder Beliefs

Founder beliefs provide benefits to the player who founded the religion, regardless of where it spreads.

### <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith & <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold Generation

#### **Ceremonial Burial** (BELIEF_CEREMONIAL_BURIAL)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness for every 2 Cities following this Religion. +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from the Palace.

#### **Church Property** (BELIEF_CHURCH_PROPERTY)
- **Effect**: +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from each city following this religion. +6 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the Palace.

#### **Tithe** (BELIEF_TITHE)
- **Effect**: +5 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Palace and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold for every 4 followers of this religion

#### **Initiation Rites** (BELIEF_INITIATION_RITES)
- **Effect**: +50 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold (on Quick Speed) when each city first converts to this religion

#### **World Church** (BELIEF_WORLD_CHURCH)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture for every 6 followers of this religion.

#### **Salat** (BELIEF_SALATT)
- **Effect**: +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from the Palace, +4 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Ironworks, and +5 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Grand Temple.

#### **Unity of the Prophets** (BELIEF_UNITY_OF_PROPHETS)
- **Effect**: +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Holy Sites.

#### **Religious Troubadours** (BELIEF_HEATHEN_CONVERSION)
- **Effect**: +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith for every Trade Route sent to Foreign Cities. +1 Trade Route

#### **Underground Sect** (BELIEF_UNDERGROUND_SECT)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> faith in every city. +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith for every city that follows this religion in other civilizations.

---

## Enhancer Beliefs

Enhancer beliefs strengthen your religion's ability to spread and compete with other religions.

#### **Defender of the Faith** (BELIEF_DEFENDER_FAITH)
- **Effect**: +15% Combat Strength in friendly territory

#### **Hajj** (BELIEF_HAJJ)
- **Effect**: +8 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +10 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the Grand Temple

#### **Divine Inspiration** (BELIEF_DIVINE_INSPIRATION_WVE)
- **Effect**: +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from National and World Wonders.

#### **Dharma** (BELIEF_DHARMA)
- **Effect**: +10 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +16 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from the Grand Temple

#### **Christmas** (BELIEF_CHRISTMAS)
- **Effect**: +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from Great Person tile improvements except Citadels and Farmer's Markets

#### **Ramadan** (BELIEF_RAMADAN)
- **Effect**: +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Great Person tile improvements except Citadels and Farmer's Markets

#### **Jizya** (BELIEF_ALAMR)
- **Effect**: +4 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> food from Palace, +5 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from the Ironworks, +5 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the National Epic, +5 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science from the National College, +5 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from the Grand Temple, +5 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold from East India Company

#### **Xian** (BELIEF_XIAN)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Strategic Resources.

#### **Faith Sites** (BELIEF_FAITH_SITES)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture per Follower belief Faith building in a city (up to 2).

#### **Prayer Sites** (BELIEF_PRAYER_SITES)
- **Effect**: +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold and +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture per Follower belief Faith building in a city (up to 2).

#### **Kotel** (BELIEF_KOTEL)
- **Effect**: +3 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from the Palace. +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from National Wonders

#### **Karma** (BELIEF_KARMA)
- **Effect**: +10 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from the Holy City

---

## Reformation Beliefs

Reformation beliefs are unlocked later in the game through the Reformation social policy.

#### **Swords into Plowshares** (BELIEF_SWORD_PLOWSHARES)
- **Effect**: +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +15% <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Growth (excess Food) in cities with 3 or more Citizens

#### **Religious Community** (BELIEF_RELIGIOUS_COMMUNITY)
- **Effect**: 1% <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production per Follower of this religion, to a maximum of 10%, and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production per city at 4 Population.

#### **Jesuit Education** (BELIEF_JESUIT)
- **Effect**: +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Libraries and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith and +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production from Universities.

#### **Apostolic Palace** (BELIEF_APOSTOLIC_PALACE)
- **Effect**: The Grand Temple provides +6 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +6 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +6 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +3 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness. The Ironworks provides +6 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +6 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science, +6 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold.

#### **Houses of Worship** (BELIEF_HOUSES_OF_WORSHIP)
- **Effect**: Use 100 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith to buy Houses of Worship: +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> and +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, with additional effects: Art Hall (1 Artist Slot), Writing Auditorium (+1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production) and Vocal Chamber (+1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness)

#### **City Of God** (BELIEF_CITY_OF_GOD)
- **Effect**: Holy Sites provide +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +2 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +2 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +2 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +2 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold. Grants a free Great Prophet if picked as a Reformation belief, and Prophets are generated 25% faster.

#### **Sacred Sites** (BELIEF_ZACRED_SITES)
- **Effect**: +3 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production, +3 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, and +3 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith in cities with two or more faith purchased buildings.

#### **Kabbalah** (BELIEF_KABBALAH)
- **Effect**: +3 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture and +1 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> in each cities with 3 or more population. Additional +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture for each 4 Population in that city.

#### **Covenant** (BELIEF_COVENANT)
- **Effect**: +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture +2 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith from Luxury Resources. +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture from Cities

#### **Walayah** (BELIEF_WALAYAH)
- **Effect**: +1 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness from Monuments and Shrines.

#### **Ecumenical Patriarchate** (BELIEF_ECUMENICAL_PATRIARCHATE)
- **Effect**: The Grand Temple provides +6 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food, +6 <img alt="Science" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Science.png" width="16" height="16" /> Science, +6 <img alt="Gold" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Gold.png" width="16" height="16" /> Gold, +3 <img alt="Happiness" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Happiness.png" width="16" height="16" /> Happiness. The Ironworks provides +6 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> PRoduction, +6 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +6 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture.

#### **Indulgences** (BELIEF_INDULGENCEZ)
- **Effect**: +1 <img alt="Faith" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Faith.png" width="16" height="16" /> Faith, +1 <img alt="Culture" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Culture.png" width="16" height="16" /> Culture, +1 <img alt="Food" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Food.png" width="16" height="16" /> Food and +1 <img alt="Production" src="https://raw.githubusercontent.com/vegeta1k95/Civ-5-Icons/master/Images/EmojiIcons/Production.png" width="16" height="16" /> Production in cities following this religion at 3 or more population.

*Last updated: 2026-10-26, against the game's compiled database built from this repo.*