// Defines.h


#pragma once

#ifndef DEFINES_LIST
// List of defines that are supposed to be for new additions and can be easily toggled on and off (plus they help with merging)
#define DEFINES_LIST

// New mathematical constants
// Delnar: these could be calculated at compile-time instead of needing defines, but I don't trust the VC compiler
#define M_E			2.71828182845904523536
#define fM_E		2.718281828f		//!< e (float)
#define M_SQRT2		1.41421356237309504880
#define fM_SQRT2	1.414213562f		//!< sqrt(2) (float)
#define M_SQRT3		1.73205080756887729353
#define fM_SQRT3	1.732050808f		//!< sqrt(3) (float)
#define M_LN2		0.693147180559945309417
#define fM_LN2		0.6931471806f		//!< ln(2) (float)
#define M_GLDNRT	1.61803398874989484820
#define fM_GLDNRT	1.618033989f		//!< (1 + sqrt(5))/2 (float), aka The Golden Ratio


/// Units who are delayed dead will not be fetched by functions that get enemy defenders
//#define AUI_PLOT_FIX_ENEMY_DEFENDER_GETTER_DOES_NOT_GET_DELAYED_DEAD

// Technical Improvements
/// New GUID for NQMod
#define NQM_GUID
/// Enables Minidump Generation (originally for Civ4 by terkhen, ported to Civ5 by ls612)
//#define AUI_MINIDUMPS
/// Fixes the discrepancy where culture is not stored and calculated with hundredths in mind, which greatly messes up modifiers applied to it
#define AUI_PLAYER_FIX_JONS_CULTURE_IS_T100
/// If the player receives a yield from a goody hut, floating text appears above the plot indicating the number and type of yields received
#define AUI_PLAYER_RECEIVE_GOODY_PLOT_MESSAGE_FOR_YIELD
/// Disables the check for whether a unit is currently embarked for triggering Denmark's UA, so the pathfinder can use it properly
#define AUI_UNIT_MOVEMENT_FIX_BAD_VIKING_DISEMBARK_PREVIEW
/// Fixes radar (Delnar: first bit was covered by GJS, remaining bits are now also covered) 
#define AUI_ASTAR_FIX_RADAR
/// Fixes rarer cases of radar
#define AUI_UNIT_FIX_RADAR
/// Fixes cases of indirect radaring via ZOC.
#define AUI_UNIT_MOVEMENT_FIX_RADAR_ZOC
/// Fixes Iroquois' UA so friendly forest tiles will now connect with road tiles!
#define AUI_UNIT_MOVEMENT_IROQUOIS_ROAD_TRANSITION_FIX
/// Free courthouses are no longer removed when puppeting a city
#define AUI_CITY_FIX_DO_CREATE_PUPPET_FREE_COURTHOUSES_KEPT
/// Fixes the fact that in simultaneous turns multiplayer, barbarians can spawn and then move units in the same turn.
#define AUI_GAME_FIX_MULTIPLAYER_BARBARIANS_SPAWN_AFTER_MOVING
/// Fixed the fact that some player-based modifiers to research costs are all only aesthetic, i.e. their only effect before would be to increase the number the UI displays for tech cost (they didn't actually modify tech cost)
#define AUI_TECH_FIX_PLAYER_BASED_RESEARCH_COST_ONLY_AESTHETIC
/// Fixed the bug where the production bonus from having a railroad connecting a city to the capital is not removed if the railroad connection is broken (credits to Wr4ith pointing this out after having researched the "weirdness" behind harbors, railroads, and the railroad bonus)
#define AUI_CITY_FIX_UPDATE_RAILROAD_CONNECTION_ALLOW_REMOVAL
/// Fixes the bug where building a new improvement on a tile with a pillaged improvement keeps the tile marked as pillaged
#define AUI_PLOT_FIX_PILLAGED_PLOT_ON_NEW_IMPROVEMENT
/// Research overflow will no longer double-dip with research modifiers (once for the tech that generated it, once for the tech for which it is used). This also stops overflow from multiplying in ways that are exploitable and needed a band-aid fix from Firaxis.
#define AUI_PLAYER_FIX_NO_RESEARCH_OVERFLOW_DOUBLE_DIP
/// When war is manually declared by a player against another (i.e. not through a defensive pact), if the defender has any trade routes to the attacker, those trade routes get cancelled instead of destroyed. This applies to both sides of a Defensive Pact DoW.
#define NQM_TEAM_TRADE_ROUTES_CANCELLED_NOT_DESTROYED_FOR_WAR_DEFENDER_ON_DOW
/// Recapturing a city originally owned by a player on the same team will properly no longer cause population losses or razed buildings
#define AUI_PLAYER_FIX_ACQUIRE_CITY_NO_CITY_LOSSES_ON_RECAPTURE
/// The discount to tech cost awarded for other teams already owning a specific tech can now be toggled via an in-game option
#define AUI_TECH_TOGGLEABLE_ALREADY_KNOWN_TECH_COST_DISCOUNT
/// Restores the malus to coup chance if an enemy spy from the CS ally is present in the CS
#define AUI_ESPIONAGE_FIX_RESTORE_ENEMY_SPY_COUP_MALUS
/// Goody hut messages now properly appear for all yields, even if there's no popup
#define AUI_PLAYER_FIX_RECEIVE_GOODY_MESSAGE
/// If a friendly unit is closer to a blockaded tile than the closest enemy unit, then a tile becomes unblockaded.
#define AUI_CITY_CITIZENS_COUNTERBLOCKADE
/// New option that allows custom turn timer settings to multiply/divide the default turn times by a certain amount instead of forcing turn times to be the custom amount
#define AUI_GAME_RELATIVE_TURN_TIMERS
/// If a friendly unit is closer to a blockaded tile than the closest enemy unit, then a tile becomes unblockaded.
#define AUI_CITY_CITIZENS_COUNTERBLOCKADE
// Altered score calculations as an option toggleable in-game
#define NQM_OPTIONAL_SCORING_TWEAKS
/// Randomizes the order in which player turns activate in simultaneous mode. E.g. this makes it so that the host no longer wins wonder races against all other players if they finish a wonder the same turn as another player.
#define NQM_GAME_RANDOMIZE_TURN_ACTIVATION_ORDER_IN_SIMULTANEOUS



