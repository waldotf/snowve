-------------------------------------------------
-- Snowve patch check for the staging room. Included by UI/StagingRoom.lua, which calls
-- SnowvePatch_OnShow / _OnHide / _OnConnect / _OnChat / _Update and gates the launch on
-- SnowvePatch_IsLobbyVerified.
--
-- Players on different Snowve patches desync, and the engine only compares the game's own
-- version. The DLL hashes this DLC folder's .xml/.lua/.sql/.dll files when the database loads
-- (GetSnowvePatchFingerprint in CvDllDatabaseUtility.cpp) into the SNOWVE_PATCH_* defines, so
-- any pull, CI-rebuilt DLL or edited file changes it, a version bump or not. Each player sends
-- their stamp as lobby chat, hidden from the chat panel (StagingRoom's OnChat drops lines with
-- "{SNV"):
--   {SNV=<SNOWVE_VERSION>|<fingerprint>|<files hashed>|<group=hash;...>}   announce
--   {SNV?}                                                                ask everyone to announce
--   {SNV-}                                                                host: no check in this lobby (a loaded save)
--   {SNV!<playerID>|m or n}                                               host: removing that player (m = other patch,
--                                                                         n = no answer); kicked REMOVE_NOTICE_SECONDS later
-- Stamps match when the fingerprints are equal; if either side has none (a DLL older than the
-- check), when the SNOWVE_VERSIONs are equal.
--
-- Host: checks every connected player. A player with another patch, or who has not answered
-- within NO_REPLY_SECONDS (a patch older than this check, or not Snowve at all), is named in
-- chat for everyone. LEAVE_GRACE_SECONDS later the host sends them {SNV!...}, and kicks them
-- REMOVE_NOTICE_SECONDS after that if still there. A client running this file has left by then with
-- its own "Version mismatch with host" popup, not the engine's "You were kicked" (StagingRoom's
-- OnAbandoned skips its popup when SnowvePatch_LeftForPatch()). The ready countdown and the Launch button wait
-- until every connected player is verified.
-- Everyone else: checks only the host. On another patch, a popup says which and the client leaves
-- the lobby. No answer is only noted in chat: the host may be on a patch without this check.
-- Only for a new game's lobby: not run in hot seat, for a loaded save (PreGame.GetLoadFileName() set) or once the
-- game has started (hot joins, the in-game server screen). A joiner may not know the lobby is for a loaded save, so a
-- host that skips answers {SNV-} on entering the lobby, to every request and to every connect; the joiner then
-- stops too, without its "host did not answer" note.
-------------------------------------------------

local SNV_CODE = "{SNV";
local SNV_REQUEST = "{SNV?}";
local SNV_SKIP = "{SNV-}";
local SNV_REMOVE = "{SNV!";
local REQUEST_EVERY_SECONDS = 5;	-- re-ask a player who has not answered
local NO_REPLY_SECONDS = 15;		-- then give up on them. A joiner frozen longer than this activating the DLC is removed too.
local LEAVE_GRACE_SECONDS = 4;		-- time for a mismatched client to see the host's stamp and leave by itself
local REMOVE_NOTICE_SECONDS = 2;	-- from the {SNV!...} notice to the kick, for the notice to arrive first
local ANNOUNCE_MIN_SECONDS = 1;		-- at most one announce per second; a request inside the window is answered at its end
local UPDATE_EVERY_SECONDS = 0.5;

local g_SnvActive = false;
local g_SnvLeftForPatch = false;	-- this client left the lobby over the patch check (popup already shown)
local g_SnvSkipped = false;			-- a lobby for a loaded save: no check, but the host still tells joiners so ({SNV-})
local g_SnvLocal = nil;				-- { Version, Fingerprint, Files, Parts }
local g_SnvPeers = {};				-- [playerID] = { Name, FirstSeen, LastRequest, Stamp, Verdict ("ok"/"mismatch"/"noreply"), KickAt, Kicked }
local g_SnvLastAnnounce = -100;
local g_SnvLastRequest = -100;
local g_SnvAnnouncePending = false;
local g_SnvNextUpdate = 0;

local PART_NAMES = { root = "DLL", override = "Override", ui = "UI", mods = "Mods", cultureoverview = "CultureOverview" };

-------------------------------------------------
local function ReadDefine( name )
	for row in DB.Query( "SELECT Value FROM Defines WHERE Name = '" .. name .. "'" ) do
		if( row.Value ~= nil ) then
			return tostring( row.Value );
		end
	end
	return "";
