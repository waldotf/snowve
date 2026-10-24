-- Lobby ELO panel: shows every human player's rating by team and lets the host post a team suggestion.
-- Ratings come from SkirmEloRatings.lua, which rates the match archive that UpdateRatings.cmd saved in
-- the mod folder. The host shares its ratings with the other players, so only the host needs the archive.
include( "SkirmEloRatings" );

SkirmElo = SkirmElo or {};
local M = SkirmElo;

M.MODES = { "Overall", "1v1", "2v2", "3v3", "4v4" };
M.Mode = M.Mode or "Overall";

local PANEL_WIDTH = 300;
local SCROLL_TOP = 76;
local BOTTOM_RESERVE = 120;
local MIN_LIST_HEIGHT = 4 * 24;    -- a 1v1: two team lines and two player lines
local NAME_WIDTH = 190;
local UPDATE_HINT = "the host runs UpdateRatings.cmd in the mod folder, then restarts Civ V.";

-- The host shares its ratings through game options, like the drafter its seed. Game options only hold
-- integers: the archive date as YYYYMMDD (0 = the host shares no ratings), the rated games, and per human
-- slot a check value of the player's name plus one option per pool with rating * RATING_FACTOR + rated
-- games (0 = unrated). The name check keeps a slot's values from showing for the next player in that slot.
local OPTION_DATE = "MALROS_ELO_DATE";
local OPTION_MATCHES = "MALROS_ELO_MATCHES";
local RATING_FACTOR = 100000;

local g_LineIM = nil;
local g_bInitialized = false;

local g_bDataLoaded = false;
local g_Data = nil;                -- ratings from SkirmEloArchive.lua, or nil
local g_FileError = nil;           -- why SkirmEloArchive.lua could not be rated

local g_Shared = {};               -- option values this host wrote in this lobby
local g_ShareError = nil;          -- why the host could not share its ratings

local function GetData()
	if not g_bDataLoaded then
		g_bDataLoaded = true;
		g_Data, g_FileError = SkirmEloRatings.LoadArchiveFile();
	end
	return g_Data or { Players = {} };
end

local function GetStartRating()
	return SkirmEloRatings.START;
end

local function NameOption( playerID )
	return "MALROS_ELO_NAME_" .. playerID;
end

local function RatingOption( mode, playerID )
	return "MALROS_ELO_" .. string.upper( mode ) .. "_" .. playerID;
end

-- Value of a game option, or 0 when it is not set. The drafter only reads options after setting them;
-- a client can read one before the host's update arrives, so a failed read counts as not set.
local function GetOption( key )
	local ok, value = pcall( PreGame.GetGameOption, key );
	value = ok and tonumber( value ) or nil;
	if value == nil or value <= 0 then
		return 0;
	end
	return value;
end

-- Check value of a player name, from 1 to 2147483629. The products stay below 2^53, so Civ V's Lua 5.1
-- computes it exactly on every machine.
local function NameCheck( playerName )
	local key = SkirmEloRatings.NameKey( playerName );
	local hash = 0;
	for i = 1, #key do
		hash = ( hash * 31 + string.byte( key, i ) ) % 2147483629;
	end
	return hash + 1;
end

-- Date of the local archive as YYYYMMDD, or nil when there is nothing to share.
local function GetShareDate()
	local data = GetData();
	if data.LatestMatch == nil or data.RatedMatches == 0 then
		return nil;
	end
	return tonumber( ( string.gsub( data.LatestMatch, "%-", "" ) ) );
end

local function FormatDate( value )
	return string.format( "%04d-%02d-%02d", math.floor( value / 10000 ), math.floor( value / 100 ) % 100, value % 100 );
end

-- True when this player shows the host's ratings instead of the own archive.
local function UsesHostRatings()
	return not Matchmaking.IsHost() and GetOption( OPTION_DATE ) > 0;
end

-- Rating and rated games of a player in a pool, or nil and 0 when the player is unrated there.
function M.GetRating( playerID, playerName, mode )
	if UsesHostRatings() then
		local value = GetOption( RatingOption( mode, playerID ) );
		if value == 0 or GetOption( NameOption( playerID ) ) ~= NameCheck( playerName ) then
			return nil, 0;
		end
		return math.floor( value / RATING_FACTOR ), value % RATING_FACTOR;
	end

	local entry = GetData().Players[ SkirmEloRatings.NameKey( playerName ) ];
	local pool = entry and entry[ mode ];
	if pool == nil then
		return nil, 0;
	end
	return pool[1], pool[2];
