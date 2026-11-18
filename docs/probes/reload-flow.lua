-- Snowve: Reload button probe (no DLL build needed)
--
-- Checks what a "Reload" button depends on: everyone back to the main menu, the host hosts a lobby for its newest
-- AutoSave_Post_ save, the other players find that lobby and join it, and the staging room comes up as after a
-- manual reload. Run the steps in order in the FireTuner Lua console, in the context each one names, and keep the
-- output (tuner or Lua.log). Steps 1 and 2 only read; 3 to 5 are what the button would do, one machine at a time.
--
-- What each step answers:
--   1 InGame, host: does UI.SaveFileList see the multiplayer autosaves in game, which one is the newest
--     AutoSave_Post_, and what turn is it (the confirmation popup would show it)?
--   2 InGame, everyone: the lobby type and game name to recreate, and whether the host can be told apart
--     (Matchmaking.IsHost, GetHostID against player IDs, for checking the sender of the reload message).
--   3 InGame: Events.ExitToMainMenu() from the console, as the button would call it outside the Esc menu
--     (GameMenu.lua's "Main Menu" calls the same). Clients first, then the host: does the host leaving last avoid
--     a host migration? Afterwards, does the main menu get SystemUpdateUI(RestoreUI, "MainMenu") (step 4 hooks it)?
--   4 Front end (MainMenu context), host: can a lobby for a save be hosted straight from the main menu, skipping
--     Multiplayer > Internet > Host > Load Game? Expect the staging room to open with the save's slots.
--   5 Front end (MainMenu context), each other player: is the new lobby in the internet list within a few seconds,
--     found by a word in its name, and does JoinMultiplayerGame on it bring up the staging room?

-- Step 1 (InGame, host)
function SnowveR_FindAutosave()
	local tFiles = {};
	UI.SaveFileList( tFiles, GameTypes.GAME_NETWORK_MULTIPLAYER, true, true );
	local sBest, iBestHigh, iBestLow = nil, nil, nil;
	for _, sFile in ipairs( tFiles ) do
		local sName = string.match( sFile, "([^\\/]+)$" ) or sFile;
		local iHigh, iLow = UI.GetSavedGameModificationTimeRaw( sFile );
		print( sName, iHigh, iLow );
		if string.find( sName, "AutoSave_Post_", 1, true ) == 1 then
			if sBest == nil or iHigh > iBestHigh or ( iHigh == iBestHigh and iLow > iBestLow ) then
				sBest, iBestHigh, iBestLow = sFile, iHigh, iLow;
			end
		end
	end
	print( "files: " .. #tFiles .. ", newest AutoSave_Post_: " .. tostring( sBest ) );
	if sBest ~= nil then
		local tHeader = PreGame.GetFileHeader( sBest );
		if tHeader ~= nil then
			print( "turn " .. tostring( tHeader.TurnNumber ) .. ", world size " .. tostring( tHeader.WorldSize ) );
		end
	end
	SnowveR_File = sBest;
	return sBest;
end

-- Step 2 (InGame, everyone)
function SnowveR_Facts()
	print( "IsInternetGame", PreGame.IsInternetGame(), "LobbyMode", UI.GetMultiplayerLobbyMode(),
		"GameName", Matchmaking.GetCurrentGameName() );
	print( "IsHost", Matchmaking.IsHost(), "HostID", Matchmaking.GetHostID(), "ActivePlayer", Game.GetActivePlayer(),
		"LocalID", Matchmaking.GetLocalID() );
end

-- Step 3 (InGame): Events.ExitToMainMenu();

-- Step 4 (front end, MainMenu context, host). sFile: the path step 1 printed. sName: e.g. "Snowve reload 1234".
function SnowveR_Host( sFile, sName )
	UI.SetMultiplayerLobbyMode( MultiplayerLobbyMode.LOBBYMODE_STANDARD_INTERNET );
	PreGame.SetGameType( GameTypes.GAME_NETWORK_MULTIPLAYER );
	PreGame.SetInternetGame( true );
	Matchmaking.InitInternetLobby();
	PreGame.SetLoadFileName( sFile );
	local tHeader = PreGame.GetFileHeader( sFile );
	print( "header", tHeader ~= nil );
	if tHeader == nil then
		return;
	end
	PreGame.SetWorldSize( GameInfo.Worlds[ tHeader.WorldSize ].ID );
	print( "HostInternetGame", Matchmaking.HostInternetGame( sName, PreGame.ReadActiveSlotCountFromSaveGame() ) );
end

-- Step 5 (front end, MainMenu context, each other player). sWord: a word in the host's lobby name.
-- Prints every lobby the list returns; run SnowveR_Join() once "found" shows.
function SnowveR_Find( sWord )
	UI.SetMultiplayerLobbyMode( MultiplayerLobbyMode.LOBBYMODE_STANDARD_INTERNET );
	PreGame.SetGameType( GameTypes.GAME_NETWORK_MULTIPLAYER );
	PreGame.SetInternetGame( true );
	Matchmaking.InitInternetLobby();
	Matchmaking.SetMultiplayerGameListType( 0, 0 );	-- LIST_LOBBIES, SEARCH_INTERNET (UI/Lobby.lua)
	SnowveR_Found = nil;
	if SnowveR_ListHandler == nil then
		SnowveR_ListHandler = function()
			local tList = Matchmaking.GetMultiplayerGameList() or {};
			for _, tEntry in ipairs( tList ) do
				print( tEntry.serverID, tEntry.serverName, tEntry.numPlayers .. "/" .. tEntry.maxPlayers );
				if SnowveR_Word ~= nil and string.find( tEntry.serverName or "", SnowveR_Word, 1, true ) then
					SnowveR_Found = tEntry.serverID;
					print( "found " .. tostring( tEntry.serverID ) );
				end
			end
		end
		Events.MultiplayerGameListUpdated.Add( SnowveR_ListHandler );
		Events.MultiplayerGameListComplete.Add( SnowveR_ListHandler );
	end
	SnowveR_Word = sWord;
	print( "refreshing" );
	Matchmaking.RefreshInternetGameList();
end

function SnowveR_Join()
	print( "JoinMultiplayerGame", Matchmaking.JoinMultiplayerGame( SnowveR_Found ) );
end
