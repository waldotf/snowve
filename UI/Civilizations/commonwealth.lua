include("skirmutilities.lua")


local iCivCommonwealth = GameInfoTypes["CIVILIZATION_JFD_POLAND_LITHUANIA"]
local resourceCowID = GameInfoTypes["RESOURCE_COW"]
local resourceHorseID = GameInfoTypes["RESOURCE_HORSE"]
local resourceSheepID = GameInfoTypes["RESOURCE_SHEEP"]
local improvementPastureID = GameInfoTypes["IMPROVEMENT_PASTURE"]
local buildingEstateHappinessID = GameInfoTypes["BUILDING_JFD_POLAND_LITHUANIA_HAPPINESS"]
local buildingEstateID = GameInfoTypes["BUILDING_JFD_ESTATE"]

function JFD_GetNumWorkedPastures(playerID, city)
	local numCow = 0
	local numHorse = 0
	local numSheep = 0
	for cityPlot = 0, city:GetNumCityPlots() - 1, 1 do
		local plot = city:GetCityIndexPlot(cityPlot)
		if plot then
			if plot:GetOwner() == playerID then
				if city:IsWorkingPlot(plot) then	
					if plot:GetImprovementType() == improvementPastureID then
						if plot:GetResourceType() == resourceCowID then 
							numCow = 1
						end

						if plot:GetResourceType() == resourceHorseID then 
							numHorse = 1
						end

						if plot:GetResourceType() == resourceSheepID then 
							numSheep = 1
						end
					end
				end
			end
		end
	end

	return numCow + numHorse + numSheep
end

function JFD_PolandLithuanianWorkedPastures(playerID)
	local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == iCivCommonwealth) then 
		for city in player:Cities() do
			if city:IsHasBuilding(buildingEstateID) then
				city:SetNumRealBuilding(buildingEstateHappinessID, JFD_GetNumWorkedPastures(playerID, city)) 
			else
				city:SetNumRealBuilding(buildingEstateHappinessID, 0) 
			end
		end
	end
end

if JFD_IsCivilisationActive(iCivCommonwealth) then
GameEvents.PlayerDoTurn.Add(JFD_PolandLithuanianWorkedPastures)
end
----