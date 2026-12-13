-- Draft picks: a human player picks one of the civs the lobby drafter gave them (2 or 3, as the host
-- chose), or mirrors the civ their pair opponent picked. Each drafter pair has one player of each team
-- (see GetPairing), so with the default teams slot 5 can mirror slot 6 and the other way round. The
-- game option "Draft Picks Only" turns this on (it is off by default). The lobby offers only these civs in the player's civ
-- pulldown, blocks their ready check until their civ is allowed, and the host starts no countdown
-- before every pick is allowed.

SkirmDraft = SkirmDraft or {};
local M = SkirmDraft;

local DRAFT_PICKS_ONLY_OPTION = "GAMEOPTION_DRAFT_PICKS_ONLY";

-- Civilization of each name in the drafter's tier lists: SkirmCivTiers.CivTypes (SkirmCivTiers.lua).
local CIV_TYPES = SkirmCivTiers.CivTypes;

local g_WarnedNames = {};

local function Contains( list, value )
	for _, entry in ipairs( list ) do
		if entry == value then
			return true;
		end
	end
	return false;
end

local function CivName( civID )
	local civ = GameInfo.Civilizations[ civID ];
	return civ and Locale.ConvertTextKey( civ.ShortDescription ) or "?";
end

-- Drafter pairs: the n-th player of the first team against the n-th player of the second team, in slot
-- order, so every pair has one player per team, also after teams picked by hand.
-- Every slot of the map counts, in slot order, so with the default teams the pairs are always the slots
-- 1 & 2, 3 & 4... as the player list shows them, and a player's pair does not change when someone
-- joins, leaves or closes a slot. Open slots count in their default team. Closed and observer slots
-- only fill their default team's place: they decide no teams, so they turn no lobby into a free for
-- all. Returns the two lists of player IDs, or nil when the slots are not in exactly two teams (free
-- for all): then the pairs are the slots 1 & 2, 3 & 4 too.
-- A player who just took a slot is still in the slot's own team (Team 5 for slot 5) until their team
-- update arrives; they count in their default team, so they do not turn the lobby into a free for all
-- for a moment and take the other players' picks (and ready checks) away.
local function GetPairing()
	local slots, teams, teamIDs = {}, {}, {};
	for playerID = 0, GetMaxPlayersForCurrentMap() - 1 do
		local status = PreGame.GetSlotStatus( playerID );
		local teamID = GetDefaultSkirmishTeam( playerID );
		local bPlaceholder = true;
		if status == SlotStatus.SS_TAKEN or status == SlotStatus.SS_COMPUTER then
			local playerTeamID = PreGame.GetTeam( playerID );
			if playerTeamID ~= playerID then
				teamID = playerTeamID;
			end
			bPlaceholder = false;
		elseif status == SlotStatus.SS_OPEN then
			bPlaceholder = false;
		end

		table.insert( slots, { PlayerID = playerID, TeamID = teamID } );
		if not bPlaceholder and teams[ teamID ] == nil then
			teams[ teamID ] = {};
			table.insert( teamIDs, teamID );
		end
	end

	if #teamIDs ~= 2 then
		return nil;
	end

	for _, slot in ipairs( slots ) do
		if teams[ slot.TeamID ] ~= nil then
			table.insert( teams[ slot.TeamID ], slot.PlayerID );
		end
	end

	table.sort( teamIDs );
	return { teams[ teamIDs[1] ], teams[ teamIDs[2] ] };
end

-- Player IDs of a drafter pair; nil for the side of the smaller team when the teams differ in size.
function M.GetPairPlayers( pairIndex )
	local sides = GetPairing();
	if sides == nil then
		return pairIndex * 2, pairIndex * 2 + 1;
	end
	return sides[1][ pairIndex + 1 ], sides[2][ pairIndex + 1 ];
end

-- Drafter pair of a player: pairIndex, true when they get the pair's first civs, and the opponent's
-- player ID (nil when the other team is smaller). Nil when the player is in no pair.
function M.GetPairOf( playerID )
	local sides = GetPairing();
	if sides == nil then
		local bFirst = ( playerID % 2 == 0 );
		return math.floor( playerID / 2 ), bFirst, bFirst and playerID + 1 or playerID - 1;
	end

	for side, list in ipairs( sides ) do
		for index, id in ipairs( list ) do
			if id == playerID then
				return index - 1, side == 1, sides[ 3 - side ][ index ];
			end
		end
	end
	return nil;
end

-- Changes whenever the drafter shows other players in its pairs.
function M.GetPairingKey()
	local sides = GetPairing();
	if sides == nil then
		return "slots";
	end
	return table.concat( sides[1], "," ) .. "/" .. table.concat( sides[2], "," );
end

