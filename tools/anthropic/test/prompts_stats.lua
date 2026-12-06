-- Exercise stats through the prompt and autopilot callbacks. The mock include is a no-op.
SkirmClaudeStats = {
	Games = 111,
	Beliefs = { pantheon = { { Name = "God of War", Picks = 27 } } },
	Policies = {
		{ Branch = "POLICY_BRANCH_TRADITION", Rate = 0.4 },
		{ Branch = "POLICY_BRANCH_FREEDOM", Rate = 0.8, Then = { { Branch = "POLICY_BRANCH_ORDER" } } },
	},
	FirstKill = 70,
	PaceWin = {
		[55] = { Cities = 2, Workers = 3, Science = 8, Production = 20, Might = 50 },
		[60] = { Cities = 4, Workers = 4, Science = 10, Production = 22, Might = 100 },
	},
	Wonders = { Granary = { Early = 60, Median = 65 } },
};

MOCK_CHOICES();
local p = Players[ 0 ];
local rome, paris = p:GetCapitalCity(), Players[ 1 ]:GetCapitalCity();
paris.owner = 0;
p.cities[ 2 ] = paris;
local turn, open = 57, nil;
Game.GetGameTurn = function() return turn; end;
YieldTypes.YIELD_PRODUCTION, YieldTypes.YIELD_SCIENCE = 1, 3;
UnitAITypes = { UNITAI_WORKER = 1 };
function p:CalculateTotalYield( yield )
	if yield == YieldTypes.YIELD_PRODUCTION then return 12; end
	assert( yield == YieldTypes.YIELD_SCIENCE );
	return 9;
end
function p:IsPolicyBranchUnlocked( id ) return id == open; end
function p:CanUnlockPolicyBranch() return true; end
function p:CanAdoptPolicy() return false; end
function p:GetMilitaryMight() return 50; end
function p:GetScore() return 100; end
Teams[ 0 ].IsHasMet = function() return false; end;
for city in p:Cities() do
	function city:GetOrderQueueLength() return 0; end
end

-- Leave one worker and clear the enemies so both cities can catch up on production.
for i = #MY_UNITS, 1, -1 do if not MY_UNITS[ i ].work then table.remove( MY_UNITS, i ); end end
for _, u in ipairs( MY_UNITS ) do function u:GetUnitAIType() return UnitAITypes.UNITAI_WORKER; end end
for i = #ENEMY_UNITS, 1, -1 do table.remove( ENEMY_UNITS, i ); end

local replies = {};
MOCK_REPLY = function( s )
	assert( not s:find( "unexpected problem", 1, true ), s );
	table.insert( replies, s );
end;

local function Check( rows, from, expected )
	for i = from + 1, #rows do
		if rows[ i ]:find( expected, 1, true ) then return; end
	end
	error( "Missing " .. expected );
end

local function Run( prompt, reply, order )
	local r, n = #replies, #LOG;
	Controls.Prompt.callback( prompt );
	for _ = 1, 200 do UPDATE(); end
	if reply then Check( replies, r, reply ); end
	if order then Check( LOG, n, order ); end
	return r, n;
end

local function Pantheon()
	p.pantheon = false;
	Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes.BUTTONPOPUP_FOUND_PANTHEON, Data2 = 1 } );
end

Run( "make no mistakes" );
Pantheon();
Run( "do whatever", nil, "SendFoundPantheon 0 0" );
Run( "adopt something", "Opened Freedom", "SendUpdatePolicies " .. GameInfoTypes.POLICY_BRANCH_FREEDOM .. " false" );
open = GameInfoTypes.POLICY_BRANCH_FREEDOM;
Run( "adopt something", "Opened Order", "SendUpdatePolicies " .. GameInfoTypes.POLICY_BRANCH_ORDER .. " false" );

