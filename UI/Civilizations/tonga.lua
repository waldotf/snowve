include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_TONGA"]
-- Tonga, or a Las Vegas that rolled the Mala'e or the Langi
local bIsActive = SnowveIsUniqueBuildingActive(iCiv, GameInfoTypes["BUILDING_MC_TONGAN_MALAE"]) or SnowveIsUniqueBuildingActive(iCiv, GameInfoTypes["BUILDING_MC_TONGAN_LANGI"])

local direction_types = {
    DirectionTypes["DIRECTION_NORTHEAST"],
    DirectionTypes["DIRECTION_NORTHWEST"],
    DirectionTypes["DIRECTION_EAST"],
    DirectionTypes["DIRECTION_SOUTHEAST"],
    DirectionTypes["DIRECTION_SOUTHWEST"],
    DirectionTypes["DIRECTION_WEST"]
}

function JFD_GetNumAdjacentSeaTiles(city)
    local numAdjacentSeaTiles = 0
    if Map.GetPlot(city:GetX(), city:GetY()) then
        for loop, direction in ipairs(direction_types) do
            local adjPlot = Map.PlotDirection(city:GetX(), city:GetY(), direction)
            if adjPlot:GetTerrainType() == GameInfoTypes["TERRAIN_COAST"] then
                numAdjacentSeaTiles = numAdjacentSeaTiles + 1
            end
        end
    end
    return numAdjacentSeaTiles
end

function JFD_MalaeFood(playerID, unitID, unitX, unitY)
    local player = Players[playerID]
    if player:IsAlive() then
        for city in player:Cities() do
            if city:IsHasBuilding(GameInfoTypes["BUILDING_MC_TONGAN_MALAE"]) and JFD_GetNumAdjacentSeaTiles(city) >= 3 then
                city:SetNumRealBuilding(GameInfoTypes["BUILDING_MC_MALAE_FOOD"], 1)
            end
        end
    end
end

local langi = GameInfoTypes["BUILDING_MC_TONGAN_LANGI"]
local langiHills = GameInfoTypes["BUILDING_MC_LANGI_HILLS"]

function TongaGetNumAdjacentHills(city)
    local numHills = 0
    for loop, direction in ipairs(direction_types) do
        local adjPlot = Map.PlotDirection(city:GetX(), city:GetY(), direction)
        if adjPlot and adjPlot:IsHills() then
            numHills = numHills + 1
        end
    end
    return numHills
end

-- Langi: +2 Production (one dummy) if the city is adjacent to at least 3 Hills
function TongaUpdateLangi(city)
    local count = 0
    if city:IsHasBuilding(langi) and TongaGetNumAdjacentHills(city) >= 3 then
        count = 1
    end
    if city:GetNumRealBuilding(langiHills) ~= count then
        city:SetNumRealBuilding(langiHills, count)
    end
end

function TongaUpdateAllLangi(playerID)
    local player = Players[playerID]
    if SnowvePlayerHasUniqueBuilding(player, langi) and player:IsAlive() then
        for city in player:Cities() do
            TongaUpdateLangi(city)
        end
    end
end

function TongaBuildingChanged(playerID, cityID, buildingID)
    local player = Players[playerID]
    if buildingID == langi and SnowvePlayerHasUniqueBuilding(player, langi) then
        local city = player:GetCityByID(cityID)
        if city then
            TongaUpdateLangi(city)
        end
    end
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(JFD_MalaeFood)
    GameEvents.PlayerDoTurn.Add(TongaUpdateAllLangi)
    GameEvents.CityConstructed.Add(TongaBuildingChanged)
    GameEvents.CitySoldBuilding.Add(TongaBuildingChanged)
end
