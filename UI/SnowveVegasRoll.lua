-------------------------------------------------
-- Snowve: on turn 0, a notification telling every player what Las Vegas rolled (its UA and two of a UU, UB and UI)
--
-- Sent the way the old luxury count was (UI/RevealOptions.lua before d6daf4c2): on Events.SequenceGameInitComplete,
-- every client adds the same NOTIFICATION_GENERIC to every living major civ, so each player finds it in their
-- notification list and log. Only while no turn has passed (Game.GetElapsedGameTurns() == 0); a reload of turn 0
-- sends it again. Every Las Vegas player has the same roll (CvPlayerTraits::ApplyRandomUATrait copies a lower-ID Las
-- Vegas player's), so one notification lists it once and names who plays Las Vegas. Nothing in a game without a Las
-- Vegas, or with a DLL older than it. The list comes from UI/SnowveVegasRollText.lua, like the game menu's civ icon
-- tooltip (UI/GameMenu.lua), where a Las Vegas player can look it up again later.
--
-- A Lua-only context loaded from UI/InGame.lua. Until 9.3.4 this was a popup with its own XML context in
-- UI/InGame.xml; with plain EUI (UI_bc1, not xits) that left the in-game UI without its EUI panels (no HUD at all),
-- and it is the likely cause of a crash while the in-game screens were being built.
-------------------------------------------------
include( "SnowveVegasRollText" );

local function GetPlayerName( pPlayer )
	local sName = pPlayer:GetNickName();
	if sName == nil or sName == "" then
		sName = pPlayer:GetName();
	end
	return sName;
end

local function SendVegasRollNotifications()
	if Game.GetElapsedGameTurns() > 0 then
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
	local sTitle = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_VEGAS_ROLL_TITLE" );

	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if pPlayer ~= nil and pPlayer:IsAlive() then
			pPlayer:AddNotification( NotificationTypes.NOTIFICATION_GENERIC, sText, sTitle, -1, -1, -1 );
		end
	end
end

Events.SequenceGameInitComplete.Add( function()
	local bOk, sError = pcall( SendVegasRollNotifications );
	if not bOk then
		print( "SnowveVegasRoll: " .. tostring( sError ) );
	end
end );
