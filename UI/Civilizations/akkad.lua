include("snowveutilities.lua")
include("PlotIterators")

local iCiv = GameInfoTypes["CIVILIZATION_LITE_AKKAD"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function AkkadDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_LITE_AKKAD"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_AKKAD"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_AKKAD"], true)
            end
        end
    end
end

local Laputtu = GameInfoTypes.UNIT_LITE_AKKAD_LAPUTTU
local Pyramids = GameInfoTypes.BUILDINGCLASS_PYRAMID

function AkkadOverseer(iPlayer)
    local pPlayer = Players[iPlayer]
    local pTeam = pPlayer:GetTeam()
    if (pPlayer:IsAlive()) then
        for pUnit in pPlayer:Units() do
            if (pUnit:GetUnitType() == Laputtu) then
                if not pUnit:IsEmbarked() then
                    local uPlot = pUnit:GetPlot()
                    local WorkBonus = 100
                    if pPlayer:GetBuildingClassCount(Pyramids) >= 1 then
                        WorkBonus = 125
                    end
                    for pBuildInfo in GameInfo.Builds() do
                        local BuildTurns = uPlot:GetBuildTurnsLeft(pBuildInfo.ID, 0, 0)
                        local BuildProgress = uPlot:GetBuildProgress(pBuildInfo.ID)
                        if (BuildTurns >= 1) and (BuildProgress > WorkBonus) then
                            uPlot:ChangeBuildProgress(pBuildInfo.ID, WorkBonus, pTeam)
                        end
                    end
                end
            end
        end
    end
end

local civilizationID = GameInfoTypes["CIVILIZATION_LITE_AKKAD"]
local promotionID = GameInfoTypes["PROMOTION_LITE_AKKAD_CITY_BONUS"]
local greatGeneralPoints = 2

function liteGreatGeneralBonusReset(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == civilizationID then
        local greatGenerals = {}
        for unit in player:Units() do
            if unit:IsHasPromotion(promotionID) then
                unit:SetHasPromotion(promotionID, false)
            end
            if unit:IsHasPromotion(GameInfoTypes["PROMOTION_GREAT_GENERAL"]) then
                table.insert(greatGenerals, unit)
            end
        end
        for key, greatGeneral in pairs(greatGenerals) do
            local plot = greatGeneral:GetPlot()
            for loopPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_INCLUDE) do
                for i = 0, loopPlot:GetNumUnits() - 1, 1 do
                    local otherUnit = loopPlot:GetUnit(i)
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsCombatUnit() and not (otherUnit:GetDomainType() == DomainTypes.DOMAIN_SEA) then
                        otherUnit:SetHasPromotion(promotionID, true)
                    end
                end
            end
        end
    end
end

function liteGreatGeneralBonusAgainstCities(playerID, unitID, unitX, unitY)
    local player = Players[playerID]
    if player:GetCivilizationType() == civilizationID and (player:GetUnitClassCount(GameInfoTypes["UNITCLASS_GREAT_GENERAL"]) > 0) then
        local unit = player:GetUnitByID(unitID)
        local plot = unit:GetPlot()
        if unit:IsHasPromotion(GameInfoTypes["PROMOTION_GREAT_GENERAL"]) then
            for loopPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_INCLUDE) do
                for i = 0, loopPlot:GetNumUnits() - 1, 1 do
                    local otherUnit = loopPlot:GetUnit(i)
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsCombatUnit() and not (otherUnit:GetDomainType() == DomainTypes.DOMAIN_SEA) then
                        otherUnit:SetHasPromotion(promotionID, true)
                    end
                end
            end
        elseif unit:IsCombatUnit() and not (unit:GetDomainType() == DomainTypes.DOMAIN_SEA) then
            unit:SetHasPromotion(promotionID, false)
            for loopPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_INCLUDE) do
                for i = 0, loopPlot:GetNumUnits() - 1, 1 do
                    local otherUnit = loopPlot:GetUnit(i)
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsHasPromotion(GameInfoTypes["PROMOTION_GREAT_GENERAL"]) then
                        unit:SetHasPromotion(promotionID, true)
                    end
                end
            end
        end
    end
end

function liteGreatGeneralPointsfromImproving(playerID, plotX, plotY, improvementID)
    local player = Players[playerID]
    if improvementID then
        if player:GetCivilizationType() == civilizationID then
            local plot = Map.GetPlot(plotX, plotY)
            local city = plot:GetWorkingCity()
            if city and city:IsOccupied() then
                player:ChangeCombatExperience(greatGeneralPoints)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(AkkadDummyPolicy)
    GameEvents.PlayerDoTurn.Add(AkkadOverseer)
    GameEvents.PlayerDoTurn.Add(liteGreatGeneralBonusReset)
    GameEvents.UnitSetXY.Add(liteGreatGeneralBonusAgainstCities)
    GameEvents.BuildFinished.Add(liteGreatGeneralPointsfromImproving)
end
