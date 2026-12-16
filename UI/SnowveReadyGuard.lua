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
-- is set back to not ready and waits the same way to be ready again. The wait ends when the staging room closes.
-- Off in hot seat and on a dedicated server.
--
-- Joining a game that has started (a hot join, usually a reconnect) has its own check, SnowveReady_GetHotJoinProblems:
-- a ping to every player in the game, since Ready is what starts loading into it. Open slots don't count, nor do
-- players who are gone: their slot went to the AI (CvPlayer::disconnected). A slot that is still a human's without
-- being connected is a player this client has not reached yet. Nobody is set back to not ready there (Ready already
-- started the load), and no {SNAR lines go out: the players in the game would see them in their chat.
--
-- The lobby sees who is waiting: their row (and their own, in the top panel) shows the Ready highlight fainter and
-- pulsing (AutoReadyHighlight in StagingRoom.xml). The wait itself stays local; only a hidden chat line goes out:
-- {SNAR=1} when it starts, {SNAR=0} when it ends (readied, cancelled), and {SNAR?} when a lobby opens, which every
-- waiting player answers with {SNAR=1}, so a player who joins or connects later sees it too. OnChat drops these lines.
-- Each client keeps the senders by player ID and name (a slot swap moves IDs: the waiting player announces again from
-- its new ID, and a row only shows it while the name still matches), and forgets one when it disconnects. Display
-- only, no game state.
-------------------------------------------------

local READY_POLL_SECONDS = 0.5;
local g_bReadyWhenConnected = false;	-- Ready was clicked before the lobby passed the check
local g_fReadyPollTimer = 0;

local AUTO_READY_CODE = "{SNAR";
local AUTO_READY_ON = "{SNAR=1}";
local AUTO_READY_OFF = "{SNAR=0}";
local AUTO_READY_REQUEST = "{SNAR?}";
local g_tWaitingPlayers = {};	-- player ID -> name, for other players whose {SNAR=1} came and no {SNAR=0} since
local g_iAnnouncedID = -1;		-- the local player ID our wait was announced from, -1 when not announced
local g_bWaitIsHotJoin = false;	-- the wait is for joining a started game
local g_tLeftPlayers = {};		-- player ID -> true, who disconnected while we were in this staging room

local function SnowveReady_IsGuarded()
	return not PreGame.IsHotSeatGame() and not Network.IsDedicatedServer();
end

local function SnowveReady_PlayerName( playerInfo )
	local playerID = playerInfo.playerID;
	if playerInfo.playerName ~= nil and playerInfo.playerName ~= "" then
		return playerInfo.playerName;
	end
	return Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1 );
end

local function SnowveReady_NameOf( playerID )
	for _, playerInfo in ipairs( Matchmaking.GetPlayerList() or {} ) do
		if playerInfo.playerID == playerID then
			return SnowveReady_PlayerName( playerInfo );
		end
	end
	return nil;
end

-- Tell the lobby whether we wait to ready up (OFF only after an ON)
local function SnowveReady_Announce( bWaiting )
	if PreGame.GameStarted() then
		return;		-- the players in the game would see the line in their chat
	end
	if bWaiting then
		g_iAnnouncedID = Matchmaking.GetLocalID();
		Network.SendChat( AUTO_READY_ON );
	elseif g_iAnnouncedID ~= -1 then
		g_iAnnouncedID = -1;
		Network.SendChat( AUTO_READY_OFF );
	end
end

-- From UpdatePlayer (StagingRoom.lua): whether a row shows the waiting highlight
function SnowveReady_IsWaitingShown( playerID )
	if PreGame.IsReady( playerID ) then
		return false;
	end
	if playerID == Matchmaking.GetLocalID() then
		return g_bReadyWhenConnected;
	end
	local sName = g_tWaitingPlayers[ playerID ];
	return sName ~= nil and ( sName == "" or sName == SnowveReady_NameOf( playerID ) );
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