end

-- Elo expected score of a team with average rating a against average rating b.
function M.WinChance( a, b )
	return 1 / ( 1 + 10 ^ ( ( b - a ) / 400 ) );
end

-- Splits players ({ playerID, rating }) into two equal teams with the closest average rating.
-- Returns the set of playerIDs in the first team (always holding players[1]) and the gap between
-- the team averages, or nil when the number of players is odd or below two.
function M.FindBalancedSplit( players )
	local count = #players;
	if count < 2 or count % 2 ~= 0 then
		return nil;
	end

	local half = count / 2;
	local total = 0;
	for _, player in ipairs( players ) do
		total = total + player.rating;
	end

	local bestGap, bestTeam = nil, nil;
	local team = {};
	local function Search( index, chosen, sum )
		if chosen == half then
			local gap = math.abs( 2 * sum - total ) / half;
			if bestGap == nil or gap < bestGap then
				bestGap = gap;
				bestTeam = {};
				for playerID in pairs( team ) do
					bestTeam[ playerID ] = true;
				end
			end
			return;
		end
		if count - index + 1 < half - chosen then
			return;
		end

		local player = players[ index ];
		team[ player.playerID ] = true;
		Search( index + 1, chosen + 1, sum + player.rating );
		team[ player.playerID ] = nil;
		-- players[1] always goes into the first team, so every split is visited once.
		if index > 1 then
			Search( index + 1, chosen, sum );
		end
	end
	Search( 1, 0, 0 );

	return bestTeam, bestGap;
end

-- Human players in the lobby, sorted by player #, with their rating in the current mode.
local function GetLobbyPlayers()
	local players = {};
	for _, info in ipairs( Matchmaking.GetPlayerList() or {} ) do
		if PreGame.GetSlotStatus( info.playerID ) == SlotStatus.SS_TAKEN then
			local rating, games = M.GetRating( info.playerID, info.playerName, M.Mode );
			table.insert( players, {
				playerID = info.playerID,
				name = info.playerName or "",
				team = PreGame.GetTeam( info.playerID ),
				rating = rating or GetStartRating(),
				rated = rating ~= nil,
				games = games,
			} );
		end
	end
	table.sort( players, function( a, b ) return a.playerID < b.playerID; end );
	return players;
end

local function TeamName( teamID )
	return Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", teamID + 1 );
end

local function Initialize()
	if g_bInitialized then
		return;
	end
	g_bInitialized = true;
	g_LineIM = InstanceManager:new( "EloLine", "Root", Controls.EloStack );

	local pullDown = Controls.EloModePulldown;
	pullDown:ClearEntries();
	for index, mode in ipairs( M.MODES ) do
		local controlTable = {};
		pullDown:BuildEntry( "InstanceOne", controlTable );
		controlTable.Button:SetText( mode );
		controlTable.Button:SetVoids( index, 0 );
	end
	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( function( index )
		M.Mode = M.MODES[ index ] or "Overall";
		M.Refresh();
	end );

	Controls.EloBalanceButton:RegisterCallback( Mouse.eLClick, M.SuggestTeams );
end

-- The host writes the ratings of the lobby's human players into game options for the other players.
-- It compares with the values it wrote before and does not read the options back, so it never reads an
-- option nobody set. Unrated pools get a 0, so the clients find every option of a player. Only changed
-- values are written and sent, so the refresh that the broadcast causes sends nothing.
local function ShareRatings( players )
	if not Matchmaking.IsHost() or PreGame.GameStarted() then
		return;
	end

	local bChanged = false;
	local function Set( key, value )
		if g_Shared[ key ] ~= value then
			PreGame.SetGameOption( key, value );
			g_Shared[ key ] = value;
			bChanged = true;
		end
	end

	local date = GetShareDate();
	if date == nil then
		Set( OPTION_DATE, 0 );
	else
		Set( OPTION_DATE, date );
		Set( OPTION_MATCHES, GetData().RatedMatches );
		for _, player in ipairs( players ) do
			Set( NameOption( player.playerID ), NameCheck( player.name ) );
			for _, mode in ipairs( M.MODES ) do
				local rating, games = M.GetRating( player.playerID, player.name, mode );
				Set( RatingOption( mode, player.playerID ), rating and rating * RATING_FACTOR + games or 0 );
			end
		end
	end

	if bChanged then
		SendGameOptionChanged(); -- MPGameOptions.lua, included by StagingRoom.lua
	end
