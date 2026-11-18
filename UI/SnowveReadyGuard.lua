-------------------------------------------------
-- Snowve: Ready guard for the staging room (included from UI/StagingRoom.lua)
--
-- A launch with someone missing or without a direct connection goes wrong (players dropped while loading, desyncs),
-- so Ready only goes on when every other row of the player list is filled and reachable:
--   - no open slot (an empty slot waiting for a player, including a loaded game's reserved one);
--   - every human slot, and every observer slot someone is in, connected and not still hot joining;
--   - a ping to each of them (Network.GetPingTime >= 0; the ping column shows nothing until there is one).
-- A click on Ready that fails this stays unchecked, and a chat note (this player only) lists what is missing.
-- When anyone disconnects, a player who is ready is set back to not ready, and can ready up again once the lobby
-- passes the check. Off in hot seat, on a dedicated server, and once the game has started (hot joins).
-------------------------------------------------

local function SnowveReady_IsGuarded()
	return not PreGame.IsHotSeatGame() and not Network.IsDedicatedServer() and not PreGame.GameStarted();
end

local function SnowveReady_PlayerName( playerInfo )
	local playerID = playerInfo.playerID;
	if playerInfo.playerName ~= nil and playerInfo.playerName ~= "" then
		return playerInfo.playerName;
	end
	return Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1 );
end

-- What keeps the local player from readying up, as texts; empty when nothing does
function SnowveReady_GetProblems()
	local tProblems = {};
	local iLocalID = Matchmaking.GetLocalID();
	for _, playerInfo in ipairs( Matchmaking.GetPlayerList() or {} ) do
		local playerID = playerInfo.playerID;
		if playerID ~= iLocalID then
			local eStatus = PreGame.GetSlotStatus( playerID );
			local bConnected = Network.IsPlayerConnected( playerID );
			if eStatus == SlotStatus.SS_OPEN then
				table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_EMPTY_SLOT", playerID + 1 ) );
			elseif eStatus == SlotStatus.SS_TAKEN or ( eStatus == SlotStatus.SS_OBSERVER and bConnected ) then
				local sName = SnowveReady_PlayerName( playerInfo );
				if not bConnected or Network.IsPlayerHotJoining( playerID ) then
					table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_NOT_CONNECTED", sName ) );
				elseif Network.GetPingTime( playerID ) < 0 then
					table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_NO_PING", sName ) );
				end
			end
		end
	end
	return tProblems;
end

-- From OnReadyCheck when Ready is clicked on: false (with a chat note) if the lobby isn't ready for it
function SnowveReady_CanReady()
	if not SnowveReady_IsGuarded() then
		return true;
	end
	local tProblems = SnowveReady_GetProblems();
	if #tProblems == 0 then
		return true;
	end
	AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_BLOCKED", table.concat( tProblems, ", " ) ) );
	return false;
end

-- From OnDisconnect: someone left, so a ready local player is not ready any more
function SnowveReady_OnDisconnect( playerID )
	if not SnowveReady_IsGuarded() or playerID == Matchmaking.GetLocalID() then
		return;
	end
	if PreGame.IsReady( Matchmaking.GetLocalID() ) then
		Controls.LocalReadyCheck:SetCheck( false );
		OnReadyCheck( false );
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_UNREADIED" ) );
	end
end
