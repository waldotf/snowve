-------------------------------------------------
-- Ready guard for the staging room (included from UI/StagingRoom/StagingRoom.lua), ported from Snowve's
-- SnowveReadyGuard
--
-- A launch with someone missing or without a direct connection goes wrong (players dropped while loading, desyncs),
-- so Ready only goes on when every other row of the player list is filled and reachable:
--   - no open slot (an empty slot waiting for a player, including a loaded game's reserved one);
--   - every human slot, and every observer slot someone is in, connected and not still hot joining;
--   - a ping to each of them (Network.GetPingTime >= 0; the ping column shows nothing until there is one).
-- A click on Ready before that is remembered instead: the box shows a faded check, a chat note (this player only)
-- lists what is missing, and the player readies up by themselves once the lobby passes the check (polled twice a
-- second from OnUpdate). Clicking the faded check again cancels it. When anyone disconnects, a player who is ready
-- is set back to not ready and waits the same way to be ready again. The wait ends when the staging room closes.
-- Off in hot seat, on a dedicated server, and once the game has started (hot joins).
--
-- The lobby sees who is waiting: their row (and their own, in the top panel) shows the Ready highlight fainter and
-- pulsing (AutoReadyHighlight in StagingRoom.xml). The wait itself stays local; only a hidden chat line goes out:
-- {MLAR=1} when it starts, {MLAR=0} when it ends (readied, cancelled), and {MLAR?} when a lobby opens, which every
-- waiting player answers with {MLAR=1}, so a player who joins or connects later sees it too. OnChat drops these lines.
-- Each client keeps the senders by player ID and name (a slot swap moves IDs: the waiting player announces again from
-- its new ID, and a row only shows it while the name still matches), and forgets one when it disconnects. Display
-- only, no game state.
-------------------------------------------------

local READY_POLL_SECONDS = 0.5;
local g_bReadyWhenConnected = false;	-- Ready was clicked before the lobby passed the check
local g_fReadyPollTimer = 0;

local AUTO_READY_CODE = "{MLAR";
local AUTO_READY_ON = "{MLAR=1}";
local AUTO_READY_OFF = "{MLAR=0}";
local AUTO_READY_REQUEST = "{MLAR?}";
local g_tWaitingPlayers = {};	-- player ID -> name, for other players whose {MLAR=1} came and no {MLAR=0} since
local g_iAnnouncedID = -1;		-- the local player ID our wait was announced from, -1 when not announced

local function SkirmReady_IsGuarded()
	return not PreGame.IsHotSeatGame() and not Network.IsDedicatedServer() and not PreGame.GameStarted();
end

local function SkirmReady_PlayerName( playerInfo )
	local playerID = playerInfo.playerID;
	if playerInfo.playerName ~= nil and playerInfo.playerName ~= "" then
		return playerInfo.playerName;
	end
	return Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1 );
end

local function SkirmReady_NameOf( playerID )
	for _, playerInfo in ipairs( Matchmaking.GetPlayerList() or {} ) do
		if playerInfo.playerID == playerID then
			return SkirmReady_PlayerName( playerInfo );
		end
	end
	return nil;
end

-- Tell the lobby whether we wait to ready up (OFF only after an ON)
local function SkirmReady_Announce( bWaiting )
	if bWaiting then
		g_iAnnouncedID = Matchmaking.GetLocalID();
		Network.SendChat( AUTO_READY_ON );
	elseif g_iAnnouncedID ~= -1 then
		g_iAnnouncedID = -1;
		Network.SendChat( AUTO_READY_OFF );
	end
end

-- From UpdatePlayer (StagingRoom.lua): whether a row shows the waiting highlight
function SkirmReady_IsWaitingShown( playerID )
	if PreGame.IsReady( playerID ) then
		return false;
	end
	if playerID == Matchmaking.GetLocalID() then
		return g_bReadyWhenConnected;
	end
	local sName = g_tWaitingPlayers[ playerID ];
	return sName ~= nil and ( sName == "" or sName == SkirmReady_NameOf( playerID ) );
end

-- What keeps the local player from readying up, as texts; empty when nothing does
function SkirmReady_GetProblems()
	local tProblems = {};
	local iLocalID = Matchmaking.GetLocalID();
	for _, playerInfo in ipairs( Matchmaking.GetPlayerList() or {} ) do
		local playerID = playerInfo.playerID;
		if playerID ~= iLocalID then
			local eStatus = PreGame.GetSlotStatus( playerID );
			local bConnected = Network.IsPlayerConnected( playerID );
			if eStatus == SlotStatus.SS_OPEN then
				table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_EMPTY_SLOT", playerID + 1 ) );
			elseif eStatus == SlotStatus.SS_TAKEN or ( eStatus == SlotStatus.SS_OBSERVER and bConnected ) then
				local sName = SkirmReady_PlayerName( playerInfo );
				if not bConnected or Network.IsPlayerHotJoining( playerID ) then
					table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_NOT_CONNECTED", sName ) );
				elseif Network.GetPingTime( playerID ) < 0 then
					table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_NO_PING", sName ) );
				end
			end
		end
	end
	return tProblems;
end