local r = Run( "status", "Turn 57 benchmark (winners): cities 2/2, workers [COLOR_NEGATIVE_TEXT]1[ENDCOLOR]/3" );
Check( replies, r, "science [COLOR_POSITIVE_TEXT]9[ENDCOLOR]/8, production [COLOR_NEGATIVE_TEXT]12[ENDCOLOR]/20, might 50/50." );
Check( replies, r, "Fighting usually starts around turn 70 (in 13 turns)." );
Run( "how do we compare", "Turn 57 benchmark (winners)" );
Run( "build a granary in Rome", "(usually built by turn 60: risky)" );
rome.prod = true;
function rome:GetProductionBuilding() return GameInfoTypes.BUILDING_GRANARY; end
function rome:GetProductionNameKey() return "Granary"; end
turn = 66;
Run( "when is the granary done", "(it's usually gone by turn 65; we might lose it)" );
turn = 57;
rome.prod = false;
paris.prod = false;
open = nil;
local r, n = Run( "play this turn", "settler: winners have 4 cities by turn 60", "CityPushOrder Rome order " .. OrderTypes.ORDER_TRAIN .. " id " .. GameInfoTypes.UNIT_SETTLER );
Check( replies, r, "worker: winners have 3 workers by turn 55" );
Check( LOG, n, "CityPushOrder Paris order " .. OrderTypes.ORDER_TRAIN .. " id " .. GameInfoTypes.UNIT_WORKER );
Check( LOG, n, "SendUpdatePolicies " .. GameInfoTypes.POLICY_BRANCH_FREEDOM .. " false" );

-- A queued settler counts towards the cap. A city with no better build catches up on might.
turn = 60;
SkirmClaudeStats.PaceWin[ 65 ] = { Cities = 4 };
SkirmClaudeStats.PaceWin[ 60 ].Workers = 1;
rome.prod = true;
function rome:GetOrderQueueLength() return 2; end
function rome:GetOrderFromQueue( i )
	if i == 0 then return OrderTypes.ORDER_CONSTRUCT, GameInfoTypes.BUILDING_GRANARY; end
	return OrderTypes.ORDER_TRAIN, GameInfoTypes.UNIT_SETTLER;
end
function paris:CanConstruct() return false; end
local r, n = Run( "play this turn", "military: winners have 100 military might by turn 60" );
Check( LOG, n, "CityPushOrder Paris order " .. OrderTypes.ORDER_TRAIN .. " id " .. GameInfoTypes.UNIT_WARRIOR );

-- Buy the cheapest eligible defender at most once per turn, subject to recorded spending.
turn = 61;
SkirmClaudeStats.PaceWin[ 60 ].Buys = 100;
local spent = 61;
function p:GetReplayData() return { REPLAYDATASET_GOLDSPENTBUYS = { [59] = 0, [60] = spent } }; end
function rome:GetUnitPurchaseCost( id ) return id == GameInfoTypes.UNIT_ARCHER and 40 or 70; end
function paris:GetUnitPurchaseCost( id ) return rome:GetUnitPurchaseCost( id ); end
table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_SPEARMAN", 7, 5 ) );
table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_SPEARMAN", 10, 5 ) );
local function PurchaseCount( from )
	local count = 0;
	for i = from + 1, #LOG do if LOG[ i ]:find( "PurchaseUnit", 1, true ) then count = count + 1; end end
	return count;
end
local _, n = Run( "play this turn", "Autopilot, turn 61:" );
assert( PurchaseCount( n ) == 0 );
spent = 60;
local _, n = Run( "play this turn", "bought Archer for 40 Gold", "PurchaseUnit " .. GameInfoTypes.UNIT_ARCHER .. " yield " .. YieldTypes.YIELD_GOLD );
assert( PurchaseCount( n ) == 1 );
local _, n = Run( "play this turn", "Autopilot, turn 61:" );
assert( PurchaseCount( n ) == 0 );
turn = 62;
p.GetReplayData = nil;
local _, n = Run( "play this turn", "bought Archer for 40 Gold" );
assert( PurchaseCount( n ) == 1 );

turn = 57;
rome.prod = false;
for i = #ENEMY_UNITS, 1, -1 do table.remove( ENEMY_UNITS, i ); end
SkirmClaudeStats = nil;
Pantheon();
Run( "do whatever", nil, "SendFoundPantheon 0 1" );
Run( "adopt something", "Opened Tradition" );
Run( "status", "Turn 57." );
Run( "build a granary in Rome", "Granary (6 turns)." );
Run( "play this turn", "Autopilot, turn 57:", "CityPushOrder Rome" );
