include("skirmutilities.lua")
include("PlotIterators.lua")



function fortyniner(playerID, plotX, plotY, improvementID) 
    local player = Players[playerID]

    if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CALIFORNIA"]) then 
        if improvementID == GameInfoTypes.IMPROVEMENT_MINE then
            local plot = Map.GetPlot(plotX, plotY)
            if plot:GetResourceType() ~= -1 then
                player:ChangeGold(5)
            end
        end
    end
end

local g_MapGetPlot		= Map.GetPlot
local g_Improvement_ResourceTypes_Table = {}
local g_Improvement_ResourceTypes_Count = 1

for row in DB.Query("SELECT * FROM Improvement_ResourceTypes WHERE ImprovementType = 'IMPROVEMENT_MINE';") do 	
	g_Improvement_ResourceTypes_Table[g_Improvement_ResourceTypes_Count] = row
	g_Improvement_ResourceTypes_Count = g_Improvement_ResourceTypes_Count + 1
end

local function CaliforniaPlayerCityFounded(playerID, plotX, plotY)
	local player = Players[playerID]
	local playerIsHuman = player:IsHuman()

	if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CALIFORNIA"]) then 
	local city = player:GetCityByID(cityID)
	local plot = g_MapGetPlot(plotX, plotY)
	for adjacentPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
		if (adjacentPlot:GetOwner() == -1 or adjacentPlot:GetOwner() == playerID) and adjacentPlot:GetImprovementType() == -1 then
			local resourceID = adjacentPlot:GetResourceType()
			if resourceID ~= -1 then
			if resourceID ~= 2 and resourceID ~= 5 and resourceID ~= 4 then
				local resourceType = GameInfo.Resources[resourceID].Type
				--g_Improvement_ResourceTypes_Table
				local improvementsTable = g_Improvement_ResourceTypes_Table
				local numImprovements = #improvementsTable
				for index = 1, numImprovements do
					local row = improvementsTable[index]
					if row.ResourceType == resourceType then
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


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_CALIFORNIA"]) then
    GameEvents.BuildFinished.Add(fortyniner)
	GameEvents.PlayerCityFounded.Add(CaliforniaPlayerCityFounded)
end

