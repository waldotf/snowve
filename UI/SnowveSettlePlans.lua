-------------------------------------------------
-- Snowve settle plans (city spot marks)
--
-- Ported from the skirm branch (UI/InGame/SkirmSettlePlans.lua).
--
-- G on a tile steps its mark through a cycle, one press per step: no mark -> a city spot for you -> a city spot for
-- each living teammate in player order -> no mark. In a team of 3: 1 you, 2 teammate A, 3 teammate B, 4 removed.
-- G on a mark a teammate set clears it; the next press starts your own cycle. A mark outlines the tile in gold, gives it an almost transparent white fill and
-- shows the target's civ symbol at a fixed screen size; when the setter is someone else, the setter's civ symbol is
-- shown small in the bottom left corner. Each player can have at most MAX_OWN_MARKS marks that they set.
--
-- The marks are no game state: they travel as team chat lines that end in a {SKP...} code, which every client of the
-- team reads here. So they cannot cause a desync, and players of other teams never receive them. Codes:
--   {SKP+x,y,t}                  the sender set the mark on x,y to target player t ({SKP+x,y}: t = the sender)
--   {SKP-x,y}                    the sender removed the mark on x,y
--   {SKP?}                       the sender (re)joined a running game and asks for the marks
--   {SKP=x,y,s,t;x,y,s,t;...}    answer to {SKP?}: the marks the sender knows, s = setter, t = target
--                                (an entry x,y,s means t = s)
--   {SKP*p}                      the sender cleared every mark that player p set (the panel's Clear button)
-- The chat panel does not show these lines and does not ding for them: UI/DiploCorner.lua (a copy of the BNW
-- file) skips any line with a {SKP code. A mark goes away by itself when a player of the
-- team founds a city within 2 tiles of it. Marks are not saved: after loading a game they are gone, and a player who
-- rejoins gets them back from the teammates.
--
-- Player Indicators panel (top left of the screen): one row per player of the team with their civ symbol, name, the number
-- of marks they set and a Clear button that clears all of them for the whole team. It is toggled by the "Spots"
-- button beside the minimap (MiniMapPanel.lua, LuaEvents.SnowveSettlePlanPanelToggled); the setting is saved per
-- machine in the "SnowveData" user data as bEnabledSettlePlanPanel and is on unless switched off. The panel is
-- hidden while there are no marks and while the city screen is open.
--
-- Differences from the skirm version:
-- - Hex highlight styles: SnowveSettlePlan (gold outline) and SnowveSettlePlanFill (white fill, about 10% opaque)
--   in UI/Highlights.xml, a copy of EUI's file plus these two styles. Colors and opacity are set THERE: tested in
--   game, a FilledHex style is drawn in its own color and the color/alpha passed from Lua is ignored (a 0.10 Lua
--   alpha on an opaque white style gave a solid white tile; the black stock SampleFilledHex darkened tiles).
--   Lua passes matching colors anyway. Do not switch to the "" style: InGame.lua and WorldView.lua clear it.
--   Skirm colors the tile per player; here the outline is gold for everyone and the civ symbols show who it is for.
-- - The key is G (skirm uses Ctrl+K), and repeated presses cycle through the teammates (skirm only toggles). No
--   action in the game database uses G with any modifier; the grid toggle, which was plain G in InGame.lua, is
--   Ctrl+G instead. G is hard-wired here and is not one of the actions in the Snowve hotkey screen: if a player
--   rebinds an action to plain G there, this context gets the key first.
--
-- Loaded from UI/InGame.xml (a copy of the BNW file) inside WorldViewControls, right after the resource icons, so
-- the marks draw just above the map: under unit flags, city banners, panels, chat and popups. Do not load it from
-- InGame.lua with LoadNewContext: that makes it the last child of InGame, drawn over everything.
-------------------------------------------------
include( "IconSupport" );

local CODE_PATTERN = "{SKP([%+%-%?=%*])([%d,;]*)}";
local MAX_CODE_LENGTH = 200;
local CITY_CLEAR_DISTANCE = 2;
local MAX_OWN_MARKS = 40;
local OUTLINE_STYLE = "SnowveSettlePlan";
local FILL_STYLE = "SnowveSettlePlanFill";
-- The real colors are in UI/Highlights.xml (see above); these only match them
local OUTLINE_COLOR = Vector4( 231 / 255, 213 / 255, 0, 1 );	-- gold (COLOR_YIELD_GOLD)
local FILL_COLOR = Vector4( 1, 1, 1, 1 );

local tMarks = {};		-- [ "x,y" ] = { X, Y, Setter, Target, Instance }
local tFreeInstances = {};
local bKeyHeld = false;
local bCityScreenOpen = false;
local RefreshPanel;		-- the Player Indicators panel, defined below the mark functions

local function GetKey( iX, iY )
	return iX .. "," .. iY;
end

local function IsTeammate( iPlayer )
	local pPlayer = Players[ iPlayer ];
	return pPlayer ~= nil and pPlayer:GetTeam() == Game.GetActiveTeam();
end

local function GetPlayerName( iPlayer )
	local pPlayer = Players[ iPlayer ];
	local sName = pPlayer:GetNickName();
	if sName == nil or sName == "" then
		sName = pPlayer:GetName();
	end
	return sName;
end

-- The order G steps through: the active player first, then the living teammates by player ID.
local function GetCycleOrder()
	local iActive = Game.GetActivePlayer();
	local tOrder = { iActive };
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if iPlayer ~= iActive and pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetTeam() == Game.GetActiveTeam() then
			table.insert( tOrder, iPlayer );
		end
	end
	return tOrder;
end

-- The target after the mark's current one, or nil when the next step removes the mark.
local function GetNextTarget( tMark )
	local tOrder = GetCycleOrder();
	if tMark == nil then
		return tOrder[ 1 ];
	end
	for i, iPlayer in ipairs( tOrder ) do
		if iPlayer == tMark.Target then
			return tOrder[ i + 1 ];
		end
	end
	-- The target is no longer a living teammate
	return nil;
end

local function SendCode( sTextKey, sCode )
	if Game.IsNetworkMultiPlayer() and Teams[ Game.GetActiveTeam() ]:GetNumMembers() > 1 then
		Network.SendChat( Locale.ConvertTextKey( sTextKey ) .. " " .. sCode, Game.GetActiveTeam(), -1 );
	end
end

local function HighlightMark( tMark, bOn )
	if bOn and bCityScreenOpen then
		return;
	end
	local vHex = ToHexFromGrid( Vector2( tMark.X, tMark.Y ) );
	Events.SerialEventHexHighlight( vHex, bOn, OUTLINE_COLOR, OUTLINE_STYLE );
	Events.SerialEventHexHighlight( vHex, bOn, FILL_COLOR, FILL_STYLE );
end

-- The city screen has its own highlights, so the marks leave the map while it is open.
local function HighlightAllMarks( bOn )
	bCityScreenOpen = not bOn;
	if bOn then
		for _, tMark in pairs( tMarks ) do
			HighlightMark( tMark, true );
		end
	else
		Events.ClearHexHighlightStyle( OUTLINE_STYLE );
		Events.ClearHexHighlightStyle( FILL_STYLE );
	end
	Controls.MarkStore:SetHide( not bOn );
	RefreshPanel();
end

local function CountMarks( iPlayer )
	local iCount = 0;
	for _, tMark in pairs( tMarks ) do
		if tMark.Setter == iPlayer then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

local function ShowMark( iX, iY, iSetter, iTarget )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark == nil then
		local tInstance = table.remove( tFreeInstances );
		if tInstance == nil then
			tInstance = {};
			ContextPtr:BuildInstanceForControl( "MarkInstance", tInstance, Controls.MarkStore );
		end
		local a, b, c = GridToWorld( iX, iY );
		tInstance.Anchor:SetWorldPositionVal( a, b, c );
		tInstance.Anchor:SetHide( false );
		tMark = { X = iX, Y = iY, Instance = tInstance };
		tMarks[ sKey ] = tMark;
		HighlightMark( tMark, true );
	end
	tMark.Setter = iSetter;
	tMark.Target = iTarget;
	local tInstance = tMark.Instance;
	CivIconHookup( iTarget, 64, tInstance.CivIcon, tInstance.CivIconBG, tInstance.CivIconShadow, true, true, tInstance.CivIconHighlight );
	local sToolTip;
	if iSetter == iTarget then
		tInstance.SetterIndicator:SetHide( true );
		sToolTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_TT", GetPlayerName( iTarget ) );
	else
		CivIconHookup( iSetter, 32, tInstance.SetterIcon, tInstance.SetterIconBG, tInstance.SetterIconShadow, true, true );
		tInstance.SetterIndicator:SetHide( false );
		sToolTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_FOR_TT", GetPlayerName( iTarget ), GetPlayerName( iSetter ) );
	end
	-- What G does here for the viewer: step your own mark, clear someone else's
	if iSetter == Game.GetActivePlayer() then
		sToolTip = sToolTip .. "[NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_HINT_NEXT" );
	else
		sToolTip = sToolTip .. "[NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_HINT_CLEAR" );
	end
	tInstance.Mark:SetToolTipString( sToolTip );
	RefreshPanel();
