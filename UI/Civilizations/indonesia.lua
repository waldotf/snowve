-- indonesia extra luxuries
-- author: Ashwin
-- created: 12/17/2024

include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_INDONESIA"]
local clovesBuilding = GameInfoTypes["BUILDING_DUMMY_CLOVES"]
local nutmegBuilding = GameInfoTypes["BUILDING_DUMMY_NUTMEG"]
local pepperBuilding = GameInfoTypes["BUILDING_DUMMY_PEPPER"]
local foodBuilding = GameInfoTypes["BUILDING_DUMMY_FOOD"]

local nationalEpicID = GameInfoTypes["BUILDING_NATIONAL_EPIC"]
local nationalCollegeID = GameInfoTypes["BUILDING_NATIONAL_COLLEGE"]
local eastIndiaID = GameInfoTypes["BUILDING_NATIONAL_TREASURY"]

local foodFromNW = 3

function indonesiaLuxurySpawn(playerID, cityID, buildingID)
    local player = Players[playerID]
    if player:GetCivilizationType() == iCiv then
        local city = player:GetCityByID(cityID)
        if buildingID == nationalEpicID then
            city:SetNumRealBuilding(nutmegBuilding, 1)
            local iNumToSet = city:GetNumBuilding(foodBuilding) + foodFromNW
            city:SetNumRealBuilding(foodBuilding, iNumToSet)
        elseif buildingID == nationalCollegeID then
            city:SetNumRealBuilding(pepperBuilding, 1)
            local iNumToSet = city:GetNumBuilding(foodBuilding) + foodFromNW
            city:SetNumRealBuilding(foodBuilding, iNumToSet)
        elseif player:GetCapitalCity() == city then
            if buildingID == GameInfoTypes["BUILDING_MONUMENT"] then
                city:SetNumRealBuilding(clovesBuilding, 1)
            end
        end
    end
end

function indonesiaLegalismLuxurySpawn(playerID, policyID)
    local player = Players[playerID]
    if player:GetCivilizationType() == iCiv then
        if policyID == GameInfoTypes["POLICY_LEGALISM"] then
            local city = player:GetCapitalCity()
            city:SetNumRealBuilding(clovesBuilding, 1)
        end
    end
end


local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GameEvents.CityConstructed.Add(indonesiaLuxurySpawn)
    GameEvents.PlayerAdoptPolicy.Add(indonesiaLegalismLuxurySpawn)
end