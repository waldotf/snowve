include("skirmutilities.lua")
include("PlotIterators.lua")


local g_MapGetPlot		= Map.GetPlot





local iCivNebraska = GameInfoTypes["CIVILIZATION_S_NEBRASKA"]



local improvementFarmID = GameInfoTypes["IMPROVEMENT_HOMESTEAD"]

local g_Improvement_ResourceTypes_Table = {}
local g_Improvement_ResourceTypes_Count = 1
for row in DB.Query("SELECT * FROM Improvement_ResourceTypes WHERE ImprovementType = 'IMPROVEMENT_HOMESTEAD';") do 	
	g_Improvement_ResourceTypes_Table[g_Improvement_ResourceTypes_Count] = row
	g_Improvement_ResourceTypes_Count = g_Improvement_ResourceTypes_Count + 1
end

--JFD_BelgiumLeopoldII_PlayerCityFounded

local function NebraskaPlayerCityFounded(playerID, plotX, plotY)
	local player = Players[playerID]
	if (player:IsEverAlive()) then
	local playerIsHuman = player:IsHuman()
	
	--CONGO FREE STATE
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_S_NEBRASKA"] then
	local city = player:GetCityByID(cityID)
	local plot = g_MapGetPlot(plotX, plotY)
	for adjacentPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
		if (adjacentPlot:GetOwner() == -1 or adjacentPlot:GetOwner() == playerID) and adjacentPlot:GetImprovementType() == -1 then
			local resourceID = adjacentPlot:GetResourceType()
			if resourceID ~= -1 then
				local resourceType = GameInfo.Resources[resourceID].Type
				--g_Improvement_ResourceTypes_Table
				local improvementsTable = g_Improvement_ResourceTypes_Table
				local numImprovements = #improvementsTable
				for index = 1, numImprovements do
					local row = improvementsTable[index]
					if row.ResourceType == resourceType then
						adjacentPlot:SetImprovementType(improvementFarmID)	
						adjacentPlot:SetOwner(playerID)	
						if playerIsHuman then
							local hex = ToHexFromGrid(Vector2(adjacentPlot:GetX(), adjacentPlot:GetY()))
							Events.GameplayFX(hex.x, hex.y, -1)
						end
					end
				end
			end
		end
	end
	end
	end
end


-- Add the functions to the appropriate events
if JFD_IsCivilisationActive(iCivNebraska) then
	GameEvents.PlayerCityFounded.Add(NebraskaPlayerCityFounded)
end