-- Fixes from the first in-game test: the front without visible enemies, pantheon picks that fit our land.
MOCK_CHOICES();
local p, enemy = Players[ 0 ], Players[ 1 ];
local prompt = Controls.Prompt.callback;
local reply = "";
MOCK_REPLY = function( s )
	assert( not string.find( s, "unexpected problem", 1, true ), s );
	if string.find( s, "Claude:", 1, true ) then reply = s; end
end;

local function Run( text, order, answer )
	local n = #LOG;
	print( "> " .. text );
	prompt( text );
	for _ = 1, 200 do UPDATE(); end
	if order then
		local found = false;
		for i = n + 1, #LOG do if string.find( LOG[ i ], order, 1, true ) then found = true; end end
		assert( found, text .. " did not send " .. order );
	end
	if answer then assert( string.find( reply, answer, 1, true ), text .. ": " .. reply ); end
end

-- A small callable GameInfo table with filter support, like the game's
local function Rows( rows )
	local t = { _rows = rows };
	return setmetatable( t, { __call = function( _, filter )
		local i = 0;
		return function()
			while true do
				i = i + 1;
				local r = rows[ i ];
				if not r then return nil; end
				local ok = true;
				for k, v in pairs( filter or {} ) do if r[ k ] ~= v then ok = false; end end
				if ok then return r; end
			end
		end;
	end } );
end

----------------------------------------------------------------------------------------------------------------------
-- Pantheon: two marble tiles near Rome make Stone Circles (quarries) the pick over the more popular God of Craftsmen
----------------------------------------------------------------------------------------------------------------------
local stone = { ID = 6, Type = "BELIEF_STONE_CIRCLES", ShortDescription = "Stone Circles" };
GameInfo.Beliefs[ 6 ], GameInfo.Beliefs[ stone.Type ] = stone, stone;
table.insert( GameInfo.Beliefs._rows, stone );
GameInfoTypes.IMPROVEMENT_QUARRY, GameInfoTypes.RESOURCE_MARBLE = 9, 9;
GameInfo.Improvements[ 9 ] = { ID = 9, Type = "IMPROVEMENT_QUARRY" };
GameInfo.Belief_ImprovementYieldChanges = Rows{ { BeliefType = "BELIEF_STONE_CIRCLES", ImprovementType = "IMPROVEMENT_QUARRY" } };
GameInfo.Improvement_ResourceTypes = Rows{ { ImprovementType = "IMPROVEMENT_QUARRY", ResourceType = "RESOURCE_MARBLE" } };
Game.GetAvailablePantheonBeliefs = function() return { 0, 1, 6 }; end;

Run( "make no mistakes" );
p.pantheon = false;
Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes.BUTTONPOPUP_FOUND_PANTHEON, Data2 = 1 } );
Run( "do whatever", "SendFoundPantheon 0 1", "God of Craftsmen" );   -- no marble yet: the popular generic one

Map.GetPlot( 6, 4 ).resource = 9;
Map.GetPlot( 4, 6 ).resource = 9;
p.pantheon = false;
Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes.BUTTONPOPUP_FOUND_PANTHEON, Data2 = 1 } );
Run( "do whatever", "SendFoundPantheon 0 6", "Stone Circles" );
Run( "you can make mistakes again" );

----------------------------------------------------------------------------------------------------------------------
-- Front: no enemies in sight and Paris not revealed: a few tiles out from our city towards the nearest enemy
----------------------------------------------------------------------------------------------------------------------
for _, u in ipairs( ENEMY_UNITS ) do u.x, u.y = 19, 19; end
local parisPlot = Map.GetPlot( 12, 5 );
function parisPlot:IsRevealed() return false; end
function enemy:GetStartingPlot() return Map.GetPlot( 12, 5 ); end

-- The front faces the nearest enemy from our nearest city (here Lyon towards Berlin, both from MOCK_CHOICES)
Run( "move the warrior to the front", "Move unit#1 to", "heads to the front between " );

----------------------------------------------------------------------------------------------------------------------
-- Strategy talk never buys: "rush" only buys when something buyable follows
----------------------------------------------------------------------------------------------------------------------
for _, text in ipairs( { "6 city liberty xbow rush", "liberty xbow rush", "tradition into art of war" } ) do
	local n = #LOG;
	Run( text, nil, "game plan" );
	assert( #LOG == n, text .. " sent an order" );
end
Run( "rush the monument in Rome", "Purchase", nil );

-- Same item in every city
Run( "build warriors in all cities", "CityPushOrder Lyon", "in Rome" );
Run( "build warriors in every city", "CityPushOrder Rome", "Building Warrior" );

----------------------------------------------------------------------------------------------------------------------
-- Pace line in Lua.log at turn start
----------------------------------------------------------------------------------------------------------------------
local printed = {};
local oldPrint = print;
print = function( s ) table.insert( printed, tostring( s ) ); oldPrint( s ); end;
Events.ActivePlayerTurnStart();
print = oldPrint;
local found = false;
for _, s in ipairs( printed ) do if string.find( s, "SkirmClaude pace: turn ", 1, true ) then found = true; end end
assert( found, "no pace line at turn start" );
print( "fixes tests done" );
