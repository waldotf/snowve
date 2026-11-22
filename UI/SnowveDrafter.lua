-------------------------------------------------
-- Snowve civ drafter for the staging room. Included by UI/StagingRoom.lua, which calls
-- SnowveDraft_OnShow / _OnExit / _Refresh / _Layout / _UpdateLocalPlayer / _LocalCivPulldownBuilt;
-- PopulateCivPulldown lists _GetPicks first.
--
-- Mirrored: the seats are split into pairs, and both players of a pair pick from the same civs.
-- Civs are drawn by rating (the civs closest to a target rating, RATING_MARGIN more than needed,
-- shuffled; the default) or by tier (any civs of one tier), PICKS per pair, no civ in two pairs.
-- Tiers and ratings: UI/SnowveDraftCivs.lua, maintained by hand.
--
-- Pairs: with the players (humans and AIs) in exactly two teams, the n-th player of the lower team
-- and the n-th of the other, in slot order; otherwise slots 1 & 2, 3 & 4... counting only seats
-- (taken, AI or open slots, no observers or closed ones). There are as many pairs as half the seats,
-- rounded up (at least the bigger team), so joining players don't change the count; at most MAX_PAIRS.
--
-- Advisory: a human in a drafted pair finds the pair's civs at the top of their civ pulldown, in green
-- under their own heading (PopulateCivPulldown), the other civs below; nothing stops another pick.
--
-- Only the host drafts. It stores the settings and the draft in PreGame game options (no GameOptions
-- rows: integers under SNOWVEDRAFT_*) and broadcasts them with the game settings, so every player
-- reads the same draft, and a player who becomes host keeps it. The engine compares only as many
-- characters as the stored option name has (strncmp), so no name here is a prefix of another.
--  - New lobby (or after the options were reset): by rating, a random rating (a civ's) and tier,
--    DEFAULT_PICKS picks; the lobby's first draft.
--  - Any change of method, rating, tier or picks, the Random buttons and Reroll: a new draft of
--    every pair. More pairs (slots opened): the new pairs are drafted from the civs left, the others
--    keep theirs; fewer: the last pairs go.
--  - By tier with fewer civs in the tier than pairs * picks: no draft (the panel says why).
-- AIs, observers and players past MAX_PAIRS get no picks.
-- Off in hot seat, in loaded games, once the game has started, and with the game option
-- GAMEOPTION_SNOWVE_DRAFTER (Civ Drafter, on by default) off.
-------------------------------------------------
include( "SnowveDraftCivs" );

local OPTION_DRAFTER = "GAMEOPTION_SNOWVE_DRAFTER";
local OPTION_MODE = "SNOWVEDRAFT_MODE";		-- MODE_RATING or MODE_TIER; 0 until the host set up the lobby
local OPTION_RATING = "SNOWVEDRAFT_RATING";	-- target rating * 100
local OPTION_TIER = "SNOWVEDRAFT_TIER";		-- position in TIERS
local OPTION_PICKS = "SNOWVEDRAFT_PICKS";	-- civs per pair
-- Pair p's c-th civ: SNOWVEDRAFT_PppCcc = its position in SnowveDraftCivs, 0 for none.
local PAIR_OPTION_FORMAT = "SNOWVEDRAFT_P%02dC%02d";

local MODE_RATING = 1;
local MODE_TIER = 2;
local TIERS = { "S", "A", "B", "C", "D" };
local DEFAULT_PICKS = 3;
local MAX_PICKS = 10;
-- Random civ mirrors, written by the host at launch: SNOWVEMIRROR_Pnn (nn = a player ID) = the ID + 1 of the player whose
-- civ and leader player nn gets in the game, 0 for none. Not a prefix of another option's name.
local MIRROR_OPTION_FORMAT = "SNOWVEMIRROR_P%02d";
local MAX_PAIRS = 11;			-- half of GameDefines.MAX_MAJOR_CIVS
local RATING_MARGIN = 4;		-- the rating pool has this many civs more than it needs

local PANEL_WIDTH = 340;
local PANEL_GAP = 30;			-- between the panel and the lobby
local PANEL_MIN_WIDTH = 314;	-- SnowveDraftBody (284) and a 15px frame each side
local PANEL_MIN_GAP = 6;		-- clear of the lobby's side treatment
local PANEL_MARGIN = 40;		-- left of the panel, when the screen has room
local PANEL_TOP = 44;
local PANEL_BOTTOM = 96;		-- the lobby's grid runs on below the screen
local SCROLL_TOP = 256;

local g_Civs = nil;				-- [position in SnowveDraftCivs] = { Index, ID, Tier, Rating (* 100), Name, TextKey, PortraitIndex, IconAtlas }
local g_RatingMin, g_RatingMax = 0, 0;
local g_bHostLobbySetUp = false;	-- this lobby's draft is set up (host) or was received (player)
local g_bSyncing = false;			-- the panel's controls are being set from the options
local g_DisplayKey = nil;
local g_LocalPulldownKey = nil;
local g_PairIM = nil;

-------------------------------------------------
-- Options
-------------------------------------------------
local function GetOption( key )
	local ok, value = pcall( PreGame.GetGameOption, key );
	value = ok and tonumber( value ) or nil;
	if( value == nil or value < 0 ) then
		return 0;
	end
	return value;
end

-- Writes only a changed value, so a refresh after the broadcast writes nothing. True when it changed.
local function SetOption( key, value )
	if( GetOption( key ) == value ) then
		return false;
	end
	PreGame.SetGameOption( key, value );
	return true;
end

local function PairOption( pairIndex, pick )
	return string.format( PAIR_OPTION_FORMAT, pairIndex, pick );
end

local function IsDrafterOption()
	-- Falls back to the GameOptions row's Default (on) while unset.
	return PreGame.GetGameOption( OPTION_DRAFTER ) ~= 0;
end

function SnowveDraft_IsActive()
	return not PreGame.IsHotSeatGame()
		and not PreGame.GameStarted()
		and PreGame.GetLoadFileName() == ""
		and IsDrafterOption();
end

local function CanEdit()
	return Matchmaking.IsHost() and CanEditGameOptions() and SnowveDraft_IsActive();
end

-------------------------------------------------
-- Civs
-------------------------------------------------
local function GetCivs()
	if( g_Civs == nil ) then
		g_Civs = {};
		g_RatingMin, g_RatingMax = nil, nil;
		for index, entry in ipairs( SnowveDraftCivs ) do
			local civ = GameInfo.Civilizations[ entry.Type ];
			if( civ ~= nil ) then
				local rating = math.floor( entry.Rating * 100 + 0.5 );	-- whole numbers: the options store integers
				g_Civs[ index ] = { Index = index, ID = civ.ID, Tier = entry.Tier, Rating = rating,
					Name = Locale.ConvertTextKey( civ.ShortDescription ), TextKey = civ.ShortDescription, PortraitIndex = civ.PortraitIndex, IconAtlas = civ.IconAtlas };
				g_RatingMin = math.min( g_RatingMin or rating, rating );
				g_RatingMax = math.max( g_RatingMax or rating, rating );
			else
				print( "SnowveDrafter: no civilization " .. tostring( entry.Type ) .. "; it is left out of the draft." );
			end
		end
		g_RatingMin, g_RatingMax = g_RatingMin or 0, g_RatingMax or 0;
	end
	return g_Civs;
end

local function TierSize( tier )
	local count = 0;
	for _, civ in pairs( GetCivs() ) do
		if( civ.Tier == TIERS[ tier ] ) then
			count = count + 1;
		end
	end
	return count;
end

local function FormatRating( rating )
	return string.format( "%.2f", rating / 100 );
end

-- A civ's rating, other than `except`, so the lobby's rating sits on a meaningful value.
local function RandomRating( except )
	local seen, ratings = {}, {};
	for _, civ in pairs( GetCivs() ) do
		if( civ.Rating ~= except and not seen[ civ.Rating ] ) then
			seen[ civ.Rating ] = true;
			table.insert( ratings, civ.Rating );
		end
	end
	if( #ratings == 0 ) then
		return except or 0;
	end
	return ratings[ math.random( #ratings ) ];
end

local function RandomTier( except )
	local tiers = {};
	for tier = 1, #TIERS do
		if( tier ~= except ) then
			table.insert( tiers, tier );
		end
	end
	return tiers[ math.random( #tiers ) ];
end

local function ReadSettings()
	GetCivs();
	local settings = {
		Mode = ( GetOption( OPTION_MODE ) == MODE_TIER ) and MODE_TIER or MODE_RATING,
		Rating = GetOption( OPTION_RATING ),
		Tier = GetOption( OPTION_TIER ),
		Picks = GetOption( OPTION_PICKS ),
	};
	if( settings.Rating < g_RatingMin or settings.Rating > g_RatingMax ) then
		settings.Rating = math.floor( ( g_RatingMin + g_RatingMax ) / 2 );
	end
	if( settings.Tier < 1 or settings.Tier > #TIERS ) then
		settings.Tier = 1;
	end
	if( settings.Picks < 1 or settings.Picks > MAX_PICKS ) then
		settings.Picks = DEFAULT_PICKS;
	end
	return settings;
end

-------------------------------------------------
-- Pairs
-------------------------------------------------
local function IsSeat( playerID, maxPlayers )
	local status = PreGame.GetSlotStatus( playerID );
	if( status == SlotStatus.SS_TAKEN or status == SlotStatus.SS_COMPUTER ) then
		return true;
	end
	return status == SlotStatus.SS_OPEN and playerID < maxPlayers;
end

-- { Pairs = { [k] = { First = playerID or nil, Second = playerID or nil } }, ByPlayer = { [playerID] = k } }
local function GetPairing()
	local seats, teams, teamIDs = {}, {}, {};
	local maxPlayers = GetMaxPlayersForCurrentMap();
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if( IsSeat( playerID, maxPlayers ) ) then
			table.insert( seats, playerID );
			if( PreGame.GetSlotStatus( playerID ) ~= SlotStatus.SS_OPEN ) then
				local teamID = PreGame.GetTeam( playerID );
				if( teams[ teamID ] == nil ) then
					teams[ teamID ] = {};
					table.insert( teamIDs, teamID );
				end
				table.insert( teams[ teamID ], playerID );
			end
		end
	end

	local pairing = { Pairs = {}, ByPlayer = {} };
	local count = math.ceil( #seats / 2 );
	local first, second;
	if( #teamIDs == 2 ) then
		table.sort( teamIDs );
		first, second = teams[ teamIDs[1] ], teams[ teamIDs[2] ];
		count = math.max( count, #first, #second );
	else
		first, second = {}, {};
		for index, playerID in ipairs( seats ) do
			table.insert( ( index % 2 == 1 ) and first or second, playerID );
		end
	end

	for k = 1, math.min( count, MAX_PAIRS ) do
		local pair = { First = first[ k ], Second = second[ k ] };
		pairing.Pairs[ k ] = pair;
		if( pair.First ~= nil ) then
			pairing.ByPlayer[ pair.First ] = k;
		end
		if( pair.Second ~= nil ) then
			pairing.ByPlayer[ pair.Second ] = k;
		end
	end
	return pairing;
end

-- Positions in SnowveDraftCivs of a pair's stored civs, or nil when it has no draft for this number of picks.
local function ReadPair( pairIndex, picks )
	local civs = GetCivs();
	local list = {};
	for pick = 1, MAX_PICKS do
		local value = GetOption( PairOption( pairIndex, pick ) );
		if( pick <= picks ) then
			if( civs[ value ] == nil ) then
				return nil;
			end
			table.insert( list, value );
		elseif( value ~= 0 ) then
			return nil;
		end
	end
	return list;
end

-- Host: stores a pair's civs (nil clears them). True when an option changed.
local function WritePair( pairIndex, list )
	local bChanged = false;
	for pick = 1, MAX_PICKS do
		bChanged = SetOption( PairOption( pairIndex, pick ), list and list[ pick ] or 0 ) or bChanged;
	end
	return bChanged;
end

-- The draft cannot be made: by tier, with fewer civs in the tier than it needs. Nil when it can.
local function GetDraftError( settings, pairCount )
	if( settings.Mode == MODE_TIER and pairCount * settings.Picks > TierSize( settings.Tier ) ) then
		return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_TIER_TOO_SMALL", TIERS[ settings.Tier ], TierSize( settings.Tier ), pairCount * settings.Picks );
	end
	return nil;
end

-------------------------------------------------
-- Drawing (host only)
-------------------------------------------------
local g_bSeeded = false;

local function Random( n )
	if( not g_bSeeded ) then
		g_bSeeded = true;
		pcall( function() math.randomseed( os.time() ); end );
		math.random(); math.random();
	end
	return math.random( n );
end

local function Shuffle( list )
	for i = #list, 2, -1 do
		local j = Random( i );
		list[ i ], list[ j ] = list[ j ], list[ i ];
	end
	return list;
end

-- `count` civs (positions in SnowveDraftCivs) none of which is in `used`, or nil when too few are left.
-- By rating: shuffled from the count + RATING_MARGIN civs closest to the target (ties: the one listed
-- first in SnowveDraftCivs); by tier: from all of the tier's.
local function Draw( settings, count, used )
	local pool = {};
	for index = 1, #SnowveDraftCivs do
		local civ = GetCivs()[ index ];
		if( civ ~= nil and not used[ index ] and ( settings.Mode ~= MODE_TIER or civ.Tier == TIERS[ settings.Tier ] ) ) then
			table.insert( pool, civ );
		end
	end
	if( #pool < count ) then
		return nil;
	end

	if( settings.Mode == MODE_RATING ) then
		table.sort( pool, function( a, b )
			local distanceA, distanceB = math.abs( a.Rating - settings.Rating ), math.abs( b.Rating - settings.Rating );
			if( distanceA ~= distanceB ) then
				return distanceA < distanceB;
			end
			return a.Index < b.Index;
		end );
		for i = #pool, count + RATING_MARGIN + 1, -1 do
			table.remove( pool, i );
		end
	end

	Shuffle( pool );
	local drawn = {};
	for i = 1, count do
		drawn[ i ] = pool[ i ].Index;
	end
	return drawn;
end

-- Host: every pair of the lobby gets a draft. Pairs with one keep it; when none has one, all are
-- drawn at once (one pool for pairs * picks civs), otherwise each new pair from the
-- civs left. Pairs past the count are cleared. True when an option changed.
local function EnsureHostDraft()
	local settings = ReadSettings();
	local pairCount = #GetPairing().Pairs;
	local drafts, used = {}, {};
	local missing = 0;

	if( GetDraftError( settings, pairCount ) == nil ) then
		for k = 1, pairCount do
			local list = ReadPair( k, settings.Picks );
			if( list ~= nil ) then
				for _, index in ipairs( list ) do
					if( used[ index ] ) then
						list = nil;	-- shares a civ with a pair above it
						break;
					end
				end
			end
			if( list ~= nil ) then
				drafts[ k ] = list;
				for _, index in ipairs( list ) do
					used[ index ] = true;
				end
			else
				missing = missing + 1;
			end
		end

		if( missing > 0 and missing == pairCount ) then
			local drawn = Draw( settings, pairCount * settings.Picks, {} ) or {};
			for k = 1, pairCount do
				local list = {};
				for pick = 1, settings.Picks do
					list[ pick ] = drawn[ ( k - 1 ) * settings.Picks + pick ];
				end
				drafts[ k ] = ( #list == settings.Picks ) and list or nil;
			end
		elseif( missing > 0 ) then
			for k = 1, pairCount do
				if( drafts[ k ] == nil ) then
					drafts[ k ] = Draw( settings, settings.Picks, used );
					for _, index in ipairs( drafts[ k ] or {} ) do
						used[ index ] = true;
					end
				end
			end
		end
	end

	local bChanged = false;
	for k = 1, MAX_PAIRS do
		bChanged = WritePair( k, drafts[ k ] ) or bChanged;
	end
	return bChanged;
end

local function ClearHostDraft()
	for k = 1, MAX_PAIRS do
		WritePair( k, nil );
	end
end

-- Host, new lobby: no draft, by rating, a random rating and tier, DEFAULT_PICKS picks.
local function SetUpHostLobby()
	ClearHostDraft();
	SetOption( OPTION_MODE, MODE_RATING );
	SetOption( OPTION_RATING, RandomRating( nil ) );
	SetOption( OPTION_TIER, RandomTier( nil ) );
	SetOption( OPTION_PICKS, DEFAULT_PICKS );
end

-- Host: after a setting changed, or Reroll: a new draft for every pair, sent to everyone.
local function RedraftAndSend()
	ClearHostDraft();
	EnsureHostDraft();
	SendGameOptionChanged();
	g_DisplayKey = nil;
	UpdateDisplay();
end

local function HostSet( key, value )
	if( CanEdit() and SetOption( key, value ) ) then
		RedraftAndSend();
	end
end

-------------------------------------------------
-- Random civ mirrors
-------------------------------------------------
local function IsRandomCiv( playerID )
	local status = PreGame.GetSlotStatus( playerID );
	return ( status == SlotStatus.SS_TAKEN or status == SlotStatus.SS_COMPUTER ) and PreGame.GetCivilization( playerID ) == -1;
end

-- The host, just before it launches (LaunchGame in UI/StagingRoom.lua): for each pair (GetPairing) whose two players
-- both left their civ on Random, the second player's SNOWVEMIRROR_Pnn = the first player's ID + 1; 0 for everyone
-- else. The launch info carries the game options to every client, and CvGame::InitPlayers gives the second player
-- the civ and leader the game rolled for the first. With or without the drafter; not for loaded games.
function SnowveDraft_WriteRandomMirrors()
	if( PreGame.GetLoadFileName() ~= "" or PreGame.GameStarted() ) then
		return;
	end
	local mirrorOf = {};
	for _, pair in ipairs( GetPairing().Pairs ) do
		if( pair.First ~= nil and pair.Second ~= nil and IsRandomCiv( pair.First ) and IsRandomCiv( pair.Second ) ) then
			mirrorOf[ pair.Second ] = pair.First + 1;
		end
	end
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		SetOption( string.format( MIRROR_OPTION_FORMAT, playerID ), mirrorOf[ playerID ] or 0 );
	end
end

-------------------------------------------------
-- Picks
-------------------------------------------------
-- Civilization IDs the player may pick, or nil when they pick freely.
function SnowveDraft_GetPicks( playerID )
	if( playerID == nil or playerID < 0 or not SnowveDraft_IsActive() or PreGame.GetSlotStatus( playerID ) ~= SlotStatus.SS_TAKEN ) then
		return nil;
	end
	local pairIndex = GetPairing().ByPlayer[ playerID ];
	if( pairIndex == nil ) then
		return nil;
	end
	local list = ReadPair( pairIndex, ReadSettings().Picks );
	if( list == nil ) then
		return nil;
	end
	local ids = {};
	for _, index in ipairs( list ) do
		table.insert( ids, GetCivs()[ index ].ID );
	end
	return ids;
end

-- "Rome, Zulus, Inca"
local function PicksText( picks )
	local names = {};
	for _, id in ipairs( picks or {} ) do
		local civ = GameInfo.Civilizations[ id ];
		table.insert( names, civ and Locale.ConvertTextKey( civ.ShortDescription ) or "?" );
	end
	return table.concat( names, ", " );
end

-- BuildSlots filled the local civ pulldown with every civ.
function SnowveDraft_LocalCivPulldownBuilt()
	g_LocalPulldownKey = "";
end

-- The local player's civ pulldown lists their picks first; its tooltip names them. Called by UpdateLocalPlayer.
function SnowveDraft_UpdateLocalPlayer()
	local playerID = Matchmaking.GetLocalID();
	local picks = SnowveDraft_GetPicks( playerID );
	local key = picks and table.concat( picks, "," ) or "";
	if( key ~= g_LocalPulldownKey ) then
		g_LocalPulldownKey = key;
		PopulateCivPulldown( Controls.CivPulldown, 0, picks );
	end

	if( picks == nil ) then
		Controls.CivPulldown:GetButton():SetToolTipString( "" );
		return;
	end
	Controls.CivPulldown:GetButton():SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_YOUR_PICKS", PicksText( picks ) ) );
end

-------------------------------------------------
-- Panel
-------------------------------------------------
local function SetPullDownText( pullDown, text )
	pullDown:GetButton():SetText( text );
end

local function OnModeSelected( mode )
	HostSet( OPTION_MODE, mode );
end

local function OnTierSelected( tier )
	HostSet( OPTION_TIER, tier );
end

local function OnPicksSelected( picks )
	HostSet( OPTION_PICKS, picks );
end

local function SliderToRating( fValue )
	return math.floor( g_RatingMin + ( g_RatingMax - g_RatingMin ) * fValue + 0.5 );
end

local function OnRatingSlider( fValue )
	if( g_bSyncing ) then
		return;
	end
	local rating = SliderToRating( fValue );
	Controls.SnowveDraftRatingValue:SetText( FormatRating( rating ) );
	-- Applied once the host lets go of the slider, like the lobby's city state slider.
	if( not Controls.SnowveDraftRatingSlider:IsTrackingLeftMouseButton() ) then
		HostSet( OPTION_RATING, rating );
	end
end

local function OnRandomRating()
	HostSet( OPTION_RATING, RandomRating( ReadSettings().Rating ) );
end

local function OnRandomTier()
	HostSet( OPTION_TIER, RandomTier( ReadSettings().Tier ) );
end

local function OnReroll()
	if( CanEdit() ) then
		RedraftAndSend();
	end
end

local function AddEntry( pullDown, text, toolTip, value )
	local controlTable = {};
	pullDown:BuildEntry( "InstanceOne", controlTable );
	controlTable.Button:SetText( text );
	controlTable.Button:SetToolTipString( toolTip or "" );
	controlTable.Button:SetVoids( value, 0 );
end

local function PopulatePullDowns()
	local pullDown = Controls.SnowveDraftModePull;
	pullDown:ClearEntries();
	AddEntry( pullDown, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_BY_RATING" ), Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_BY_RATING_TT" ), MODE_RATING );
	AddEntry( pullDown, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_BY_TIER" ), Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_BY_TIER_TT" ), MODE_TIER );
	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnModeSelected );

	pullDown = Controls.SnowveDraftTierPull;
	pullDown:ClearEntries();
	for tier = 1, #TIERS do
		AddEntry( pullDown, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_TIER_ENTRY", TIERS[ tier ], TierSize( tier ) ), nil, tier );
	end
	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnTierSelected );

	pullDown = Controls.SnowveDraftPicksPull;
	pullDown:ClearEntries();
	for picks = 1, MAX_PICKS do
		AddEntry( pullDown, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_PICKS_ENTRY", picks ), nil, picks );
	end
	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnPicksSelected );
end

Controls.SnowveDraftRatingSlider:RegisterSliderCallback( OnRatingSlider );
Controls.SnowveDraftRatingRandom:RegisterCallback( Mouse.eLClick, OnRandomRating );
Controls.SnowveDraftTierRandom:RegisterCallback( Mouse.eLClick, OnRandomTier );
Controls.SnowveDraftReroll:RegisterCallback( Mouse.eLClick, OnReroll );

-- Names of the lobby's players, for the pair headers.
local function SeatName( playerID, names )
	if( playerID == nil ) then
		return Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_NOBODY" );
	end
	if( PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN and names[ playerID ] ~= nil and names[ playerID ] ~= "" ) then
		return names[ playerID ];
	end
	return Locale.ConvertTextKey( GetSlotTypeString( playerID ) );
end

local function RenderSettings( settings )
	local bEdit = CanEdit();
	g_bSyncing = true;

	SetPullDownText( Controls.SnowveDraftModePull, Locale.ConvertTextKey( ( settings.Mode == MODE_TIER ) and "TXT_KEY_SNOWVE_DRAFT_BY_TIER" or "TXT_KEY_SNOWVE_DRAFT_BY_RATING" ) );
	Controls.SnowveDraftModePull:SetDisabled( not bEdit );

	Controls.SnowveDraftTierRow:SetHide( settings.Mode ~= MODE_TIER );
	SetPullDownText( Controls.SnowveDraftTierPull, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_TIER_ENTRY", TIERS[ settings.Tier ], TierSize( settings.Tier ) ) );
	Controls.SnowveDraftTierPull:SetDisabled( not bEdit );
	Controls.SnowveDraftTierRandom:SetHide( not bEdit );

	Controls.SnowveDraftRatingRow:SetHide( settings.Mode ~= MODE_RATING );
	if( not Controls.SnowveDraftRatingSlider:IsTrackingLeftMouseButton() ) then
		Controls.SnowveDraftRatingValue:SetText( FormatRating( settings.Rating ) );
		if( g_RatingMax > g_RatingMin ) then
			Controls.SnowveDraftRatingSlider:SetValue( ( settings.Rating - g_RatingMin ) / ( g_RatingMax - g_RatingMin ) );
		end
	end
	Controls.SnowveDraftRatingSlider:SetDisabled( not bEdit );
	Controls.SnowveDraftRatingRandom:SetHide( not bEdit );
	local pairCount = #GetPairing().Pairs;
	Controls.SnowveDraftRatingValue:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_RATING_TT",
		math.min( #SnowveDraftCivs, math.max( pairCount, 1 ) * settings.Picks + RATING_MARGIN ) ) );

	SetPullDownText( Controls.SnowveDraftPicksPull, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_PICKS_ENTRY", settings.Picks ) );
	Controls.SnowveDraftPicksPull:SetDisabled( not bEdit );
	Controls.SnowveDraftReroll:SetHide( not bEdit );

	g_bSyncing = false;
end

local function RenderPairs( settings )
	local pairing = GetPairing();
	local error = GetDraftError( settings, #pairing.Pairs );
	local localPair = pairing.ByPlayer[ Matchmaking.GetLocalID() ];
	local names = {};
	for _, info in ipairs( Matchmaking.GetPlayerList() or {} ) do
		names[ info.playerID ] = info.playerName;
	end

	-- What the list shows; nothing is redrawn while it stays the same.
	local rows, keyParts = {}, { tostring( error ), tostring( localPair ), settings.Mode };
	for k, pair in ipairs( pairing.Pairs ) do
		local row = { Index = k, First = SeatName( pair.First, names ), Second = SeatName( pair.Second, names ), Civs = ReadPair( k, settings.Picks ) };
		table.insert( rows, row );
		table.insert( keyParts, row.First .. "&" .. row.Second .. "=" .. ( row.Civs and table.concat( row.Civs, "," ) or "-" ) );
	end
	local key = table.concat( keyParts, "|" );
	if( key == g_DisplayKey ) then
		return;
	end
	g_DisplayKey = key;

	local bWaiting = false;
	g_PairIM:ResetInstances();
	for _, row in ipairs( rows ) do
		local instance = g_PairIM:GetInstance();
		local header = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_PAIR", row.Index, row.First, row.Second );
		if( row.Index == localPair ) then
			header = "[COLOR_POSITIVE_TEXT]" .. header .. "[ENDCOLOR]";
		end
		instance.Header:SetText( header );

		-- One line per civ: its icon, then its name; tier and rating on hover; a click opens the civ in the
		-- Civilopedia (indexed there by ShortDescription). An instance is reused
		-- with the civ rows it had, so each keeps its own manager.
		instance.CivIM = instance.CivIM or InstanceManager:new( "SnowveDraftCiv", "Root", instance.CivStack );
		instance.CivIM:ResetInstances();
		for _, index in ipairs( row.Civs or {} ) do
			local civ = GetCivs()[ index ];
			local civRow = instance.CivIM:GetInstance();
			IconHookup( civ.PortraitIndex, 32, civ.IconAtlas, civRow.Icon );
			civRow.Name:SetText( civ.Name );
			local toolTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_DRAFT_CIV_TT", civ.Name, civ.Tier, FormatRating( civ.Rating ) );
			civRow.Root:SetToolTipString( toolTip );
			local textKey = civ.TextKey;
			civRow.Root:RegisterCallback( Mouse.eLClick, function() OpenCivilopedia( textKey ); end );
		end
		if( row.Civs == nil ) then
			bWaiting = bWaiting or error == nil;
		end
		instance.CivStack:CalculateSize();
		instance.Root:CalculateSize();
	end

	-- Above the pairs, only when there is something to say.
	Controls.SnowveDraftStatus:SetHide( error == nil and not bWaiting );
	if( error ~= nil ) then
		Controls.SnowveDraftStatus:SetText( "[COLOR_WARNING_TEXT]" .. error .. "[ENDCOLOR]" );
	elseif( bWaiting ) then
		Controls.SnowveDraftStatus:LocalizeAndSetText( "TXT_KEY_SNOWVE_DRAFT_WAITING" );
	end

	Controls.SnowveDraftStack:CalculateSize();
	Controls.SnowveDraftStack:ReprocessAnchoring();
	Controls.SnowveDraftScroll:CalculateInternalSize();
end

-------------------------------------------------
-- Staging room hooks
-------------------------------------------------
function SnowveDraft_OnShow()
	g_Civs = nil;	-- the active DLC can change the civs
	if( g_PairIM == nil ) then
		g_PairIM = InstanceManager:new( "SnowveDraftPair", "Root", Controls.SnowveDraftStack );
	end
	PopulatePullDowns();
	g_DisplayKey = nil;
	SnowveDraft_Layout();
end

-- Leaving the lobby: the next one the host opens gets a new draft.
function SnowveDraft_OnExit()
	g_bHostLobbySetUp = false;
	g_DisplayKey = nil;
end

-- Start of UpdateDisplay: the host drafts what is missing and sends it; everyone redraws the panel, and
-- the local civ pulldown follows (SnowveDraft_UpdateLocalPlayer, from RefreshPlayerList).
function SnowveDraft_Refresh()
	if( not SnowveDraft_IsActive() ) then
		if( not Controls.SnowveDraftPanel:IsHidden() ) then
			Controls.SnowveDraftPanel:SetHide( true );
			SnowveDraft_Layout();	-- the lobby back in the middle
		end
		g_DisplayKey = nil;
		return;
	end

	if( Matchmaking.IsHost() ) then
		local bChanged = false;
		if( not g_bHostLobbySetUp or GetOption( OPTION_MODE ) == 0 ) then
			SetUpHostLobby();
			bChanged = true;
		end
		g_bHostLobbySetUp = true;
		bChanged = EnsureHostDraft() or bChanged;
		if( bChanged ) then
			SendGameOptionChanged();
		end
	else
		-- The draft belongs to this lobby: a player who becomes host when the host leaves keeps it.
		g_bHostLobbySetUp = true;
	end

	if( Controls.SnowveDraftPanel:IsHidden() ) then
		Controls.SnowveDraftPanel:SetHide( false );
		SnowveDraft_Layout();	-- moves the lobby over if the screen needs it
	end
	local settings = ReadSettings();
	RenderSettings( settings );
	RenderPairs( settings );
end

-- Left of the lobby, as tall as it, sized for any screen 1280px wide and up. The lobby (MainGrid, 960 wide) stays in
-- the middle while that leaves PANEL_MARGIN left of the panel (1780px wide and up). On a narrower screen the lobby
-- moves right just enough to keep that margin, but never past centering the panel and lobby together (which takes
-- over below 1410px); under 1330px the gap and then the panel's width shrink until both fill the screen at 1280
-- (1280x720, 1280x800, 1280x1024).
-- Narrower than that (1024, 1152) the panel can't fit beside a 960px lobby: the lobby goes flush right and the panel,
-- at its narrowest, flush left over the lobby's left edge. While the panel is hidden the lobby is centered as the base
-- game has it.
function SnowveDraft_Layout()
	local screenX = UIManager:GetScreenSizeVal();
	local mainWidth, mainHeight = Controls.MainGrid:GetSizeVal();
	local space = math.max( screenX - mainWidth, 0 );	-- beside the lobby, both sides together

	local width = math.max( math.min( PANEL_WIDTH, space - PANEL_MIN_GAP ), PANEL_MIN_WIDTH );
	local gap = math.min( PANEL_GAP, space - width );	-- negative: the panel overlaps the lobby
	local mainShift = 0;	-- MainGrid is anchored C: positive moves it right
	if( not Controls.SnowveDraftPanel:IsHidden() ) then
		-- Just enough to keep PANEL_MARGIN left of the panel, but no further than centering the two together.
		local centeredMargin = math.max( ( space - width - gap ) / 2, 0 );
		local toCenter = centeredMargin + width + gap - space / 2;
		local toMargin = PANEL_MARGIN + width + gap - space / 2;
		mainShift = math.floor( math.max( math.min( toCenter, toMargin ), 0 ) );
	end
	Controls.MainGrid:SetOffsetX( mainShift );

	local height = math.max( mainHeight - PANEL_TOP - PANEL_BOTTOM, SCROLL_TOP + 120 );
	Controls.SnowveDraftPanel:SetOffsetVal( -( width + gap ), PANEL_TOP );
	Controls.SnowveDraftPanel:SetSizeVal( width, height );
	Controls.SnowveDraftGrid:SetSizeVal( width, height );
	Controls.SnowveDraftBody:SetSizeY( height );
	Controls.SnowveDraftGrid:ReprocessAnchoring();
	local scrollHeight = height - SCROLL_TOP - 32;	-- clear of the frame's bottom edge
	Controls.SnowveDraftScroll:SetSizeY( scrollHeight );
	Controls.SnowveDraftScrollBar:SetSizeY( scrollHeight - 36 );
	Controls.SnowveDraftScroll:CalculateInternalSize();
	Controls.SnowveDraftScroll:ReprocessAnchoring();
end
