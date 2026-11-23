-------------------------------------------------
-- Snowve: Ready guard for the staging room (included from UI/StagingRoom.lua)
--
-- A launch with someone missing or without a direct connection goes wrong (players dropped while loading, desyncs),
-- so Ready only goes on when every other row of the player list is filled and reachable:
--   - no open slot (an empty slot waiting for a player, including a loaded game's reserved one);
--   - every human slot, and every observer slot someone is in, connected and not still hot joining;
--   - a ping to each of them (Network.GetPingTime >= 0; the ping column shows nothing until there is one).
-- A click on Ready before that is remembered instead: the box shows a faded check, a chat note (this player only)
-- lists what is missing, and the player readies up by themselves once the lobby passes the check (polled twice a
-- second from OnUpdate). Clicking the faded check again cancels it. When anyone disconnects, a player who is ready
-- is set back to not ready and waits the same way to be ready again. The wait is this machine's alone (nothing is
-- sent until Ready actually goes on) and ends when the staging room closes.
-- Off in hot seat, on a dedicated server, and once the game has started (hot joins).
-------------------------------------------------

local READY_POLL_SECONDS = 0.5;
local g_bReadyWhenConnected = false;	-- Ready was clicked before the lobby passed the check
local g_fReadyPollTimer = 0;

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

-- The Ready box while waiting: a faded check (the real state is still not ready). From UpdateDisplay, after
-- UpdateLocalPlayer has set the box from PreGame.IsReady.
function SnowveReady_UpdateCheckbox()
	if g_bReadyWhenConnected and not PreGame.IsReady( Matchmaking.GetLocalID() ) then
		Controls.LocalReadyCheck:SetCheck( true );
		Controls.LocalReadyCheck:SetAlpha( 0.5 );
		Controls.LocalReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_SNOWVE_READY_WAITING_TT" );
	else
		Controls.LocalReadyCheck:SetAlpha( 1.0 );
	end
end

local function SnowveReady_StartWaiting()
	g_bReadyWhenConnected = true;
	g_fReadyPollTimer = READY_POLL_SECONDS;
	SnowveReady_UpdateCheckbox();
end

-- From OnReadyCheck when Ready is clicked on: false if the lobby isn't ready for it, and then Ready goes on by
-- itself once it is (with a chat note saying what it waits for)
function SnowveReady_CanReady()
	if not SnowveReady_IsGuarded() then
		return true;
	end
	local tProblems = SnowveReady_GetProblems();
	if #tProblems == 0 then
		return true;
	end
	SnowveReady_StartWaiting();
	AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_BLOCKED", table.concat( tProblems, ", " ) ) );
	return false;
end

-- From OnReadyCheck when Ready is clicked off: a click on the faded check stops the wait
function SnowveReady_CancelWait()
	if g_bReadyWhenConnected then
		g_bReadyWhenConnected = false;
		Controls.LocalReadyCheck:SetAlpha( 1.0 );
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_CANCELLED" ) );
	end
end

-- From OnUpdate: while waiting, ready up once nothing is missing
function SnowveReady_Update( fDTime )
	if not g_bReadyWhenConnected then
		return;
	end
	g_fReadyPollTimer = g_fReadyPollTimer - fDTime;
	if g_fReadyPollTimer > 0 then
		return;
	end
	g_fReadyPollTimer = READY_POLL_SECONDS;
	if PreGame.IsReady( Matchmaking.GetLocalID() ) or not SnowveReady_IsGuarded() then
		-- Readied some other way, or the check no longer applies
		g_bReadyWhenConnected = false;
		SnowveReady_UpdateCheckbox();
		return;
	end
	if #SnowveReady_GetProblems() == 0 then
		g_bReadyWhenConnected = false;
		Controls.LocalReadyCheck:SetAlpha( 1.0 );
		Controls.LocalReadyCheck:SetCheck( true );
		OnReadyCheck( true );
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_AUTO" ) );
	end
end

-- From ShowHideHandler: leaving the staging room ends the wait
function SnowveReady_OnHide()
	g_bReadyWhenConnected = false;
	Controls.LocalReadyCheck:SetAlpha( 1.0 );
end

-- From OnDisconnect: someone left, so a ready local player is not ready any more, and waits to be ready again
function SnowveReady_OnDisconnect( playerID )
	if not SnowveReady_IsGuarded() or playerID == Matchmaking.GetLocalID() then
		return;
	end
	if PreGame.IsReady( Matchmaking.GetLocalID() ) then
		Controls.LocalReadyCheck:SetCheck( false );
		OnReadyCheck( false );
		SnowveReady_StartWaiting();
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_UNREADIED" ) );
	end
end
