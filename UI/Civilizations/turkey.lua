include("snowveutilities.lua")
include("PlotIterators")

local civID = GameInfoTypes["CIVILIZATION_UC_TURKEY"]
local bIsActive = JFD_IsCivilisationActive(civID)
local promoID = GameInfoTypes["PROMOTION_UNIT_TURKISH_GWI"]

function TurksGeneralreset(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == civID then
        local greatGenerals = {}
        for unit in player:Units() do
            if unit:IsHasPromotion(promoID) then
                unit:SetHasPromotion(promoID, false)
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
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsCombatUnit() then
                        otherUnit:SetHasPromotion(promoID, true)
                    end
                end
            end
        end
    end
end

function TurksGeneralbonus(playerID, unitID, unitX, unitY)
    local player = Players[playerID]
    if player:GetCivilizationType() == civID and (player:GetUnitClassCount(GameInfoTypes["UNITCLASS_GREAT_GENERAL"]) > 0) then
        local unit = player:GetUnitByID(unitID)
        local plot = unit:GetPlot()
        if unit:IsHasPromotion(GameInfoTypes["PROMOTION_GREAT_GENERAL"]) then
            for loopPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_INCLUDE) do
                for i = 0, loopPlot:GetNumUnits() - 1, 1 do
                    local otherUnit = loopPlot:GetUnit(i)
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsCombatUnit() and unit:IsHasPromotion(GameInfoTypes.PROMOTION_FREE_UPGRADE_TURKISH) then
                        otherUnit:SetHasPromotion(promoID, true)
                    end
                end
            end
        elseif unit:IsCombatUnit() and unit:IsHasPromotion(GameInfoTypes.PROMOTION_FREE_UPGRADE_TURKISH) then
            unit:SetHasPromotion(promoID, false)
            for loopPlot in PlotAreaSweepIterator(plot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_INCLUDE) do
                for i = 0, loopPlot:GetNumUnits() - 1, 1 do
                    local otherUnit = loopPlot:GetUnit(i)
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsHasPromotion(GameInfoTypes["PROMOTION_GREAT_GENERAL"]) then
                        unit:SetHasPromotion(promoID, true)
                    end
                end
            end
        end
    end
end

function TurkeyDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_UC_TURKEY"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_TURKEY"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_TURKEY"], true)
            end
        end
    end
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(TurksGeneralreset)
    GameEvents.UnitSetXY.Add(TurksGeneralbonus)
    Events.SequenceGameInitComplete.Add(TurkeyDummyPolicy)
end
