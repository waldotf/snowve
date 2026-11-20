// Defines.h

#pragma once

#ifndef DEFINES_LIST
#define DEFINES_LIST

// Switches for features that may be turned off. Everything else that used to be switched here
// (AUI_, NQ_, NQM_, SNOWVE_ and the rest) was always on or always off, so tests/unifdef.py
// resolved those #ifdefs in the source: the code that was on is now plain code, the code that
// was off is gone. The history of that code is in git before the cleanup commits.

/// Reports native crashes and multiplayer resync events to Sentry over plain HTTPS (CvSentry.cpp).
/// See docs/sentry-monitoring.md for the DSN, the PDB symbol-upload step, and why this doesn't link
/// sentry-native.
#define SNOWVE_SENTRY_MONITORING
/// Skips the Lua GameEvents nothing in this mod listens to on hot paths: CanHavePromotion, CanHaveUpgrade,
/// CanHaveAnyUpgrade, UnitUpgraded and CannotParadropFrom. Every GameEvent call releases the game core
/// lock, listeners or not, so each one let the UI thread run in the middle of an upgrade -- and the UI
/// runs the promotion check per promotion, per unit, on every unit list refresh. With no listeners the
/// call does nothing else, so skipping it changes no behaviour. tests/check_skipped_hooks.py fails if a
/// script starts listening to one of these; drop that hook's guard before adding the listener.
/// Also gates the run-time table of unlistened GameEvents in Lua/CvLuaSupport.cpp (s_aszUnlistenedLuaHooks),
/// which LuaSupport::Call* answer with "no listeners" without releasing the lock.
#define SNOWVE_SKIP_UNLISTENED_LUA_HOOKS

// GlobalDefines (GD) wrappers
#define GD_INT_DECL(name)       int m_i##name
#define GD_INT_DEF(name)        inline int get##name() { return m_i##name; }
#define GD_INT_INIT(name, def)  m_i##name(def)
#define GD_INT_CACHE(name)      m_i##name = getDefineINT(#name)
#define GD_INT_GET(name)        GC.get##name()