-- Picks apply in a new multiplayer game when the host chose the game option "Draft Picks Only".
function M.IsActive()
	return not PreGame.IsHotSeatGame()
		and not PreGame.GameStarted()
		and PreGame.GetLoadFileName() == ""
		and PreGame.GetGameOption( DRAFT_PICKS_ONLY_OPTION ) == 1;
end

-- What the player may pick: { Own = { civID, ... }, OpponentID = playerID or nil, Mirror = civID or nil }.
-- Nil when they pick freely: AI, observer, option off, in no pair, or no draft for their pair yet.
function M.GetPicks( playerID )
	if not M.IsActive() or PreGame.GetSlotStatus( playerID ) ~= SlotStatus.SS_TAKEN then
		return nil;
	end

	local pairIndex, bFirst, opponentID = M.GetPairOf( playerID );
	if pairIndex == nil then
		return nil;
	end

	local draft = nil;
	for _, pair in ipairs( GetSyncedTierDraftResults() or {} ) do
		if pair.pairIndex == pairIndex then
			draft = pair;
			break;
		end
	end
	if draft == nil then
		return nil;
	end

	-- A closed or observer slot in the pair is no opponent to mirror.
	if opponentID ~= nil then
		local opponentStatus = PreGame.GetSlotStatus( opponentID );
		if opponentStatus ~= SlotStatus.SS_TAKEN and opponentStatus ~= SlotStatus.SS_COMPUTER and opponentStatus ~= SlotStatus.SS_OPEN then
			opponentID = nil;
		end
	end

	local picks = { Own = {}, OpponentID = opponentID };
	for _, name in ipairs( bFirst and draft.player1Civs or draft.player2Civs ) do
		local civ = CIV_TYPES[ name ] and GameInfo.Civilizations[ CIV_TYPES[ name ] ];
		if civ == nil then
			if not g_WarnedNames[ name ] then
				g_WarnedNames[ name ] = true;
				print( "SkirmDraftPicks: no civilization for the drafter name " .. tostring( name ) .. "; its pair picks freely." );
			end
			return nil;
		end
		table.insert( picks.Own, civ.ID );
	end

	if opponentID ~= nil then
		local opponentStatus = PreGame.GetSlotStatus( opponentID );
		local opponentCiv = PreGame.GetCivilization( opponentID );
		if opponentCiv ~= -1 and ( opponentStatus == SlotStatus.SS_TAKEN or opponentStatus == SlotStatus.SS_COMPUTER ) then
			picks.Mirror = opponentCiv;
		end
	end

	return picks;
end

-- Pulldown entries: the own civs, then the mirror unless it is one of them.
function M.GetEntries( picks )
	local entries = {};
	for _, civID in ipairs( picks.Own ) do
		table.insert( entries, { CivID = civID } );
	end
	if picks.Mirror ~= nil and not Contains( picks.Own, picks.Mirror ) then
		table.insert( entries, { CivID = picks.Mirror, bMirror = true } );
	end
	return entries;
end

-- Changes whenever the pulldown has to offer other civs.
function M.GetKey( picks )
	if picks == nil then
		return "";
	end
	return table.concat( picks.Own, "," ) .. ":" .. tostring( picks.Mirror );
end

function M.IsAllowed( playerID, civID )
	local picks = M.GetPicks( playerID );
	return picks == nil or Contains( picks.Own, civID ) or civID == picks.Mirror;
end

function M.IsPickValid( playerID )
	return M.IsAllowed( playerID, PreGame.GetCivilization( playerID ) );
end

function M.AllPicksValid()
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if not M.IsPickValid( playerID ) then
			return false;
		end
	end
	return true;
end

-- "Draft civs: Rome, Sparta or Zulu. Mirror of P6: Carthage."
function M.Describe( picks )
	local names = {};
	for _, civID in ipairs( picks.Own ) do
		table.insert( names, CivName( civID ) );
	end
	local last = table.remove( names );
	local text = "Draft civs: " .. ( #names > 0 and ( table.concat( names, ", " ) .. " or " ) or "" ) .. last .. ".";
	if picks.OpponentID == nil then
		return text;
	end

	local opponent = "P" .. ( picks.OpponentID + 1 );
	if picks.Mirror == nil then
		return text .. " Or mirror " .. opponent .. " once they have picked a civ.";
	elseif not Contains( picks.Own, picks.Mirror ) then
		return text .. " Mirror of " .. opponent .. ": " .. CivName( picks.Mirror ) .. ".";
	end
	return text;
end

-- Lobby note when the local player cannot be ready with their civ. bWasReady: they were ready, and a
-- reroll, a team change or their opponent's new civ took away their pick.
function M.GetNotReadyText( playerID, bWasReady )
	local picks = M.GetPicks( playerID );
	local text = bWasReady and "Your civ is no longer a draft pick, so you are not ready anymore." or "Pick a draft civ before you ready up.";
	if picks ~= nil then
		text = text .. " " .. M.Describe( picks );
	end
	return text;
end
