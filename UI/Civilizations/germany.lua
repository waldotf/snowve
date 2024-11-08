include("skirmutilities.lua")

--JFD_SovietRussiaLenin_CityConstructed
local buildingFactoryID = GameInfoTypes["BUILDING_FACTORY"]
local buildingForgeID = GameInfoTypes["BUILDING_GERMANY_FORGE"]
local buildingStoneWorksID = GameInfoTypes["BUILDING_GERMANY_STONE_WORKS"]
local buildingWindmillID = GameInfoTypes["BUILDING_WINDMILL"] 
local buildingWorkshopID = GameInfoTypes["BUILDING_WORKSHOP"] 

local function JFD_Germany_CityConstructed(playerID, cityID, buildingID, isGold, isFaith)
	local player = Players[playerID]
	if player:IsEverAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_GERMANY"] then
	

	if buildingID == buildingFactoryID or
	buildingID == buildingForgeID or 
	buildingID == buildingStoneWorksID or
	buildingID == buildingWorkshopID or
	buildingID == buildingWindmillID then
		 local city = player:GetCityByID(cityID)
            local buildingInfo = GameInfo.Buildings[buildingID]
            local productionCost = buildingInfo.Cost
            local numCulture = math.ceil(productionCost / 8)
            player:ChangeJONSCulture(numCulture)
		end
	end
end

if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_GERMANY"]) then
GameEvents.CityConstructed.Add(JFD_Germany_CityConstructed)
end