// Changelog: fixes and features folded into the code, in their old flag's name, with what each does.
// NQM_GUID: New GUID for NQMod
// NQM_MINIDUMPS: Enables Minidump Generation (originally for Civ4 by terkhen, ported to Civ5 by ls612)
// AUI_PLAYER_FIX_JONS_CULTURE_IS_T100: Fixes the discrepancy where culture is not stored and calculated with hundredths in mind, which greatly messes up modifiers applied to it
// AUI_PLAYER_RECEIVE_GOODY_PLOT_MESSAGE_FOR_YIELD: If the player receives a yield from a goody hut, floating text appears above the plot indicating the number and type of yields received
// AUI_UNIT_MOVEMENT_FIX_BAD_VIKING_DISEMBARK_PREVIEW: Disables the check for whether a unit is currently embarked for triggering Denmark's UA, so the pathfinder can use it properly
// AUI_ASTAR_FIX_RADAR: Fixes radar (Delnar: first bit was covered by GJS, remaining bits are now also covered)
// AUI_UNIT_FIX_RADAR: Fixes rarer cases of radar
// AUI_UNIT_MOVEMENT_FIX_RADAR_ZOC: Fixes cases of indirect radaring via ZOC.
// AUI_UNIT_MOVEMENT_IROQUOIS_ROAD_TRANSITION_FIX: Fixes Iroquois' UA so friendly forest tiles will now connect with road tiles!
// AUI_CITY_FIX_DO_CREATE_PUPPET_FREE_COURTHOUSES_KEPT: Free courthouses are no longer removed when puppeting a city
// AUI_GAME_FIX_MULTIPLAYER_BARBARIANS_SPAWN_AFTER_MOVING: Fixes the fact that in simultaneous turns multiplayer, barbarians can spawn and then move units in the same turn.
// AUI_TECH_FIX_PLAYER_BASED_RESEARCH_COST_ONLY_AESTHETIC: Fixed the fact that some player-based modifiers to research costs are all only aesthetic, i.e. their only effect before would be to increase the number the UI displays for tech cost (they didn't actually modify tech cost)
// AUI_CITY_FIX_UPDATE_RAILROAD_CONNECTION_ALLOW_REMOVAL: Fixed the bug where the production bonus from having a railroad connecting a city to the capital is not removed if the railroad connection is broken (credits to Wr4ith pointing this out after having researched the "weirdness" behind harbors, railroads, and the railroad bonus)
// AUI_PLOT_FIX_PILLAGED_PLOT_ON_NEW_IMPROVEMENT: Fixes the bug where building a new improvement on a tile with a pillaged improvement keeps the tile marked as pillaged
// AUI_PLAYER_FIX_NO_RESEARCH_OVERFLOW_DOUBLE_DIP: Research overflow will no longer double-dip with research modifiers (once for the tech that generated it, once for the tech for which it is used). This also stops overflow from multiplying in ways that are exploitable and needed a band-aid fix from Firaxis.
// NQM_TEAM_TRADE_ROUTES_CANCELLED_NOT_DESTROYED_FOR_WAR_DEFENDER_ON_DOW: When war is manually declared by a player against another (i.e. not through a defensive pact), if the defender has any trade routes to the attacker, those trade routes get cancelled instead of destroyed. This applies to both sides of a Defensive Pact DoW.
// AUI_UNIT_FIX_NO_DOUBLE_SPEED_MODIFIER_FOR_TOURISM_BLAST: Fixes the fact that game speed modifiers are applied twice to units that can blast tourism, i.e. Great Musicians; also fixes other, more rare bugs related to tourism blast strength (credits to FilthyRobot for finding the bug)
// AUI_PLAYER_FIX_ACQUIRE_CITY_NO_CITY_LOSSES_ON_RECAPTURE: Recapturing a city originally owned by a player on the same team will properly no longer cause population losses or razed buildings
// AUI_TECH_TOGGLEABLE_ALREADY_KNOWN_TECH_COST_DISCOUNT: The discount to tech cost awarded for other teams already owning a specific tech can now be toggled via an in-game option
// AUI_ESPIONAGE_FIX_RESTORE_ENEMY_SPY_COUP_MALUS: Restores the malus to coup chance if an enemy spy from the CS ally is present in the CS
// AUI_PLAYER_FIX_RECEIVE_GOODY_MESSAGE: Goody hut messages now properly appear for all yields, even if there's no popup
// AUI_CITY_CITIZENS_COUNTERBLOCKADE: If a friendly unit is closer to a blockaded tile than the closest enemy unit, then a tile becomes unblockaded.
// AUI_GAME_RELATIVE_TURN_TIMERS: New option that allows custom turn timer settings to multiply/divide the default turn times by a certain amount instead of forcing turn times to be the custom amount
// NQM_AI_GIMP_NO_RELIGION_SPREAD: AI players will no longer spread their religion to other human players' cities
// NQM_AI_GIMP_NO_WORLD_WONDERS: AI players will no longer attempt to build any world wonders or world projects
// NQM_AI_GIMP_ALWAYS_WHITE_PEACE: AI players will always accept white peace offered by human players (this is a lot easier to implement than banning DoWs outright, which would mess with everything that relies on operations and sneak attacks)
// NQM_AI_GIMP_NO_BUILDING_SETTLERS: AI players will not build units that can settle. Also disables "expansion" economic strategies
// NQM_OPTIONAL_SCORING_TWEAKS: Altered score calculations as an option toggleable in-game
// NQM_GAME_RANDOMIZE_TURN_ACTIVATION_ORDER_IN_SIMULTANEOUS: Randomizes the order in which player turns activate in simultaneous mode. E.g. this makes it so that the host no longer wins wonder races against all other players if they finish a wonder the same turn as another player.
// NQ_ALWAYS_SEE_BARB_CAMPS: Always show barb camps to all players instead of locking it to a policy
// NQ_ALLOW_BUILDING_HILL_YIELD_CHANGES: Allow hill terrain changes based on buildings (Swedish UB: Falu Gruva)
// NQ_NO_FAITH_PURCHASING_SCIENTISTS: Can no longer purchase Great Scientists with Faith
// NQ_ALLOW_EXTRA_RELIGIONS: Game Option: Extra Religions (allows any number of religions up to max players or 8, whichever is lower)
// NQM_YIELD_MIN_CITY_ON_HILLS_ADJUST: Adds a new field for minimum city yield that adjust said yield when the city is on hills (currently -1)
// NQ_SCIENCE_PER_GREAT_PERSON_BORN: Sweden UA now gives flat science in the empire when a great person is born
// NQ_SPOILS_OF_WAR: Spoils of War - old Assyria UA now applies to all players by default
// NQ_GREAT_WORK_ON_UNIQUE_CONQUEST: Treasures of Nineveh now gives a free Great Work the first time each city is conquered
// NQ_NO_GG_POINTS_FROM_CS_OR_BARBS: City States and Barbarian units no longer give any Great General points
// NQ_FIX_FASTER_ALONG_RIVER: FasterAlongRiver now requires the plot you are coming from to be a river plot as well
// NQ_HEAVY_CHARGE_DOWNHILL: Add HeavyChargeDownhill promotion for Carthage Elephant
// NQ_ART_OF_WAR_PROMOTION: China's new UA gives bonus movement when turn starts on or adjacent to great general
// NQ_NO_UNIQUE_LUX_REQUESTS: Civ-specific luxuries (Indonesia) disallowed from being required for City State quests an WLtKD requests
// NQ_LAKE_BELIEF_BONUSES: Allow lake feature yield boosts from religion - this is a huge cheat so I don't have to code a whole new table for "fake features" which
//     is what lakes are categorized under. In NQMod, ice has no belief bonuses, and so I'm overriding FEATURE_ICE to be used for lakes instead.
// NQ_BELIEF_EXTRA_MISSIONARY_SPREADS: extra missionary spreads from religious belief
// NQ_ALLOW_RELIGION_ONE_SHOTS: allow religion one-shots (like deus vult, religious settlements, dharma)
// NQ_FREE_SETTLERS_FROM_BELIEF: allow free settlers from beliefs
// NQ_PLOT_COST_FROM_BELIEF_IS_UNIQUE: plot culture cost modifier from beliefs now only impacts religioun founder's cities
// NQ_DEUS_VULT: free units from belief of Deus Vult
// NQ_GOLDEN_AGE_TURNS_FROM_BELIEF: allow golden ages from beliefs
// NQ_FIX_MISSIONARY_COST_MODIFIER_BELIEF: missionary cost reduction now only affects founder of religion and no longer applies to inquisitors
// NQ_FAITH_COST_ROUNDS_TO_NEAREST_5: faith costs now rounded to 5 instead of 10
// NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF: extra trade routes from beliefs
// NQ_FAITH_PER_FOREIGN_TRADE_ROUTE: faith per foreign trade route
// NQ_SPREAD_MODIFIER_OWNED_CITIES: religious pressure modifier to your cities vs cities that aren't yours
// NQ_FAITH_PER_CITY_STATE_THIS_RELIGION: faith per turn for city states that follow this religion
// NQ_CHEAT_SACRED_SITES_AFFECTS_GOLD: cheating so that sacred sites applies both tourism and gold
// NQ_FIX_ADD_TOURISM_GAME_SPEED_MOD: fix tourism from futurism so it scales at different game speeds
// NQ_GOLDEN_AGE_OVERHAUL: golden age points accrue even while in golden ages
// NQ_SHOW_BASE_INFLUENCE_WHILE_AT_WAR_IN_CS_TOOLTIP: show base influence you would have at peace in tooltip while at war with city states
// NQ_WORLDS_FAIR_GAME_SPEED_SCALING: world's fair # of turns scales with game speed now
// NQ_LOCAL_POPULATION_CHANGE_FROM_BUILDING: one shot local population change when a building is constructed
// NQ_ADD_REFORMATION_LUA_HOOK: Lua hook for game event when reformation belief is added
// NQ_FOOD_FROM_CHOPS: Food bonus for removing features
// NQ_UNIT_TURN_ENDS_ON_FINAL_ATTACK: Unit turn ends on final attack even with multiple attacks per turn
// NQ_FIX_MOVES_THAT_CONSUME_ALL_MOVEMENT: units that cross rivers always lose all movement unless amphibious (broken by 3/2 movement remaining bug)
// NQ_NEVER_PUSH_OUT_OF_MINORS_ON_PEACE: clearing barbarian camps gives influence to all nearby city states
// NQ_SPAWN_PROPHETS_REMOVE_ONLY_REQUIRED_FAITH: spawning prohets now reduces faith by the amount required instead of all faith
// NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS: flat faith whenever a citizen is born from beliefs
// NQ_UNIT_FINAL_PRODUCTION_COST_MODIFIER: % modifier to final unit production cost total (useful for settlers which have variable costs depending on start era)
// NQ_BUILDING_DEFENSE_FROM_CITIZENS: defense from Citizens as a stat for buildings
// NQ_CHEAT_FIRST_ROYAL_LIBRARY_COMES_WITH_GREAT_WORK: free great work in this building if built in capital
// NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT: trait that makes long term city state allies refuse bribes
// NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT: trait attribute that make specific unit types immune to plunder mission
// NQ_ROUND_BUILD_TIMES_DOWN: make build times round down to lowest 10 so that Quick Speed doesn't have built times of 201 or 402
// NQ_GOLDEN_PILGRIMAGE: HACK: Golden Pilgrimage Trait (new civ Mali) needs to give +1 Faith to tiles that make at least 1 Gold during a golden age
// NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS: allow gifting faith to minors via beliefs
// NQ_MINOR_FRIENDSHIP_GAIN_BULLY_GOLD_SUCCESS_FROM_POLICIES: influence gain on gold tribute from policies
// NQ_COUP_CHANCE_MODIFIER_FROM_POLICIES: flat coup chance modifier
// NQ_GOLDEN_AGE_FOREIGN_ATTACK_BONUS: attack bonus in foreign lands during golden ages
// NQ_WAR_HERO: with this policy, gain a free great artist whenever a great general is born (very ugly cheat code)
// NQ_ALLOW_PUPPET_PURCHASING_FROM_POLICIES: allows purchasing of units in puppet cities from policies
// NQ_COMBAT_STRENGTH_NEAR_FRIENDLY_MINOR: bonus strength when near friendly city states or city states conquered by another civ
// NQ_TRADE_MISSION_INFLUENCE_MODIFIER_FROM_POLICIES: trade mission influence modifier from policies
// NQ_SCIENCE_PER_GREAT_PERSON_BORN_FROM_POLICIES: science per great person born from policies
// NQ_INFLUENCE_BOOST_PER_GREAT_PERSON_BORN_FROM_POLICIES: influence with all known city states per great person born from policies
// NQ_GOLD_TO_SCIENCE_FROM_POLICIES: gold to science conversion ratio at empire level from policies
// NQ_TOURISM_FROM_TRADE_MISSIONS_FROM_POLICIES: tourism with all known civs on trade missions from policies
// NQ_HAPPINESS_FROM_GREAT_IMPROVEMENTS_FROM_POLICIES: happiness from great person tile improvements from policies
// NQ_POLICY_TOGGLE_NO_MINOR_DOW_IF_FRIENDS: prevent friendly minors declaring war on you in support of their ally, policy toggle
// NQ_TOURISM_PER_CITY: tourism per city from policies
// NQ_EXTRA_SPIES_FROM_POLICIES: extra spies from policies
// NQ_INTERNAL_TRADE_ROUTE_PRODUCTION_YIELD_CHANGE_FROM_POLICIES: production from internal trade routes from policies
// NQ_DIABLE_RESISTANCE_TIME_VIA_POLICIES: disables resistance time via policies
// NQ_IDEOLOGY_PRESSURE_UNHAPPINESS_MODIFIER_FROM_POLICIES: unhappiness modifier for ideology pressure from policies
// NQ_RAIL_CONNECTION_HAPPINESS_FROM_POLICIES: happineses from railway connections
// NQ_RAIL_CONNECTION_PRODUCTION_MODIFIER_FROM_POLICIES: bonus production modifier from railway connections
// NQ_PATRIOTIC_WAR: policy toggle, when true makes each military land unit trained result in 2 units instead of 1
// NQ_COMBAT_BONUS_VS_SMALLER_CIV_FROM_POLICIES: combat bonus vs smaller civ from policies
// NQ_PRODUCTION_TO_GREAT_MUSICIANS_MODIFIER_FROM_POLICIES: percent of production converted into bonus % for great musician points
// NQ_GAME_OPTION_DISABLE_RECKLESS_EXPANDER: remove the diplomatic penalty for expanding like crazy
// NQ_ALWAYS_SHOW_POP_GROWTH_NOTIFICATION: notifications of city growth occur at all pop levels (not just less than 5)
// NQ_TRIBUTE_EASIER_WITH_LOCAL_POWER: tributing now relies more on local military power rather than global
// NQ_PEACE_BLOCKED_IF_INFLUENCE_TOO_LOW: city states will no longer declare peace if influence is less than -50
// NQ_WLTKD_SCALES_BY_GAME_SPEED: We Love The King Day now scales based on game speed
// NQ_WLTKD_RESOURCE_DEMAND_EXPIRES: We Love The King Day resource requested changes if it takes too long to fulfill
// NQ_WLTKD_SEED_SCALES_WITH_GAME_SPEED: We Love The King Day initial seed now scales with game speed
// NQ_TRADE_ROUTE_DURATION_SCALES_WITH_GAME_SPEED: Trade Route duration now scales with game speed
// NQ_DISABLE_WLTKD_SEED_RANDOM_EXTRA_TURNS: Remove random extra turns from seed of WTLKD resource demand
// NQ_ADJACENT_MOD_REQUIRES_SAME_COMBAT_TYPE: Adjacent Mod (PROMOTION_ADJACENT_BONUS) now requires same combat type
// NQ_PATRONAGE_GREAT_PEOPLE_FIX: Fix great people from patronage bo either merchant, engineer, scientist, writer, artist, general
// NQ_AI_NO_VOTE: GAME OPTION: AI's can't vote in the World Congress
// NQ_AI_HANDICAP_START: GAME OPTION: AI's don't start with more units and techs than the players.
// NQ_AI_GIMP_NO_MINOR_SPREAD: GAME OPTIONS: AI CANNOT Spread minor (city-state
// CAN_PARADROP_HALF_TIMER: from ImmoS
// CAN_SET_INTERCEPT_HALF_TIMER
// MOD_RESOURCES_PRODUCTION_COST_MODIFIERS
// WEEVEE_EARTH_MOTHER_NERF
// WEEVEE_WORLD_WONDERS_SAME_TURN
// REMOVE_PARADROP_ANIMATION: Removing paradrop animation for better UI expirience
// REMOVE_GAMEPLAY_UNIT_ACTIVATE_ANIMATION: Removing some civilans animations for better UI expirience
// WLKTD_STARTS_IF_NO_VALID_RESOURCES_TO_DEMAND
// FIX_AIR_STRIKE_WHEN_DECLARING_WAR: Planes will take damage and Guided Missiles will dissapear when war is declaring by Air Strike
// NET_FIX_SINGLE_USE_ABILITY_DUPE: Adds missing sanity checks; prevents unit/resource duping inside laggy game tick
// AUTOSAVE_FIX_PREVENT_TURN_SKIP: Fixes already corrupted saves leading to turn skip in simultaneous mode.
// TURN_TIMER_RESET_BUTTON
// TURN_TIMER_PAUSE_BUTTON
// GAME_UPDATE_TURN_TIMER_ONCE_PER_TURN: Prevent timer mid-turn fluctuations - update it once per turn
// GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING: Player can move only one unit while MP turn is loading
// AUTOSAVE_END_OF_TURN: move autosave to the end of turn
// ALLOW_SAMETURN_BELIEFS
// ENHANCED_GRAPHS
// STRATEGICS_REVEAL: strategics reveal option
// LEKMOD_FREE_BUILDING_FIX: free building yields fix from lekmod, thanks EAP
// SKIRM_OPTIMIZATIONS: some optimizations from skirm mod
// SNOWVE_UI_PATH_TURN_LIMIT: UIPathValid (move/attack range highlights, IsEnemyInMovementRange) stops searching past 3 turns of movement.
//     The old check read the turn count of the plot being added, which is still 0 for plots not yet reached, so it never cut the search off
// SNOWVE_NUKE_CIVILIANS_TAKE_DAMAGE: Civilian units take nuclear damage like military units (dying at 0 HP) instead of dying outright past NUKE_NON_COMBAT_DEATH_THRESHOLD
// SNOWVE_NUKE_UNIT_DAMAGE_NOT_NEGATIVE: Nuclear damage to units in a city never goes below 0 (a Bomb Shelter's -50 used to heal them)
// SNOWVE_NUKE_DESTROYED_CITY_KILLS_UNITS: A city destroyed by a nuclear attack takes every unit on its tile with it
// SNOWVE_DETERMINISTIC_BORDER_GROWTH: Border growth never rolls dice. GetBuyablePlotList returns exactly one plot (lowest influence cost, then lowest gold cost,
//     then a fixed per-plot tiebreak), and GetNextBuyablePlot takes that plot. The city screen highlights every plot in that list,
//     so it now only ever shows the single tile the city will actually claim.
// INGAME_HOTKEY_MANAGER: In-game hotkey manager (ported from Lekmod). Lua rebinds actions in memory through a bit-packed PreGame.SetLeaderKey call
//     and refreshes its GameInfoActions copy with Game.UpdateActions(). Nothing is written to the game database
// SNOWVE_PROMOTION_ENEMY_ROUTE_AURA: Promotions with EnemyRouteAura (Paratroopers) let units on the owner's team use enemy roads on the promoted unit's tile and the six tiles around it
// SNOWVE_LAND_IMPROVEMENTS_ON_STRANDED_RESOURCES: A land resource stranded under a water tile (a map script putting a lake over Silver) can get the land improvement it needs
//     (Mine, Plantation, Camp, Quarry...), built by an embarked worker. Resources that belong on that water terrain (Fish, offshore Oil) are unaffected
// SNOWVE_HOVERING_UNITS_NEVER_EMBARK: Hovering units (Helicopters) never embark. An upgrade no longer passes on embark promotions the new unit's combat type can't get
//     (Anti-Tank Gun or Forest Elephant into Helicopter), and a hovering unit that already has one from an older save loses it and stops being embarked at the start of its turn
// SNOWVE_ALL_TERRAIN_UNITS_END_TURN_ON_WATER: The pathfinder's penalty for a land unit ending its turn on water without embarking no longer applies to units that can move over all terrain,
//     so a Helicopter can move onto water with its last movement point instead of waiting a turn

#endif