end

-- The staging room opened for a lobby: the host writes all its options again.
function M.NewLobby()
	g_Shared = {};
end

-- Status line under the panel. It has room for two lines, so details go into the tooltip.
local function GetSourceText()
	local legend = " (n) = games played, unrated players count as " .. GetStartRating() .. ".";
	if g_ShareError ~= nil then
		return "[COLOR_NEGATIVE_TEXT]Could not share the ratings: " .. g_ShareError .. "[ENDCOLOR]";
	end
	if UsesHostRatings() then
		return "Host's ratings as of " .. FormatDate( GetOption( OPTION_DATE ) ) .. ", " .. GetOption( OPTION_MATCHES ) .. " games." .. legend;
	end
	local data = GetData();
	if data.LatestMatch == nil then
		return "No rating data. For ratings, " .. UPDATE_HINT;
	end
	return "Ratings as of " .. data.LatestMatch .. ", " .. data.RatedMatches .. " rated games." .. legend;
end

local function GetSourceTooltip()
	local lines = {};
	if UsesHostRatings() then
		table.insert( lines, "The host's match archive rates all players, so everyone in the lobby sees the same ratings." );
	elseif not Matchmaking.IsHost() and g_Data ~= nil then
		table.insert( lines, "The host shares no ratings, so these come from your own archive." );
	elseif Matchmaking.IsHost() and GetShareDate() ~= nil then
		table.insert( lines, "All players in the lobby see these ratings." );
	end
	table.insert( lines, "For newer ratings, " .. UPDATE_HINT );
	if not UsesHostRatings() then
		if g_Data ~= nil and g_Data.FetchedAt ~= nil then
			table.insert( lines, "Archive saved " .. g_Data.FetchedAt .. "." );
		end
		if g_FileError ~= nil then
			table.insert( lines, g_FileError );
		end
	end
	return table.concat( lines, "[NEWLINE]" );
end

local function Draw()
	Initialize();

	-- Before the panel is drawn: if the broadcast refreshes the lobby right away, that refresh draws it
	-- completely first. The panel shows the local ratings even when sharing fails.
	local players = GetLobbyPlayers();
	local bShared, shareError = pcall( ShareRatings, players );
	g_ShareError = not bShared and tostring( shareError ) or nil;
	if g_ShareError ~= nil then
		print( "SkirmElo: could not share the ratings: " .. g_ShareError );
	end

	Controls.EloModePulldown:GetButton():SetText( "Rating: " .. M.Mode );
	g_LineIM:ResetInstances();

	local teams, teamIDs = {}, {};
	for _, player in ipairs( players ) do
		local team = teams[ player.team ];
		if team == nil then
			team = { members = {}, sum = 0 };
			teams[ player.team ] = team;
			table.insert( teamIDs, player.team );
		end
		table.insert( team.members, player );
		team.sum = team.sum + player.rating;
	end
	table.sort( teamIDs );

	for _, teamID in ipairs( teamIDs ) do
		local team = teams[ teamID ];
		team.average = team.sum / #team.members;

		local header = g_LineIM:GetInstance();
		header.NameLabel:SetText( "[COLOR_POSITIVE_TEXT]" .. TeamName( teamID ) .. "[ENDCOLOR]" );
		header.EloLabel:SetText( "[COLOR_POSITIVE_TEXT]avg " .. math.floor( team.average + 0.5 ) .. "[ENDCOLOR]" );

		for _, player in ipairs( team.members ) do
			local line = g_LineIM:GetInstance();
			TruncateString( line.NameLabel, NAME_WIDTH, "  " .. player.name );
			if player.rated then
				line.EloLabel:SetText( player.rating .. " [COLOR_GREY](" .. player.games .. ")[ENDCOLOR]" );
			else
				line.EloLabel:SetText( "[COLOR_GREY]" .. player.rating .. " (0)[ENDCOLOR]" );
			end
		end
	end

	if #teamIDs == 2 then
		local chance = math.floor( 100 * M.WinChance( teams[ teamIDs[1] ].average, teams[ teamIDs[2] ].average ) + 0.5 );
		Controls.EloSummaryLabel:SetText( "Win chance " .. chance .. "% / " .. ( 100 - chance ) .. "%" );
	else
		Controls.EloSummaryLabel:SetText( "" );
	end

	local bCanSuggest = #players >= 2 and #players % 2 == 0;
	Controls.EloBalanceButton:SetHide( not Matchmaking.IsHost() or PreGame.GameStarted() );
	Controls.EloBalanceButton:SetDisabled( not bCanSuggest );
	if bCanSuggest then
		Controls.EloBalanceButton:SetToolTipString( "Posts in the chat which two equal teams have the closest average " .. M.Mode .. " rating. Each player changes their own team." );
	else
		Controls.EloBalanceButton:SetToolTipString( "Needs an even number of human players." );
	end

	Controls.EloSourceLabel:SetText( "[COLOR_GREY]" .. GetSourceText() .. "[ENDCOLOR]" );
	Controls.EloSourceLabel:SetToolTipString( GetSourceTooltip() );

	Controls.EloStack:CalculateSize();
	Controls.EloStack:ReprocessAnchoring();
	Controls.EloScroll:CalculateInternalSize();
