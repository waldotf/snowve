-------------------------------------------------
-- Snowve patch check for the staging room. Included by UI/StagingRoom.lua, which calls
-- SnowvePatch_OnShow / _OnHide / _OnConnect / _OnChat / _Update.
--
-- Players on different Snowve patches desync, and the engine only compares the game's own
-- version. The DLL hashes this DLC folder's .xml/.lua/.sql/.dll files when the database loads
-- (GetSnowvePatchFingerprint in CvDllDatabaseUtility.cpp) into the SNOWVE_PATCH_* defines, so
-- any pull, CI-rebuilt DLL or edited file changes it, a version bump or not.
--
-- Everything happens in chat; nobody is kicked and the launch is never held up. The host and each
-- player exchange stamps as lobby chat, hidden from the chat panel (StagingRoom's OnChat drops
-- every line containing "{SNV"):
--   {SNV=<SNOWVE_VERSION>|<fingerprint>|<files hashed>|<group=hash;...>}   a stamp
--   {SNV=...|<group=hash;...>|<folder;folder>}                            a stamp with other mods
--   {SNV?}                                                                "send me yours"
-- A player sends both when its lobby opens, i.e. once it has fully connected and loaded the mod;
-- the host answers with its own stamp. The host sends both when it sees a player connect and every
-- REQUEST_EVERY_SECONDS until that player's stamp arrives (for SLOW_SECONDS); the player answers.
--  - Same patch: the host and that player each get a note, "Patch check verified <checksum> for
--    <player>" (TXT_KEY_SNOWVE_PATCH_VERIFIED). Nobody else sees it.
--  - Another patch: the host tells the whole lobby (TXT_KEY_SNOWVE_PATCH_MISMATCH), naming both
--    stamps and the folders that differ.
--  - No stamp from a connected player after SLOW_SECONDS: the host alone gets a warning
--    (TXT_KEY_SNOWVE_PATCH_SLOW) that the check finishes when they have loaded, and to check
--    their install if "Patch check verified" never shows. A patch older than this check, or
--    another mod, never answers, so the warning is all the host gets for them.
--  - No stamp from the host HOST_NO_ANSWER_SECONDS after this player's lobby opened: the player alone
--    gets a warning (TXT_KEY_SNOWVE_PATCH_HOST_NO_ANSWER) that the host may be on another patch, one
--    older than this check. A later stamp still completes the check.
-- Stamps match when the fingerprints are equal; if either has none (a DLL older than the check),
-- when the SNOWVE_VERSIONs are equal.
-- Other mods: the fingerprint covers only Snowve's own folder, so the DLL also lists the other mod
-- packages in Assets\DLC (GetSnowveOtherDlcMods, define SNOWVE_OTHER_DLC_MODS), which load alongside
-- Snowve and can override it. A player with any gets a note in their own lobby
-- (TXT_KEY_SNOWVE_PATCH_OTHER_MODS_LOCAL); the list rides in the stamp as a fifth field, only when
-- there is one (so a plain stamp still parses on a patch older than this), and the host tells the
-- whole lobby about a player's (TXT_KEY_SNOWVE_PATCH_OTHER_MODS); a player gets a note about the host's.
-- In every network lobby, a new game's or a loaded save's (a mismatch matters most when reloading a
-- game after someone updated); not in hot seat or once the game has started (hot joins, the in-game
-- server screen). It only warns: snowve's players are experienced and decide for themselves.
-------------------------------------------------

local SNV_CODE = "{SNV";
local SNV_REQUEST = "{SNV?}";
local SLOW_SECONDS = 30;			-- host: warn about a player whose stamp has not arrived by then
local HOST_NO_ANSWER_SECONDS = 15;	-- player: warn when the host has not answered by then (it answers at once)
local REQUEST_EVERY_SECONDS = 5;	-- ask again until then
local UPDATE_EVERY_SECONDS = 0.5;

local g_SnvActive = false;			-- in a lobby the check runs in (not hot seat, not started)
local g_SnvHostWarned = false;		-- player: warned that the host did not answer
local g_SnvLocal = nil;				-- { Version, Fingerprint, Files, Parts, OtherMods }
local g_SnvPeers = {};				-- host: [playerID] = { Name, FirstSeen, LastRequest, Stamp, Warned }
local g_SnvHostChecked = nil;		-- player: the host whose stamp was compared
local g_SnvShownAt = 0;
local g_SnvLastRequest = -100;
local g_SnvNextUpdate = 0;

