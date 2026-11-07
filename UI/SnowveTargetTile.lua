-------------------------------------------------
-- Target tile
--
-- Alt + left click on a tile tags it as the target tile; Alt + click on it again clears it (UI/InGame.lua's
-- ClickSelect calls LuaEvents.SnowveTargetTileClick). While a tile is tagged:
--   - it is outlined (style SnowveTargetTile in UI/Highlights.xml);
--   - the unit list and the Military Overview show a "Dist." column for air units and sort by it
--     (UI/SnowveTargetDistance.lua, LuaEvents.SnowveTargetTileChanged);
--   - Tab selects the next plane in strike range that can still attack, in the order of those lists.
-- Shift+F3 opens the unit list, and closes it again.
-- Local to this player's screen: nothing is sent over the network, so it cannot desync.
-- Loaded from UI/InGame.lua.
-------------------------------------------------
include( "FLuaVector" );

local TARGET_STYLE = "SnowveTargetTile";
local TAB_DELAY = 0.45; -- seconds between two Tab selections, so a held or bounced key doesn't skip planes

local g_TargetPlot = nil;
local g_TabLast = nil; -- the last plane Tab picked (its sort key), nil = start at the top
local g_TabTime = -1;

-- same order as the in-range planes in the unit lists: farthest first, then name, then ID
local function TabLess( a, b )
	if a.dist ~= b.dist then
		return a.dist > b.dist;
	end
	if a.name ~= b.name then
		return Locale.Compare( a.name, b.name ) == -1;
	end
	return a.id < b.id;
end

-- planes (no nukes) in strike range of the target tile that can still attack this turn
local function TabNextPlane()
	local now = os.clock();
	if now - g_TabTime < TAB_DELAY and now >= g_TabTime then
		return;
	end
	g_TabTime = now;
	local tx, ty = g_TargetPlot:GetX(), g_TargetPlot:GetY();
	local list = {};
	for unit in Players[ Game.GetActivePlayer() ]:Units() do
		if unit:GetDomainType() == DomainTypes.DOMAIN_AIR and not unit:CanNuke() and unit:CanMove() and not unit:IsOutOfAttacks() then
			local plot = unit:GetPlot();
			local iDist = Map.PlotDistance( plot:GetX(), plot:GetY(), tx, ty );
			if iDist <= unit:Range() then
				table.insert( list, { unit = unit, dist = iDist, name = Locale.ConvertTextKey( unit:GetNameKey() ), id = unit:GetID() } );
			end
		end
	end
	if #list == 0 then
		return;
	end
	table.sort( list, TabLess );
	-- the next one after the last pick (planes that attacked have dropped out); past the end, back to the top
	local pick = list[1];
	if g_TabLast ~= nil then
		for _, entry in ipairs( list ) do
			if TabLess( g_TabLast, entry ) then
				pick = entry;
				break;
			end
		end
	end
	g_TabLast = { dist = pick.dist, name = pick.name, id = pick.id };
	if UI.GetInterfaceMode() ~= InterfaceModeTypes.INTERFACEMODE_SELECTION then
		UI.SetInterfaceMode( InterfaceModeTypes.INTERFACEMODE_SELECTION );
	end
	UI.SelectUnit( pick.unit );
end

local function ShowTargetTile()
	Events.ClearHexHighlightStyle( TARGET_STYLE );
	if g_TargetPlot ~= nil then
		local hexID = ToHexFromGrid( Vector2( g_TargetPlot:GetX(), g_TargetPlot:GetY() ) );
		Events.SerialEventHexHighlight( hexID, true, Vector4( 1.0, 1.0, 1.0, 1.0 ), TARGET_STYLE );
	end
end

local function SetTargetTile( plot )
	g_TargetPlot = plot;
	g_TabLast = nil;
	ShowTargetTile();
	if plot ~= nil then
		LuaEvents.SnowveTargetTileChanged( plot:GetX(), plot:GetY() );
	else
		LuaEvents.SnowveTargetTileChanged( -1, -1 );
	end
end

-- tagging the tagged tile again clears it
LuaEvents.SnowveTargetTileClick.Add( function( x, y )
	local plot = Map.GetPlot( x, y );
	if plot == nil then
		return;
	end
	if g_TargetPlot ~= nil and g_TargetPlot:GetX() == x and g_TargetPlot:GetY() == y then
		SetTargetTile( nil );
	else
		SetTargetTile( plot );
	end
end );
LuaEvents.SnowveClearTargetTile.Add( function() SetTargetTile( nil ); end );

-- other screens (e.g. the city screen) may clear all highlights
Events.SerialEventExitCityScreen.Add( ShowTargetTile );
Events.ActivePlayerTurnStart.Add( ShowTargetTile );
Events.ActivePlayerTurnStart.Add( function() g_TabLast = nil; end );
Events.GameplaySetActivePlayer.Add( function() SetTargetTile( nil ); end );

-- Tab (plain, while a tile is tagged): next plane in range. Without a tagged tile Tab is left alone.
-- Shift+F3: open the unit list, or close it when it is open
local g_InfoCorner = nil;
Events.OpenInfoCorner.Add( function( iInfoType ) g_InfoCorner = iInfoType; end );

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_F3 and UIManager:GetShift()
		and not UIManager:GetAlt() and not UIManager:GetControl() then
		if g_InfoCorner == InfoCornerID.Units then
			Events.OpenInfoCorner( InfoCornerID.None );
		else
			Events.OpenInfoCorner( InfoCornerID.Units );
		end
		return true;
	end
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_TAB and g_TargetPlot ~= nil
		and not UIManager:GetAlt() and not UIManager:GetControl() and not UIManager:GetShift() then
		TabNextPlane();
		return true;
	end
	return false;
end );
