include("skirmutilities.lua")




local iCivBohemia = GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"]
local iPromotionLogistics = GameInfoTypes["PROMOTION_LOGISTICS"]
local iPromotionTabor = GameInfoTypes["PROMOTION_TABOR"]

-- Bohemia: Logistics Promotion with Tabor Support
function ManageLogisticsPromotion(playerID)
    local player = Players[playerID]
	if (player:IsEverAlive()) then

    for unit in player:Units() do
        if unit:IsCombatUnit() and unit:IsRanged() then
            local hasTaborSupport = false
            local plot = unit:GetPlot()

            -- Check if there is a Tabor unit on the same plot
            for i = 0, plot:GetNumUnits() - 1 do
                local otherUnit = plot:GetUnit(i)
                if otherUnit ~= unit and otherUnit:GetOwner() == unit:GetOwner() and otherUnit:IsHasPromotion(iPromotionTabor) then
                    hasTaborSupport = true
                    break
                end
            end

            -- Grant or remove the Logistics promotion based on Tabor support
            unit:SetHasPromotion(iPromotionLogistics, hasTaborSupport)
        end
    end
	end
end



-- Add the functions to the appropriate events
if JFD_IsCivilisationActive(iCivBohemia) then
	GameEvents.PlayerDoTurn.Add(ManageLogisticsPromotion)
end