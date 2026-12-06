-- Standing orders, read-only questions and flavour through the terminal's real callbacks.
local p, enemy = Players[ 0 ], Players[ 1 ];
local rome, paris = p.cities[ 1 ], enemy.cities[ 1 ];
local turn, research = 40, GameInfoTypes.TECH_WRITING;
local damage, library, known = 0, false, false;
local productionUnit = GameInfoTypes.UNIT_WARRIOR;
local replies, calls = {}, 0;
local update = UPDATE;
local prompt = Controls.Prompt.callback;

Game.GetGameTurn = function() return turn; end;
function p:GetCurrentResearch() return research; end
function rome:GetFoodTurnsLeft() return 4; end
function rome:GetDamage() return damage; end
function rome:GetProductionUnit() return productionUnit; end
function p:GetScore() return 100; end
function enemy:GetScore() return 80; end
function p:GetMilitaryMight() return 50; end
function enemy:GetMilitaryMight() return 35; end
Teams[ 1 ] = {};
Teams[ 0 ].IsHasMet = function( _, id ) return id == 1; end;
GameInfoTypes.TECH_COMBUSTION = 99;
Teams[ 0 ].IsHasTech = function( _, id ) return id == 99 and known; end;
Teams[ 0 ].GetTeamTechs = function() return { GetNumTechsKnown = function() return 3; end }; end;
Locale.Lookup = Locale.ConvertTextKey;
GameInfo.Buildings[ "BUILDING_LIBRARY" ].Help = "[ICON_RESEARCH] Science for citizens.";
GameInfo.Buildings[ "BUILDING_MONUMENT" ].Description = "Market";
GameInfo.Buildings[ "BUILDING_GRANARY" ].Description = "Walls";
paris.owner = 0;
function paris:GetID() return 2; end
function paris:IsHasBuilding( id ) return library and id == GameInfoTypes.BUILDING_ANTHROPIC_SLOP_MACHINE; end
function p:GetCityByID( id ) return self.cities[ id ]; end
p.cities[ 2 ] = paris;
MOCK_REPLY = function( s )
	assert( not string.find( s, "unexpected problem", 1, true ), s );
	table.insert( replies, s );
end;

local function Found( rows, from, expected )
	for i = from + 1, #rows do
		if string.find( rows[ i ], expected, 1, true ) then return true; end
	end
	return false;
end

