include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_ANGLICAN"]
local canterbury = GameInfoTypes["BUILDING_CANTERBURY"]
-- Anglican England, or a Las Vegas that rolled Canterbury Cathedral
local bIsActive = SnowveIsUniqueBuildingActive(iCiv, canterbury)
local dissolved = GameInfoTypes["BUILDING_ANGLICAN_DISSOLVED"]
local noTemple = GameInfoTypes["BUILDING_ANGLICAN_NO_TEMPLE"]

-- Every building in the Temple class, so unique Temples (e.g. the Norse Stave Church) in captured cities count too
local temples = {}
for row in GameInfo.Buildings() do
    if row.BuildingClass == "BUILDINGCLASS_TEMPLE" then
        table.insert(temples, row.ID)
    end
end

-- Canterbury Cathedral has been built. The effect stays if the Cathedral is later lost.
function AnglicanHasDissolved(player)
    return player:CountNumBuildings(canterbury) > 0 or player:CountNumBuildings(noTemple) > 0
end

-- Remove the city's Temples (+3 Production/+3 Food dummy for each city that lost one) and lock Temples out.
-- Free Temples (Hagia Sophia's) are a separate count, cleared with SetNumFreeBuilding (Snowve DLL).
-- The lock is Building_LockedBuildingClasses: BUILDING_TEMPLE can't be built where BUILDING_ANGLICAN_NO_TEMPLE is.
function AnglicanUpdateCity(city)
    for _, templeID in ipairs(temples) do
        if city:GetNumRealBuilding(templeID) > 0 or city:GetNumFreeBuilding(templeID) > 0 then
            city:SetNumRealBuilding(templeID, 0)
            if city:GetNumFreeBuilding(templeID) > 0 then
                city:SetNumFreeBuilding(templeID, 0)
            end
            city:SetNumRealBuilding(dissolved, 1)
        end
    end
    if city:GetNumRealBuilding(noTemple) == 0 then
        city:SetNumRealBuilding(noTemple, 1)
    end
end

function AnglicanUpdateAllCities(playerID)
    local player = Players[playerID]
    if SnowvePlayerHasUniqueBuilding(player, canterbury) and player:IsAlive() and AnglicanHasDissolved(player) then
        for city in player:Cities() do
            AnglicanUpdateCity(city)
        end
    end
end

function AnglicanBuildingConstructed(playerID, cityID, buildingID)
    if buildingID == canterbury then
        AnglicanUpdateAllCities(playerID)
    end
end

function AnglicanCityFounded(playerID, iX, iY)
    local player = Players[playerID]
    if SnowvePlayerHasUniqueBuilding(player, canterbury) and AnglicanHasDissolved(player) then
        local city = Map.GetPlot(iX, iY):GetPlotCity()
        if city then
            AnglicanUpdateCity(city)
        end
    end
end

function AnglicanCityCaptured(oldOwnerID, bCapital, iX, iY, newOwnerID)
    local player = Players[newOwnerID]
    if SnowvePlayerHasUniqueBuilding(player, canterbury) and AnglicanHasDissolved(player) then
        local city = Map.GetPlot(iX, iY):GetPlotCity()
        if city then
            AnglicanUpdateCity(city)
        end
    end
end

if bIsActive then
    GameEvents.CityConstructed.Add(AnglicanBuildingConstructed)
    GameEvents.PlayerCityFounded.Add(AnglicanCityFounded)
    GameEvents.CityCaptureComplete.Add(AnglicanCityCaptured)
    GameEvents.PlayerDoTurn.Add(AnglicanUpdateAllCities)
end
