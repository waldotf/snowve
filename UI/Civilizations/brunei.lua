-- Brunei: Abode of Peace
-- Purchasing a building or unit with Gold begins a We Love the King Day in that city.

include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_BRUNE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

-- Turns of We Love the King Day granted per Gold purchase. Tunable.
-- For reference, a luxury-demand King Day runs CITY_RESOURCE_WLTKD_TURNS (20)
-- scaled by game speed, so 10 on Online / 13 on Quick / 20 on Standard.
local iBruneiWLTKDTurns = 5

function BruneiGoldPurchaseWLTKD(playerID, cityID, iItemID, bGold, bFaithOrCulture)
    if not bGold then
        return
    end
    local player = Players[playerID]
    if player == nil or player:GetCivilizationType() ~= iCiv then
        return
    end
    local city = player:GetCityByID(cityID)
    if city then
        -- Set, not Change, so repeat purchases refresh the timer instead of stacking.
        city:SetWeLoveTheKingDayCounter(iBruneiWLTKDTurns)
    end
end

if bIsActive then
    GameEvents.CityConstructed.Add(BruneiGoldPurchaseWLTKD)
    GameEvents.CityTrained.Add(BruneiGoldPurchaseWLTKD)
end
