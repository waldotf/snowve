-------------------------------------------------
-- Snowve Reload, in game: the host's confirmation, the message to everyone, and leaving for the main menu
--
-- The host clicks "Reload from Autosave" or "Save and Reload" in the map options panel (UI/MiniMapPanel.lua,
-- LuaEvents.SnowveReloadOpen( mode )). This screen names the AutoSave_Post_ save of the previous turn, or says the game
-- will be saved as it is, and asks to confirm. On Reload the host (Save and Reload: after saving) sends a
-- chat line "{SNR=<token>}" to everyone (UI/DiploCorner.lua hides it), sets its pending reload (SnowveReloadUtils.lua)
-- and leaves at once (after LEAVE_SECONDS, so the line goes out), without waiting for the others: their game may hand
-- itself a new host meanwhile, but they are leaving too, and the reload lobby is the original host's. Every other
-- client that gets the line from the host sets its own pending reload (to join) and leaves at once. The front end
-- carries on: UI/MainMenu.lua hosts the save on the host, UI/Lobby.lua finds that lobby everywhere else and joins it
-- a few seconds after the server browser opens, once the host has had time to host it.
-- The save screen's buttons (UI/SaveMenu.lua, LuaEvents.SnowveReloadOpen( mode, true )) are personal, for any player:
-- no chat line, this player sets a pending reload as host and leaves at once; the others stay in the game (the
-- engine hands the host role on if it was the host) and can join the new lobby from the server list.
-- Nothing here is game state: chat and this machine's user data only.
-------------------------------------------------
include( "SnowveReloadUtils" );

local CHAT_CODE_PATTERN = "{SNR=(%d+)}";
local LEAVE_SECONDS = 0.5;	-- long enough to draw the status line first, and for the host's chat line to go out

local g_bOpen = false;
local g_bLeaving = false;
local g_fLeaveAt = nil;			-- os.clock() at which to leave
local g_iMode = SNOWVE_RELOAD_MODE_AUTOSAVE;	-- the confirmation: which reload
local g_bLocal = false;							-- the confirmation: personal (the save screen's), not everyone's

local function Show()
	if not g_bOpen then
		g_bOpen = true;
		UIManager:PushModal( ContextPtr, true );
	end
end

local function Close()
	if g_bOpen then
		g_bOpen = false;
		UIManager:PopModal( ContextPtr );
		ContextPtr:SetHide( true );
	end
end

local function ShowStatus( sText )
	Controls.Confirm:SetHide( true );
	Controls.Status:SetText( sText );
	Controls.StatusBox:SetHide( false );
	Show();
end

local function Leave()
	g_fLeaveAt = nil;
	UIManager:SetUICursor( 1 );
	Events.ExitToMainMenu();
end

local function CanReload( bLocal )
	if bLocal then
		return SnowveReload_IsLocalAvailable();
	end
	return SnowveReload_IsAvailable();
end

-- The buttons: iMode SNOWVE_RELOAD_MODE_AUTOSAVE (default) or SNOWVE_RELOAD_MODE_SAVE; bLocal for the save screen's
LuaEvents.SnowveReloadOpen.Add( function( iMode, bLocal )
	bLocal = bLocal == true;
	if g_bLeaving or not CanReload( bLocal ) then
		return;
	end
	g_bLocal = bLocal;
	if iMode == SNOWVE_RELOAD_MODE_SAVE then
		g_iMode = SNOWVE_RELOAD_MODE_SAVE;
		Controls.Title:SetText( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SAVE_RELOAD_TITLE" ) );
		Controls.ConfirmText:SetText( Locale.ConvertTextKey( bLocal and "TXT_KEY_SNOWVE_SAVE_RELOAD_LOCAL_CONFIRM" or "TXT_KEY_SNOWVE_SAVE_RELOAD_CONFIRM", Game.GetGameTurn() ) );
	else
		local sFile = SnowveReload_FindPostAutosave( SnowveReload_TargetTurn() );
		if sFile == nil then
			Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_RELOAD_NO_SAVE" ) );
			return;
		end
		g_iMode = SNOWVE_RELOAD_MODE_AUTOSAVE;
		local tHeader = PreGame.GetFileHeader( sFile );
		local sTurn = ( tHeader ~= nil and tHeader.TurnNumber ~= nil ) and tostring( tHeader.TurnNumber ) or "?";
		Controls.Title:SetText( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_RELOAD_TITLE" ) );
		Controls.ConfirmText:SetText( Locale.ConvertTextKey( bLocal and "TXT_KEY_SNOWVE_RELOAD_LOCAL_CONFIRM" or "TXT_KEY_SNOWVE_RELOAD_CONFIRM", sTurn, SnowveReload_FileName( sFile ) ) );
	end
	Controls.StatusBox:SetHide( true );
	Controls.Confirm:SetHide( false );
	Show();
end );

Controls.No:RegisterCallback( Mouse.eLClick, function()
	if not g_bLeaving then
		Close();
	end
end );

Controls.Yes:RegisterCallback( Mouse.eLClick, function()
	if g_bLeaving or not CanReload( g_bLocal ) then
		Close();
		return;
	end
	local iTurn = SnowveReload_TargetTurn();
	if g_iMode == SNOWVE_RELOAD_MODE_SAVE then
		SnowveReload_SaveNow();
		iTurn = Game.GetGameTurn();
	end
	math.randomseed( os.time() );
	local iToken = math.random( 10000, 99999 );
	SnowveReload_SetPending( SNOWVE_RELOAD_ROLE_HOST, iToken, PreGame.IsInternetGame(), iTurn, g_iMode );
	SnowveReload_Log( "reloading as host, token " .. iToken .. ", turn " .. tostring( iTurn ) .. ( g_bLocal and ", alone" or "" ) );
	g_bLeaving = true;
	g_fLeaveAt = os.clock() + LEAVE_SECONDS;
	if g_bLocal then
		-- Personal: nobody else is told
		ShowStatus( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_RELOAD_LEAVING_LOCAL" ) );
		return;
	end
	Network.SendChat( "{SNR=" .. iToken .. "}", -1, -1 );
	ShowStatus( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_RELOAD_LEAVING_HOST" ) );
end );

-- Everyone else: the host's line
Events.GameMessageChat.Add( function( iFromPlayer, iToPlayer, sText, eTargetType )
	if g_bLeaving or sText == nil or not Game.IsNetworkMultiPlayer() then
		return;
	end
	local sToken = string.match( sText, CHAT_CODE_PATTERN );
	if sToken == nil or iFromPlayer == Game.GetActivePlayer() or iFromPlayer ~= Matchmaking.GetHostID() then
		return;
	end
	SnowveReload_Log( "host's line received, token " .. sToken .. ", leaving" );
	SnowveReload_SetPending( SNOWVE_RELOAD_ROLE_JOIN, tonumber( sToken ), PreGame.IsInternetGame() );
	g_bLeaving = true;
	g_fLeaveAt = os.clock() + LEAVE_SECONDS;
	local pHost = Players[ iFromPlayer ];
	ShowStatus( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_RELOAD_LEAVING", pHost ~= nil and pHost:GetNickName() or "" ) );
end );

-- Runs while the screen is up
ContextPtr:SetUpdate( function()
	if g_fLeaveAt == nil then
		return;
	end
	if os.clock() >= g_fLeaveAt then
		Leave();
	end
end );

-- Nothing gets past the screen while it is up; Esc cancels the confirmation
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if not g_bOpen then
		return false;
	end
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE and not g_bLeaving then
		Close();
	end
	return true;
end );

ContextPtr:SetHide( true );