/// Can cache doubles from XML (Delnar: DatabaseUtility actually supports double-type, don't know why Firaxis didn't bother putting this in for good measure)
#define NQM_CACHE_DOUBLE
/// Removes unused functions that simply increase file size of the DLL without providing any benefit
#define NQM_PRUNING
/// Changes the scopes of certain functions to fall in line with other functions of the same type (eg. CvUnit::CanFallBackFromMelee() is public instead of protected)
#define AUI_SCOPE_FIXES
/// Replaces all instances of iterators with postfix incrementors to have prefix incrementors, increasing performance
#define AUI_ITERATOR_POSTFIX_INCREMENT_OPTIMIZATIONS
/// Fast comparison functions (to be used for built-in types like int, float, double, etc.)
#define NQM_FAST_COMP
/// Performance optimizations related to bit twiddling (http://www.graphics.stanford.edu/~seander/bithacks.html)
#define NQM_GAME_CORE_UTILS_OPTIMIZATIONS
/// CvWeightedVector's Top n Choices function now uses unsigned integers for indexes and choice numbers
#define AUI_WEIGHTED_VECTOR_FIX_TOP_CHOICES_USE_UNSIGNED
/// Optimizations and fixes to reduce distance check overhead
#define AUI_FIX_HEX_DISTANCE_INSTEAD_OF_PLOT_DISTANCE
/// Tweaks to make performance logs a bit more consistent and easier to read
#define AUI_PERF_LOGGING_FORMATTING_TWEAKS
/// Slightly increases stopwatch (performance counter) precision by performing the time delta subtraction bit before casting the result as a double
#define AUI_STOPWATCH_SUBTRACT_BEFORE_DELTA_CAST
/// Implements the missing iterator typedefs for BaseVector
#define AUI_FIX_FFASTVECTOR_BASEVECTOR_ITERATOR
/// Functions that called ints for variables used for indexes and choice numbers now call unsigned ints instead
#define AUI_FIX_FFASTVECTOR_USE_UNSIGNED
/// Optimized parts of functions responsible for updating plot vision code
#define AUI_PLOT_VISIBILITY_OPTIMIZATIONS
/// Optimizes loops that iterate over relative coordinates to hexspace
#define AUI_HEXSPACE_DX_LOOPS
/// CvUnit::canMoveOrAttackInto() no longer calls certain expensive calls twice (also improves pathfinder performance)
#define AUI_UNIT_FIX_CAN_MOVE_OR_ATTACK_INTO_NO_DUPLICATE_CALLS
/// CvUnit::canMoveInto() is optimized to not perform redundant checks for attack flag (also improves pathfinder performance)
#define AUI_UNIT_FIX_CAN_MOVE_INTO_OPTIMIZED
/// The object used to store danger values is changed to an array instead of an FFastVector
#define AUI_DANGER_PLOTS_FIX_USE_ARRAY_NOT_FFASTVECTOR
/// When the citizen manager reallocates all citizens, it no longer goes through the costly process of calculating the worst plot multiple times
#define AUI_CITIZENS_FIX_DO_REALLOCATE_CITIZENS_NO_COSTLY_PLOT_REMOVAL
/// If a city is on manual specialist control, reallocate citizens will not remove any specialists before reassigning citizens
#define AUI_CITIZENS_FIX_DO_REALLOCATE_CITIZENS_OBEY_MANUAL_SPECIALIST_CONTROL
/// The function that gets the amount of different trading partners a player has will now use an array instead of a vector to avoid crash possibilities
#define AUI_TRADE_FIX_GET_NUM_DIFFERENT_TRADING_PARTNERS_USES_ARRAY
/// Fixes the fact that the game's Linear Congruential RNG is set to use constants that would require a modulus of 2^31 instead of ones that need 2^32 (I couldn't introduce a modulus step because Civ5's engine really dislikes modifications to the RNG system)
#define AUI_RANDOM_FIX_CONSTANTS_SET_TO_MODULUS_2_POW_32
/// Fixes a possible crash when exiting the game caused by too few items in a FStaticVector
#define AUI_TRADE_FIX_POSSIBLE_DEALLOCATION_CRASH
/// Adds explicit clearing functions to certain destructors to make sure they are executed to avoid memory corruption
#define AUI_EXPLICIT_DESTRUCTION
/// Fixes the fact that an FStaticVector type containing objects with trivial constructors (i.e. they are "Plain Old Data" = POD) is treated as the vector type wouldn't be POD (improves stability and performance)
#define AUI_TRADE_FIX_FSTATICVECTOR_CONTENTS_ARE_POD
/// Eliminates an unneccessary loop and a few more steps from the function that stores a trade route's path into the trade route's data
#define AUI_TRADE_OPTIMIZE_COPY_PATH_INTO_TRADE_CONNECTION
/// Fixes a possible crash that happens when flavors are broadcast
#define AUI_FLAVORMANAGER_FIX_POSSIBLE_CRASH_ON_FLAVOR_BROADCAST
/// When CvCity's constructor is called, component objects of CvCity have their parent pointers set immediately when the components are constructed (improves stability)
#define AUI_CITY_FIX_COMPONENT_CONSTRUCTORS_CONTAIN_POINTERS
/// Visibility update is always triggered when a plot's visibility changes for a player, thus fixing situations like purchasing a plot not updating sight immediately
#define AUI_PLOT_FIX_RESPONSIVE_VISIBILITY_UPDATE
/// Puppet cities and cities with automated production will no longer accidentally trigger the production notification
#define AUI_CITY_FIX_PUPPET_CHOOSE_PRODUCTION_NOTIFICATION
/// Adds a bunch of extra checks to the production notification invalidator so that it gets invalidated properly in more cases (e.g. when the city's owner changes)
#define AUI_NOFITICATIONS_FIX_PRODUCTION_NOTIFICATION_REMOVAL_EXTRA_CHECKS
/// If a unit is dead, it cannot perform any mission (fixes cases where players could cause two missions to fire in multiplayer)
#define AUI_UNIT_MISSION_FIX_NO_MISSION_ON_DEATH
/// Removes the cap of 8 range for unit sight; this was only needed because the for() loops weren't set up properly, resulting in too many unused cycles
#define AUI_PLOT_SEE_FROM_SIGHT_NO_MAXIMUM_SIGHT_RANGE
/// When choosing the top n choices from a weighted vector, choices with weight equal to the last choice are also included
#define AUI_WEIGHTED_VECTOR_FIX_TOP_CHOICES_TIE
/// The allows water walk check is fixed to no longer trigger if water walk improvements are not built adjacent to each other
#define AUI_UNIT_MOVEMENT_FIX_BAD_ALLOWS_WATER_WALK_CHECK
/// Fixes a possible null pointer dereferences in FoundPantheon()
#define AUI_RELIGION_FIX_FOUND_PANTHEON_NULL_POINTER_DEREFERENCE
/// Promotions that grant air combat bonuses are now allowed for units with no ability for air combat if the promotion also grants the ability for air combat
#define AUI_UNIT_FIX_ALLOW_COMBO_AIR_COMBAT_PROMOTIONS
/// Fixes the influence cost calculator function to only enable the reuse pathfinder flag when it wouldn't result in incorrect data
#define AUI_MAP_FIX_CALCULATE_INFLUENCE_DISTANCE_REUSE_PATHFINDER
/// Fixes base heal mod from players not actually increasing base healing
#define AUI_UNIT_FIX_BASE_HEAL_MOD
/// If a plot's feature is ignored when calculating the yield of a tile, this also extends to any yield changes based on the working city
#define AUI_PLOT_FIX_GET_YIELD_WITH_BUILD_IGNORE_FEATURE_EXTENDS_TO_CITY
/// Fixes the poor setup of calculating the potential gains of having an improvement on a plot with a certain road
#define AUI_PLOT_FIX_GET_YIELD_WITH_BUILD_IMPROVEMENT_WITH_ROUTE
/// If the plot's current route is pillaged, the extra yield from the route is no longer factored into the function
#define AUI_PLOT_FIX_IMPROVEMENT_YIELD_CHANGES_CATCH_PILLAGED_ROUTE
/// Fixes the fact that the function to get a great general stacked with the unit does not detect great admirals (for naval units)
#define AUI_UNIT_FIX_GET_STACKED_GREAT_GENERAL_WORKS_WITH_ADMIRAL
/// Fixes badly set up damage modifier checks (eg. Friendly lands modifier got applied twice to melee attackers, Friendly/Enemy territory bonus for ranged units applied based on plot target instead of unit plot)
#define AUI_UNIT_FIX_BAD_BONUS_STACKS
/// Implements the missing getter for the enemy defender based on the unit in question (rather than the player); this is important for hidden nationality units
#define AUI_PLOT_GET_VISIBLE_ENEMY_DEFENDER_TO_UNIT
/// Adds a few more things that are transferred to gifted units (GS beaker count, whether the unit is set up for ranged attacks, how many interceptions the unit has made) and removed some things being applied to gifted units (eg. gifted GP no longer triggers CS quests)
#define AUI_UNIT_FIX_GIFTED_UNITS_ARE_GIFTED_NOT_CLONED
/// Fixes a piece of code related to setting tiles around puppets to be worked by the puppet that not only did not work as intended, but could also have strange side-effects as well.
#define AUI_CITY_FIX_PUPPET_WORKED_PLOT_OVERRIDE
/// Units that are marked for death no longer generate a ZoC (from RushSecond)
#define AUI_UNIT_MOVEMENT_FIX_DELAYED_DEATH_UNITS_GENERATE_ZOC
/// Civilian units won't even start attempting to path to attack a tile. This should hopefully also fix the occasional problem of civilian units not wanting to move to a specific tile
#define AUI_UNIT_MISSION_FIX_CONTINUE_MISSION_CIVILIANS_DONT_ATTEMPT_ATTACK
/// Players are allowed to research if they own a city, they no longer need to found one before researching is unlocked (helps with Germany challenge on maps with CS's)
#define AUI_PLAYERTECH_FIX_CAN_RESEARCH_WITH_NO_FOUNDED_CITY
/// Fixes the fact that game speed modifiers are applied twice to units that can blast tourism, i.e. Great Musicians; also fixes other, more rare bugs related to tourism blast strength (credits to FilthyRobot for finding the bug)
#define AUI_UNIT_FIX_NO_DOUBLE_SPEED_MODIFIER_FOR_TOURISM_BLAST
/// Units with the ability to retreat from melee combat will not do so if they are guarding a civilian unit.
#define AUI_UNIT_FIX_NO_RETREAT_ON_CIVILIAN_GUARD

// GlobalDefines (GD) wrappers
// INT
#define GD_INT_DECL(name)       int m_i##name
#define GD_INT_DEF(name)        inline int get##name() { return m_i##name; }
#define GD_INT_INIT(name, def)  m_i##name(def)
#define GD_INT_CACHE(name)      m_i##name = getDefineINT(#name)
#define GD_INT_GET(name)        GC.get##name()
// FLOAT
#define GD_FLOAT_DECL(name)       float m_f##name
#define GD_FLOAT_DEF(name)        inline float get##name() { return m_f##name; }
#define GD_FLOAT_INIT(name, def)  m_f##name(def)
#define GD_FLOAT_CACHE(name)      m_f##name = getDefineFLOAT(#name)
#define GD_FLOAT_GET(name)        GC.get##name()
// DOUBLE (high precision, but much slower than float)
#ifdef NQM_CACHE_DOUBLE
#define GD_DOUBLE_DECL(name)       double m_d##name
#define GD_DOUBLE_DEF(name)        inline double get##name() { return m_d##name; }
#define GD_DOUBLE_INIT(name, def)  m_d##name(def)
#define GD_DOUBLE_CACHE(name)      m_d##name = getDefineDOUBLE(#name)
#define GD_DOUBLE_GET(name)        GC.get##name()
#endif

// --- NQ Changes ---
// Always show barb camps to all players instead of locking it to a policy
#define NQ_ALWAYS_SEE_BARB_CAMPS
// Allow hill terrain changes based on buildings (Swedish UB: Falu Gruva)
#define NQ_ALLOW_BUILDING_HILL_YIELD_CHANGES
// Can no longer purchase Great Scientists with Faith
#define NQ_NO_FAITH_PURCHASING_SCIENTISTS
// Game Option: Extra Religions (allows any number of religions up to max players or 8, whichever is lower)
#define NQ_ALLOW_EXTRA_RELIGIONS
/// Adds a new field for minimum city yield that adjust said yield when the city is on hills (currently -1)
#define NQM_YIELD_MIN_CITY_ON_HILLS_ADJUST
// Sweden UA now gives flat science in the empire when a great person is born
//#define NQ_SCIENCE_PER_GREAT_PERSON_BORN
// Spoils of War - old Assyria UA now applies to all players by default
#define NQ_SPOILS_OF_WAR
// Treasures of Nineveh now gives a free Great Work the first time each city is conquered
//#define NQ_GREAT_WORK_ON_UNIQUE_CONQUEST
// City States and Barbarian units no longer give any Great General points
#define NQ_NO_GG_POINTS_FROM_CS_OR_BARBS
// FasterAlongRiver now requires the plot you are coming from to be a river plot as well
#define NQ_FIX_FASTER_ALONG_RIVER
// Add HeavyChargeDownhill promotion for Carthage Elephant
#define NQ_HEAVY_CHARGE_DOWNHILL
// China's new UA gives bonus movement when turn starts on or adjacent to great general
#define NQ_ART_OF_WAR_PROMOTION
// Civ-specific luxuries (Indonesia) disallowed from being required for City State quests an WLtKD requests
#define NQ_NO_UNIQUE_LUX_REQUESTS
// Allow lake feature yield boosts from religion - this is a huge cheat so I don't have to code a whole new table for "fake features" which 
// is what lakes are categorized under. In NQMod, ice has no belief bonuses, and so I'm overriding FEATURE_ICE to be used for lakes instead.
//#define NQ_LAKE_BELIEF_BONUSES
// extra missionary spreads from religious belief
#define NQ_BELIEF_EXTRA_MISSIONARY_SPREADS

