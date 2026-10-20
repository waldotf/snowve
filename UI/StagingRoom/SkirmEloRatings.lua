-- Lobby ratings from the match archive: download, ELO calculation and cache.
-- The main menu starts the download (DLL functions Game.StartSkirmHttpGet and Game.GetSkirmHttpGetResult,
-- see tools/dll/), the lobby rates the downloaded matches and saves the result in the user data, so the
-- last ratings are still there when a later download fails.
-- Same rules as the archive website (elo.js): start 1500, K 64, team rating = average of its players,
-- one overall pool plus one pool per format.

SkirmEloRatings = SkirmEloRatings or {};
local M = SkirmEloRatings;

M.URL = "https://skirmstats.netlify.app/api/snapshots";
M.START = 1500;
M.K = 64;
M.FORMATS = { "1v1", "2v2", "3v3", "4v4" };

local POOLS = { "Overall", "1v1", "2v2", "3v3", "4v4" };
local IS_FORMAT = { ["1v1"] = true, ["2v2"] = true, ["3v3"] = true, ["4v4"] = true };
local CACHE_NAME = "SkirmEloRatings";
local CACHE_FORMAT = "1";

-- Lobby name key: ASCII whitespace trimmed, only A-Z lowercased.
-- string.lower and %s depend on the locale and could break UTF-8 names. The site lowercases all of
-- Unicode, so two spellings that differ only in a non-ASCII letter's case count as two players here.
function M.NameKey( name )
	local trimmed = string.match( name or "", "^[ \t\n\v\f\r]*(.-)[ \t\n\v\f\r]*$" );
	return ( string.gsub( trimmed, "[A-Z]", function( c ) return string.char( string.byte( c ) + 32 ); end ) );
end

-------------------------------------------------
-- Download
-------------------------------------------------

-- False when the DLL has no download functions (older DLL, or no Game table in this UI context).
function M.CanDownload()
	return Game ~= nil and Game.StartSkirmHttpGet ~= nil and Game.GetSkirmHttpGetResult ~= nil;
end

-- Starts downloading the match archive in the background. The DLL keeps a running download instead of
-- starting a second one. Returns false when the download could not be started.
function M.StartDownload()
	if not M.CanDownload() then
		return false;
	end
	return Game.StartSkirmHttpGet( M.URL ) ~= nil;
end

-- Returns the download state ("unavailable", "none", "pending", "done" or "failed"), the response body
-- when done or the error message when failed, and the request ID, which changes with every download.
function M.GetDownload()
	if not M.CanDownload() then
		return "unavailable";
	end
	return Game.GetSkirmHttpGetResult( M.URL );
end

-------------------------------------------------
-- JSON
-------------------------------------------------

local ESCAPES = { [34] = '"', [92] = "\\", [47] = "/", [98] = "\b", [102] = "\f", [110] = "\n", [114] = "\r", [116] = "\t" };

local function Utf8( code )
	if code < 0x80 then
		return string.char( code );
	elseif code < 0x800 then
		return string.char( 0xC0 + math.floor( code / 0x40 ), 0x80 + code % 0x40 );
	elseif code < 0x10000 then
		return string.char( 0xE0 + math.floor( code / 0x1000 ), 0x80 + math.floor( code / 0x40 ) % 0x40, 0x80 + code % 0x40 );
	end
	return string.char( 0xF0 + math.floor( code / 0x40000 ), 0x80 + math.floor( code / 0x1000 ) % 0x40,
		0x80 + math.floor( code / 0x40 ) % 0x40, 0x80 + code % 0x40 );
end

