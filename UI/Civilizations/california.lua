include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_CALI"]
local bIsActive = SnowveIsTraitActive(iCiv)
local caliFoodBuilding = GameInfoTypes["BUILDING_CALIFORNIA_TRAIT"]
local siliconValley = GameInfoTypes["BUILDING_SILICON_VALLEY"]
local cali1 = GameInfoTypes["BUILDING_CALIFORNIA_SILICON_1"]
local cali2 = GameInfoTypes["BUILDING_CALIFORNIA_SILICON_2"]
-- California, or a Las Vegas that rolled Silicon Valley
local bSiliconActive = SnowveIsUniqueBuildingActive(iCiv, siliconValley)

-- Extra Food carryover for the Capital during Golden Ages, in percent of the growth threshold.
local iGoldenAgeFoodKeptPercent = 10
-- Golden Age points per Capital growth, per point of its new population (50 when it grows to 10).
local iGoldenAgePointsPerPop = 5

-- Gold Rush: each time the Capital grows, Golden Age points equal to 5 times its new population
-- (was the square of it: far too fast late game. Growing to 15-19 gives 425 points, to 22-25
-- gives 470; 10x and 6x were tried first and judged too much). Points still bank during a Golden Age,
-- and growth during one also keeps an extra 10% of the Food box.
-- The carryover is added here rather than by a FoodKept dummy building: SetPopulation fires inside
-- CvCity::doGrowth, after CvPlayer::DoProcessGoldenAge has started or ended this turn's Golden Age,
-- while no Lua hook runs between the two to switch a building in time. FoodKept keeps up to
-- threshold * percent of the box; Lua can't read the threshold of the old population, so this uses
-- the new one, at most about 1 Food more.
function CaliforniaGrowth(iX, iY, oldPopulation, newPopulation)
    if oldPopulation <= 0 or newPopulation <= oldPopulation then
        return
    end
    local plot = Map.GetPlot(iX, iY)
    local city = plot and plot:GetPlotCity()
    if city == nil or not city:IsCapital() then
        return
    end
    local player = Players[city:GetOwner()]
    if not SnowvePlayerHasTraitOf(player, iCiv) or not player:IsAlive() then
        return
    end
    player:ChangeGoldenAgeProgressMeter(newPopulation * iGoldenAgePointsPerPop)
    if player:IsGoldenAge() and newPopulation == oldPopulation + 1 then
        city:ChangeFood(math.floor(city:GrowthThreshold() * iGoldenAgeFoodKeptPercent / 100))
    end
end

-- Games saved before the carryover moved to CaliforniaGrowth can still have the old dummy building
-- in a city, giving it +10% FoodKept for good.
function CaliforniaRemoveOldFoodBuilding(playerID)
    local player = Players[playerID]
    if player == nil or not SnowvePlayerHasTraitOf(player, iCiv) then
        return
    end
    for city in player:Cities() do
        if city:IsHasBuilding(caliFoodBuilding) then
            city:SetNumRealBuilding(caliFoodBuilding, 0)
        end
    end
end

function CaliforniaSiliconYieldsTech(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID]
        if SnowvePlayerHasUniqueBuilding(player, siliconValley) then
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

if bSiliconActive then
    GameEvents.TeamSetHasTech.Add(CaliforniaSiliconYieldsTech)
    GameEvents.CityConstructed.Add(CaliforniaSiliconYieldsBuilt)
end

if bIsActive then
    GameEvents.SetPopulation.Add(CaliforniaGrowth)
    GameEvents.PlayerDoTurn.Add(CaliforniaRemoveOldFoodBuilding)
end
