-------------------------------------------------
-- Snowve: a popup on turn 0 telling every player what Las Vegas rolled (its UA and two of a UU, UB and UI)
--
-- Every Las Vegas player in a game has the same roll (CvPlayerTraits::ApplyRandomUATrait copies a lower-ID Las
-- Vegas player's), so the popup shows one list and names who plays Las Vegas. Shown to everyone, observers
-- included, when the load screen closes while no turn has passed (Game.GetElapsedGameTurns() == 0), so a reload of
-- turn 0 shows it again. Nothing in a game without a Las Vegas, or with a DLL older than it. The list comes from
-- UI/SnowveVegasRollText.lua, like the game menu's civ icon tooltip (UI/GameMenu.lua), where a Las Vegas player
-- can look it up again later. UI only: nothing sent, nothing saved.
-- Loaded from UI/InGame.xml after SnowveChumpCheck.
-------------------------------------------------
include( "SnowveVegasRollText" );

local WINDOW_MIN_HEIGHT = 240;
-- Space above the text (title) and below it (button and margins); labels report a few pixels less than they draw
local WINDOW_EXTRA_HEIGHT = 170;

local g_bOpen = false;

local function Close()
	if g_bOpen then
		g_bOpen = false;
		UIManager:PopModal( ContextPtr );
		ContextPtr:SetHide( true );
	end
end

local function GetPlayerName( pPlayer )
	local sName = pPlayer:GetNickName();
	if sName == nil or sName == "" then
		sName = pPlayer:GetName();
	end
	return sName;
end

local function ShowIfRolled()
	if g_bOpen or Game.GetElapsedGameTurns() > 0 then
		return;
	end

	local tRolledLines = nil;
	local tNames = {};
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if pPlayer ~= nil and pPlayer:IsEverAlive() then
			local tLines = SnowveGetVegasRolledLines( pPlayer );
			if #tLines > 0 then
				tRolledLines = tRolledLines or tLines;
				table.insert( tNames, GetPlayerName( pPlayer ) );
			end
		end
	end
	if tRolledLines == nil then
		return;
	end

	local sText = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_VEGAS_ROLL_PLAYERS", table.concat( tNames, ", " ) )
		.. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_VEGAS_ROLLED_HEADING" );
	for _, sLine in ipairs( tRolledLines ) do
		sText = sText .. "[NEWLINE][ICON_BULLET]" .. sLine;
	end
	Controls.RollText:SetText( sText );
	Controls.Window:SetSizeY( math.max( WINDOW_MIN_HEIGHT, Controls.RollText:GetSizeY() + WINDOW_EXTRA_HEIGHT ) );

	g_bOpen = true;
	UIManager:PushModal( ContextPtr, true );
end

Controls.CloseButton:RegisterCallback( Mouse.eLClick, Close );

Events.LoadScreenClose.Add( function()
	local bOk, sError = pcall( ShowIfRolled );
	if not bOk then
		print( "SnowveVegasRoll: " .. tostring( sError ) );
	end
end );

-- Esc or Enter closes it; nothing else gets past it while it is up
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if not g_bOpen then
		return false;
	end
	if uiMsg == KeyEvents.KeyDown and ( wParam == Keys.VK_ESCAPE or wParam == Keys.VK_RETURN ) then
		Close();
	end
	return true;
end );

ContextPtr:SetHide( true );
