include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_AKSUM"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function GetTradeRoutesNumberAksum(player, city)
    local tradeRoutes = player:GetTradeRoutes()
    local numRoutesAksum = 0
    for i, v in ipairs(tradeRoutes) do
        local originatingCity = v.FromCity
        if (originatingCity == city) then
            numRoutesAksum = numRoutesAksum + 1
        end
    end
    return numRoutesAksum
end

local buildingTraitAksumID = GameInfoTypes["BUILDING_AKSUM_TRAIT"]
function AksumTrait(playerID)
    local player = Players[playerID]
    if player:IsEverAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_AKSUM"] then
        for city in player:Cities() do
            city:SetNumRealBuilding(buildingTraitAksumID, math.min(GetTradeRoutesNumberAksum(player, city), 1))
        end
    end
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(AksumTrait)
end
