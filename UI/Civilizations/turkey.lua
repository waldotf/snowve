include("snowveutilities.lua")
include("PlotIterators")

local iCiv = GameInfoTypes["CIVILIZATION_UC_TURKEY"]
local iPol = GameInfoTypes["POLICY_DUMMY_TURKEY"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local promoID = GameInfoTypes["PROMOTION_UNIT_TURKISH_GWI"]

function TurksGeneralreset(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == iCiv then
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
                    -- Only the unique unit and its upgrades: giving it to every combat unit left it on units
                    -- that then moved away, since the move update only clears it from these.
                    if otherUnit and otherUnit:GetOwner() == playerID and otherUnit:IsCombatUnit() and otherUnit:IsHasPromotion(GameInfoTypes.PROMOTION_FREE_UPGRADE_TURKISH) then
                        otherUnit:SetHasPromotion(promoID, true)
                    end
                end
            end
        end
    end
end

function TurksGeneralbonus(playerID, unitID, unitX, unitY)
    local player = Players[playerID]
    if player:GetCivilizationType() == iCiv and (player:GetUnitClassCount(GameInfoTypes["UNITCLASS_GREAT_GENERAL"]) > 0) then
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

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
    GameEvents.PlayerDoTurn.Add(TurksGeneralreset)
    -- Moved into the DLL (CvUnit.cpp DoSnowveCivUnitMoveEffects): UnitSetXY fired on every step of every unit.
end