// allow religion one-shots (like deus vult, religious settlements, dharma)
#define NQ_ALLOW_RELIGION_ONE_SHOTS
// allow free settlers from beliefs
#define NQ_FREE_SETTLERS_FROM_BELIEF
// plot culture cost modifier from beliefs now only impacts religioun founder's cities
#define NQ_PLOT_COST_FROM_BELIEF_IS_UNIQUE
// free units from belief of Deus Vult
#define NQ_DEUS_VULT
// allow golden ages from beliefs
#define NQ_GOLDEN_AGE_TURNS_FROM_BELIEF

// missionary cost reduction now only affects founder of religion and no longer applies to inquisitors
#define NQ_FIX_MISSIONARY_COST_MODIFIER_BELIEF
// faith costs now rounded to 5 instead of 10
#define NQ_FAITH_COST_ROUNDS_TO_NEAREST_5
// extra trade routes from beliefs
#define NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF
// faith per foreign trade route
#define NQ_FAITH_PER_FOREIGN_TRADE_ROUTE
// religious pressure modifier to your cities vs cities that aren't yours
//#define NQ_SPREAD_MODIFIER_OWNED_CITIES
// faith per turn for city states that follow this religion
//#define NQ_FAITH_PER_CITY_STATE_THIS_RELIGION
// cheating so that sacred sites applies both tourism and gold
//#define NQ_CHEAT_SACRED_SITES_AFFECTS_GOLD
// all players can rush spaceship parts with Engineers now
//#define NQ_ALLOW_SS_PART_HURRY_BY_DEFAULT // --- disabled
// fix tourism from futurism so it scales at different game speeds
#define NQ_FIX_ADD_TOURISM_GAME_SPEED_MOD
// golden age points accrue even while in golden ages
#define NQ_GOLDEN_AGE_OVERHAUL
// coup chances now use base influence instead of effective influence (which would be -60 during war)
// Cirra Edit
// #define NQ_COUP_FORMULA_USES_BASE_FRIENDSHIP_NOT_EFFECTIVE_FRIENDSHIP
// show base influence you would have at peace in tooltip while at war with city states
#define NQ_SHOW_BASE_INFLUENCE_WHILE_AT_WAR_IN_CS_TOOLTIP
// disable gifting of great people between major powers
// Cirra Edit
// #define NQ_NO_GIFTING_GREAT_PEOPLE_TO_MAJORS
// world's fair # of turns scales with game speed now
#define NQ_WORLDS_FAIR_GAME_SPEED_SCALING
// one shot local population change when a building is constructed
#define NQ_LOCAL_POPULATION_CHANGE_FROM_BUILDING
// Lua hook for game event when reformation belief is added
//#define NQ_ADD_REFORMATION_LUA_HOOK
// Food bonus for removing features
#define NQ_FOOD_FROM_CHOPS
// Unit turn ends on final attack even with multiple attacks per turn
#define NQ_UNIT_TURN_ENDS_ON_FINAL_ATTACK
// units that cross rivers always lose all movement unless amphibious (broken by 3/2 movement remaining bug)
//#define NQ_FIX_MOVES_THAT_CONSUME_ALL_MOVEMENT
// clearing barbarian camps gives influence to all nearby city states
#define NQ_NEVER_PUSH_OUT_OF_MINORS_ON_PEACE
// spawning prohets now reduces faith by the amount required instead of all faith
#define NQ_SPAWN_PROPHETS_REMOVE_ONLY_REQUIRED_FAITH
// flat faith whenever a citizen is born from beliefs
//#define NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS
// defense from Citizens as a stat for buildings
#define NQ_BUILDING_DEFENSE_FROM_CITIZENS
// free great work in this building if built in capital
//#define NQ_CHEAT_FIRST_ROYAL_LIBRARY_COMES_WITH_GREAT_WORK
// trait that makes long term city state allies refuse bribes
//#define	NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
// trait attribute that make specific unit types immune to plunder mission
//#define NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
// fixing build times (sub-part of Delnar's fixes)
// Cirra Edit
// #define NQ_FIX_BUILD_TIMES_UI
// make build times round down to lowest 10 so that Quick Speed doesn't have built times of 201 or 402
#define NQ_ROUND_BUILD_TIMES_DOWN
// HACK: Golden Pilgrimage Trait (new civ Mali) needs to give +1 Faith to tiles that make at least 1 Gold during a golden age
//#define NQ_GOLDEN_PILGRIMAGE
// allow gifting faith to minors via beliefs
//#define NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS


/// ---- IDEOLOGY OVERHAUL: AUTOCRACY ----
// influence gain on gold tribute from policies
//#define NQ_MINOR_FRIENDSHIP_GAIN_BULLY_GOLD_SUCCESS_FROM_POLICIES
// flat coup chance modifier
//#define NQ_COUP_CHANCE_MODIFIER_FROM_POLICIES
// attack bonus in foreign lands during golden ages
//#define NQ_GOLDEN_AGE_FOREIGN_ATTACK_BONUS
// with this policy, gain a free great artist whenever a great general is born (very ugly cheat code)
//#define NQ_WAR_HERO
// ignore puppets when calculating tech research cost
//#define NQ_IGNORE_PUPPETS_FOR_RESEARCH_COSTS_FROM_POLICIES
// allows purchasing of units in puppet cities from policies
//#define NQ_ALLOW_PUPPET_PURCHASING_FROM_POLICIES
// bonus strength when near friendly city states or city states conquered by another civ
//#define NQ_COMBAT_STRENGTH_NEAR_FRIENDLY_MINOR


/// ---- IDEOLOGY OVERHAUL: FREEDOM ----
// trade mission influence modifier from policies
//#define NQ_TRADE_MISSION_INFLUENCE_MODIFIER_FROM_POLICIES
// science per great person born from policies
//#define NQ_SCIENCE_PER_GREAT_PERSON_BORN_FROM_POLICIES
// influence with all known city states per great person born from policies
//#define NQ_INFLUENCE_BOOST_PER_GREAT_PERSON_BORN_FROM_POLICIES
// gold to science conversion ratio at empire level from policies
//#define NQ_GOLD_TO_SCIENCE_FROM_POLICIES
// tourism with all known civs on trade missions from policies
//#define NQ_TOURISM_FROM_TRADE_MISSIONS_FROM_POLICIES
// happiness from great person tile improvements from policies
//#define NQ_HAPPINESS_FROM_GREAT_IMPROVEMENTS_FROM_POLICIES
// prevent friendly minors declaring war on you in support of their ally, policy toggle
//#define NQ_POLICY_TOGGLE_NO_MINOR_DOW_IF_FRIENDS

/// ---- IDEOLOGY OVERHAUL: ORDER ----
// tourism per city from policies
//#define NQ_TOURISM_PER_CITY
// extra spies from policies
//#define NQ_EXTRA_SPIES_FROM_POLICIES
// production from internal trade routes from policies
//#define NQ_INTERNAL_TRADE_ROUTE_PRODUCTION_YIELD_CHANGE_FROM_POLICIES
// disables resistance time via policies
//#define NQ_DIABLE_RESISTANCE_TIME_VIA_POLICIES
// unhappiness modifier for ideology pressure from policies
//#define NQ_IDEOLOGY_PRESSURE_UNHAPPINESS_MODIFIER_FROM_POLICIES
// happineses from railway connections
//#define NQ_RAIL_CONNECTION_HAPPINESS_FROM_POLICIES
// bonus production modifier from railway connections
//#define NQ_RAIL_CONNECTION_PRODUCTION_MODIFIER_FROM_POLICIES
// policy toggle, when true makes each military land unit trained result in 2 units instead of 1
//#define NQ_PATRIOTIC_WAR
// combat bonus vs smaller civ from policies
//#define NQ_COMBAT_BONUS_VS_SMALLER_CIV_FROM_POLICIES
// percent of production converted into bonus % for great musician points
//#define NQ_PRODUCTION_TO_GREAT_MUSICIANS_MODIFIER_FROM_POLICIES


/// -- MORE OPTIONS FOR v12.3 AND ON ---
// remove the diplomatic penalty for expanding like crazy
//#define NQ_GAME_OPTION_DISABLE_RECKLESS_EXPANDER
// notifications of city growth occur at all pop levels (not just less than 5)
#define NQ_ALWAYS_SHOW_POP_GROWTH_NOTIFICATION
// tributing now relies more on local military power rather than global
#define NQ_TRIBUTE_EASIER_WITH_LOCAL_POWER
// city states will no longer declare peace if influence is less than -50
#define NQ_PEACE_BLOCKED_IF_INFLUENCE_TOO_LOW
// We Love The King Day now scales based on game speed
#define NQ_WLTKD_SCALES_BY_GAME_SPEED
// We Love The King Day resource requested changes if it takes too long to fulfill
#define NQ_WLTKD_RESOURCE_DEMAND_EXPIRES
// We Love The King Day initial seed now scales with game speed
#define NQ_WLTKD_SEED_SCALES_WITH_GAME_SPEED
// Trade Route duration now scales with game speed
#define NQ_TRADE_ROUTE_DURATION_SCALES_WITH_GAME_SPEED
// Remove random extra turns from seed of WTLKD resource demand
#define NQ_DISABLE_WLTKD_SEED_RANDOM_EXTRA_TURNS
// Adjacent Mod (PROMOTION_ADJACENT_BONUS) now requires same combat type
//#define NQ_ADJACENT_MOD_REQUIRES_SAME_COMBAT_TYPE

// Fix great people from patronage bo either merchant, engineer, scientist, writer, artist, general
#define NQ_PATRONAGE_GREAT_PEOPLE_FIX

