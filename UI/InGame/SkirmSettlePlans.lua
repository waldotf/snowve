-- Skirm settle plans. Ctrl+K marks the tile under the mouse as a planned city spot for your team; Ctrl+K on a marked
-- tile removes the mark, also one a teammate set. A mark tints and outlines the tile in the color of the player who set
-- it (hex highlight styles SkirmSettlePlanFill and SkirmSettlePlan in UI/Core/Highlights.xml) and shows that player's
-- civ symbol at a fixed screen size. Each player can have at most MAX_OWN_MARKS marks.
-- The marks are no game state: they travel as team chat lines that end in a {SKP...} code, which every client of the
-- team reads here. So they cannot cause a desync, and players of other teams never receive them. Codes:
--   {SKP+x,y}                the sender marked x,y
--   {SKP-x,y}                the sender removed the mark on x,y
--   {SKP?}                   the sender (re)joined a running game and asks for the marks
--   {SKP=x,y,p;x,y,p;...}    answer to {SKP?}: the marks the sender knows, p = the player who set the mark
-- The chat panel (base game DiploCorner.lua) still shows these lines. A mark goes away by itself when a player of the
-- team founds a city within 2 tiles of it. Marks are not saved: after loading a game they are gone, and a player who
-- rejoins gets them back from the teammates.
include( "IconSupport" );

local CODE_PATTERN = "{SKP([%+%-%?=])([%d,;]*)}";
local MAX_CODE_LENGTH = 200;
local CITY_CLEAR_DISTANCE = 2;
local MAX_OWN_MARKS = 15;
local OUTLINE_STYLE = "SkirmSettlePlan";
local FILL_STYLE = "SkirmSettlePlanFill";
local FILL_ALPHA = 0.35;

local tMarks = {};		-- [ "x,y" ] = { X, Y, Player, Instance }
local tFreeInstances = {};
local bKeyHeld = false;
local bCityScreenOpen = false;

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
	local vColor = EUI.PrimaryColors[ tMark.Player ] or Vector4( 1, 1, 1, 1 );
	Events.SerialEventHexHighlight( vHex, bOn, Vector4( vColor.x, vColor.y, vColor.z, 1 ), OUTLINE_STYLE );
	Events.SerialEventHexHighlight( vHex, bOn, Vector4( vColor.x, vColor.y, vColor.z, FILL_ALPHA ), FILL_STYLE );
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
end

local function CountMarks( iPlayer )
	local iCount = 0;
	for _, tMark in pairs( tMarks ) do
		if tMark.Player == iPlayer then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

local function ShowMark( iX, iY, iPlayer )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark ~= nil and tMark.Player ~= iPlayer then
		HighlightMark( tMark, false );
	end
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
	end
	tMark.Player = iPlayer;
	local tInstance = tMark.Instance;
	CivIconHookup( iPlayer, 64, tInstance.CivIcon, tInstance.CivIconBG, tInstance.CivIconShadow, true, true, tInstance.CivIconHighlight );
	tInstance.Mark:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_SETTLE_PLAN_TT", GetPlayerName( iPlayer ) ) );
	HighlightMark( tMark, true );
end

local function HideMark( iX, iY )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark ~= nil then
		HighlightMark( tMark, false );
		tMark.Instance.Anchor:SetHide( true );
		table.insert( tFreeInstances, tMark.Instance );
		tMarks[ sKey ] = nil;
	end
end

local function ToggleMark( pPlot )
	local iX, iY = pPlot:GetX(), pPlot:GetY();
	local sKey = GetKey( iX, iY );
	if tMarks[ sKey ] ~= nil then
		HideMark( iX, iY );
		SendCode( "TXT_KEY_SKIRM_SETTLE_PLAN_CHAT_REMOVE", "{SKP-" .. sKey .. "}" );
	elseif CountMarks( Game.GetActivePlayer() ) >= MAX_OWN_MARKS then
		Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SKIRM_SETTLE_PLAN_LIMIT", MAX_OWN_MARKS ) );
	else
		ShowMark( iX, iY, Game.GetActivePlayer() );
		SendCode( "TXT_KEY_SKIRM_SETTLE_PLAN_CHAT_ADD", "{SKP+" .. sKey .. "}" );
	end
end

-- Answer to {SKP?}, split into several lines if there are many marks.
local function SendAllMarks()
	local sData = "";
	for _, tMark in pairs( tMarks ) do
		local sEntry = tMark.X .. "," .. tMark.Y .. "," .. tMark.Player;
		if sData ~= "" and #sData + #sEntry + 7 > MAX_CODE_LENGTH then
			SendCode( "TXT_KEY_SKIRM_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
			sData = "";
		end
		if sData == "" then
			sData = sEntry;
		else
			sData = sData .. ";" .. sEntry;
		end
	end
	if sData ~= "" then
		SendCode( "TXT_KEY_SKIRM_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
	end
end

local function OnChat( iFromPlayer, iToPlayer, sText, eTargetType )
	-- The sender already changed its own marks; skip its echo.
	if iFromPlayer == Game.GetActivePlayer() or not IsTeammate( iFromPlayer ) or sText == nil then
		return;
	end
	local sType, sData = string.match( sText, CODE_PATTERN );
	if sType == "+" or sType == "-" then
		local iX, iY = string.match( sData, "^(%d+),(%d+)$" );
		iX, iY = tonumber( iX ), tonumber( iY );
		if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil then
			if sType == "+" then
				ShowMark( iX, iY, iFromPlayer );
			else
				HideMark( iX, iY );
			end
		end
	elseif sType == "?" then
		SendAllMarks();
	elseif sType == "=" then
		for sX, sY, sPlayer in string.gmatch( sData, "(%d+),(%d+),(%d+)" ) do
			local iX, iY, iPlayer = tonumber( sX ), tonumber( sY ), tonumber( sPlayer );
			if Map.GetPlot( iX, iY ) ~= nil and IsTeammate( iPlayer ) and tMarks[ GetKey( iX, iY ) ] == nil then
				ShowMark( iX, iY, iPlayer );
			end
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
		SendCode( "TXT_KEY_SKIRM_SETTLE_PLAN_CHAT_REQUEST", "{SKP?}" );
	end
end
Events.SequenceGameInitComplete.Add( OnGameInitComplete );

Events.SerialEventEnterCityScreen.Add( function() HighlightAllMarks( false ); end );
Events.SerialEventExitCityScreen.Add( function() HighlightAllMarks( true ); end );

local function InputHandler( uiMsg, wParam, lParam )
	if wParam ~= Keys.K then
		return false;
	end
	if uiMsg == KeyEvents.KeyUp then
		bKeyHeld = false;
		return false;
	end
	if uiMsg == KeyEvents.KeyDown and UIManager:GetControl() then
		-- Holding the key repeats KeyDown; only the first one toggles.
		if not bKeyHeld then
			bKeyHeld = true;
			local pPlot = Map.GetPlot( UI.GetMouseOverHex() );
			if pPlot ~= nil then
				ToggleMark( pPlot );
			end
		end
		return true;
	end
	return false;
end
ContextPtr:SetInputHandler( InputHandler );