end

-- Runs from the staging room's RefreshPlayerList. An error shows in the status line instead of leaving
-- the panel empty, and goes to Lua.log.
function M.Refresh()
	if Controls.EloPanel == nil then
		return;
	end

	local ok, err = pcall( Draw );
	if not ok then
		print( "SkirmElo.Refresh: " .. tostring( err ) );
		Controls.EloSourceLabel:SetText( "[COLOR_NEGATIVE_TEXT]Ratings error: " .. tostring( err ) .. "[ENDCOLOR]" );
	end
end

-- Posts the balanced split in the chat and changes no teams: setting other human players' teams from
-- the host is not a vanilla path, and their own player info can overwrite it on the other clients.
-- The split goes into Team 1 and Team 2, whichever way needs fewer team changes.
function M.SuggestTeams()
	if not Matchmaking.IsHost() or PreGame.GameStarted() then
		return;
	end

	local players = GetLobbyPlayers();
	local firstTeam, gap = M.FindBalancedSplit( players );
	if firstTeam == nil then
		return;
	end

	local changesKeep, changesSwap = 0, 0;
	for _, player in ipairs( players ) do
		local target = firstTeam[ player.playerID ] and 0 or 1;
		if player.team ~= target then
			changesKeep = changesKeep + 1;
		end
		if player.team ~= 1 - target then
			changesSwap = changesSwap + 1;
		end
	end
	local bSwap = changesSwap < changesKeep;

	local members = { [0] = {}, [1] = {} };
	local switches = {};
	for _, player in ipairs( players ) do
		local target = firstTeam[ player.playerID ] and 0 or 1;
		if bSwap then
			target = 1 - target;
		end
		table.insert( members[ target ], player.name );
		if player.team ~= target then
			table.insert( switches, player.name .. " to " .. TeamName( target ) );
		end
	end

	local text = "Suggested teams by " .. M.Mode .. " rating (average gap " .. math.floor( gap + 0.5 ) .. "): "
		.. TeamName( 0 ) .. ": " .. table.concat( members[0], ", " ) .. ". "
		.. TeamName( 1 ) .. ": " .. table.concat( members[1], ", " ) .. ". ";
	if #switches == 0 then
		text = text .. "The teams already match.";
	else
		text = text .. "Switch: " .. table.concat( switches, ", " ) .. ".";
	end
	Network.SendChat( text );
end

-- The staging room computes the side panel layout and passes the panel's position, its height and the
-- room down to the chat. On small maps the drafter is short; the panel then grows until a 1v1 fits.
function M.ApplyLayout( x, y, height, maxHeight )
	if Controls.EloPanel == nil then
		return;
	end

	height = math.max( height, SCROLL_TOP + MIN_LIST_HEIGHT + BOTTOM_RESERVE );
	if maxHeight ~= nil and maxHeight > 0 then
		height = math.min( height, maxHeight );
	end

	Controls.EloPanel:SetOffsetVal( x, y );
	Controls.EloPanel:SetSizeVal( PANEL_WIDTH, height );
	Controls.EloGrid:SetSizeVal( PANEL_WIDTH, height );
	Controls.EloScroll:SetSizeY( math.max( height - SCROLL_TOP - BOTTOM_RESERVE, 60 ) );
	Controls.EloScroll:CalculateInternalSize();
end
