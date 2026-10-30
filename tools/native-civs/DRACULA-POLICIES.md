# Dracula and social-policy follow-up (Unreleased)

VC2008 candidate compiled; focused tests of actual aura/healing code pass
(adjacency, war status, pillaging, non-stacking and missing-HP cap).

Current combat correction: Fortified Church has no Defense bonus or adjacent HP
damage. Unpillaged churches give directly adjacent units at war with their owner
-10% Combat Strength, without stacking across churches. Yields remain unchanged.
Viteaz has no fortified-unit bonus; it heals 15 additional HP when pillaging a
non-route improvement (normally 35 total, capped at missing HP). ZOC immunity
and the healing promotion are retained on upgrade. Live testing remains pending.


Current trait correction: Markets, Workshops and Universities each provide +1 Culture,
+1 Gold and -10% local population Unhappiness. All former pillaging bonuses
(free pillaging movement, tile-based Production/XP and Resistance/Razing) are removed
from the XML promotions, native hooks and legacy Lua. New-game testing is required.


Recovered agreement from the local Dracula conversation of 2026-10-28:
Markets, Universities and Workshops each reduce population Unhappiness in their
own city by 10%, for a combined 30%. Unique replacements and free buildings count;
multiple buildings of one class count once. Fixed city-count Unhappiness is unchanged.
The original source patch was built in Test 7 but was absent from the Native Civs
source and B3.4 data. The original patch is retained as wallachia-unhappiness.patch.
It changes normal, puppet, specialist and occupied population calculations and
the city's UI breakdown, with no new saved player/city fields.

Legalism additionally gives +1 Population to founded cities #2 and #3, excluding
the Capital. Existing eligible cities are granted Population on adoption; cities
founded after adoption receive it when founded. Lost cities do not shift the
bonus to later settlements. Captured cities are not retroactively granted a bonus.
This uses the existing SKIRM_TRADITION founded-city order. Normal one-time policy
adoption is the supported path; removing and regranting Legalism via tools is not
an old-save migration mechanism.

Honor finisher adds +50% Production towards the Armory building class, including
unique replacements. Tradition finisher grants +25% city Growth instead of +20%.
Fortified Church construction explicitly removes Forest, Jungle and Marsh.
The existing clearing technology/time/yield values remain unchanged.

Source reproduction: prepare.mjs calls balance.mjs after the existing native
transforms. balance.mjs applies the original patch and adds the Legalism hooks.
Staging calls balance-data.mjs to pair schema, gameplay values and English text.
The assembled gameplay changes are in .worktrees/release-b3.4; the root checkout
also contains the social-policy XML changes but does not define Wallachia.

Validation: x86 Mod/Win32 DLL compiled and linked with VC2008. Candidate SHA-256:
4b2311aa39510a49ec6a4423565c2f8392e763e780f2b16caff3d1140be0c3d7.
The actual restored city/trait modifier passes all eight building combinations,
unique replacements, duplicate classes, other owners/cities, inactive traits and
clamping. Tests of the actual Legalism hook snippets pass early, late and repeated
adoption, Capital exclusion, city losses, captured cities and later settlements.
Gameplay/localization XML parses without nested Rows; policy values and all three
feature-removal flags were checked (all three remove their feature). Staging transforms are idempotent.
No live-game or multiplayer validation has been performed for this follow-up.
Required game checks: all 0/1/2/3-building combinations, unique/free replacements,
building loss/capture, normal/puppet/occupied/specialist city UI totals; Legalism
before/after founding with losses/capture; Armory and unique replacement build
rates; +25% Growth; Forest/Jungle/Marsh removal.
No release tag, publishing or installation is part of this change.