local PART_NAMES = { root = "DLL", override = "Override", ui = "UI", mods = "Mods", cultureoverview = "CultureOverview" };

-------------------------------------------------
local function IsCheckedLobby()
	return not PreGame.IsHotSeatGame() and not PreGame.GameStarted();
end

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
			OtherMods = ReadDefine( "SNOWVE_OTHER_DLC_MODS" ),
		};
	end
	return g_SnvLocal;
end

local function ParseStamp( text )
	local s = string.find( text, "{SNV=", 1, true );
	if( s == nil ) then
		return nil;
	end
	local rest = string.sub( text, s );
	local v, f, n, p, m = string.match( rest, "^{SNV=([^|}]*)|([^|}]*)|([^|}]*)|([^|}]*)|([^|}]*)}" );
	if( v == nil ) then
		v, f, n, p = string.match( rest, "^{SNV=([^|}]*)|([^|}]*)|([^|}]*)|([^|}]*)}" );
		m = "";
	end
	if( v == nil ) then
		return nil;
	end
	return { Version = v, Fingerprint = f, Files = n, Parts = p, OtherMods = m };
end

local function StampsMatch( a, b )
	if( a.Fingerprint ~= "" and b.Fingerprint ~= "" ) then
		return a.Fingerprint == b.Fingerprint;
	end
	return a.Version == b.Version;
end

-- The checksum as the notes show it: the fingerprint, or the version without one.
local function ChecksumText( stamp )
	if( stamp.Fingerprint ~= "" ) then
		return stamp.Fingerprint;
	end
	return "Snowve " .. (stamp.Version ~= "" and stamp.Version or "?");
end

-- "Snowve 8.4.0 (1a2b3c4d, 1082 files)"
local function DescribeStamp( stamp )
	local text = "Snowve " .. (stamp.Version ~= "" and stamp.Version or "?");
	if( stamp.Fingerprint ~= "" ) then
		text = text .. " (" .. string.sub( stamp.Fingerprint, 1, 8 ) .. ", " .. stamp.Files .. " files)";
	end
	return text;
end

-- "DLL, Override": the folders whose files differ.
local function DescribeDifference( a, b )
	if( a.Parts == "" or b.Parts == "" ) then
		return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_DIFF_UNKNOWN" );
	end
	local ta, tb = {}, {};
	for k, v in string.gmatch( a.Parts, "([^;=]+)=([^;]+)" ) do ta[k] = v; end
	for k, v in string.gmatch( b.Parts, "([^;=]+)=([^;]+)" ) do tb[k] = v; end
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

-- "LEKMOD, snowve_old": the other mods' folders.
local function DescribeOtherMods( list )
	return (string.gsub( list, ";", ", " ));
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

local function SendStamp()
	local stamp = GetLocalStamp();
	local others = (stamp.OtherMods ~= "") and ("|" .. stamp.OtherMods) or "";
	Network.SendChat( "{SNV=" .. stamp.Version .. "|" .. stamp.Fingerprint .. "|" .. stamp.Files .. "|" .. stamp.Parts .. others .. "}" );
end

-- Our stamp, and ask for theirs.
local function Exchange()
	g_SnvLastRequest = os.clock();
	SendStamp();
	Network.SendChat( SNV_REQUEST );
end

-- Host: the peer entry for a connected player; a new one when another player took the ID.
local function GetPeer( playerID, now )
	local name = GetPlayerName( playerID );
	local peer = g_SnvPeers[ playerID ];
	if( peer == nil or peer.Name ~= name ) then
		peer = { Name = name, FirstSeen = now, LastRequest = -100 };
		g_SnvPeers[ playerID ] = peer;
	end
	return peer;
end

