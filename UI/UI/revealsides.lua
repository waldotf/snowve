-- map reveal options 
-- Author: Ashwin
-- Date: 2/7/24
local function array_has_value(tab, val)
	for index, value in ipairs(tab) do
			if value == val then
					return true
			end
	end
	return false
end



local worldWonders = {7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22, 23, 24}

function RevealWonders()
	iMaxX = Map.GetWidth()
	iMaxY = Map.GetHeight()
	iTeam1 = Players[0]:GetTeam()
	iTeam2 = Players[1]:GetTeam()
	
	local pPlot
	for x = 0, iMaxX-1 do
		for y = 0, iMaxY-1 do
			pPlot = Map.GetPlot(x, y)
			if pPlot then
				for i = 1, 17 do 
					if pPlot:GetFeatureType() == worldWonders[i] then 
						if pPlot:GetX() <= iMaxX / 2 then
							pPlot:SetRevealed(iTeam1, true)
						elseif pPlot:GetX() >= iMaxX / 2 then 
							pPlot:SetRevealed(iTeam2, true)
						end
					end
				end
			end
		end
	end
end

function RevealSides()
	iMaxX = Map.GetWidth()
	iMaxY = Map.GetHeight()
	iTeam1 = Players[0]:GetTeam()
	iTeam2 = Players[1]:GetTeam()
	local pPlot
	local luxIDs = {13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 55, 56, 57,}
	local luxCount = {}
	for i=1, 57 do
		luxCount[i] = 0
	end
	for x = 0, iMaxX-1 do
		for y = 0, iMaxY-1 do
			pPlot = Map.GetPlot(x, y)
			if pPlot then
				local resourceID = pPlot:GetResourceType(-1)
				if array_has_value(luxIDs, resourceID) then
					print(resourceID)
					luxCount[resourceID] = luxCount[resourceID] + 1
				end
				if (pPlot:GetX() <= math.floor(iMaxX /2) and not (pPlot:GetTerrainType() == TerrainTypes.TERRAIN_SNOW)) then 
					pPlot:SetRevealed(iTeam1, true)
				elseif (pPlot:GetX() >= math.ceil(iMaxX / 2) and not (pPlot:GetTerrainType() == TerrainTypes.TERRAIN_SNOW)) then
					pPlot:SetRevealed(iTeam2, true)
				end
			end
		end
	end
	local numLuxes = 0
	local numDupes = 0
	local numTrips = 0
	for lux, count in pairs(luxCount) do
		if count ~= 0 then 
			numLuxes = numLuxes + 1
		end
		if count == 4 then
			numDupes = numDupes + 1
		end
		if count >= 6 then
			numTrips = numTrips + 1
		end 
	end

	for playerID, player in pairs(Players) do
		player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map, %d duplicate luxuries, and %d (at least) triplicate luxuries.", numLuxes, numDupes, numTrips), "Luxury Count", -1, -1, -1)
	end
end

if Game.IsOption("GAMEOPTION_REVEAL_WONDERS") then 
	Events.SequenceGameInitComplete.Add(RevealWonders)
end

if Game.IsOption("GAMEOPTION_REVEAL_SIDES") then
	Events.SequenceGameInitComplete.Add(RevealSides)
end


function LuxCounter()
	iMaxX = Map.GetWidth()
	iMaxY = Map.GetHeight()
	iTeam1 = Players[0]:GetTeam()
	iTeam2 = Players[1]:GetTeam()
	local pPlot
	local luxIDs = {13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 55, 56, 57,}
	local luxCount = {}
	for i=1, 57 do
		luxCount[i] = 0
	end
	for x = 0, iMaxX-1 do
		for y = 0, iMaxY-1 do
			pPlot = Map.GetPlot(x, y)
			if pPlot then
				local resourceID = pPlot:GetResourceType(-1)
				if array_has_value(luxIDs, resourceID) then
					print(resourceID)
					luxCount[resourceID] = luxCount[resourceID] + 1
				end
			end
		end
	end
	local numLuxes = 0
	local numDupes = 0
	local numTrips = 0
	for lux, count in pairs(luxCount) do
		if count ~= 0 then 
			numLuxes = numLuxes + 1
		end
		if count == 4 then
			numDupes = numDupes + 1
		end
		if count >= 6 then
			numTrips = numTrips + 1
		end 
	end

	for playerID, player in pairs(Players) do
		player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, string.format("There are %d unique luxuries on the map, %d duplicate luxuries, and %d (at least) triplicate luxuries.", numLuxes, numDupes, numTrips), "Luxury Count", -1, -1, -1)
	end
end


Events.SequenceGameInitComplete.Add(LuxCounter)