end

local function GetLocalStamp()
	if( g_SnvLocal == nil ) then
		g_SnvLocal = {
			Version = ReadDefine( "SNOWVE_VERSION" ),
			Fingerprint = ReadDefine( "SNOWVE_PATCH_FINGERPRINT" ),
			Files = ReadDefine( "SNOWVE_PATCH_FILES" ),
			Parts = ReadDefine( "SNOWVE_PATCH_PARTS" ),
		};
	end
	return g_SnvLocal;
end

local function ParseStamp( text )
	local s = string.find( text, "{SNV=", 1, true );
	if( s == nil ) then
		return nil;
	end
	local v, f, n, p = string.match( string.sub( text, s ), "^{SNV=([^|}]*)|([^|}]*)|([^|}]*)|([^|}]*)}" );
	if( v == nil ) then
		return nil;
	end
	return { Version = v, Fingerprint = f, Files = n, Parts = p };
end

local function StampsMatch( a, b )
	if( a.Fingerprint ~= "" and b.Fingerprint ~= "" ) then
		return a.Fingerprint == b.Fingerprint;
	end
	return a.Version == b.Version;
end

-- "Snowve 8.4.0 (1a2b3c4d, 1082 files)"
local function DescribeStamp( stamp )
	if( stamp == nil ) then
		return "?";
	end
	local text = "Snowve " .. (stamp.Version ~= "" and stamp.Version or "?");
	if( stamp.Fingerprint ~= "" ) then
		text = text .. " (" .. string.sub( stamp.Fingerprint, 1, 8 ) .. ", " .. stamp.Files .. " files)";
	end
	return text;
end

