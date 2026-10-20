-- Lobby ELO panel: shows every human player's rating by team and lets the host post a team suggestion.
-- Ratings come from SkirmEloRatings.lua, which rates the match archive that UpdateRatings.cmd saved in
-- the mod folder.
include( "SkirmEloRatings" );

SkirmElo = SkirmElo or {};
local M = SkirmElo;

M.MODES = { "Overall", "1v1", "2v2", "3v3", "4v4" };
M.Mode = M.Mode or "Overall";

local PANEL_WIDTH = 300;
local SCROLL_TOP = 76;
local BOTTOM_RESERVE = 120;
local NAME_WIDTH = 190;
local UPDATE_HINT = "Run UpdateRatings.cmd in the mod folder, then restart Civ V.";

local g_LineIM = nil;
local g_bInitialized = false;

local g_bDataLoaded = false;
local g_Data = nil;                -- ratings from SkirmEloArchive.lua, or nil
local g_FileError = nil;           -- why SkirmEloArchive.lua could not be rated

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

-- Rating and rated games of a player in a pool, or nil and 0 when the player is unrated there.
function M.GetRating( playerName, mode )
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
			local rating, games = M.GetRating( info.playerName, M.Mode );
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

-- Status line under the panel. It has room for two lines, so details go into the tooltip.
local function GetSourceText()
	local data = GetData();
	if data.LatestMatch == nil then
		return "No rating data. " .. UPDATE_HINT;
	end
	return "Ratings as of " .. data.LatestMatch .. ", " .. data.RatedMatches .. " rated games. (n) = games played, unrated players count as " .. GetStartRating() .. ".";
end

local function GetSourceTooltip()
	local lines = { "Newer ratings: " .. UPDATE_HINT };
	if g_Data ~= nil and g_Data.FetchedAt ~= nil then
		table.insert( lines, "Archive saved " .. g_Data.FetchedAt .. "." );
	end
	if g_FileError ~= nil then
		table.insert( lines, g_FileError );
	end
	return table.concat( lines, "[NEWLINE]" );
end

function M.Refresh()
	if Controls.EloPanel == nil then
		return;
	end
	Initialize();

	Controls.EloModePulldown:GetButton():SetText( "Rating: " .. M.Mode );
	g_LineIM:ResetInstances();

	local players = GetLobbyPlayers();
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

-- The staging room computes the side panel layout and passes the panel's position and height.
function M.ApplyLayout( x, y, height )
	if Controls.EloPanel == nil then
		return;
	end

	Controls.EloPanel:SetOffsetVal( x, y );
	Controls.EloPanel:SetSizeVal( PANEL_WIDTH, height );
	Controls.EloGrid:SetSizeVal( PANEL_WIDTH, height );
	Controls.EloScroll:SetSizeY( math.max( height - SCROLL_TOP - BOTTOM_RESERVE, 60 ) );
	Controls.EloScroll:CalculateInternalSize();
end
