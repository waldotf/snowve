-------------------------------------------------
-- Snowve Reload: shared by the in-game button (UI/SnowveReload.lua) and the front end (UI/MainMenu.lua, UI/Lobby.lua)
--
-- "Reload from Autosave" (the host's button in the map options panel) does what players do by hand to undo a turn:
-- everyone goes back to the main menu, the host hosts a lobby with the AutoSave_Post_ multiplayer autosave of the
-- previous turn, and everyone joins it and lands in the staging room. "Save and Reload" does the same with a save the
-- host makes of the game as it is (SAVE_NAME), for a reload that loses nothing. The save screen has both too, for any
-- player and personal: that player alone leaves and hosts the save, without telling the others, who stay in the game. What carries over from the game to the
-- front end is a pending reload in this machine's SnowveData user data (numbers only): the role (host or join), which
-- save (mode), its turn, a token that names the lobby ("Snowve reload <token>"), when it was set, and whether the game
-- was an internet one. It expires after PENDING_SECONDS and is cleared once acted on, so the front end does nothing
-- unless a reload is under way.
-------------------------------------------------
SNOWVE_RELOAD_ROLE_HOST = 1;
SNOWVE_RELOAD_ROLE_JOIN = 2;
SNOWVE_RELOAD_MODE_AUTOSAVE = 1;	-- Reload from Autosave: the previous turn's AutoSave_Post_
SNOWVE_RELOAD_MODE_SAVE = 2;		-- Save and Reload: the save just made, SNOWVE_RELOAD_SAVE_NAME
SNOWVE_RELOAD_SAVE_NAME = "SnowveReload";	-- Saves\multi\SnowveReload.Civ5Save, overwritten by each Save and Reload
local PENDING_SECONDS = 300;	-- leaving a game and loading the front end can take a while on a slow machine
local AUTOSAVE_PREFIX = "AutoSave_Post_";
local g_SnowveReloadData = Modding.OpenUserData( "SnowveData", 1 );

function SnowveReload_LobbyName( iToken )
	return "Snowve reload " .. tostring( iToken );
end

function SnowveReload_FileName( sFile )
	return string.match( sFile, "([^\\/]+)$" ) or sFile;
end

-- The turn an AutoSave_Post_ save is of, from its name ("AutoSave_Post_0095 AD-0650.Civ5Save" -> 95), or nil
function SnowveReload_FileTurn( sFile )
	local sTurn = string.match( SnowveReload_FileName( sFile ), "^" .. AUTOSAVE_PREFIX .. "(%d+)" );
	return sTurn ~= nil and tonumber( sTurn ) or nil;
end

-- The turn to reload: the previous one, so what happened in the last turn processing is undone
function SnowveReload_TargetTurn()
	return Game.GetGameTurn() - 1;
end

-- The AutoSave_Post_ multiplayer autosave of turn iTurn, or nil. Not the newest file: the folder keeps saves of later
-- turns from earlier sessions. If more than one matches, the newest by file time wins. GetSavedGameModificationTimeRaw
-- gives the two halves of the file time as signed 32-bit numbers, so a low half of 2^31 or more reads as negative.
function SnowveReload_FindPostAutosave( iTurn )
	if iTurn == nil then
		return nil;
	end
	local tFiles = {};
	UI.SaveFileList( tFiles, GameTypes.GAME_NETWORK_MULTIPLAYER, true, true );
	local sBest, fBestTime = nil, nil;
	for _, sFile in ipairs( tFiles ) do
		if SnowveReload_FileTurn( sFile ) == iTurn then
			local iHigh, iLow = UI.GetSavedGameModificationTimeRaw( sFile );
			local fTime = -1;
			if iHigh ~= nil and iLow ~= nil then
				if iLow < 0 then
					iLow = iLow + 4294967296;
				end
				fTime = iHigh * 4294967296 + iLow;
			end
			if sBest == nil or fTime > fBestTime then
				sBest, fBestTime = sFile, fTime;
			end
		end
	end
	return sBest;
end

-- The multiplayer save named SNOWVE_RELOAD_SAVE_NAME (Save and Reload's), or nil
function SnowveReload_FindReloadSave()
	local tFiles = {};
	UI.SaveFileList( tFiles, GameTypes.GAME_NETWORK_MULTIPLAYER, false, true );
	local sWanted = string.lower( SNOWVE_RELOAD_SAVE_NAME .. ".Civ5Save" );
	for _, sFile in ipairs( tFiles ) do
		if string.lower( SnowveReload_FileName( sFile ) ) == sWanted then
			return sFile;
		end
	end
	return nil;
end

-- In game, Save and Reload: save the game as it is to SNOWVE_RELOAD_SAVE_NAME, removing the last one first so a save
-- that fails can't leave an old file to be loaded. UI.SaveGame writes the game as it is now. The Save menu only uses it
-- when overwriting a save: a new name in a started multiplayer game gets UI.CopyLastAutoSave, a copy of the last
-- autosave, which is why players save twice to the same name. Calling UI.SaveGame is that second save.
function SnowveReload_SaveNow()
	local sOld = SnowveReload_FindReloadSave();
	if sOld ~= nil then
		UI.DeleteSavedGame( sOld );
	end
	UI.SaveGame( SNOWVE_RELOAD_SAVE_NAME );
end

-- The save a pending host reload loads, and its header, or nil: the previous turn's AutoSave_Post_, or for Save and
-- Reload the save it made, if it is of the turn the reload was started on
function SnowveReload_FindPendingSave( tPending )
	local sFile;
	if tPending.Mode == SNOWVE_RELOAD_MODE_SAVE then
		sFile = SnowveReload_FindReloadSave();
	else
		sFile = SnowveReload_FindPostAutosave( tPending.Turn );
	end
	local tHeader = sFile ~= nil and PreGame.GetFileHeader( sFile ) or nil;
	if tHeader == nil or ( tPending.Mode == SNOWVE_RELOAD_MODE_SAVE and tHeader.TurnNumber ~= tPending.Turn ) then
		return nil, nil;
	end
	return sFile, tHeader;
end

function SnowveReload_SetPending( iRole, iToken, bInternet, iTurn, iMode )
	g_SnowveReloadData.SetValue( "ReloadToken", iToken );
	g_SnowveReloadData.SetValue( "ReloadTurn", iTurn or -1 );
	g_SnowveReloadData.SetValue( "ReloadMode", iMode or SNOWVE_RELOAD_MODE_AUTOSAVE );
	g_SnowveReloadData.SetValue( "ReloadTime", os.time() );
	g_SnowveReloadData.SetValue( "ReloadInternet", bInternet and 1 or 0 );
	g_SnowveReloadData.SetValue( "ReloadRole", iRole );
end

function SnowveReload_ClearPending()
	g_SnowveReloadData.SetValue( "ReloadRole", 0 );
end

-- Front end: the multiplayer settings a pending reload needs (internet or LAN), as the multiplayer screen's Internet
-- and LAN buttons set them. That screen's ShowHideHandler resets PreGame, so the server browser applies them again.
function SnowveReload_ApplyLobbyMode( tPending )
	UI.SetMultiplayerLobbyMode( tPending.Internet and MultiplayerLobbyMode.LOBBYMODE_STANDARD_INTERNET or MultiplayerLobbyMode.LOBBYMODE_STANDARD_LAN );
	PreGame.SetGameType( GameTypes.GAME_NETWORK_MULTIPLAYER );
	if PreGame.SetInternetGame ~= nil then
		PreGame.SetInternetGame( tPending.Internet );
	end
end

-- Lua.log lines for the reload flow (each machine's own log: Documents/My Games/Sid Meier's Civilization 5/Logs)
function SnowveReload_Log( sText )
	print( "Snowve reload: " .. sText );
end

-- { Role, Token, Internet } while a reload is pending on this machine, else nil (an expired one is cleared)
function SnowveReload_GetPending()
	local iRole = g_SnowveReloadData.GetValue( "ReloadRole" );
	if iRole ~= SNOWVE_RELOAD_ROLE_HOST and iRole ~= SNOWVE_RELOAD_ROLE_JOIN then
		return nil;
	end
	local iTime = g_SnowveReloadData.GetValue( "ReloadTime" );
	local iNow = os.time();
	if iTime == nil or iNow < iTime or iNow - iTime > PENDING_SECONDS then
		SnowveReload_ClearPending();
		return nil;
	end
	return { Role = iRole, Token = g_SnowveReloadData.GetValue( "ReloadToken" ), Internet = g_SnowveReloadData.GetValue( "ReloadInternet" ) == 1,
		Turn = g_SnowveReloadData.GetValue( "ReloadTurn" ),
		Mode = g_SnowveReloadData.GetValue( "ReloadMode" ) == SNOWVE_RELOAD_MODE_SAVE and SNOWVE_RELOAD_MODE_SAVE or SNOWVE_RELOAD_MODE_AUTOSAVE };
end

-- In game: may the active player do a personal reload (the save screen's buttons)? Any player of a network game, not
-- hot seat and not the dedicated server itself: it leaves alone and hosts the save, the others stay in the game.
function SnowveReload_IsLocalAvailable()
	return Game ~= nil and Game.IsNetworkMultiPlayer() and not PreGame.IsHotSeatGame() and not Network.IsDedicatedServer();
end

-- In game: may the active player reload? The host of a network game (not hot seat, not a dedicated server, which is
-- what Pitboss runs on). Not Game.IsOption( "GAMEOPTION_PITBOSS" ): a lobby that never set it reads the GameOptions
-- default, which is true in Snowve's database, so that was true in every game and hid the button.
function SnowveReload_IsAvailable()
	return Game ~= nil and Game.IsNetworkMultiPlayer() and not PreGame.IsHotSeatGame() and Matchmaking.IsHost()
		and not Network.IsDedicatedServer();
end