-- "DLL, Override": the folders whose files differ.
local function DescribeDifference( a, b )
	if( (a.Parts or "") == "" or (b.Parts or "") == "" ) then
		return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_DIFF_UNKNOWN" );
	end
	local ta, tb = {}, {};
	for k, v in string.gmatch( a.Parts or "", "([^;=]+)=([^;]+)" ) do ta[k] = v; end
	for k, v in string.gmatch( b.Parts or "", "([^;=]+)=([^;]+)" ) do tb[k] = v; end
	local names = {};
	for k, v in pairs( ta ) do
		if( tb[k] ~= v ) then table.insert( names, PART_NAMES[k] or k ); end
	end
	for k, _ in pairs( tb ) do
		if( ta[k] == nil ) then table.insert( names, PART_NAMES[k] or k ); end
	end
	table.sort( names );
	if( #names == 0 ) then
		return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_DIFF_UNKNOWN" );
	end
	return table.concat( names, ", " );
end

local function GetPlayerName( playerID )
	local playerList = Matchmaking.GetPlayerList();
	if( playerList ~= nil ) then
		for i = 1, #playerList do
			if( playerList[i].playerID == playerID ) then
				return playerList[i].playerName;
			end
		end
	end
	return "Player " .. tostring( playerID );
end

-------------------------------------------------
local function Announce( bRequest )
	local now = os.clock();
	if( now - g_SnvLastAnnounce >= ANNOUNCE_MIN_SECONDS ) then
		local stamp = GetLocalStamp();
		Network.SendChat( "{SNV=" .. stamp.Version .. "|" .. stamp.Fingerprint .. "|" .. stamp.Files .. "|" .. stamp.Parts .. "}" );
		g_SnvLastAnnounce = now;
		g_SnvAnnouncePending = false;
	else
		g_SnvAnnouncePending = true;
	end
	if( bRequest and now - g_SnvLastRequest >= ANNOUNCE_MIN_SECONDS ) then
		Network.SendChat( SNV_REQUEST );
		g_SnvLastRequest = now;
	end
end

local function GetPeer( playerID, now )
	local name = GetPlayerName( playerID );
	local peer = g_SnvPeers[ playerID ];
	if( peer == nil or peer.Name ~= name ) then
		-- New, or another player in this slot (swaps change IDs): check from scratch.
		peer = { Name = name, FirstSeen = now, LastRequest = now };
		g_SnvPeers[ playerID ] = peer;
	end
	return peer;
end

-- "Version mismatch with host", both stamps and what differs. hostStamp may be nil (not received).
local function MismatchPopupText( hostStamp )
	local stamp = GetLocalStamp();
	local diff = hostStamp ~= nil and DescribeDifference( stamp, hostStamp ) or Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_DIFF_UNKNOWN" );
	return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_MISMATCH_POPUP", DescribeStamp( stamp ), DescribeStamp( hostStamp ), diff );
end

-- Client: leave the lobby with our own message rather than wait for the host's kick.
local function LeaveForPatch( text )
	g_SnvActive = false;
	g_SnvLeftForPatch = true;
	Events.FrontEndPopup.CallImmediate( text );
	HandleExitRequest();
end

local function OnVerdict( playerID, peer, now, bIsHost )
	local stamp = GetLocalStamp();
	if( peer.Verdict == "ok" ) then
		if( bIsHost ) then
			CheckGameAutoStart();	-- a ready countdown may have waited on this player
		end
	elseif( bIsHost ) then
		local text;
		if( peer.Verdict == "mismatch" ) then
			text = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_KICK_MISMATCH", peer.Name, DescribeStamp( peer.Stamp ), DescribeStamp( stamp ), DescribeDifference( peer.Stamp, stamp ) );
			peer.KickAt = now + LEAVE_GRACE_SECONDS;
		else
			text = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_KICK_NO_REPLY", peer.Name, NO_REPLY_SECONDS, DescribeStamp( stamp ) );
			peer.KickAt = now + 1;	-- the notice; an answer arriving before it cancels the removal
		end
		Network.SendChat( text );
		CheckGameAutoStart();
	elseif( peer.Verdict == "mismatch" ) then
		LeaveForPatch( MismatchPopupText( peer.Stamp ) );
	else
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_HOST_NO_REPLY", NO_REPLY_SECONDS ) );
	end
end

local function CheckPeer( playerID, peer, now, bIsHost )
	if( peer.Verdict == nil ) then
		if( peer.Stamp ~= nil ) then
			peer.Verdict = StampsMatch( peer.Stamp, GetLocalStamp() ) and "ok" or "mismatch";
			OnVerdict( playerID, peer, now, bIsHost );
		elseif( now - peer.FirstSeen >= NO_REPLY_SECONDS ) then
			peer.Verdict = "noreply";
			OnVerdict( playerID, peer, now, bIsHost );
		elseif( now - peer.LastRequest >= REQUEST_EVERY_SECONDS ) then
			peer.LastRequest = now;
			Announce( true );
		end
	end
	if( bIsHost and peer.KickAt ~= nil and not peer.Kicked and now >= peer.KickAt ) then
		if( not peer.Notified ) then
			-- Tell them first, so a client running this file leaves with "Version mismatch with host"
			-- instead of the engine's "You were kicked"; the kick is for anyone still here after that.
			peer.Notified = true;
			peer.KickAt = now + REMOVE_NOTICE_SECONDS;
			Network.SendChat( SNV_REMOVE .. playerID .. "|" .. (peer.Verdict == "mismatch" and "m" or "n") .. "}" );
		else
			peer.Kicked = true;
			if( Network.IsPlayerConnected( playerID ) ) then
				Matchmaking.KickPlayer( playerID );
			end
		end
	end
end

local function SendSkip()
	local now = os.clock();
	if( Matchmaking.IsHost() and now - g_SnvLastAnnounce >= ANNOUNCE_MIN_SECONDS ) then
		Network.SendChat( SNV_SKIP );
		g_SnvLastAnnounce = now;
	end
end

-- The lobby turned out to be for a loaded save (or the host says so): stop checking.
local function Skip()
	g_SnvActive = false;
	g_SnvSkipped = true;
	g_SnvPeers = {};
	SendSkip();
end

-------------------------------------------------
function SnowvePatch_OnShow()
	local bLobby = not PreGame.IsHotSeatGame() and not PreGame.GameStarted();
	g_SnvActive = bLobby;
	g_SnvSkipped = false;
	g_SnvLeftForPatch = false;
	g_SnvLocal = nil;	-- reread: entering the lobby can reload the database (ActivateAllowedDLC)
	g_SnvPeers = {};
	g_SnvNextUpdate = 0;
	if( bLobby and PreGame.GetLoadFileName() ~= "" ) then
		Skip();
	elseif( g_SnvActive ) then
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_LOCAL", DescribeStamp( GetLocalStamp() ) ) );
		Announce( true );
	end
end

function SnowvePatch_OnHide()
	g_SnvActive = false;
	g_SnvSkipped = false;
	g_SnvPeers = {};
end

-- Someone connected: they need our stamp, and we theirs.
function SnowvePatch_OnConnect( playerID )
	if( g_SnvSkipped ) then
		SendSkip();
	elseif( g_SnvActive ) then
		g_SnvPeers[ playerID ] = nil;
		Announce( true );
	end
end

-- Returns true for a patch check line, which the chat panel must not show.
function SnowvePatch_OnChat( fromPlayer, text )
	if( type( text ) ~= "string" or string.find( text, SNV_CODE, 1, true ) == nil ) then
		return false;
	end
	if( fromPlayer == Matchmaking.GetLocalID() ) then
		return true;
	end
	local removedID, reason = string.match( text, "{SNV!(%d+)|(%a)}" );
	if( removedID ~= nil ) then
		if( tonumber( removedID ) == Matchmaking.GetLocalID() and fromPlayer == Matchmaking.GetHostID()
			and not g_SnvLeftForPatch and not ContextPtr:IsHidden() ) then
			if( reason == "m" ) then
				local hostPeer = g_SnvPeers[ fromPlayer ];
				LeaveForPatch( MismatchPopupText( hostPeer and hostPeer.Stamp ) );
			else
				LeaveForPatch( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_NO_REPLY_POPUP" ) );
			end
		end
		return true;
	end
	if( g_SnvSkipped ) then
		if( string.find( text, SNV_REQUEST, 1, true ) ~= nil ) then
			SendSkip();
		end
		return true;
	end
	if( not g_SnvActive ) then
		return true;
	end
	if( string.find( text, SNV_SKIP, 1, true ) ~= nil and fromPlayer == Matchmaking.GetHostID() ) then
		Skip();
		return true;
	end
	if( string.find( text, SNV_REQUEST, 1, true ) ~= nil ) then
		Announce( false );
	end
	local stamp = ParseStamp( text );
	if( stamp ~= nil ) then
		local peer = GetPeer( fromPlayer, os.clock() );
		if( peer.Stamp == nil or peer.Stamp.Version ~= stamp.Version or peer.Stamp.Fingerprint ~= stamp.Fingerprint ) then
			peer.Stamp = stamp;
			if( peer.KickAt == nil ) then
				peer.Verdict = nil;	-- (re)check on the next update; a late answer clears "noreply" until the kick is due
			end
		end
		if( peer.Verdict == "noreply" and not peer.Notified ) then
			peer.Verdict = nil;
			peer.KickAt = nil;
		end
		g_SnvNextUpdate = 0;
	end
	return true;
end

function SnowvePatch_Update()
	if( not g_SnvActive ) then
		return;
	end
	local now = os.clock();
	if( now < g_SnvNextUpdate ) then
		return;
	end
	g_SnvNextUpdate = now + UPDATE_EVERY_SECONDS;

	if( PreGame.GetLoadFileName() ~= "" ) then
		Skip();	-- the host picked a save to load from this lobby
		return;
	end

	if( g_SnvAnnouncePending ) then
		Announce( false );
	end

	local localID = Matchmaking.GetLocalID();
	local hostID = Matchmaking.GetHostID();
	local bIsHost = Matchmaking.IsHost();
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if( playerID ~= localID and Network.IsPlayerConnected( playerID ) ) then
			local peer = GetPeer( playerID, now );
			if( bIsHost or playerID == hostID ) then
				CheckPeer( playerID, peer, now, bIsHost );
				if( not g_SnvActive ) then
					return;	-- left the lobby
				end
			end
		else
			g_SnvPeers[ playerID ] = nil;
		end
	end
end

-- True once this client has left the lobby over the patch check: its popup is already up, so a
-- kick arriving anyway must not replace it with "You were kicked".
function SnowvePatch_LeftForPatch()
	return g_SnvLeftForPatch;
end

-- Host: true once every connected player runs the host's patch.
function SnowvePatch_IsLobbyVerified()
	if( not g_SnvActive or not Matchmaking.IsHost() ) then
		return true;
	end
	local localID = Matchmaking.GetLocalID();
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if( playerID ~= localID and Network.IsPlayerConnected( playerID ) ) then
			local peer = g_SnvPeers[ playerID ];
			if( peer == nil or peer.Verdict ~= "ok" ) then
				return false;
			end
		end
	end
	return true;
end
