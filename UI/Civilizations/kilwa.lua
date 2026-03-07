include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_KILWA"]
local iPol = GameInfoTypes["POLICY_DUMMY_KILWA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function GetTradeRoutesNumber(player, city)
    local tradeRoutes = player:GetTradeRoutes()
    local numRoutes = 0
    for i, v in ipairs(tradeRoutes) do
        local originatingCity = v.FromCity
        if (originatingCity == city) and (v.FromID ~= v.ToID) then
            numRoutes = numRoutes + 1
        end
    end
    return numRoutes
end

local buildingTraitKilwaID = GameInfoTypes["BUILDING_KILWA_TRAIT"]
function KilwaTrait(playerID)
    local player = Players[playerID]
    if player:IsEverAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_KILWA"] then
        for city in player:Cities() do
            city:SetNumRealBuilding(buildingTraitKilwaID, math.min(GetTradeRoutesNumber(player, city), 420))
        end
    end
end

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
    GameEvents.PlayerDoTurn.Add(KilwaTrait)
end
