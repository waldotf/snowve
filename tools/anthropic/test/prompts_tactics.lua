-- Tactic orders use a fresh battlefield for each prompt and mode.
local fPrompt = assert( Controls.Prompt.callback );
local tOrders = {};
Map.GetPlot( 6, 5 ).hills = true;
local function Run( s, bSmart, fSetup )
	for _, t in ipairs( { MY_UNITS, ENEMY_UNITS } ) do
		for i = #t, 1, -1 do t[ i ] = nil; end
	end
	local function Add( owner, kind, x, y, options )
		local u = MOCK_MAKE_UNIT( owner, "UNIT_" .. kind, x, y, options );
		table.insert( owner == 0 and MY_UNITS or ENEMY_UNITS, u );
		return u;
	end
	local warrior = Add( 0, "WARRIOR", 5, 6 );
	local archer = Add( 0, "ARCHER", 6, 6 );
	local settler = Add( 0, "SETTLER", 4, 4 );
	local wounded = Add( 0, "WARRIOR", 3, 2, { hp = 40 } );
	local spear = Add( 1, "SPEARMAN", 7, 5 );
	local enemyWarrior = Add( 1, "WARRIOR", 9, 5 );
	Add( 1, "WARRIOR", 3, 0 );
	tOrders = {};
	MOCK_ORDER = function( kind, u, value, queued )
		table.insert( tOrders, { Kind = kind, Unit = u, Value = value, Queued = queued } );
	end
	if fSetup then fSetup( Add, warrior, archer, spear ); end
	if not bSmart then fPrompt( "you can make mistakes again" ); end
	s = bSmart and ( "make no mistakes and " .. s ) or s;
	print( "\n> " .. s );
	fPrompt( s );
	for _ = 1, 300 do UPDATE(); end
	return warrior, archer, settler, wounded, spear, enemyWarrior;
end

local function Distance( a, b )
	return Map.PlotDistance( a:GetX(), a:GetY(), b:GetX(), b:GetY() );
end

local function Orders( kind )
	local t = {};
	for _, o in ipairs( tOrders ) do
		if o.Kind == kind then table.insert( t, o ); end
	end
	return t;
end

local function CheckPositions()
	local tSeen = {};
	for _, order in ipairs( Orders( "move" ) ) do
		local p = order.Value;
		assert( not tSeen[ p ], "duplicate destination" );
		assert( p:GetNumUnits() == 0 and not p:IsWater() and not p:IsMountain(), "illegal destination" );
		tSeen[ p ] = true;
	end
end

for _, bSmart in ipairs( { false, true } ) do
	local warrior, _, _, wounded, _, enemy = Run( "move warriors to the front and block the opponent warriors", bSmart );
	local tMoves = Orders( "move" );
	local tMissions = Orders( "mission" );
	assert( #tMoves >= 2 and #tMissions > 0, "both clauses should execute" );
	for _, o in ipairs( tMissions ) do assert( o.Unit == warrior or o.Unit == wounded ); end
	if not bSmart then
		assert( #tMoves > 2 and tMoves[ 3 ].Queued, "the block move should queue after the front move" );
	end

	local _, _, _, _, spear = Run( "block the spearman from Rome", bSmart );
	local rome = Map.GetPlot( 5, 5 );
	tMoves = Orders( "move" );
	assert( #Orders( "mission" ) > 0 );
	for _, o in ipairs( tMoves ) do
		assert( Distance( o.Value, spear:GetPlot() ) == 1 );
		assert( Distance( o.Value, rome ) < Distance( spear:GetPlot(), rome ) );
		assert( o.Value:IsHills(), "blocking should prefer the hill" );
	end
	CheckPositions();

	_, _, _, _, spear = Run( "surround the spearman near Rome", bSmart );
	tMoves = Orders( "move" );
	assert( #tMoves > 0 and #Orders( "mission" ) == 0 );
	for _, o in ipairs( tMoves ) do assert( Distance( o.Value, spear:GetPlot() ) == 1 ); end
	CheckPositions();

	local settler;
	warrior, _, settler = Run( "guard the settler with the warrior", bSmart );
	tMoves, tMissions = Orders( "move" ), Orders( "mission" );
	assert( #tMoves == 1 and tMoves[ 1 ].Unit == warrior and Distance( tMoves[ 1 ].Value, settler:GetPlot() ) == 1 );
	assert( #tMissions == 1 and tMissions[ 1 ].Queued and tMissions[ 1 ].Value == GameInfoTypes.MISSION_FORTIFY );

	for _, text in ipairs( { "pull back the wounded", "retreat" } ) do
		_, _, _, wounded = Run( text, bSmart );
		tMoves, tMissions = Orders( "move" ), Orders( "mission" );
		assert( #tMoves == 1 and tMoves[ 1 ].Unit == wounded );
		local p = tMoves[ 1 ].Value;
		if bSmart then
			assert( p ~= rome and Distance( p, wounded:GetPlot() ) <= 2 );
			for _, e in ipairs( ENEMY_UNITS ) do assert( Distance( p, e:GetPlot() ) > 2 ); end
		else
			assert( p == rome );
		end
		assert( #tMissions == 1 and tMissions[ 1 ].Queued and tMissions[ 1 ].Value == GameInfoTypes.MISSION_HEAL );
	end

	Run( "form a line at the front", bSmart );
	tMoves, tMissions = Orders( "move" ), Orders( "mission" );
	assert( #tMoves > 0 and #tMissions > 0 );
	local tRow = {};
	for _, o in ipairs( tMissions ) do tRow[ o.Unit ] = o.Unit:GetPlot(); end
	for _, o in ipairs( tMoves ) do tRow[ o.Unit ] = o.Value; end
	for u, p in pairs( tRow ) do
		local connected = #tMissions == 1;
		for other, q in pairs( tRow ) do if other ~= u and Distance( p, q ) == 1 then connected = true; end end
		assert( connected, "line has an isolated tile" );
	end
	CheckPositions();

	Run( "besiege Paris", bSmart );
	tMoves = Orders( "move" );
	local paris = Map.GetPlot( 12, 5 );
	assert( #tMoves >= 2 and #Orders( "mission" ) == 0 );
	for _, o in ipairs( tMoves ) do
		assert( Distance( o.Value, paris ) == ( o.Unit:IsRanged() and 2 or 1 ), "incorrect siege ring" );
	end
	CheckPositions();
end

Run( "protect the settler using the worker", false, function( Add ) Add( 0, "WORKER", 4, 3 ); end );
local tMissions = Orders( "mission" );
assert( #tMissions == 1 and tMissions[ 1 ].Value == GameInfoTypes.MISSION_SLEEP );

-- A ranged enemy closes the safe ring in smart mode. The same explicit warrior stays selected.
local function AddRanged( Add )
	Add( 1, "ARCHER", 7, 4 );
end
Run( "surround the spearman with the warrior", false, AddRanged );
assert( #Orders( "move" ) == 1 );
Run( "surround the spearman with the warrior", true, AddRanged );
assert( #tOrders == 0, "smart mode should reject projected damage over 60 percent" );

-- Positioned units attack only when a follow-up asks them to.
Run( "surround the spearman with the warrior and attack", false, function()
	MOCK_ORDER = function( kind, u, value, queued )
		table.insert( tOrders, { Kind = kind, Unit = u, Value = value, Queued = queued } );
		if kind == "move" and value:GetNumUnits() == 0 then u.x, u.y = value:GetX(), value:GetY(); end
	end
end );
assert( #Orders( "move" ) == 2, "follow-up attack should use the positioned warrior" );
