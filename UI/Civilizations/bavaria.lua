include("skirmutilities.lua")

local iCivBavaria = GameInfoTypes["CIVILIZATION_JFD_BAVARIA_LUDWIG_II"]

function OnWonderCompleted(playerID, cityID, buildingID, isCapital)
    local player = Players[playerID]


    -- Get the city where the wonder was built
    local city = player:GetCityByID(cityID)


    -- Get the building info
    local building = GameInfo.Buildings[buildingID]
    local buildingClass = GameInfo.BuildingClasses[building.BuildingClass]

    -- Check if the building is a wonder (global wonder)
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_BAVARIA_LUDWIG_II"] then
    if buildingClass.MaxGlobalInstances == 1 then
     


    -- Calculate the base production cost of the wonder
    local baseProductionCost = city:GetBuildingProductionNeeded(buildingID)

    -- Calculate the culture boost (25% of the production cost)
    local cultureBoost = math.floor(baseProductionCost * 0.25)

    -- Apply the culture boost to the player
    player:ChangeJONSCulture(cultureBoost)

    end
	end
end

if JFD_IsCivilisationActive(iCivBavaria) then
    GameEvents.CityConstructed.Add(OnWonderCompleted)
end

