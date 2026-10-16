-- map reveal options 
-- Author: Ashwin
-- Date: 11/15/24

include("snowveutilities.lua")

local bRevealWonders = Game.IsOption("GAMEOPTION_REVEAL_WONDERS")
local bRevealSides = Game.IsOption("GAMEOPTION_REVEAL_SIDES")
local bLuxuryCount = Game.IsOption("GAMEOPTION_LUXURY_COUNT")
local bPantheonCount = Game.IsOption("GAMEOPTION_PANTHEON_COUNT")
local bStratCount = Game.IsOption("GAMEOPTION_STRAT_COUNT")
worldWonders = {7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22, 23, 24}
luxIDs = {13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 53, 56, 57,}
luxCount = {}
campIDs = {9, 19, 20, 33, 40}
campCount = 0
harvestIDs = {6, 55}
harvestCount = 0
-- Stone Circles: every resource a quarry can be built on
quarryIDs = {}
for row in GameInfo.Improvement_ResourceTypes{ImprovementType = "IMPROVEMENT_QUARRY"} do
	local resource = GameInfo.Resources[row.ResourceType]
	if resource ~= nil then
		table.insert(quarryIDs, resource.ID)
	end
end
quarryCount = 0

horseCount = 0
ironCount = 0

function MapReveals()
	-- Reveals and notifications only happen at the start of the game, but the counts are
	-- taken on every load too, since UI/SnowveMapInfo.lua shows them for the whole game.
	local bEarly = Game.GetGameTurn() < 10
	local bCount = bLuxuryCount or bPantheonCount or bStratCount
	if not (bEarly or bCount) then
		return
	end
	iMaxX = Map.GetWidth()
	iMaxY = Map.GetHeight()
	iTeam1 = Players[0]:GetTeam()
	iTeam2 = Players[1]:GetTeam()
	local pPlot
	for x = 0, iMaxX-1 do
		for y = 0, iMaxY-1 do
			pPlot = Map.GetPlot(x, y)
			if pPlot then
				if bEarly then
					if bRevealSides then
						revealPlot(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
					elseif bRevealWonders then
						revealWonder(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
					end
				end
				if bCount then
					local resourceID = pPlot:GetResourceType(-1)
					if bLuxuryCount then
						countLuxury(resourceID)
					end
					if bPantheonCount then
						countPantheon(resourceID)
					end
					if bStratCount and not (pPlot:GetTerrainType() == TerrainTypes.TERRAIN_SNOW) then
						countHorse(resourceID)
						countIron(resourceID)
					end
				end
			end
		end
	end
	if bEarly then
		if bLuxuryCount then
			luxuryNotification()
		end
	end
end

function revealPlot(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
	-- need a way to account for whether we have a diagonal split. Right now, only the Tongue option gives this diagonal split.
	if( Map.GetCustomOption(1) == 3 ) then
		if (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) < ( iMaxX + math.ceil(iMaxY / 2) ) / 2 ) then
			pPlot:SetRevealed(iTeam1, true)
		elseif (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) > ( iMaxX + math.ceil(iMaxY / 2 )) / 2 - 1) then
			pPlot:SetRevealed(iTeam2, true)
		end
	else
		if (pPlot:GetX() < ( iMaxX / 2 )) then 
			pPlot:SetRevealed(iTeam1, true)
		elseif (pPlot:GetX() > ( iMaxX / 2 - 1 )) then
			pPlot:SetRevealed(iTeam2, true)
		end
	end
end

function revealWonder(pPlot, iTeam1, iTeam2, iMaxX)
	local featureID = pPlot:GetFeatureType()
	if array_has_value(worldWonders, featureID) then
		revealPlot(pPlot, iTeam1, iTeam2, iMaxX)
	end
end

function countLuxury(resourceID)
	if array_has_value(luxIDs, resourceID) then
		if luxCount[resourceID] == nil then
			luxCount[resourceID] = 0
		end
		luxCount[resourceID] = luxCount[resourceID] + 1
	end
end

-- Per resource too, so UI/SnowveMapInfo.lua can list which resources make up each count
pantheonResCount = {}

function countPantheon(resourceID)
	if array_has_value(campIDs, resourceID) then
		campCount = campCount + 1
		pantheonResCount[resourceID] = (pantheonResCount[resourceID] or 0) + 1
	end
	if array_has_value(harvestIDs, resourceID) then
		harvestCount = harvestCount + 1
		pantheonResCount[resourceID] = (pantheonResCount[resourceID] or 0) + 1
	end
	if array_has_value(quarryIDs, resourceID) then
		quarryCount = quarryCount + 1
		pantheonResCount[resourceID] = (pantheonResCount[resourceID] or 0) + 1
	end
end

function countHorse(resourceID)
	if resourceID == 1 then
		horseCount = horseCount + 1;
	end
end

function countIron(resourceID)
	if resourceID == 0 then
		ironCount = ironCount + 1;
	end
end

-- Whole-map luxury copies, as the Luxury Count notification gives them: copies are
-- counted per side (a count of 4 on the map is 2 per side), and the team size sets
-- which copy counts matter.
function GetLuxuryCountSummary()
	local numLuxes = 0
	local numSingles = 0
	local numDupes = 0
	local numTrips = 0
	local numQuads = 0
	for lux, count in pairs(luxCount) do
		if count ~= 0 then 
			numLuxes = numLuxes + 1
			if count == 2 then
				numSingles = numSingles + 1
			elseif count == 4 then
				numDupes = numDupes + 1
			elseif count == 6 then 
				numTrips = numTrips + 1
			elseif count >= 8 then 
				numQuads = numQuads + 1
			end
		end
	end
	iTeam1 = Players[0]:GetTeam()
	local teamSize = 0
	for playerID, player in pairs(Players) do
		local player = Players[playerID]
		if player:GetTeam() == iTeam1 then
			teamSize = teamSize + 1
		end
	end
	return {
		teamSize = teamSize,
		numLuxes = numLuxes,
		numSingles = numSingles,
		numAtLeast2 = numDupes + numTrips + numQuads,
		numAtLeast3 = numTrips + numQuads,
		numAtLeast4 = numQuads,
	}
end

function luxuryNotification()
	local summary = GetLuxuryCountSummary()
	local teamSize = summary.teamSize
	local numLuxes = summary.numLuxes
	for playerID, player in pairs(Players) do
		if teamSize == 1 then
			player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map.", numLuxes), "Luxury Count", -1, -1, -1)
		elseif teamSize == 2 then
			player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map. %d of these are duplicates.", numLuxes, summary.numAtLeast2), "Luxury Count", -1, -1, -1)
		elseif teamSize == 3 then
			player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map. %d have at least two copies, and %d have at least three.", numLuxes, summary.numAtLeast2, summary.numAtLeast3), "Luxury Count", -1, -1, -1)
		else
			player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map. %d have at least two copies, %d have at least three, and %d have at least four.", numLuxes, summary.numAtLeast2, summary.numAtLeast3, summary.numAtLeast4), "Luxury Count", -1, -1, -1)
		end
	end
end

-- Per-side counts (as the notifications give them) for UI/SnowveMapInfo.lua. The caller
-- passes a table to fill in, since Lua contexts share tables through LuaEvents.
function OnRevealCountsRequest(info)
	info.bLuxuryCount = bLuxuryCount
	info.luxuryCount = GetLuxuryCountSummary()
	info.bStratCount = bStratCount
	info.luxuries = {}
	for lux, count in pairs(luxCount) do
		if count >= 2 then
			info.luxuries[lux] = math.floor(count / 2)
		end
	end
	info.strategics = {
		{ID = 0, count = math.floor(ironCount / 2)},
		{ID = 1, count = math.floor(horseCount / 2)},
	}
	info.bPantheonCount = bPantheonCount
	info.pantheons = {}
	for _, pantheon in ipairs({
		{belief = "TXT_KEY_BELIEF_GODDESS_HUNT_SHORT", resourceIDs = campIDs, count = campCount},
		{belief = "TXT_KEY_BELIEF_HARVEST_FESTIVAL_SHORT", resourceIDs = harvestIDs, count = harvestCount},
		{belief = "TXT_KEY_BELIEF_STONE_CIRCLES_SHORT", resourceIDs = quarryIDs, count = quarryCount},
	}) do
		local resources = {}
		for _, resourceID in ipairs(pantheon.resourceIDs) do
			local count = math.floor((pantheonResCount[resourceID] or 0) / 2)
			if count > 0 then
				table.insert(resources, {ID = resourceID, count = count})
			end
		end
		table.insert(info.pantheons, {belief = pantheon.belief, count = math.floor(pantheon.count / 2), resources = resources})
	end
end
LuaEvents.SnowveRevealCountsRequest.Add(OnRevealCountsRequest)

if (bRevealWonders or bRevealSides or bLuxuryCount or bPantheonCount or bStratCount) then 
	Events.SequenceGameInitComplete.Add(MapReveals)
end