// GAME OPTION: AI's can't vote in the World Congress
#define NQ_AI_NO_VOTE
// GAME OPTION: AI's don't start with more units and techs than the players.
#define NQ_AI_HANDICAP_START
// GAME OPTIONS: AI CANNOT Spread minor (city-state
//#define NQ_AI_GIMP_NO_MINOR_SPREAD
// GAME OPTION: AI players will no longer spread their religion to human players' cities
#define NQM_AI_GIMP_NO_RELIGION_SPREAD
// GAME OPTION: AI players will no longer attempt to build any world wonders or world projects
#define NQM_AI_GIMP_NO_WORLD_WONDERS
// GAME OPTION: AI players will always accept white peace offered by human players
#define NQM_AI_GIMP_ALWAYS_WHITE_PEACE
// GAME OPTION: AI players will not build units that can settle
#define NQM_AI_GIMP_NO_BUILDING_SETTLERS

// Resource production similar to Marble additions for v28 -- From Community Patch DLL


// from ImmoS
#define CAN_PARADROP_HALF_TIMER
///
#define CAN_SET_INTERCEPT_HALF_TIMER
///
#define MOD_RESOURCES_PRODUCTION_COST_MODIFIERS
///
// #define WEEVEE_AVAILABLE_TO_BUILD_BUILDINGS_ALLOWED_BY_BELIEFS
///
#define WEEVEE_EARTH_MOTHER_NERF
///
#define WEEVEE_WORLD_WONDERS_SAME_TURN
/// Removing paradrop animation for better UI expirience
#define REMOVE_PARADROP_ANIMATION
/// Removing some civilans animations for better UI expirience
#define REMOVE_GAMEPLAY_UNIT_ACTIVATE_ANIMATION
///
#define WLKTD_STARTS_IF_NO_VALID_RESOURCES_TO_DEMAND
/// Planes will take damage and Guided Missiles will dissapear when war is declaring by Air Strike
#define FIX_AIR_STRIKE_WHEN_DECLARING_WAR
/// Adds missing sanity checks; prevents unit/resource duping inside laggy game tick
#define NET_FIX_SINGLE_USE_ABILITY_DUPE
/// Fixes already corrupted saves leading to turn skip in simultaneous mode.
#define AUTOSAVE_FIX_PREVENT_TURN_SKIP
///
#define TURN_TIMER_RESET_BUTTON
///
#define TURN_TIMER_PAUSE_BUTTON
/// The host can speed the turn timer up mid turn (1x .. 16x, back to 1x every turn), from megawac1/snowve b5e0191b
#define TURN_TIMER_SPEED_BUTTON
/// A human's unit order or city ranged attack with 1 second or less on the turn timer adds half a second to the clock
/// (each client its own, no game state), from megawac1/snowve a8f8511a. Needs TURN_TIMER_SPEED_BUTTON and TURN_TIMER_PAUSE_BUTTON.
#define SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
/// A civ's player disconnecting pauses the turn timer (gift unit -200 - p), their return unpauses it (-300 - p) if that
/// pause still stands; from megawac1/snowve 5a178c73. Needs TURN_TIMER_PAUSE_BUTTON.
#define SKIRM_TURN_TIMER_DISCONNECT_PAUSE
/// Replay graph "Time with Turn Ended": seconds each human civ's turn sat ended while another human still played,
/// a running total, network games only; measured per machine, not saved beyond the graph. From megawac1/snowve 6bdb508c.
#define SKIRM_REPLAY_TURN_ENDED_TIME
/// Prevent timer mid-turn fluctuations - update it once per turn
#define GAME_UPDATE_TURN_TIMER_ONCE_PER_TURN
/// Player can move only one unit while MP turn is loading
#define GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
/// move autosave to the end of turn
#define AUTOSAVE_END_OF_TURN
///
#define ALLOW_SAMETURN_BELIEFS
///
#define ENHANCED_GRAPHS







// Skirm stuff
#define SKIRM
#ifdef SKIRM
// // New game option which randomly selects a policy tree to block for all players on game start.
//#define SKIRM_POLICYUNPICKABLE
// Policies.GrantTech (TechType): team receives that tech on policy adoption if not already researched.
//#define SKIRM_POLICY_TECH
// Governors
//#define SKIRM_GOVERNORS
// Changes to World Congress
//#define SKIRM_CONGRESS
/// THE MONOLITH!!
//#define SKIRM_MONOLITH
// /// Policies.EnhancedPantheons + Beliefs.IsEnhanced: policy unlocks a second pantheon pick from the enhanced belief pool; undef to compile out.
//#define SKIRM_POLICY_ENHANCED_PANTHEONS
// New policy variable that gives all units of an empire a promotion for as long as that empire has 1 non-puppeted city.
//#define SKIRM_OCCPROMOTION // idk why the fuck this isn't working
// Allows for teammates to control allied cities and units
//#define SKIRM_CONTROLCHANGES ~~ NOT DONE
/// Pillaged roads/railroads repair in one worker turn (BUILD_REPAIR on a pillaged route).
//#define SKIRM_ROAD_REPAIR
// Merchant mission: free gold-upgrade one stacked friendly unit per charge (SKIRM_MERCHANT_UPGRADE_CHARGES)
// RuinUpgrade: customs house blocked after first charge; expended at 0 charges
// GoldUpgrade: grants gold from upgrade production difference; not expended at 0 charges; may build after using charges
#define SKIRM_MERCHANTUPGRADE
#define SKIRM_MERCHANT_UPGRADE_CHARGES 3
/// Block setEndTurn(false) / turn-unready while read-only UI (e.g. demographics) is open; Lua calls SetBlockEndTurnUnend on the local player.
#define SKIRM_NOUNEND

