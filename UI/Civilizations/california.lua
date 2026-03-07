include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_CALI"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local caliFoodBuilding = GameInfoTypes["BUILDING_CALIFORNIA_TRAIT"]
local siliconValley = GameInfoTypes["BUILDING_SILICON_VALLEY"]
local cali1 = GameInfoTypes["BUILDING_CALIFORNIA_SILICON_1"]
local cali2 = GameInfoTypes["BUILDING_CALIFORNIA_SILICON_2"]

function CaliforniaGAFood(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CALI"] and player:IsAlive() then
        local city = player:GetCapitalCity()
        if (city:GetNumBuilding(caliFoodBuilding) > 0) then
            city:SetNumRealBuilding(caliFoodBuilding, 0)
        end
        if player:IsGoldenAge() then
            city:SetNumRealBuilding(caliFoodBuilding, 1)
        end
    end
end

function CaliforniaGAPoints(iX, iY, oldPopulation, newPopulation)
    local plot = Map.GetPlot(iX, iY)
    local city = plot:GetPlotCity()
    local player = Players[city:GetOwner()]
    if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CALI"] and player:IsAlive() and city == player:GetCapitalCity() then
        player:ChangeGoldenAgeProgressMeter(newPopulation)
    end
end

function CaliforniaSiliconYieldsTech(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID]
        if player:GetCivilizationType() == iCiv then
            if player:GetTeam() == iTeam then
                if (iTech == GameInfoTypes["TECH_ECONOMICS"]) then
                    if player:IsAlive() then
                        for city in player:Cities() do
                            if city:IsHasBuilding(siliconValley) then
                                city:SetNumRealBuilding(cali1, 1)
                            end
                        end
                    end
                end
                if (iTech == GameInfoTypes["TECH_COMPUTERS"]) then
                    if player:IsAlive() then
                        for city in player:Cities() do
                            if city:IsHasBuilding(siliconValley) then
                                city:SetNumRealBuilding(cali2, 1)
                            end
                        end
                    end
                end
            end
        end
    end
end

function CaliforniaSiliconYieldsBuilt(playerID, cityID, buildingID)
    local player = Players[playerID]
    local city = player:GetCityByID(cityID)
    if buildingID == siliconValley then
        if Teams[player:GetTeam()]:IsHasTech(GameInfoTypes["TECH_ECONOMICS"]) then
            city:SetNumRealBuilding(cali1, 1)
            if Teams[player:GetTeam()]:IsHasTech(GameInfoTypes["TECH_COMPUTERS"]) then
                city:SetNumRealBuilding(cali2, 1)
            end
        end
    end
end

if bIsActive then
    GameEvents.TeamSetHasTech.Add(CaliforniaGAFood)
    GameEvents.TeamSetHasTech.Add(CaliforniaSiliconYieldsTech)
    GameEvents.CityConstructed.Add(CaliforniaSiliconYieldsBuilt)
    GameEvents.SetPopulation.Add(CaliforniaGAPoints)
end
