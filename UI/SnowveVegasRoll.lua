-------------------------------------------------
-- Snowve: on turn 0, a notification telling every player what Las Vegas rolled (its UA and two of a UU, UB and UI)
--
-- Sent the way the old luxury count was (UI/RevealOptions.lua before d6daf4c2): on Events.SequenceGameInitComplete,
-- every client adds the same NOTIFICATION_GENERIC to every living major civ, so each player finds it in their
-- notification list and log. Only while no turn has passed (Game.GetElapsedGameTurns() == 0); a reload of turn 0
-- sends it again. Rolls are mirrored by slot pair (CvPlayerTraits::ApplyRandomUATrait: players 0 and 1, 2 and 3, ...
-- share one when both are Las Vegas), so different pairs can have different rolls: the notification lists each
-- different roll once, with the Las Vegas players who have it. Nothing in a game without a Las Vegas, or with a DLL
-- older than it. The list comes from UI/SnowveVegasRollText.lua, like the game menu's civ icon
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

	-- One group per different roll, in player ID order: { tLines, tNames }
	local tGroups = {};
	local tGroupByRoll = {};
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if pPlayer ~= nil and pPlayer:IsEverAlive() then
			local tLines = SnowveGetVegasRolledLines( pPlayer );
			if #tLines > 0 then
				local sRoll = table.concat( tLines, "|" );
				local tGroup = tGroupByRoll[ sRoll ];
				if tGroup == nil then
					tGroup = { tLines = tLines, tNames = {} };
					tGroupByRoll[ sRoll ] = tGroup;
					table.insert( tGroups, tGroup );
				end
				table.insert( tGroup.tNames, GetPlayerName( pPlayer ) );
			end
		end
	end
	if #tGroups == 0 then
		return;
	end

	local sText = "";
	for iGroup, tGroup in ipairs( tGroups ) do
		if iGroup > 1 then
			sText = sText .. "[NEWLINE][NEWLINE]";
		end
		sText = sText .. Locale.ConvertTextKey( "TXT_KEY_SNOWVE_VEGAS_ROLL_PLAYERS", table.concat( tGroup.tNames, ", " ) );
		for _, sLine in ipairs( tGroup.tLines ) do
			sText = sText .. "[NEWLINE][ICON_BULLET]" .. sLine;
		end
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