//General cleaning ~~ SUPPOSED TO BE OFF~~
//#define CLEANING_TRASH
// New table that allows for a building table that find the resource of a city and replaces them with a given value.
#define SKIRM_RESOURCEREPLACE
/// Strategic resource trade caps use getNumResourceAvailable(true) so CS-gifted/imported copies match the resource panel; undef to restore vanilla (owned-only) trade limits.
//#define SKIRM_STRATEGIC_TRADE_INCLUDES_GIFTED
// New trait variable that expands a player's borders when they gain a population.
#define SKIRM_GROWTHEXPANSION
/// Trait boolean SpreadFoundedReligionFully: fully adopt the player's founded religion in all owned cities when religion is first founded; undef SKIRM_AKSUM to compile out.
#define SKIRM_AKSUM
// New trait variable that stops food loss
#define SKIRM_NOFOODLOSS //Sus... ish
// New unit promotion bool that enables a mission where units may consume workers to heal 25hp
#define SKIRM_WORKEREAT // So sus Jesus Christ oh lord
// New unit promotion int that gives extra movement to units who start their turn along a river.
#define SKIRM_RIVERMOVE // Very Sus
// New belief variable that provides city combat strength
#define SKIRM_BELIEFSTRENGTH // not so sus, actually
// from Lek
#define LEKMOD_FAITH_PURCHASE_NO_RELIGION
#define LEK_UNIQUE_FAITH_UNIT_FIX
#define LEKMOD_ADJACENT_IMPROVEMENT_YIELD
#define LEKMOD_GEORGIA
#define LEKMOD_CITY_YIELDS_TRAITS
#define LEKMOD_TRACK_CITY_SETTLER_UNITTYPE
#define LEKMOD_BUILDING_LAKE_REQ
// Non-capital cities founded with the trait's YieldSettleUnit: max that receive Trait_CityEraYieldChange at once (earlier getGameTurnFounded() first, then lower City ID; 0 = unlimited)
#ifndef LEKMOD_YIELD_SETTLE_UNIT_NON_CAP_MAX
#define LEKMOD_YIELD_SETTLE_UNIT_NON_CAP_MAX 1
#endif
// New trait variable to delete a promotion after a set number of turns
#define SKIRM_PROMOREMOVE // I am the king of sus. I must embrace it. This is my magnum opus.
/// Promotion int DeathSplashDamage: on kill, deal that much HP damage (same units as changeDamage) to enemy units on the death tile and adjacent tiles.
#define SKIRM_PROMO_DEATH
/// Promotion int CombatBonusPerLevel: +that % combat strength per unit level (getLevel) for melee and ranged; undef SKIRM_PROMO_COMBAT_PER_LEVEL to compile out.
#define SKIRM_PROMO_COMBAT_PER_LEVEL
// New trait variable to give extra fortification modifier
#define SKIRM_FORTIFICATION
//Trying stuff recommended by AI
#define SKIRM_OPTIMIZATIONS
/// MP desync mitigation + turn-boundary hardening: deterministic same-type swap target, fail-closed net responses, MP city production never uses async RNG, null/bounds guards for city UI and city net messages — uncomment SKIRM_OPTIMIZATIONS_2 to enable (default off: build matches vanilla).
#define SKIRM_OPTIMIZATIONS_2
/// MP skirmish perf: skip barb/CS/AI turn work, tactical map rebuild, danger plots, diplomacy AI on human turns; trim player loops — comment out SKIRM_OPTIMIZATIONS_3 to restore vanilla MP paths.
#define SKIRM_OPTIMIZATIONS_3
/// MP crash diagnostics: ring-buffer logging, minidump context flush, stall watchdog — comment out to disable.
//#define SKIRM_MP_DIAGNOSTICS
/// Desync reports: keeps the last synced random calls, combats and incoming orders and writes them to Logs\SkirmDesync\ on a desync or a reload of the running MP game; counts both for the stats upload (CvSkirmDesyncReport) — comment out to disable.
#define SKIRM_DESYNC_REPORT
/// Fight result check (needs SKIRM_DESYNC_REPORT): in network games the attacker's machine sends a short result code after every fight and the others compare it with their own result; a difference is written to a desync report and counted for the stats upload. Changes nothing in the game — comment out to disable.
#define SKIRM_FIGHT_RESULT_CHECK
/// Every fight and pillage rolls its own dice (CvSkirmFightDice) instead of the shared synced generator, so fights that arrive in a different order on two machines cannot swap their rolls — comment out to disable.
#define SKIRM_FIGHT_DICE
/// Network games: a command (promotion, upgrade, wake, delete ...) for a unit that is still busy is no longer dropped; the unit finishes its mission step first — comment out to disable.
#define SKIRM_MP_COMMAND_WHEN_BUSY
/// DX9 crash guard: patches CivilizationV.exe in memory so NULL occlusion queries are skipped instead of crashing (CvSnowveExePatches.cpp, from Snowve) — comment out to disable.
#define SKIRM_EXE_PATCHES
/// GameEvents nothing listens to are answered without releasing the game core lock (CvLuaSupport.cpp, s_aszUnlistenedLuaHooks; tests/check_skipped_hooks.py) — comment out to disable.
#define SKIRM_SKIP_UNLISTENED_LUA_HOOKS
//Misc 
#define SKIRM_MISC
// New xml variable for units that allows them to only be built in a player's capital
//#define SKIRM_UNITCAPITALONLY
// New unit variable that forbids a unit from being upgraded into
//#define SKIRM_NOUPGRADE
// Building xml variable that lets a player unlock policy branches without being in the prereq era
//#define SKIRM_ERASKIP //Pretty fucking ugly ngl
// Building xml variable that reduces faith purchasing cost across an entire team
#define SKIRM_TEAMFAITHCOST
/// Faith-purchasable Great People (policy finishers / To the Glory of God) unlock at Renaissance instead of Industrial; undef SKIRM_RENAISSANCE_GREAT_PEOPLE for vanilla Industrial gate.
#define SKIRM_RENAISSANCE_GREAT_PEOPLE
#ifdef SKIRM_RENAISSANCE_GREAT_PEOPLE
#define SKIRM_FAITH_GREAT_PERSON_ERA "ERA_RENAISSANCE"
#endif
/// Expansion (POLICY_BRANCH_EXPLORATION) finisher unlocks Great Engineers for Faith (as Tradition does) instead of Great Admirals.
#define SKIRM_EXPANSION_FAITH_ENGINEERS
// Escalating culture cost discount on policies after the first four (max 20%); no XML.
#define SKIRM_POLICY_COST_REDUCTION
// Policies.FreeBuildingAllCities / FreeBuildingCapital (BuildingType): free building in all cities or current capital only; capital moves via setCapitalCity.
#define SKIRM_POLICY_BUILDING
// Policy_RiverPlotYieldChanges (PolicyType, YieldType, Yield): per-yield flat bonus on river plots worked by each city; same stacking model as Building_RiverPlotYieldChanges.
#define SKIRM_POLICY_RIVER_YIELDS
// Policies.FarmFoodWhileProducingMounted: flat food on farm plots worked by a city while that city's production queue head is a mounted or mounted-ranged unit.
#define SKIRM_POLICY_MOUNTED_FARM_FOOD
// Policies.LuxuryCultureWhileProducingMounted: flat culture on luxury resource plots worked by a city while that city's production queue head is a mounted or mounted-ranged unit.
#define SKIRM_POLICY_MOUNTED_LUXURY_CULTURE
// Building_RoutePlotYieldChanges (BuildingType, YieldType, Yield): per-yield flat bonus on routed plots worked by each city; same stacking model as Building_RiverPlotYieldChanges.
#define SKIRM_BUILDING_ROUTE_PLOT_YIELDS
// Building_FlatDesertPlotYieldChanges (BuildingType, YieldType, Yield): per-yield flat bonus on flat desert plots worked by each city; undef SKIRM_PETRA to compile out.
#define SKIRM_PETRA
// New belief table which allows you to give yields to improvements only when they are built on a defined resource and/or feature.
#define SKIRM_BELIEFIMPROVEMENT
/// Belief_YieldChangePerXForeignFollowers applies to YIELD_GOLD in GetGoldPerTurnFromReligion; undef to compile out.
#define SKIRM_WORLD_CHURCH_FIX
/// Inquisitors may remove heresy in foreign cities from an adjacent plot (same targeting as missionaries); undef to compile out.
#define SKIRM_INQUISITORS
// Players only receive happiness from natural wonders on the opposite side of the map from them
#define SKIRM_NATURAL_WONDER_SIDES
/// Fixed research costs for multi-player teams so that they scale with total team city count, and player-based cost modifiers apply only to the effect their cities have on the total modifier
#define AUI_TECH_FIX_TEAMER_RESEARCH_COSTS
/// King's Day Changes
#define SKIRM_KINGS_DAYS
/// Changes Military Might computation
#define SKIRM_MILITARY_MIGHT
/// Change Celts UA to not be unimproved and work with Jungle
#define SKIRM_CELTS
/// Scales military unit production cost gamewide depending on team with the most techs
#define SKIRM_UNITPRODSCALE
/// Per-unit linear % of city excess food -> production (excess * percent / 100 hammers; Units.ExcessFoodProductionPercent overrides vanilla Food/MilitaryFoodProduction for that unit); omit SKIRM_UNIT_FOOD_PROD to compile out.
#define SKIRM_UNIT_FOOD_PROD
/// Unit_YieldFromFriendlyKills (UnitType, YieldType, Yield): like Unit_YieldFromKills but only when the kill is on the killer's friendly territory.
#define SKIRM_FRIENDLY_YIELDS_FROM_KILLS
/// Changes Caravan yield modifiers to apply based on the civilization sending out the caravan, not the city receiving one.
#define SKIRM_CARAVAN
/// Internal culture trade routes (TRADE_CONNECTION_CULTURE: +5 land / +10 sea base culture to destination); requires Policies.AllowsCultureInternalTradeRoutes on the sender; undef to compile out.
#define SKIRM_CULTURE_INTERNAL_TRADE_ROUTE
/// Policies.InternalTradeRouteYieldModifier also scales culture internal trade routes; undef to compile out.
#define SKIRM_CULTURE_CARAVAN_MODIFIER
/// Natural trade-route completion may re-queue MISSION_ESTABLISH_TRADE_ROUTE when the player sends the mission with MISSION_FLAG_TRADE_ROUTE_AUTO_REPEAT (Lua: Game.SelectionListGameNetMessage iFlags). 
#define SKIRM_TRADE_ROUTE_AUTO_REPEAT
#ifdef SKIRM_TRADE_ROUTE_AUTO_REPEAT
#define MISSION_FLAG_TRADE_ROUTE_AUTO_REPEAT (1 << 24)
#endif
/// Some new variables related to Morocco UA
#define SKIRM_MOROCCO
/// Trait_InternalTradeRouteYieldChanges (TraitType, YieldType, Yield): flat yield on internal food/production trade routes.
#define SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
/// Trait_CityYieldChangesPerForeignTradeRoute (TraitType, YieldType, Yield): flat yield in the city sending each route to another major civ.
#define SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
/// Trait_RiverCityYieldChanges (TraitType, YieldType, Yield): flat yield in cities founded on a river plot.
#define SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
/// Building_TradeRouteYieldChanges (BuildingType, YieldType, Yield): flat yield added to trade routes sent to a city with this building (benefits the route origin player).
#define SKIRM_BUILDING_TRADE_ROUTE_YIELD_CHANGES
/// Adding Great Wall via DLL
#define SKIRM_GREAT_WALL
/// Tradition-branch DLL extras (incl. Policy_FirstThreeCitiesYieldPerNationalWonder, Buildings.NationalWonder, settler founding order, NW free-building policy); undef SKIRM_TRADITION to compile those features out.
#define SKIRM_TRADITION
#define SKIRM_HONOR
#define SKIRM_EXCHANGE
/// Policies.GreatWorkBuildingTrainedUnitXP: XP per filled Great Work in the training city; undef SKIRM_ART_OF_WAR to compile out.
#define SKIRM_ART_OF_WAR
/// Policies.HappinessPerGreatWork: global happiness per filled Great Work empire-wide; undef SKIRM_HAPPINESS_PER_GREAT_WORK_FROM_POLICIES to compile out.
#define SKIRM_HAPPINESS_PER_GREAT_WORK_FROM_POLICIES
#define SKIRM_COMMERCE
#define SKIRM_FEUDALISM
/// Policies.FaithPerCityWithMajorityReligion: flat Faith in every own city that has a majority religion (Divine Right); undef SKIRM_POLICY_FAITH_PER_MAJORITY_RELIGION_CITY to compile out.
#define SKIRM_POLICY_FAITH_PER_MAJORITY_RELIGION_CITY
/// Policies.NumFreeMountedUnits: one-shot best-available mounted units near capital on adoption (Deus Vult unit pick); undef SKIRM_POLICY_FREE_MOUNTED_UNITS to compile out.
#define SKIRM_POLICY_FREE_MOUNTED_UNITS
/// Policy_IncomingTradeRouteBuildingClassProductionModifiers (PolicyType, BuildingClassType, ProductionModifier): building production % in cities receiving an internal (food/production) trade route.
#define SKIRM_TRADE_PROD_MOD
/// Policy_CapitalBuildingClassProductionModifiers (PolicyType, BuildingClassType, ProductionModifier): building production % in the capital only.
#define SKIRM_POLICY_CAPITAL_BUILDING_PROD_MOD
/// Policy_UnitClassProductionModifiers (PolicyType, UnitClassType, ProductionModifier): unit production % for that unit class empire-wide.
#define SKIRM_POLICY_UNITCLASS_PRODUCTION_MOD
/// Building_BuildingClassProductionModifiers (BuildingType, BuildingClassType, ProductionModifier): while the source building exists in any city, all cities get that % when producing that building class.
#define SKIRM_BUILDING_MODIFIER
/// Parameters for units with era adjusted Combat Strength
#define SKIRM_STRENGTH_ERA_ADJUST
/// Per-city ordered promotion wishlists for newly spawned units (TaskTypes + save version 9); undef to compile out.
#define SKIRM_CITY_AUTO_TRAIN_PROMOTIONS
#define SKIRM_TRAIT_EXPAND_MINING
/// Trait bool CityCaptureProdRedistribution: on conquest loss, refund building production cost to remaining cities (50%; workshop/windmill/factory 90%). sus
#define SKIRM_SOVIET_TRAIT
/// Building ProvidesExcalibur grants 1 RESOURCE_EXCALIBUR; mounted units use MISSION_EXCALIBUR (consumes resource, grants PROMOTION_SKIRM_EXCALIBUR_BLESSED); undef to compile out.
#define SKIRM_EXCALIBUR
/// Building_ReviveUnitClasses (BuildingType, UnitClassType, Chance): when an own unit of that class is killed by another player, Chance % to return in the city with the building (keeps promotions/XP, half HP, no moves); undef to compile out.
#define SKIRM_BUILDING_REVIVE_UNIT_CLASS
/// Building MilitaryProductionModifierPerGreatWork: +% military unit production per filled Great Work in that city (requires the source building); undef to compile out.
#define SKIRM_NINE_GARRISONS
/// Traits.StarvingProductionModifier: city production % while net food per turn is negative; undef to compile out.
#define SKIRM_MISSOURI
/// Units.StarvingTrainedPromotion: promotion granted when this unit is trained in a city with negative net food per turn; undef to compile out.
#define SKIRM_STARVING_TRAINED_PROMOTION
/// Starting defense/worker units: civ warriors (2) and era/handicap workers on the city plot when the first city is founded (not at initFreeUnits)
#define SKIRM_WARRIOR_START
/// Trade UI checkbox adds this many turns to timed deal items (Game.GetDealDuration when enabled); undef to compile out.
#define SKIRM_EXTENDED_DEAL_DURATION
#define SKIRM_EXTENDED_DEAL_DURATION_BONUS 50
#define SKIRM_ICELAND_UA
/// Units.GarrisonMilitaryProductionModifier: +% military unit production in the city while this unit is stationed (combat units must be the garrison; non-combat units need only be on the city plot); undef SKIRM_SKALD to compile out.
#define SKIRM_SKALD
/// Traits.WonderCompletionCulturePercent: instant culture on world wonder completion = building ProductionCost * percent / 100; undef to compile out.
#define SKIRM_BAVARIA_UA
/// Trait_BuildingClassCompletionYieldBursts (TraitType, BuildingClassType, YieldType, Percent): instant yield burst in the completing city = building ProductionCost * Percent / 100; undef to compile out.
#define SKIRM_GERMANY
/// Traits.CulturePerRevealedCapitalCulture: flat culture per turn = sum(met major capitals' base culture) / this value (5 => 1 culture per 5 foreign cap culture); undef to compile out.
#define SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
/// Mountain plots report FEATURE_MOUNTAIN from getFeatureType() without storing a feature on the plot (legacy FEATURE_ARARAT_MOUNTAIN on mountains is normalized); undef to compile out.
#define SKIRM_MOUNTAIN_FEATURE
#define SKIRM_OTTOMAN_UA
/// Traits.TrainedUnitExtraMoves: trained units gain this many extra moves for the rest of the turn they are built; removed at the owner's next unit doTurn; undef to compile out.
#define SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
/// Traits.EarlyGameExtraMoves: all owner units gain this many extra moves during the first 5 turns from game start (getGameTurn() - getStartTurn() < 5); undef to compile out.
#define SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
/// Promotion SameTileGrantPromotion: at doTurn start, grant that promotion for 1 turn to friendly units on the same plot; undef SKIRM_TABOR to compile out.
#define SKIRM_TABOR
/// Promotion int GoldenAgeCombatModifier: +that % combat strength while the owning player is in a golden age (Persia UA style); undef SKIRM_PROMO_GOLDEN_AGE_COMBAT to compile out.
#define SKIRM_PROMO_GOLDEN_AGE_COMBAT
/// Promotion int CombatStrengthPer5Happiness: +that flat combat strength per 5 excess happiness (GetExcessHappiness); undef SKIRM_PROMO_HAPPINESS_COMBAT to compile out.
#define SKIRM_PROMO_HAPPINESS_COMBAT
/// Building MilitaryProductionModifierWithGreatWork / HappinessWithGreatWork: flat city bonuses while the source building has at least one filled Great Work slot; undef to compile out.
#define SKIRM_DANCE_HALL
/// Building_WorkedResourceHappiness (BuildingType, ResourceType, Happiness): local happiness while the city works at least one plot with that resource; undef SKIRM_ESTATE to compile out.
#define SKIRM_ESTATE
/// Mountain plots report FEATURE_MOUNTAIN from getFeatureType() without storing a feature on the plot (legacy FEATURE_ARARAT_MOUNTAIN on mountains is normalized); undef to compile out.
#define SKIRM_BOLIVIA_UA
/// Builds.FeatureType: worker build places that feature on completion (overrides existing feature; unavailable if tile already has it); undef SKIRM_FEATURE_BUILD to compile out.
#define SKIRM_FEATURE_BUILD
/// Units.MineConstructionGold: gold burst when this unit finishes building IMPROVEMENT_MINE; undef SKIRM_FORTYNINER to compile out.
#define SKIRM_FORTYNINER
/// Policy_NewFoundCityFreeBuildingClasses (PolicyType, BuildingClassType): free building class in each newly founded city (settler founding only); undef SKIRM_POLICY_NEW_FOUND_CITY_FREE_BUILDING to compile out.
#define SKIRM_POLICY_NEW_FOUND_CITY_FREE_BUILDING
/// Policies.NewCityFreeUnitClass: one free unit of this class (the civ's unit for it) in each newly founded city (settler founding only, not conquest); undef SKIRM_POLICY_NEW_CITY_FREE_UNIT to compile out.
#define SKIRM_POLICY_NEW_CITY_FREE_UNIT
/// Trait_MajorityReligionYieldModifiers (TraitType, YieldType, Yield): city yield % modifier while the city has a majority religion.
#define SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
/// Traits.MajorityReligionPopulationLoss: population lost the first time a city adopts a majority religion (minimum 1 pop remains).
#define SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
/// Trait_BuildingClassYieldChanges (TraitType, BuildingClassType, YieldType, YieldChange): flat yield per building of that class in each city (culture supported); undef to compile out.
#define SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
/// Traits.MourningInterval / Traits.MourningTurns (Kim Dynasty): every MourningInterval elapsed turns the empire mourns for MourningTurns turns,
/// counted like Anarchy (CvPlayer::m_iMourningTurns, saved from CvPlayer version 31). While mourning, no Production and no Culture; undef to compile out.
#define SKIRM_TRAIT_MOURNING
/// Buildings.SpecialistPopCost (Kim Dynasty Education Center): population one specialist in this building occupies (default 1). The specialist
/// still counts as one specialist for yields, Great People points and per-specialist effects; undef to compile out.
#define SKIRM_BUILDING_SPECIALIST_POP_COST
/// Improvements.RequiresAdjacentNaturalWonder / Improvements.AdjacentNaturalWonderYields (Kim Dynasty Tokwon): may only be built next to a
/// natural wonder; yields the Feature_YieldChanges of the adjacent natural wonder with the highest total (pillaged: none); undef to compile out.
#define SKIRM_IMPROVEMENT_ADJACENT_NATURAL_WONDER
/// Trait_EnhancedImprovementYieldChanges (TraitType, ImprovementType, YieldType, YieldChange) gated by Traits.EnhancedImprovementYieldTech; undef to compile out.
#define SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
/// Trait_BuildingClassHappiness (TraitType, BuildingClassType, Happiness): local happiness per building of that class in each city; undef to compile out.
#define SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
/// Trait_BuildingClassProductionModifiers (TraitType, BuildingClassType, ProductionModifier): building production % for that building class empire-wide; undef to compile out.
#define SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
/// Traits.CivilianExtraMoves: non-combat units gain this many extra base moves; undef SKIRM_ENGLAND to compile out.
#define SKIRM_ENGLAND
/// Traits.LowestTeamMilitaryPromotion: grants that promotion via free promotion while this player has the lowest GetMilitaryMightRight() among alive major teammates; undef to compile out.
#define SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
/// Units.SpawnCultureTurnsToCount: instant culture to the owning player on unit creation = sum of prior N turns' culture per turn (like BaseCultureTurnsToCount writer burst), scaled by game speed; undef to compile out.
#define SKIRM_UNIT_SPAWN_CULTURE_BURST
/// Units.GarrisonFoodKept: +% food kept after growth while this unit is stationed (combat units must be the garrison; non-combat units need only be on the city plot); undef SKIRM_GARRISON_FOOD_KEPT to compile out.
#define SKIRM_GARRISON_FOOD_KEPT
/// Traits.GoldenAgeCultureModifier: extra % culture during golden age (added to GOLDEN_AGE_CULTURE_MODIFIER); undef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER to compile out.
#define SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
#define SKIRM_TRAIT_TECH_RESOURCE_SPAWN
/// Trait_GreatWorkYieldChanges (TraitType, YieldType, Yield): flat yield per filled great work; undef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
/// Buildings.GreatPeopleRateModifierPerOutgoingCaravan: +% great person rate in the city per active outgoing land trade route (caravan) from that city; undef to compile out.
#define SKIRM_BUILDING_GP_RATE_PER_OUTGOING_CARAVAN
/// Traits.FreeNationalWonderPrereqBuildingsOnTech + Building_PrereqBuildingClasses.GrantNationalWonderPrereqOnTech: grant marked NW prereq building classes in the capital when the NW's tech is researched; undef to compile out.
#define SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
/// Trait_TerrainYieldChanges (TraitType, TerrainType, YieldType, Yield): flat yield on worked plots of that terrain; undef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
/// Traits.WLTKDProduction: +% city production yield while We Love The King Day is active; undef SKIRM_TRAIT_WLTKD_PRODUCTION to compile out.
#define SKIRM_TRAIT_WLTKD_PRODUCTION
/// Traits.WLTKDCulture: flat local culture in cities while We Love The King Day is active; undef SKIRM_TRAIT_WLTKD_CULTURE to compile out.
#define SKIRM_TRAIT_WLTKD_CULTURE
/// Buildings.WLTKDProductionModifier: +% production toward constructing that building while the city has We Love The King Day; undef SKIRM_BUILDING_WLTKD_PRODUCTION_MODIFIER to compile out.
#define SKIRM_BUILDING_WLTKD_PRODUCTION_MODIFIER
/// Units.WLTKDTrainedPromotion: promotion granted when this unit is trained in a city with We Love The King Day active that turn; undef SKIRM_WLTKD_TRAINED_PROMOTION to compile out.
#define SKIRM_WLTKD_TRAINED_PROMOTION
/// Promotion bool Sparta: +2 flat combat when adjacent to 3 enemy military units, +5 when adjacent to 4+; undef SKIRM_PROMO_SPARTA to compile out.
#define SKIRM_PROMO_SPARTA
/// Traits.NebraskaFarms: on settler city founding, build IMPROVEMENT_HOMESTEAD on valid resource tiles in ring 1; undef SKIRM_NEBRASKA to compile out.
#define SKIRM_NEBRASKA
/// Traits.CityAdjacentFreshWater: land plots adjacent to any of this player's city tiles count as freshwater (setFreshWater); undef to compile out.
#define SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
/// Buildings.UnitProductionModifierPer5Faith: +% unit production per 5 [ICON_PEACE] Faith this city generates per turn (requires source building); undef to compile out.
#define SKIRM_BUILDING_UNIT_PROD_PER_5_FAITH
/// Traits.Moors: +30% non-wonder building production in Medieval, +15% non-wonder building production in Renaissance; undef SKIRM_TRAIT_MOORS to compile out.
#define SKIRM_TRAIT_MOORS
/// Traits.DoubleSpecialistUnhappiness: specialists generate +50% unhappiness; undef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS to compile out.
#define SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
/// Promotion int AdjacentMountainCombatModifier / AdjacentMountainMovesChange: +% combat strength and +moves while on a plot adjacent to a mountain; undef SKIRM_PROMO_ADJACENT_MOUNTAIN to compile out.
#define SKIRM_PROMO_ADJACENT_MOUNTAIN
/// Traits.FreeBuildingCapital (BuildingType): free building in the current capital only (moves when capital changes); shares CvPlayer capital-free-building refcount with Policies.FreeBuildingCapital; requires SKIRM_POLICY_BUILDING; undef to compile out.
#define SKIRM_TRAIT_CAPITAL_BUILDING
/// Traits.LuxuryPlotProductionPopulation: +1 production on luxury resource plots worked by a city once that city's population reaches this value; undef to compile out.
#define SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
/// Trait_FeatureYieldChanges (TraitType, FeatureType, YieldType, Yield): flat yield on worked plots of that feature; undef SKIRM_TRAIT_FEATURE_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_FEATURE_YIELD_CHANGES
#define SKIRM_RANDOM_UA
/// MP simultaneous turn timer: reset move grace on doTurn; per-human order-based move slices (ignore animation unitIsMoving); undef to restore vanilla global slice.
#define SKIRM_OPTIMIZATION_5
#ifdef SKIRM_OPTIMIZATIONS_6 // BUGGED ASS SHIT
/// Reject duplicate or same-slice incoming human unit orders in simultaneous MP. 
#define SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
#ifndef SKIRM_OPTIMIZATION_5_DEDUPE_SLICE_WINDOW
#define SKIRM_OPTIMIZATION_5_DEDUPE_SLICE_WINDOW 5
#endif
#endif
/// sendTurnComplete when turn timer + move grace expire (MP auto-end enabled).
#define SKIRM_OPTIMIZATION_5_FORCE_TURN_COMPLETE_ON_TIMER
/// Buildings.TraitType: only players with this trait may construct the building; undef SKIRM_BUILDING_TRAITCHECK to compile out.
#define SKIRM_BUILDING_TRAITCHECK
/// Buildings.GlobalMutuallyExclusiveGroup: only one building from each group may be constructed empire-wide; undef SKIRM_BUILDING_GLOBAL_MUTUALLY_EXCLUSIVE_GROUP to compile out.
#define SKIRM_BUILDING_GLOBAL_MUTUALLY_EXCLUSIVE_GROUP
/// Units.TrainOncePerCivilization: each major civ may train or purchase this unit type at most once per game; undef SKIRM_UNIT_TRAIN_ONCE to compile out.
#define SKIRM_UNIT_TRAIN_ONCE
/// Traits.RevealNonTeamTrebuchets: always grants visibility of all non-team Trebuchet-class units; undef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS to compile out.
#define SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
/// Policy_YieldChangeTradeRoute (PolicyType, YieldType, Yield): flat base yield in cities connected to the capital (IsRouteToCapitalConnected); undef to compile out.
#define SKIRM_POLICY_YIELD_CHANGE_TRADE_ROUTE
/// initFreeUnits: reveal all plots within 3 hexes of the player's starting unit (settler if present, else first unit, else starting plot); undef SKIRM_SETTLER_VISION to compile out.
#define SKIRM_SETTLER_VISION
/// Beliefs.NaturalWonderPlotGoldCostModifier: % modifier on gold cost to buy natural wonder tiles (negative = cheaper; e.g. -25 = 25% less gold); undef to compile out.
#define SKIRM_BELIEF_NATURAL_WONDER_PLOT_GOLD_COST_MODIFIER
/// Simultaneous MP: hold voluntary auto-end while any human is disconnected or has not sent turn complete; forced timer expiry only waits on disconnect; undef to compile out.
//#define SKIRM_OPTIMIZATIONS_7
/// Beliefs.GoldPerPopFirstCityConversion: flat gold per city population on first conversion (no gamespeed scaling); undef to compile out.
#define SKIRM_BELIEF_GOLD_PER_POP_FIRST_CITY_CONVERSION
/// Belief_LakePlotYieldChanges (BeliefType, YieldType, Yield): per-yield flat bonus on lake plots worked by each city; same stacking model as Building_LakePlotYieldChanges.
#define SKIRM_BELIEF_LAKE_PLOT_YIELD_CHANGES
/// Beliefs.FaithPerIncomingTradeRoute: flat faith per turn delivered to the receiving city per terminating route (origin player's founder religion + dest secondary pantheon); undef to compile out.
#define SKIRM_BELIEF_FAITH_PER_INCOMING_TRADE_ROUTE
/// Policies.FoodWhileConstructingShrineOrTemple: flat food in a city while its production queue head is a Shrine or Temple (building class); undef to compile out.
#define SKIRM_POLICY_FOOD_WHILE_CONSTRUCTING_SHRINE_TEMPLE
/// Policies.FaithOnSettlerTrained: flat faith granted to the player when any city finishes training a Settler (UNITCLASS_SETTLER); undef to compile out.
#define SKIRM_POLICY_FAITH_ON_SETTLER_TRAINED
/// Policies.HalfNextProphetFaithCost: 50% faith cost for the next Great Prophet spawn only (auto-spawn or faith purchase); undef to compile out.
#define SKIRM_POLICY_HALF_NEXT_PROPHET_FAITH_COST
/// Policies.ProductionTowardWorkerAfterShrine: flat production burst toward Worker when a city finishes a Shrine (same chop-style grant as MilitaryUnitSettlerProduction); undef to compile out.
#define SKIRM_POLICY_PRODUCTION_TOWARD_WORKER_AFTER_SHRINE
/// Compile-time gate for excised enhanced-graph replay datasets and their tracking hooks.
#define GRAPH_REMOVAL
/// Turn timer: defer one human move order per player during turn transition + first N seconds (flush after buffer); block all moves in last N seconds; conflicting deferred moves resolve via synced RNG; requires GAMEOPTION_END_TURN_TIMER_ENABLED; undef to compile out.
//#define TURN_TIMER_DISABLE_UNIT_MOVES_BUFFER
#ifdef TURN_TIMER_DISABLE_UNIT_MOVES_BUFFER
#ifndef TURN_TIMER_DISABLE_UNIT_MOVES_BUFFER_SECONDS
#define TURN_TIMER_DISABLE_UNIT_MOVES_BUFFER_SECONDS 0.5f
#endif
#endif
/// Replay graph: Fighting Ability, a running score in points of unit Production cost (kills - losses + damage dealt - damage taken + healing, city conquests and Spoils of War techs); requires ENHANCED_GRAPHS; undef to compile out.
#define SKIRM_FIGHTING_ABILITY
/// MP crash/resync hardening: (1) fail-closed player-index bounds guards on the remaining incoming net message handlers (CvDllNetMessageHandler) that previously dereferenced GET_PLAYER on unvalidated indices; payload-only checks so all clients behave identically; (2) incoming unit orders (push/swap/destroy mission) are never dropped by SkirmMpRejectIncomingUnitOrder's turn-loading reject, which keys off LOCAL turn-complete state and could apply a move on some clients but not others (units in different places / OOS) — the outgoing gate in CvGame::selectionListGameNetMessage still suppresses orders issued during turn loading; (3) deterministic combat resolution in network MP: Quick Combat is a CLIENT-LOCAL option, and the non-quick path defers fire-support attacks via WAIT_FOR missions / transient combat-unit busy state / a different post-combat mission delay, shifting WHEN synced-RNG-consuming combat code runs on each client — all CvUnitCombat attack types and CvCity::rangeStrike now always resolve on the immediate (quick) path in network MP (combat animations are skipped in MP regardless of the local Quick Combat setting); (4) CvPlot::getBestDefender never returns a delayed-dead (corpse) unit, so simultaneous war orders can no longer resolve combat against an already-dead defender (double kill / corrupted unit state / crash); (5) TURN_TIMER_DISABLE_UNIT_MOVES_BUFFER is neutralized in network MP: its end-buffer drop and start-buffer deferral key off the LOCAL wall-clock turn timer inside the synced PushMission/CanStartMission paths, so clients near a buffer boundary disagreed on whether an order applied or a queued mission was deleted (units in different places / OOS at turn transition). Undef SKIRM_OPTIMIZATIONS_8 to restore vanilla unguarded handlers, the asymmetric incoming drop, client-local combat pathing, corpse defenders, and the wall-clock move buffer.
#define SKIRM_OPTIMIZATIONS_8
/// Traits.CityFoundBuildingProductionBurst: flat production toward a random buildable building whenever the city grows a population; undef to compile out.
#define SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
/// Trait_BuildingClassFaithPurchase (TraitType, BuildingClassType) + Buildings.TraitFaithCost: enables trait faith purchase using TraitFaithCost instead of FaithCost; undef to compile out.
#define SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
/// Belief_BuildingClassFaithPurchaseCosts (BeliefType, BuildingClassType, Cost, CostPerCity): cities whose majority religion has the belief may buy that building class with faith for Cost + CostPerCity x owner's cities (then era, policy, speed and team faith cost modifiers as usual); undef to compile out.
#define SKIRM_BELIEF_BUILDING_CLASS_FAITH_PURCHASE_COST
/// Units.SpreadsFounderReligion: always uses the owner's founded religion and is not disbanded after using all spread charges; undef to compile out.
#define SKIRM_UNIT_SPREADS_FOUNDER_RELIGION
/// Units.KeepAfterLastSpread: not disbanded after using all spread charges; undef SKIRM_UNIT_KEEP_AFTER_LAST_SPREAD to compile out.
#define SKIRM_UNIT_KEEP_AFTER_LAST_SPREAD
/// Traits.ProphetFaithCostModifier: % change of the Faith needed for the next Great Prophet; undef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER to compile out.
#define SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
/// Tokugawa: Traits.ForeignTradeRouteGoldChange, Trait_InternalTradeRouteYieldPerBuildingClass and Buildings.InternalTradeRouteFoodProductionChange (internal trade route bonuses); undef SKIRM_TOKUGAWA to compile out.
#define SKIRM_TOKUGAWA
/// Minimap share button: build a JSON game snapshot (player names + civilizations) and POST it to a configured web endpoint; undef to compile out.
#define SKIRM_GAME_SNAPSHOT_UPLOAD
/// Minimap concede button: team concede vote with domination victory for the opponent when enough teammates confirm; undef to compile out.
#define SKIRM_CONCEDE
/// Promotion int WorkerSpeedModifier: +% tile improvement work rate for this unit (same scaling as Policies/Traits WorkerSpeedModifier); undef SKIRM_PROMO_WORKER_SPEED_MODIFIER to compile out.
#define SKIRM_PROMO_WORKER_SPEED_MODIFIER
/// Building_FreeUnits.PromotionType: grant that promotion to each unit spawned by the row (no unit combat validation); undef SKIRM_BUILDING_FREE_UNIT_PROMOTION to compile out.
#define SKIRM_BUILDING_FREE_UNIT_PROMOTION
/// Policies.AllowsCapitalProductionTradeRoutes: capital may send internal production (hammer) trade routes without a workshop-style building; undef to compile out.
#define SKIRM_POLICY_CAPITAL_PRODUCTION_TRADE_ROUTES
/// Buildings.ProductionTradeRoutesOwnCitiesOnly: production trade routes this building allows may only go to the owner's own cities, not to teammates (Waystation); undef to compile out.
#define SKIRM_BUILDING_PRODUCTION_TRADE_ROUTES_OWN_CITIES_ONLY
/// MP turn timer / turn-loading hardening: configurable grace slices, mission grace, reject outgoing orders during turn loading — comment out to disable.
#define SKIRM_OPTIMIZATIONS_9
#ifdef SKIRM_OPTIMIZATIONS_9
#define SKIRM_MP_TURN_TIMER_GRACE_SLICES_MP 15
#define SKIRM_MP_TURN_TIMER_GRACE_SLICES_SP 15
#endif