-- Decodes a JSON text. null becomes nil, so it leaves holes in arrays and drops object keys.
local function DecodeJson( text )
	local pos = 1;
	local DecodeValue;

	local function Fail( what )
		error( "invalid JSON (" .. what .. " at byte " .. pos .. ")", 0 );
	end

	local function SkipSpace()
		pos = string.find( text, "[^ \t\r\n]", pos ) or ( #text + 1 );
	end

	-- pos is on the opening quote.
	local function DecodeString()
		local first = pos + 1;
		local stop = string.find( text, '["\\]', first );
		if stop == nil then
			Fail( "unterminated string" );
		end
		if string.byte( text, stop ) == 34 then
			pos = stop + 1;
			return string.sub( text, first, stop - 1 );
		end

		local parts = {};
		local i = first;
		while true do
			stop = string.find( text, '["\\]', i );
			if stop == nil then
				Fail( "unterminated string" );
			end
			table.insert( parts, string.sub( text, i, stop - 1 ) );
			if string.byte( text, stop ) == 34 then
				pos = stop + 1;
				return table.concat( parts );
			end

			local escape = string.byte( text, stop + 1 );
			if escape == 117 then -- \uXXXX, with surrogate pairs for code points above U+FFFF
				local code = tonumber( string.sub( text, stop + 2, stop + 5 ), 16 );
				if code == nil then
					Fail( "bad \\u escape" );
				end
				i = stop + 6;
				if code >= 0xD800 and code <= 0xDBFF then
					local low = tonumber( string.match( text, "^\\u(%x%x%x%x)", i ) or "", 16 );
					if low ~= nil and low >= 0xDC00 and low <= 0xDFFF then
						code = 0x10000 + ( code - 0xD800 ) * 0x400 + ( low - 0xDC00 );
						i = i + 6;
					else
						code = 0xFFFD;
					end
				elseif code >= 0xDC00 and code <= 0xDFFF then
					code = 0xFFFD;
				end
				table.insert( parts, Utf8( code ) );
			elseif ESCAPES[ escape ] ~= nil then
				table.insert( parts, ESCAPES[ escape ] );
				i = stop + 2;
			else
				Fail( "bad escape" );
			end
		end
	end

	DecodeValue = function()
		SkipSpace();
		local c = string.byte( text, pos );
		if c == 123 then -- {
			local object = {};
			pos = pos + 1;
			SkipSpace();
			if string.byte( text, pos ) == 125 then
				pos = pos + 1;
				return object;
			end
			while true do
				SkipSpace();
				if string.byte( text, pos ) ~= 34 then
					Fail( "expected a key" );
				end
				local key = DecodeString();
				SkipSpace();
				if string.byte( text, pos ) ~= 58 then
					Fail( "expected ':'" );
				end
				pos = pos + 1;
				object[ key ] = DecodeValue();
				SkipSpace();
				c = string.byte( text, pos );
				pos = pos + 1;
				if c == 125 then
					return object;
				elseif c ~= 44 then
					Fail( "expected ',' or '}'" );
				end
			end
		elseif c == 91 then -- [
			local array = {};
			local count = 0;
			pos = pos + 1;
			SkipSpace();
			if string.byte( text, pos ) == 93 then
				pos = pos + 1;
				return array;
			end
			while true do
				count = count + 1;
				array[ count ] = DecodeValue();
				SkipSpace();
				c = string.byte( text, pos );
				pos = pos + 1;
				if c == 93 then
					return array;
				elseif c ~= 44 then
					Fail( "expected ',' or ']'" );
				end
			end
		elseif c == 34 then
			return DecodeString();
		elseif string.sub( text, pos, pos + 3 ) == "true" then
			pos = pos + 4;
			return true;
		elseif string.sub( text, pos, pos + 4 ) == "false" then
			pos = pos + 5;
			return false;
		elseif string.sub( text, pos, pos + 3 ) == "null" then
			pos = pos + 4;
			return nil;
		end

		local first, last = string.find( text, "^-?%d+%.?%d*[eE]?[-+]?%d*", pos );
		local number = first and tonumber( string.sub( text, first, last ) );
		if number == nil then
			Fail( "unexpected character" );
		end
		pos = last + 1;
		return number;
	end

	local value = DecodeValue();
	SkipSpace();
	if pos <= #text then
		Fail( "text after the value" );
	end
	return value;
end

-------------------------------------------------
-- Ratings
-------------------------------------------------

-- Truthiness as in JavaScript/Python, for the archive's flags.
local function IsSet( value )
	return value ~= nil and value ~= false and value ~= 0 and value ~= "";
end

-- Seconds since 1970 of an ISO 8601 time like 2026-10-20T08:01:34.514+00:00, or 0 when it does not
-- parse. The matches are rated in this order.
local function ParseTime( text )
	if type( text ) ~= "string" then
		return 0;
	end
	local year, month, day, hour, minute, second, zone = string.match( text,
		"^(%d%d%d%d)%-(%d%d)%-(%d%d)[T ](%d%d):(%d%d):(%d%d[%.%d]*)(.*)$" );
	if year == nil then
		return 0;
	end

	local offset = 0;
	if zone ~= "" and zone ~= "Z" then
		local sign, zoneHour, zoneMinute = string.match( zone, "^([+-])(%d%d):?(%d%d)$" );
		if sign == nil then
			return 0;
		end
		offset = ( tonumber( zoneHour ) * 60 + tonumber( zoneMinute ) ) * 60;
		if sign == "-" then
			offset = -offset;
		end
	end

	-- Days since 1970-01-01 (days_from_civil by Howard Hinnant; the year starts in March).
	year, month, day = tonumber( year ), tonumber( month ), tonumber( day );
	if month <= 2 then
		year = year - 1;
	end
	local era = math.floor( year / 400 );
	local yearOfEra = year - era * 400;
	local dayOfYear = math.floor( ( 153 * ( ( month + 9 ) % 12 ) + 2 ) / 5 ) + day - 1;
	local dayOfEra = yearOfEra * 365 + math.floor( yearOfEra / 4 ) - math.floor( yearOfEra / 100 ) + dayOfYear;
	local days = era * 146097 + dayOfEra - 719468;
	return days * 86400 + tonumber( hour ) * 3600 + tonumber( minute ) * 60 + ( tonumber( second ) or 0 ) - offset;
end

local function IsRated( match )
	local snapshot = match.snapshot;
	if type( snapshot ) ~= "table" or not IsSet( match.isMultiplayer ) then
		return false;
	end
	local winner = snapshot.winnerTeam;
	return type( winner ) == "number" and winner >= 0 and IS_FORMAT[ match.format ] == true;
end

-- Name keys of the human players by team, and the sorted team IDs.
local function TeamsOf( match )
	local teams, teamIDs = {}, {};
	local players = match.snapshot.players;
	for _, player in ipairs( type( players ) == "table" and players or {} ) do
		local name = player.playerName;
		if player.isHuman ~= false and player.isHuman ~= 0 and type( name ) == "string" then
			local key = M.NameKey( name );
			if key ~= "" then
				local teamID = type( player.team ) == "number" and player.team or 0;
				if teams[ teamID ] == nil then
					teams[ teamID ] = {};
					table.insert( teamIDs, teamID );
				end
				table.insert( teams[ teamID ], key );
			end
		end
	end
	table.sort( teamIDs );
	return teams, teamIDs;
end

-- applyMatchToPool from elo.js. Returns false when the match does not have exactly two teams.
local function ApplyMatch( pool, teams, teamIDs, winner )
	if #teamIDs ~= 2 then
		return false;
	end

	local averages = {};
	for index, teamID in ipairs( teamIDs ) do
		local sum = 0;
		for _, key in ipairs( teams[ teamID ] ) do
			sum = sum + ( pool.ratings[ key ] or M.START );
		end
		averages[ index ] = sum / #teams[ teamID ];
	end

	local expected = 1 / ( 1 + 10 ^ ( ( averages[2] - averages[1] ) / 400 ) );
	local delta = M.K * ( ( winner == teamIDs[1] and 1 or 0 ) - expected );
	for index, teamID in ipairs( teamIDs ) do
		local teamDelta = index == 1 and delta or -delta;
		for _, key in ipairs( teams[ teamID ] ) do
			-- Math.round: halves round up.
			pool.ratings[ key ] = math.floor( ( pool.ratings[ key ] or M.START ) + teamDelta + 0.5 );
			pool.games[ key ] = ( pool.games[ key ] or 0 ) + 1;
		end
	end
	return true;
end

-- Rates the archive's matches in the order they were received.
-- Players maps the name key to { pool = { rating, rated games } }.
local function Compute( matches )
	local order = {};
	local latest = "";
	for index, match in ipairs( matches ) do
		if type( match ) == "table" then
			table.insert( order, { time = ParseTime( match.receivedAt ), index = index, match = match } );
			if type( match.receivedAt ) == "string" and string.sub( match.receivedAt, 1, 10 ) > latest then
				latest = string.sub( match.receivedAt, 1, 10 );
			end
		end
	end
	table.sort( order, function( a, b )
		if a.time ~= b.time then
			return a.time < b.time;
		end
		return a.index < b.index;
	end );

	local pools = {};
	for _, name in ipairs( POOLS ) do
		pools[ name ] = { ratings = {}, games = {} };
	end

	local rated = 0;
	for _, entry in ipairs( order ) do
		local match = entry.match;
		if IsRated( match ) then
			local teams, teamIDs = TeamsOf( match );
			local winner = match.snapshot.winnerTeam;
			if ApplyMatch( pools[ match.format ], teams, teamIDs, winner ) then
				rated = rated + 1;
			end
			ApplyMatch( pools.Overall, teams, teamIDs, winner );
		end
	end

	local players = {};
	for _, name in ipairs( POOLS ) do
		local pool = pools[ name ];
		for key, rating in pairs( pool.ratings ) do
			players[ key ] = players[ key ] or {};
			players[ key ][ name ] = { rating, pool.games[ key ] };
		end
	end
	return { Players = players, LatestMatch = latest, Matches = #matches, RatedMatches = rated };
end

-------------------------------------------------
-- Cache
-------------------------------------------------

local function OpenCache()
	local ok, userData = pcall( Modding.OpenUserData, CACHE_NAME, 1 );
	if ok then
		return userData;
	end
	return nil;
end

-- Name keys may hold any character; tabs and line breaks would break the cache lines.
local function Escape( text )
	return ( string.gsub( text, "[%%\t\r\n]", function( c ) return string.format( "%%%02X", string.byte( c ) ); end ) );
end

local function Unescape( text )
	return ( string.gsub( text, "%%(%x%x)", function( hex ) return string.char( tonumber( hex, 16 ) ); end ) );
end

-- One header line (latest match, rated matches, matches), then one line per player and pool.
local function Serialize( data )
	local lines = { data.LatestMatch .. "\t" .. data.RatedMatches .. "\t" .. data.Matches };
	for key, pools in pairs( data.Players ) do
		for pool, entry in pairs( pools ) do
			table.insert( lines, Escape( key ) .. "\t" .. pool .. "\t" .. entry[1] .. "\t" .. entry[2] );
		end
	end
	return table.concat( lines, "\n" );
end

local function Deserialize( text )
	local data = nil;
	for line in string.gmatch( text .. "\n", "([^\n]*)\n" ) do
		if data == nil then
			local latest, rated, matches = string.match( line, "^([^\t]*)\t(%d+)\t(%d+)$" );
			if latest == nil then
				return nil;
			end
			data = { Players = {}, LatestMatch = latest, RatedMatches = tonumber( rated ), Matches = tonumber( matches ) };
		else
			local key, pool, rating, games = string.match( line, "^([^\t]+)\t([^\t]+)\t(%-?%d+)\t(%d+)$" );
			if key ~= nil then
				key = Unescape( key );
				data.Players[ key ] = data.Players[ key ] or {};
				data.Players[ key ][ pool ] = { tonumber( rating ), tonumber( games ) };
			end
		end
	end
	return data;
end

-- Ratings from the last successful download, or nil.
function M.LoadCache()
	local cache = OpenCache();
	if cache == nil or cache.GetValue( "Format" ) ~= CACHE_FORMAT then
		return nil;
	end
	local text = cache.GetValue( "Ratings" );
	if type( text ) ~= "string" then
		return nil;
	end
	return Deserialize( text );
end

local function SaveCache( data )
	local cache = OpenCache();
	if cache ~= nil then
		cache.SetValue( "Format", CACHE_FORMAT );
		cache.SetValue( "Ratings", Serialize( data ) );
	end
end

-- Rates a downloaded archive (the /api/snapshots response) and saves the ratings in the cache.
-- Returns the ratings, or nil and the error message.
function M.Process( body )
	local ok, result = pcall( function()
		local archive = DecodeJson( body );
		if type( archive ) ~= "table" or type( archive.matches ) ~= "table" then
			error( "unexpected response", 0 );
		end
		return Compute( archive.matches );
	end );
	if not ok then
		return nil, tostring( result );
	end
	SaveCache( result );
	return result;
end