end

local function HideMark( iX, iY )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark ~= nil then
		HighlightMark( tMark, false );
		tMark.Instance.Anchor:SetHide( true );
		table.insert( tFreeInstances, tMark.Instance );
		tMarks[ sKey ] = nil;
		RefreshPanel();
	end
end

-- Clears every mark iSetter set; bSend tells the rest of the team (the panel's Clear button).
local function ClearMarksOf( iSetter, bSend )
	local tCleared = {};
	for _, tMark in pairs( tMarks ) do
		if tMark.Setter == iSetter then
			table.insert( tCleared, tMark );
		end
	end
	for _, tMark in ipairs( tCleared ) do
		HideMark( tMark.X, tMark.Y );
	end
	if bSend then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_CLEAR", "{SKP*" .. iSetter .. "}" );
	end
end

-------------------------------------------------
-- Player Indicators panel (see the top of the file)
-------------------------------------------------
local PANEL_PAD_Y = 40;		-- title above the rows plus the bottom margin, see SnowveSettlePlans.xml
local g_PanelUserData = Modding.OpenUserData( "SnowveData", 1 );
local bPanelEnabled = g_PanelUserData.GetValue( "bEnabledSettlePlanPanel" ) ~= 0;
local tPanelRows = {};		-- [ iPlayer ] = SpotRowInstance; built once per player and reused, never destroyed

-- You, then the living teammates (the G cycle order), then anyone else who still has marks, e.g. a teammate who died.
local function GetPanelPlayers()
	local tPlayers = GetCycleOrder();
	local tListed = {};
	for _, iPlayer in ipairs( tPlayers ) do
		tListed[ iPlayer ] = true;
	end
	local tOthers = {};
	for _, tMark in pairs( tMarks ) do
		if not tListed[ tMark.Setter ] then
			tListed[ tMark.Setter ] = true;
			table.insert( tOthers, tMark.Setter );
		end
	end
	table.sort( tOthers );
	for _, iPlayer in ipairs( tOthers ) do
		table.insert( tPlayers, iPlayer );
	end
	return tPlayers;
end

local function GetPanelRow( iPlayer )
	local tRow = tPanelRows[ iPlayer ];
	if tRow == nil then
		tRow = {};
		ContextPtr:BuildInstanceForControl( "SpotRowInstance", tRow, Controls.SpotPanelStack );
		CivIconHookup( iPlayer, 32, tRow.CivIcon, tRow.CivIconBG, tRow.CivIconShadow, true, true );
		tRow.ClearButton:RegisterCallback( Mouse.eLClick, function() ClearMarksOf( iPlayer, true ); end );
		tPanelRows[ iPlayer ] = tRow;
	end
	return tRow;
end

RefreshPanel = function()
	local bAnyMarks = next( tMarks ) ~= nil;
	local bShow = bPanelEnabled and bAnyMarks and not bCityScreenOpen;
	Controls.SpotPanel:SetHide( not bShow );
	if not bShow then
		return;
	end
	for _, tRow in pairs( tPanelRows ) do
		tRow.Row:SetHide( true );
	end
	for _, iPlayer in ipairs( GetPanelPlayers() ) do
		local tRow = GetPanelRow( iPlayer );
		local iCount = CountMarks( iPlayer );
		local sName = GetPlayerName( iPlayer );
		tRow.Row:SetHide( false );
		tRow.Name:SetText( sName );
		tRow.Count:SetText( tostring( iCount ) );
		tRow.ClearButton:SetDisabled( iCount == 0 );
		tRow.ClearButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_CLEAR_TT", sName ) );
	end
	Controls.SpotPanelStack:CalculateSize();
	Controls.SpotPanelStack:ReprocessAnchoring();
	Controls.SpotPanel:SetSizeY( Controls.SpotPanelStack:GetSizeY() + PANEL_PAD_Y );
end

LuaEvents.SnowveSettlePlanPanelToggled.Add( function( bEnabled )
	bPanelEnabled = bEnabled;
	RefreshPanel();
end );
-- A teammate may have died since the last refresh
Events.ActivePlayerTurnStart.Add( function() RefreshPanel(); end );

-- One press of G on a tile: the next step of the cycle (see the top of the file).
local function CycleMark( pPlot )
	local iX, iY = pPlot:GetX(), pPlot:GetY();
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	local iActive = Game.GetActivePlayer();
	-- Someone else's mark: the first press only clears it
	local iNextTarget = nil;
	if tMark == nil or tMark.Setter == iActive then
		iNextTarget = GetNextTarget( tMark );
	end
	if iNextTarget == nil then
		HideMark( iX, iY );
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_REMOVE", "{SKP-" .. sKey .. "}" );
	elseif tMark == nil and CountMarks( iActive ) >= MAX_OWN_MARKS then
		-- This press would add a mark to the ones you set
		Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_LIMIT", MAX_OWN_MARKS ) );
	else
		ShowMark( iX, iY, iActive, iNextTarget );
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ADD", "{SKP+" .. sKey .. "," .. iNextTarget .. "}" );
	end
end

-- Answer to {SKP?}, split into several lines if there are many marks.
local function SendAllMarks()
	local sData = "";
	for _, tMark in pairs( tMarks ) do
		local sEntry = tMark.X .. "," .. tMark.Y .. "," .. tMark.Setter .. "," .. tMark.Target;
		if sData ~= "" and #sData + #sEntry + 7 > MAX_CODE_LENGTH then
			SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
			sData = "";
		end
		if sData == "" then
			sData = sEntry;
		else
			sData = sData .. ";" .. sEntry;
		end
	end
	if sData ~= "" then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
	end
end

local function OnChat( iFromPlayer, iToPlayer, sText, eTargetType )
	-- The sender already changed its own marks; skip its echo.
	if iFromPlayer == Game.GetActivePlayer() or not IsTeammate( iFromPlayer ) or sText == nil then
		return;
	end
	local sType, sData = string.match( sText, CODE_PATTERN );
	if sType == "+" then
		local sX, sY, sTarget = string.match( sData, "^(%d+),(%d+),?(%d*)$" );
		local iX, iY, iTarget = tonumber( sX ), tonumber( sY ), tonumber( sTarget ) or iFromPlayer;
		if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil and IsTeammate( iTarget ) then
			ShowMark( iX, iY, iFromPlayer, iTarget );
		end
	elseif sType == "-" then
		local sX, sY = string.match( sData, "^(%d+),(%d+)$" );
		local iX, iY = tonumber( sX ), tonumber( sY );
		if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil then
			HideMark( iX, iY );
		end
	elseif sType == "?" then
		SendAllMarks();
	elseif sType == "=" then
		for sEntry in string.gmatch( sData, "[^;]+" ) do
			local sX, sY, sSetter, sTarget = string.match( sEntry, "^(%d+),(%d+),(%d+),?(%d*)$" );
			local iX, iY, iSetter = tonumber( sX ), tonumber( sY ), tonumber( sSetter );
			local iTarget = tonumber( sTarget ) or iSetter;
			if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil and IsTeammate( iSetter ) and IsTeammate( iTarget )
					and tMarks[ GetKey( iX, iY ) ] == nil then
				ShowMark( iX, iY, iSetter, iTarget );
			end
		end
	elseif sType == "*" then
		local iSetter = tonumber( string.match( sData, "^(%d+)$" ) );
		if iSetter ~= nil then
			ClearMarksOf( iSetter, false );
		end
	end
end
Events.GameMessageChat.Add( OnChat );

local function OnCityCreated( vHexPos, iPlayer, iCityID )
	if not IsTeammate( iPlayer ) then
		return;
	end
	local pCity = Players[ iPlayer ]:GetCityByID( iCityID );
	if pCity == nil then
		return;
	end
	local iCityX, iCityY = pCity:GetX(), pCity:GetY();
	for _, tMark in pairs( tMarks ) do
		if Map.PlotDistance( iCityX, iCityY, tMark.X, tMark.Y ) <= CITY_CLEAR_DISTANCE then
			HideMark( tMark.X, tMark.Y );
		end
	end
end
Events.SerialEventCityCreated.Add( OnCityCreated );

-- A player who rejoins (or loads a running game) asks the teammates for their marks.
local function OnGameInitComplete()
	if Game.GetElapsedGameTurns() > 0 then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_REQUEST", "{SKP?}" );
	end
end
Events.SequenceGameInitComplete.Add( OnGameInitComplete );

Events.SerialEventEnterCityScreen.Add( function() HighlightAllMarks( false ); end );
Events.SerialEventExitCityScreen.Add( function() HighlightAllMarks( true ); end );

local function InputHandler( uiMsg, wParam, lParam )
	if wParam ~= Keys.G then
		return false;
	end
	if uiMsg == KeyEvents.KeyUp then
		bKeyHeld = false;
		return false;
	end
	-- Plain G only: Ctrl+G is the grid toggle (InGame.lua)
	if uiMsg == KeyEvents.KeyDown and not UIManager:GetControl() and not UIManager:GetAlt() and not UIManager:GetShift() then
		-- Holding the key repeats KeyDown; only the first one steps the cycle.
		if not bKeyHeld then
			bKeyHeld = true;
			local pPlot = Map.GetPlot( UI.GetMouseOverHex() );
			if pPlot ~= nil then
				CycleMark( pPlot );
			end
		end
		return true;
	end
	return false;
end
ContextPtr:SetInputHandler( InputHandler );
RefreshPanel();