/// "While constructing X" bonuses (MilitaryProductionCityGrowthMod, Policy_MilitaryProductionCityYieldChanges, FoodWhileConstructingShrineOrTemple, FarmFoodWhileProducingMounted, LuxuryCultureWhileProducingMounted) evaluate the order that last received this city's production at turn processing (latched in doProduction before the completion pop, serialized) instead of the live queue head: the bonus is granted for every turn hammers actually went into the qualifying item — including the turn it finishes — and mid-turn queue swaps can no longer gain or lose a turn of bonus; undef to restore live-queue-head evaluation.
//#define SKIRM_WORKED_ORDER_BONUS_LATCH
/// Improvements.DesertGraphic: plot renders with desert terrain art while the improvement is present; actual terrain type is unchanged; runtime refresh uses gDLL->DoMapSetup (client graphics only); undef to compile out.
//#define SKIRM_IMPROVEMENT_DESERT_GRAPHIC
/// Promotion int StandingPlotBuyCostDiscount: while a unit with this promotion occupies a tile, any player's gold cost to buy that tile is reduced by this percent (50 = 50% less); undef SKIRM_CHAMPLAIN to compile out.
#define SKIRM_CHAMPLAIN
/// Trait_GoldSpentYieldChanges (TraitType, YieldType, Yield): flat yield in a city per 100 gold spent in that city (gold purchases there and tiles it bought, counted per city in CvCity::m_iGoldSpentInCity); undef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
/// Trait_BorderCivCityYieldChanges (TraitType, YieldType, Yield): flat yield, once, in a city whose own tiles touch tiles of another player (major civ or city-state); undef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
/// Trait_OwnBorderCityYieldChanges (TraitType, YieldType, Yield): flat yield, once, in a city whose own tiles touch tiles of another city of the same player; needs SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES; undef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES to compile out.
#define SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
/// Traits.ForeignConversionHolyCityPopulation: population added to the founder's holy city the first time each foreign city adopts that religion as majority; undef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION to compile out.
#define SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
/// Units.FoundStealsAdjacentTiles: founding city claims all adjacent tiles, including those owned by other players; undef SKIRM_UNIT_FOUND_STEAL_ADJACENT to compile out.
#define SKIRM_UNIT_FOUND_STEAL_ADJACENT
/// Traits.FirstCaptureGoldenAge: 6 turn golden age on first enemy city conquest (fixed turns, no game speed or duration modifiers); undef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE to compile out.
#define SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
/// Buildings.GoldenAgeTrainedUnitXP: flat XP for units trained in this city while the owner is in a golden age; undef SKIRM_BUILDING_GOLDEN_AGE_TRAINED_UNIT_XP to compile out.
#define SKIRM_BUILDING_GOLDEN_AGE_TRAINED_UNIT_XP
/// Traits.FriendlyForestDoubleMove: owner units double base movement when they start their turn on FEATURE_FOREST in friendly territory; undef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE to compile out.
#define SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
/// Traits.EnemyForestAttrition: enemy units on FEATURE_FOREST in this player's territory take this much attrition damage each turn; undef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION to compile out.
#define SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
/// Buildings.PopScaledResourceSpawn: on construction, spawn 1 copy of the resource in city territory, 2 at 5+ population, or 3 at 10+ population; undef SKIRM_BUILDING_POP_SCALED_RESOURCE_SPAWN to compile out.
#define SKIRM_BUILDING_POP_SCALED_RESOURCE_SPAWN
/// Traits.AdjacentFriendlyFormationBonus: units adjacent to 3+ other friendly unit tiles gain +2 movement and +1 combat strength; undef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS to compile out.
#define SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
/// Traits.CivilianOwnBorderExtraMoves: non-combat units gain this many extra moves while on a plot owned by their player; undef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES to compile out.
#define SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
/// Traits.FirstTwoExpandCitiesPopulation: extra population granted when founding each of the first two non-capital settler-founded cities; undef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION to compile out.
#define SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
/// Traits.GoldPerCapitalPassingTradeRoute / GoldPerNonCapitalPassingTradeRoute: flat gold per turn per active trade route whose path includes the city tile but does not originate or terminate there (capital vs non-capital columns; all route owners); undef to compile out.
#define SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
/// Buildings.GoldPurchasedUnitXP: flat XP for units purchased with gold in this city; undef SKIRM_BUILDING_GOLD_PURCHASED_UNIT_XP to compile out.
#define SKIRM_BUILDING_GOLD_PURCHASED_UNIT_XP
/// Promotion int EnemyGreatGeneralAttackModifier: +that % combat strength when attacking an enemy unit on a plot that also has an enemy Great General; undef SKIRM_PROMO_ENEMY_GG_ATTACK to compile out.
#define SKIRM_PROMO_ENEMY_GG_ATTACK
/// Traits.CombatModifierPerAdjacentDifferentType: +that % combat strength per adjacent combat unit of a different unit combat type (friendly or enemy); computed at combat time; undef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE to compile out.
#define SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
/// Trait_BuildingConstructionAllowed (TraitType, BuildingType): allows constructing that belief-locked building without the enabling belief; pair with Trait_BuildingCostOverride for custom costs; undef to compile out.

#define SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
/// Promotion bool DoublePillageHeal: on non-friendly-team improvement pillage (same scope as pillage gold), heal 2x PILLAGE_HEAL_AMOUNT; undef SKIRM_PROMO_DOUBLE_PILLAGE_HEAL to compile out.
#define SKIRM_PROMO_DOUBLE_PILLAGE_HEAL
/// Promotion bool PillageCulture: on enemy-tile improvement pillage, gain culture equal to gold plundered; undef SKIRM_PROMO_PILLAGE_CULTURE to compile out.
#define SKIRM_PROMO_PILLAGE_CULTURE
/// In-game hotkey manager (ported from Lekmod via snowve). Lua rebinds actions in memory through a bit-packed PreGame.SetLeaderKey call
/// and refreshes its GameInfoActions copy with Game.UpdateActions(). Nothing is written to the game database
#define INGAME_HOTKEY_MANAGER
#endif
#endif