-- Host: a player's stamp arrived.
local function CheckPlayerStamp( peer, stamp )
	local hostStamp = GetLocalStamp();
	if( StampsMatch( stamp, hostStamp ) ) then
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_VERIFIED", ChecksumText( stamp ), peer.Name ) );
	else
		Network.SendChat( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_MISMATCH", peer.Name,
			DescribeStamp( stamp ), DescribeStamp( hostStamp ), DescribeDifference( stamp, hostStamp ) ) );
	end
	if( stamp.OtherMods ~= "" ) then
		Network.SendChat( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_OTHER_MODS", peer.Name, DescribeOtherMods( stamp.OtherMods ) ) );
	end
end

-------------------------------------------------
function SnowvePatch_OnShow()
	g_SnvActive = IsCheckedLobby();
	g_SnvHostWarned = false;
	g_SnvLocal = nil;	-- reread: entering the lobby can reload the database (ActivateAllowedDLC)
	g_SnvPeers = {};
	g_SnvHostChecked = nil;
	g_SnvShownAt = os.clock();
	g_SnvLastRequest = -100;
	g_SnvNextUpdate = 0;
	if( g_SnvActive ) then
		AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_LOCAL", DescribeStamp( GetLocalStamp() ) ) );
		if( GetLocalStamp().OtherMods ~= "" ) then
			AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_OTHER_MODS_LOCAL", DescribeOtherMods( GetLocalStamp().OtherMods ) ) );
		end
		if( not Matchmaking.IsHost() ) then
			Exchange();	-- this lobby is up, so we have fully connected
		end
	end
end

function SnowvePatch_OnHide()
	g_SnvActive = false;
	g_SnvPeers = {};
end

-- Host: start on a new player at once (the update loop would within UPDATE_EVERY_SECONDS).
function SnowvePatch_OnConnect( playerID )
	if( g_SnvActive and Matchmaking.IsHost() ) then
		g_SnvPeers[ playerID ] = nil;
		g_SnvNextUpdate = 0;
	end
end

-- Returns true for a patch check line, which the chat panel must not show.
function SnowvePatch_OnChat( fromPlayer, text )
	if( type( text ) ~= "string" or string.find( text, SNV_CODE, 1, true ) == nil ) then
		return false;
	end
	if( not g_SnvActive or fromPlayer == Matchmaking.GetLocalID() ) then
		return true;
	end
	local bIsHost = Matchmaking.IsHost();
	local hostID = Matchmaking.GetHostID();
	if( not bIsHost and fromPlayer ~= hostID ) then
		return true;	-- players only talk to the host
	end
	local bRequest = string.find( text, SNV_REQUEST, 1, true ) ~= nil;
	if( bRequest ) then
		SendStamp();
	end
	local stamp = ParseStamp( text );
	if( stamp == nil ) then
		return true;
	end
	if( bIsHost ) then
		local peer = GetPeer( fromPlayer, os.clock() );
		if( peer.Stamp == nil or peer.Stamp.Version ~= stamp.Version or peer.Stamp.Fingerprint ~= stamp.Fingerprint
			or peer.Stamp.OtherMods ~= stamp.OtherMods ) then
			peer.Stamp = stamp;
			CheckPlayerStamp( peer, stamp );
		end
	elseif( g_SnvHostChecked ~= fromPlayer ) then
		g_SnvHostChecked = fromPlayer;
		-- On another patch the host tells the whole lobby; on the same one, this player gets its own note.
		if( StampsMatch( stamp, GetLocalStamp() ) ) then
			AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_VERIFIED", ChecksumText( stamp ), GetPlayerName( Matchmaking.GetLocalID() ) ) );
		end
		if( stamp.OtherMods ~= "" ) then
			AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_OTHER_MODS", GetPlayerName( fromPlayer ), DescribeOtherMods( stamp.OtherMods ) ) );
		end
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

	if( not Matchmaking.IsHost() ) then
		-- Player: ask again until the host's stamp arrives, and warn if it is slow to.
		if( g_SnvHostChecked ~= Matchmaking.GetHostID() ) then
			if( now - g_SnvShownAt < SLOW_SECONDS and now - g_SnvLastRequest >= REQUEST_EVERY_SECONDS ) then
				Exchange();
			end
			if( not g_SnvHostWarned and now - g_SnvShownAt >= HOST_NO_ANSWER_SECONDS ) then
				g_SnvHostWarned = true;
				AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_HOST_NO_ANSWER", HOST_NO_ANSWER_SECONDS ) );
			end
		end
		return;
	end

	local localID = Matchmaking.GetLocalID();
	local bRequest = false;
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if( playerID ~= localID and Network.IsPlayerConnected( playerID ) ) then
			local peer = GetPeer( playerID, now );
			if( peer.Stamp == nil ) then
				if( now - peer.FirstSeen >= SLOW_SECONDS ) then
					if( not peer.Warned ) then
						peer.Warned = true;
						AddChatNote( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_PATCH_SLOW", peer.Name, SLOW_SECONDS ) );
					end
				elseif( now - peer.LastRequest >= REQUEST_EVERY_SECONDS ) then
					peer.LastRequest = now;
					bRequest = true;
				end
			end
		else
			g_SnvPeers[ playerID ] = nil;
		end
	end
	if( bRequest ) then
		Exchange();	-- one broadcast covers every player still waiting
	end
end
