# Game Variants

We want to have a game option added to the staging room that would enable "Game Variants". Game Variants change various aspects of the game, either positively or negatively. When variants are enabled we show a notification of the game variants that are being used.

The lobby has a "Game Variants" checkbox with a "number of variants" dropdown beside it (host-only, dropdown hidden until the checkbox is ticked), capped at 3. Picking a number randomly turns that many of the variants below on; picking the same number again rerolls. Whenever at least one variant is enabled, a panel in the bottom-left corner of the lobby screen lists each enabled variant with its description, visible to every player, with a host-only Reroll button that re-picks the same count without changing it.

Variants are managed **only** through that dropdown and Reroll button. The individual variant options are deliberately hidden from the game-options list (there are too many of them to show without swamping it) and cannot be toggled by hand. Unticking "Game Variants" clears every variant. Rerolling is disabled entirely while loading a save game, since the enabled variants are already part of that save.

## Variants

`description` is the player-facing text: it is copied verbatim into the in-game
help string that the lobby panel displays, so keep it phrased for players and
keep the [ICON_*] tags in it. `notes` is for us and is never shown in game.

```yaml
variants:
  - name: "Cultivation"
    description: "Spawn 5 extra Cows on non-resource tiles, in mirrored locations on both sides of the map. Pastures give +1 [ICON_CULTURE] Culture for all players."
    notes: "Cows are placed at 180-degree rotationally mirrored locations (x,y -> W-1-x, H-1-y), 5 pairs so each side gets 5, spaced at least 4 tiles apart and never on an existing resource. Selection is a fixed-order scan rather than random: this runs on every client independently and Lua's RNG is not synchronised, so a random pick would desync the map. Pasture Culture is a DLL hook in CvPlot::calculateYield."
  - name: "Industrial Fatigue"
    description: "Factories require [ICON_RES_COAL] Coal. Coal is improved at double Worker speed."
  - name: "Industrialization"
    description: "Ideologies may be adopted once 3 Factories have been built, instead of waiting to leave the Industrial Era. Factories require [ICON_RES_COAL] Coal."
  - name: "Expansionism"
    description: "Settlers cost 25% less [ICON_PRODUCTION] Production. Workers cost 20% more [ICON_PRODUCTION] Production."
  - name: "Religious Fervor"
    description: "Cities with an established religion gain +1 [ICON_HAPPINESS_1] Happiness."
  - name: "Military Reform"
    description: "Cities gain +2 [ICON_CULTURE] Culture when they produce a unit."
    notes: "Hammer-built units only; gold and faith purchases do not count."
  - name: "The Second Awakening"
    description: "Prophets and Missionaries cost 25% less [ICON_PEACE] Faith."
  - name: "Brain Drain"
    description: "The [ICON_RESEARCH] Science cost penalty per city is doubled, from 1% to 2%."
  - name: "Collective Research"
    description: "The [ICON_RESEARCH] Science cost penalty for number of cities is removed."
  - name: "Disruptive Technology"
    description: "Technologies cost 5% more [ICON_RESEARCH] Science per teammate also researching them."
  - name: "Friendly Neighbours"
    description: "Cities bordering a teammate gain +1 [ICON_CULTURE] Culture."
  - name: "Connectivity"
    description: "Roads are built in 3 turns. Cities gain +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold when connected to another city by trade route."
  - name: "Oil Shortage"
    description: "[ICON_RES_OIL] Oil deposits yield 5 instead of 7."
  - name: "Cultural Center"
    description: "Cities gain +1 [ICON_CULTURE] Culture for every 5 [ICON_CITIZEN] Population."
  - name: "Maritime Traffic"
    description: "Coastal cities gain +2 [ICON_CULTURE] Culture."
  - name: "Caravan Kingdom"
    description: "Cities gain +1 [ICON_CULTURE] Culture and +2 [ICON_GOLD] Gold from an outgoing Caravan trade route. Caravans generate 50% more religious pressure."
    notes: "The religious pressure bonus currently applies to any trade connection, not only land Caravans; the engine does not expose the route domain at that call site."
  - name: "Defective Design"
    description: "Armoured units lose their +50% bonus against land units, and gain +15% [ICON_STRENGTH] Combat Strength instead."
    notes: "Applies to the four armour classes: TANK, WWI_TANK, MODERN_ARMOR and MECH. Keyed on unit class rather than on PROMOTION_ARMOR_VS_LAND, because the Carthaginian Forest Elephant carries that promotion too but is an Ancient-era horseman unique, not a tank, and is deliberately left untouched."
  - name: "Industrial Focus"
    description: "Workshops provide +3 [ICON_PRODUCTION] Production instead of +2."
  - name: "Garrisoned Gates"
    description: "Cities gain +1 [ICON_CULTURE] Culture for every 15 [ICON_STRENGTH] Combat Strength while garrisoned."
  - name: "Ducks Unlimited"
    description: "Aqueducts carry over 50% [ICON_FOOD] Food on growth instead of 40%, but cost as much [ICON_PRODUCTION] Production as a Workshop."
  - name: "Magistry Religiovedeniya"
    description: "No restrictions on piety."
    notes: "A rule agreed between players. Deliberately changes no game mechanics, so nothing in game enforces or reminds you of it."
  - name: "Sprawl"
    description: "Cities may be founded two tiles apart instead of three."
    notes: "A major gameplay shift, as cities are settled primarily in the Ancient and Classical eras. No further effect from the Industrial era on, where the limit is already two. Starting positions are unaffected."
  - name: "Mountains over Mountains"
    description: "Civilian units may cross mountains at normal [ICON_MOVES] Movement cost. Any unit ending its turn on a mountain takes 50 damage."
    notes: "The damage applies to every other unit on a mountain, including those that could already cross them (the Carthaginian Forest Elephant still takes it). The exemption is by hovering promotion, which in this mod is exactly the two UNITCLASS_HELICOPTER_GUNSHIP units. The Airship is DOMAIN_HOVER but has no hovering promotion, so it is not currently exempt."
  - name: "Idealism"
    description: "Each cultural specialist worked in a city gives +10% [ICON_GREAT_PEOPLE] Great Person generation to its own type, and -5% to Scientists, Merchants and Engineers."
    notes: "The city screen tooltip reports the unmodified rate; the mechanic still applies."
  - name: "Air Superiority"
    description: "All planes gain +10% [ICON_STRENGTH] Combat Strength."
    notes: "Applies to every DOMAIN_AIR unit, so it covers uniques automatically. Boosts both air-to-air combat strength and ranged (bombing) strength."
  - name: "Secret Societies"
    description: "Demographics and scores for the other team are hidden until turn 50"
    notes: "With this on, your own team stays visible from turn 1 and every other team is hidden until turn 50; the default turn-10 blackout for everyone applies when it is off. Implemented in UI/Demographics.lua (demographics) and UI/UI/MPList.lua (score). Hidden players also sort as 0 in the score list, so the ordering does not leak the ranking."
  - name: "Conformity"
    description: "Religious beliefs may be chosen even if they have already been picked by another religion."
```
