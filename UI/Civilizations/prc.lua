include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_PRC"]
local iPol = GameInfoTypes["POLICY_DUMMY_PRC"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local tve = GameInfoTypes["BUILDING_TVE"]
local tveLuxury = GameInfoTypes["BUILDING_TVE_LUXURY"]

-- Count by class rather than by building type
local luxuryClasses = {
    BUILDINGCLASS_STONE_WORKS = true,
    BUILDINGCLASS_MINT = true,
    BUILDINGCLASS_GEMCUTTER = true,
    BUILDINGCLASS_CENSER = true,
    BUILDINGCLASS_GROCER = true,
    BUILDINGCLASS_BREWERY = true,
    BUILDINGCLASS_TEXTILE = true,
    BUILDINGCLASS_LIGHTHOUSE = true,
    BUILDINGCLASS_CIRCUS = true,
}
local luxuryBuildings = {}
for row in GameInfo.Buildings() do
    if luxuryClasses[row.BuildingClass] then
        table.insert(luxuryBuildings, row.ID)
    end
end

-- TVE: +2 Production (one dummy) per luxury building in the city, no cap
function PRCUpdateTVE(city)
    local count = 0
    if city:IsHasBuilding(tve) then
        for _, buildingID in ipairs(luxuryBuildings) do
            if city:IsHasBuilding(buildingID) then
                count = count + 1
            end
        end
    end
    if city:GetNumRealBuilding(tveLuxury) ~= count then
        city:SetNumRealBuilding(tveLuxury, count)
    end
end

function PRCUpdateAllTVE(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == iCiv and player:IsAlive() then
        for city in player:Cities() do
            PRCUpdateTVE(city)
        end
    end
end

function PRCBuildingChanged(playerID, cityID, buildingID)
    local player = Players[playerID]
    if buildingID ~= tveLuxury and player:GetCivilizationType() == iCiv then
        local city = player:GetCityByID(cityID)
        if city then
            PRCUpdateTVE(city)
        end
    end
end

function PRCCityCaptured(oldOwnerID, bCapital, iX, iY, newOwnerID)
    local player = Players[newOwnerID]
    if player:GetCivilizationType() == iCiv then
        local city = Map.GetPlot(iX, iY):GetPlotCity()
        if city then
            PRCUpdateTVE(city)
        end
    end
end

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
    GameEvents.CityConstructed.Add(PRCBuildingChanged)
    GameEvents.CitySoldBuilding.Add(PRCBuildingChanged)
    GameEvents.CityCaptureComplete.Add(PRCCityCaptured)
    GameEvents.PlayerDoTurn.Add(PRCUpdateAllTVE)
end