-- The Ready box while waiting: a faded check (the real state is still not ready). From UpdateDisplay, after
-- UpdateLocalPlayer has set the box from PreGame.IsReady.
function SkirmReady_UpdateCheckbox()
	local bWaiting = g_bReadyWhenConnected and not PreGame.IsReady( Matchmaking.GetLocalID() );
	if bWaiting then
		Controls.LocalReadyCheck:SetCheck( true );
		Controls.LocalReadyCheck:SetAlpha( 0.5 );
		Controls.LocalReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_SKIRM_READY_WAITING_TT" );
	else
		Controls.LocalReadyCheck:SetAlpha( 1.0 );
	end
	Controls.AutoReadyHighlight:SetHide( not bWaiting );
end

local function SkirmReady_StartWaiting()
	g_bReadyWhenConnected = true;
	g_fReadyPollTimer = READY_POLL_SECONDS;
	SkirmReady_UpdateCheckbox();
	SkirmReady_Announce( true );
end

-- The wait is over (readied, cancelled, no longer guarded)
local function SkirmReady_StopWaiting()
	g_bReadyWhenConnected = false;
	SkirmReady_UpdateCheckbox();
	SkirmReady_Announce( false );
end

-- From OnReadyCheck when Ready is clicked on: false if the lobby isn't ready for it, and then Ready goes on by
-- itself once it is (with a chat note saying what it waits for)
function SkirmReady_CanReady()
	if not SkirmReady_IsGuarded() then
		return true;
	end
	local tProblems = SkirmReady_GetProblems();
	if #tProblems == 0 then
		return true;
	end
	SkirmReady_StartWaiting();
	AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_BLOCKED", table.concat( tProblems, ", " ) ) );
	return false;
end

-- From OnReadyCheck when Ready is clicked off: a click on the faded check stops the wait
function SkirmReady_CancelWait()
	if g_bReadyWhenConnected then
		SkirmReady_StopWaiting();
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_CANCELLED" ) );
	end
end

-- From OnUpdate: while waiting, ready up once nothing is missing
function SkirmReady_Update( fDTime )
	if not g_bReadyWhenConnected then
		return;
	end
	g_fReadyPollTimer = g_fReadyPollTimer - fDTime;
	if g_fReadyPollTimer > 0 then
		return;
	end
	g_fReadyPollTimer = READY_POLL_SECONDS;
	if PreGame.IsReady( Matchmaking.GetLocalID() ) or not SkirmReady_IsGuarded() then
		-- Readied some other way, or the check no longer applies
		SkirmReady_StopWaiting();
		return;
	end
	if g_iAnnouncedID ~= Matchmaking.GetLocalID() then
		SkirmReady_Announce( true );	-- a slot swap gave us another player ID
	end
	if #SkirmReady_GetProblems() == 0 then
		SkirmReady_StopWaiting();
		Controls.LocalReadyCheck:SetCheck( true );
		OnReadyCheck( true );
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_AUTO" ) );
	end
end

-- From ShowHideHandler: leaving the staging room ends the wait
function SkirmReady_OnHide()
	g_bReadyWhenConnected = false;
	g_iAnnouncedID = -1;	-- nothing sent: leaving disconnects us, which ends it for the others
	g_tWaitingPlayers = {};
	Controls.LocalReadyCheck:SetAlpha( 1.0 );
	Controls.AutoReadyHighlight:SetHide( true );
end

-- From ShowHideHandler: ask who is waiting (this lobby may have missed their {MLAR=1})
function SkirmReady_OnShow()
	if not PreGame.IsHotSeatGame() and not PreGame.GameStarted() then
		Network.SendChat( AUTO_READY_REQUEST );
	end
end

-- From OnChat: true for a waiting line, which the chat panel must not show
function SkirmReady_OnChat( fromPlayer, text )
	if type( text ) ~= "string" or string.find( text, AUTO_READY_CODE, 1, true ) == nil then
		return false;
	end
	if fromPlayer == Matchmaking.GetLocalID() then
		return true;
	end
	if string.find( text, AUTO_READY_REQUEST, 1, true ) ~= nil then
		if g_bReadyWhenConnected and not PreGame.IsReady( Matchmaking.GetLocalID() ) then
			SkirmReady_Announce( true );
		end
	elseif string.find( text, AUTO_READY_ON, 1, true ) ~= nil then
		local sName = SkirmReady_NameOf( fromPlayer ) or "";
		if sName ~= "" then
			for id, name in pairs( g_tWaitingPlayers ) do
				if name == sName then
					g_tWaitingPlayers[ id ] = nil;	-- the same player under its old ID, before a slot swap
				end
			end
		end
		g_tWaitingPlayers[ fromPlayer ] = sName;
		UpdateDisplay();
	elseif string.find( text, AUTO_READY_OFF, 1, true ) ~= nil then
		g_tWaitingPlayers[ fromPlayer ] = nil;
		UpdateDisplay();
	end
	return true;
end

-- From OnDisconnect: someone left, so a ready local player is not ready any more, and waits to be ready again
function SkirmReady_OnDisconnect( playerID )
	g_tWaitingPlayers[ playerID ] = nil;
	if not SkirmReady_IsGuarded() or playerID == Matchmaking.GetLocalID() then
		return;
	end
	if PreGame.IsReady( Matchmaking.GetLocalID() ) then
		Controls.LocalReadyCheck:SetCheck( false );
		OnReadyCheck( false );
		SkirmReady_StartWaiting();
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SKIRM_READY_UNREADIED" ) );
	end
end