-- The same for joining a game that has started: a ping to every player in it
local function SnowveReady_GetHotJoinProblems()
	local tProblems = {};
	local iLocalID = Matchmaking.GetLocalID();
	local bPitboss = PreGame.GetGameOption( "GAMEOPTION_PITBOSS" ) == 1;	-- absent players keep their slot
	for _, playerInfo in ipairs( Matchmaking.GetPlayerList() or {} ) do
		local playerID = playerInfo.playerID;
		if playerID ~= iLocalID then
			if Network.IsPlayerConnected( playerID ) or Network.IsPlayerHotJoining( playerID ) then
				g_tLeftPlayers[ playerID ] = nil;
				if Network.GetPingTime( playerID ) < 0 then
					table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_NO_PING", SnowveReady_PlayerName( playerInfo ) ) );
				end
			elseif PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN and not bPitboss and not g_tLeftPlayers[ playerID ] then
				table.insert( tProblems, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_NOT_CONNECTED", SnowveReady_PlayerName( playerInfo ) ) );
			end
		end
	end
	return tProblems;
end

local function SnowveReady_GetCurrentProblems()
	if PreGame.GameStarted() then
		return SnowveReady_GetHotJoinProblems();
	end
	return SnowveReady_GetProblems();
end

-- The Ready box while waiting: a faded check (the real state is still not ready). From UpdateDisplay, after
-- UpdateLocalPlayer has set the box from PreGame.IsReady.
function SnowveReady_UpdateCheckbox()
	local bWaiting = g_bReadyWhenConnected and not PreGame.IsReady( Matchmaking.GetLocalID() );
	if bWaiting then
		Controls.LocalReadyCheck:SetCheck( true );
		Controls.LocalReadyCheck:SetAlpha( 0.5 );
		Controls.LocalReadyCheck:LocalizeAndSetToolTip( g_bWaitIsHotJoin and "TXT_KEY_SNOWVE_READY_WAITING_HOT_JOIN_TT" or "TXT_KEY_SNOWVE_READY_WAITING_TT" );
	else
		Controls.LocalReadyCheck:SetAlpha( 1.0 );
	end
	Controls.AutoReadyHighlight:SetHide( not bWaiting );
end

local function SnowveReady_StartWaiting()
	g_bReadyWhenConnected = true;
	g_bWaitIsHotJoin = PreGame.GameStarted();
	g_fReadyPollTimer = READY_POLL_SECONDS;
	SnowveReady_UpdateCheckbox();
	SnowveReady_Announce( true );
end

-- The wait is over (readied, cancelled, no longer guarded)
local function SnowveReady_StopWaiting()
	g_bReadyWhenConnected = false;
	SnowveReady_UpdateCheckbox();
	SnowveReady_Announce( false );
end

-- From OnReadyCheck when Ready is clicked on: false if the lobby isn't ready for it, and then Ready goes on by
-- itself once it is (with a chat note saying what it waits for)
function SnowveReady_CanReady()
	if not SnowveReady_IsGuarded() then
		return true;
	end
	local tProblems = SnowveReady_GetCurrentProblems();
	if #tProblems == 0 then
		return true;
	end
	SnowveReady_StartWaiting();
	AddChatNote( Locale.ConvertTextKey( g_bWaitIsHotJoin and "TXT_KEY_SNOWVE_READY_BLOCKED_HOT_JOIN" or "TXT_KEY_SNOWVE_READY_BLOCKED", table.concat( tProblems, ", " ) ) );
	return false;
end

-- From OnReadyCheck when Ready is clicked off: a click on the faded check stops the wait
function SnowveReady_CancelWait()
	if g_bReadyWhenConnected then
		SnowveReady_StopWaiting();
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
	if PreGame.IsReady( Matchmaking.GetLocalID() ) or not SnowveReady_IsGuarded() or PreGame.GameStarted() ~= g_bWaitIsHotJoin then
		-- Readied some other way, or the check no longer applies (the host launched the game while we waited)
		SnowveReady_StopWaiting();
		return;
	end
	if g_iAnnouncedID ~= Matchmaking.GetLocalID() then
		SnowveReady_Announce( true );	-- a slot swap gave us another player ID
	end
	if #SnowveReady_GetCurrentProblems() == 0 then
		SnowveReady_StopWaiting();
		Controls.LocalReadyCheck:SetCheck( true );
		OnReadyCheck( true );
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_AUTO" ) );
	end
end

-- From ShowHideHandler: leaving the staging room ends the wait
function SnowveReady_OnHide()
	g_bReadyWhenConnected = false;
	g_iAnnouncedID = -1;	-- nothing sent: leaving disconnects us, which ends it for the others
	g_tWaitingPlayers = {};
	g_tLeftPlayers = {};
	Controls.LocalReadyCheck:SetAlpha( 1.0 );
	Controls.AutoReadyHighlight:SetHide( true );
end

-- From ShowHideHandler: ask who is waiting (this lobby may have missed their {SNAR=1})
function SnowveReady_OnShow()
	if not PreGame.IsHotSeatGame() and not PreGame.GameStarted() then
		Network.SendChat( AUTO_READY_REQUEST );
	end
end

-- From OnChat: true for a waiting line, which the chat panel must not show
function SnowveReady_OnChat( fromPlayer, text )
	if type( text ) ~= "string" or string.find( text, AUTO_READY_CODE, 1, true ) == nil then
		return false;
	end
	if fromPlayer == Matchmaking.GetLocalID() then
		return true;
	end
	if string.find( text, AUTO_READY_REQUEST, 1, true ) ~= nil then
		if g_bReadyWhenConnected and not PreGame.IsReady( Matchmaking.GetLocalID() ) then
			SnowveReady_Announce( true );
		end
	elseif string.find( text, AUTO_READY_ON, 1, true ) ~= nil then
		local sName = SnowveReady_NameOf( fromPlayer ) or "";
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

-- From OnDisconnect: someone left, so a ready local player is not ready any more, and waits to be ready again (not in
-- a hot join: Ready already started loading into the game)
function SnowveReady_OnDisconnect( playerID )
	g_tWaitingPlayers[ playerID ] = nil;
	g_tLeftPlayers[ playerID ] = true;
	if not SnowveReady_IsGuarded() or PreGame.GameStarted() or playerID == Matchmaking.GetLocalID() then
		return;
	end
	if PreGame.IsReady( Matchmaking.GetLocalID() ) then
		Controls.LocalReadyCheck:SetCheck( false );
		OnReadyCheck( false );
		SnowveReady_StartWaiting();
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_READY_UNREADIED" ) );
	end
end