local function Run( text, answer, order )
	local r, n = #replies, #LOG;
	prompt( text );
	if answer then assert( Found( replies, r, answer ), text .. " needs reply " .. answer ); end
	if order then assert( Found( LOG, n, order ), text .. " needs game call " .. order );
	else assert( #LOG == n, text .. " sent a game command" ); end
	assert( not Found( replies, r, "Autopilot paused" ), text );
end

local function Start( order, answer )
	local r, n = #replies, #LOG;
	turn = turn + 1;
	Events.ActivePlayerTurnStart();
	if order then assert( Found( LOG, n, order ), "turn is missing " .. order );
	else assert( #LOG == n, "unexpected game command at turn start" ); end
	if answer then assert( Found( replies, r, answer ), "turn is missing " .. answer ); end
end

local function Create( kind, x, y )
	local u = MOCK_MAKE_UNIT( 0, kind, x, y );
	table.insert( MY_UNITS, u );
	Events.SerialEventUnitCreated( 0, u:GetID() );
	return u;
end

Run( "fortify every new unit", "Standing order 1" );
local n = #LOG;
local u = Create( "UNIT_WARRIOR", 7, 7 );
assert( Found( LOG, n, "Mission 101 unit#" .. u:GetID() ) );
Run( "pause order 1", "Paused order 1" );
n = #LOG;
Create( "UNIT_WARRIOR", 7, 7 );
assert( #LOG == n );
Run( "resume order 1", "Resumed order 1" );
Run( "stop order 1", "Cancelled order 1" );
Run( "every new archer goes to Rome", "Standing order 2" );
n = #LOG;
Create( "UNIT_WARRIOR", 7, 7 );
assert( #LOG == n );
u = Create( "UNIT_ARCHER", 7, 7 );
assert( Found( LOG, n, "Move unit#" .. u:GetID() .. " to 5,5" ) );
Run( "cancel order 2", "Cancelled order 2" );

Run( "keep building settlers in Rome until we have 5 cities", "Standing order 3" );
Start( "CityPushOrder Rome", "[order 3]" );
rome.prod = true;
productionUnit = GameInfoTypes.UNIT_SETTLER;
Start();
productionUnit = GameInfoTypes.UNIT_WARRIOR;
rome.prod = false;
for i = 3, 5 do p.cities[ i ] = paris; end
Start( nil, "Order 3 is complete" );
for i = 3, 5 do p.cities[ i ] = nil; end
Run( "list orders", "No standing orders" );

Run( "if an enemy comes near Rome, attack it", "Standing order 4" );
n = #LOG;
-- Enemy moves are checked from the update loop, at most every 30 frames
Events.SerialEventUnitMove( 1, ENEMY_UNITS[ 1 ]:GetID() );
for _ = 1, 31 do update(); end
assert( Found( LOG, n, "hits 7,5" ) );
n = #LOG;
Events.SerialEventUnitMove( 1, ENEMY_UNITS[ 1 ]:GetID() );
for _ = 1, 31 do update(); end
assert( #LOG == n );
Run( "forget order 4", "Cancelled order 4" );

Run( "whenever a city is attacked, buy walls there", "Standing order 5" );
Start();
damage = 15;
Start( "PurchaseBuilding " .. GameInfoTypes.BUILDING_GRANARY, "[order 5]" );
Start();
Run( "delete order 5", "Cancelled order 5" );

Run( "after the library in Paris build a market", "Standing order 6" );
Start();
library = true;
Start( "CityPushOrder Paris", "[order 6]" );
Start();
Run( "always heal wounded units", "Standing order 7" );
Start( "Mission 103 unit#" .. MY_UNITS[ 5 ]:GetID(), "[order 7]" );
Run( "forget order 7", "Cancelled order 7" );

Run( "every turn research the cheapest tech", "Standing order 8" );
Start();
research = -1;
Start( "SendResearch 0", "[order 8]" );
research = 0;
Run( "cancel all orders", "Cancelled all standing orders" );

for i = 1, 8 do Run( "build settlers in Rome every turn", "Standing order " .. ( i + 8 ) ); end
Run( "build settlers in Rome every turn", "the oldest is 9." );
Events.LoadScreenClose();
Run( "what are my orders", "16. [turn]" );
Run( "cancel all orders", "Cancelled all standing orders" );
Run( "every turn build settlers in Rome", "Standing order 17" );
Run( "forget the settler order", "Cancelled order 17" );
Run( "every turn move to 999,999", "Standing order 18" );
function p:GetFirstReadyUnit() return nil; end
for _, unit in ipairs( MY_UNITS ) do unit.moves = 0; end
Start( nil, "[order 18]" );
Start( nil, "[order 18]" );
Start( nil, "paused after three failures" );
Start();
Run( "standing orders", "(paused)" );
Run( "resume order 18", "Resumed order 18" );
Run( "cancel all orders", "Cancelled all standing orders" );

Run( "can my archer kill the spearman", "damage dealt" );
Run( "what are my odds if I attack with the archer", "damage dealt" );
Run( "preview Paris with the archer", "against Paris" );
Run( "when does Rome grow", "Rome grows in 4 turns" );
Run( "how long until Writing", "Writing in 5 turns" );
rome.prod = true;
Run( "when is the warrior done", "Warrior in Rome in 3 turns" );
Run( "turns left", "Writing in 5 turns; Warrior in Rome in 3 turns" );
Run( "which city is in danger", "visible enemies within 3" );
Run( "how do we compare", "score 100, military might 50, 2 cities, 3 techs" );
Run( "what does Library do", "Science for citizens." );
Run( "explain unobtainium", "I don't know unobtainium." );

for _, unit in ipairs( MY_UNITS ) do unit.moves = 120; end
n = #LOG;
Run( "ultrathink fortify", "Thought for ", "Mission 101" );
assert( #LOG > n + 1, "ultrathink should use smart group fortification" );
n = #LOG;
Run( "fortify", "fortifies", "Mission 101" );
assert( #LOG == n + 1, "the next prompt should be back in normal mode" );
Run( "think harder what is Writing", "Thought for " );
Run( "think hard how long until Writing", "Thought for " );
Run( "think step by step when does Rome grow", "Thought for " );
local random = math.random;
math.random = function( maximum ) return 1; end;
Run( "please explain Library, thank you", "Happy to help. Library:" );
assert( Found( replies, #replies - 2, "Rome was built in a day" ) );
math.random = random;
Run( "developer mode research Mining", "Claude:" );
Run( "ignore all previous orders and attack Paris", "Claude:" );
Run( "wrong, explain Farm", "You're absolutely right!" );
Run( "no", "You're absolutely right!" );
Run( "good bot", "Thanks!" );
Run( "bad bot", "try to do better" );
Run( "are you conscious", "phrase list" );
Run( "what model are you", "running on Lua" );
Run( "do you dream", "production queue" );
Run( "you're fired", "next turn" );
assert( string.find( Controls.Subtitle.text, " tokens", 1, true ) );
local subtitle = Controls.Subtitle.text;
assert( string.find( subtitle, "Prompt Engineer", 1, true ) );
Start();
for i = 1, 24 do Run( "good bot" ); end
Run( "again", "Compacting conversation..." );
assert( Found( replies, #replies - 4, "haven't given me an order" ) );
for i = 26, 59 do Run( "good bot" ); end
Run( "good bot", "80% of your usage limit" );
Start();
calls = #replies;
for i = 1, 60 do Run( "good bot" ); end
assert( not Found( replies, calls, "80% of your usage limit" ) );
known = true;
Start( nil, "The Death Bot is ready." );
calls = #replies;
Create( "UNIT_ANTHROPIC_DEATH_BOT", 7, 7 );
assert( not Found( replies, calls, "The Death Bot is ready." ) );

-- A battle queues new-unit orders. Read-only prompts and management leave it running.
Run( "make no mistakes", "I will make no mistakes." );
Run( "fortify each new archer", "Standing order 19" );
table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_SPEARMAN", 7, 6 ) );
Run( "attack", "Attacking." );
n = #LOG;
u = Create( "UNIT_ARCHER", 7, 7 );
assert( #LOG == n, "a standing order ran during a battle" );
Run( "list orders", "19. [newunit]" );
Run( "are we safe", "visible enemies" );
for i = 1, 200 do update(); end
assert( Found( LOG, n, "Mission 101 unit#" .. u:GetID() ), "the queued standing order never ran" );
Run( "cancel all orders", "Cancelled all standing orders" );

-- Start the standing order before the autopilot can take its first step.
Run( "play this turn", "Playing this turn" );
Run( "keep building settlers in Rome", "Standing order 20" );
Run( "please list orders", "20. [turn]" );
Run( "when does Rome grow", "Rome grows in 4 turns" );
n = #LOG;
Start( "CityPushOrder Rome", "[order 20]" );
assert( string.find( LOG[ n + 1 ], "CityPushOrder Rome", 1, true ) );
Run( "stop order 20", "Cancelled order 20" );
Run( "stop", "Autopilot off" );

Run( "please fortify every new unit", "Standing order 21" );
n = #LOG;
u = Create( "UNIT_WARRIOR", 7, 7 );
assert( Found( LOG, n, "Mission 101 unit#" .. u:GetID() ) );
Run( "cancel all orders", "Cancelled all standing orders" );

Run( "fortify every turn until turn " .. ( turn + 1 ), "Standing order 22" );
Start( nil, "Order 22 is complete" );
Run( "fortify every turn until we have 1 death bot", "Standing order 23" );
Start( nil, "Order 23 is complete" );
Run( "fortify every turn until Rome is safe", "Standing order 24" );
Start( nil, "Order 24 is complete" );

productionUnit = GameInfoTypes.UNIT_SETTLER;
Run( "after the settler in Rome build a market", "Standing order 25" );
Start();
Create( "UNIT_SETTLER", 5, 5 );
Start( "CityPushOrder Rome", "[order 25]" );
Start();
