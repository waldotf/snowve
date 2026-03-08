include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_ROMANIA"]
local iPol = GameInfoTypes["POLICY_DUMMY_ROMANIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function RomaniaGACulture(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_ROMANIA"] and player:IsAlive() then
        for city in player:Cities() do
            if (city:GetNumBuilding(GameInfoTypes["BUILDING_ROMANIA_TRAIT"]) > 0) then
                city:SetNumRealBuilding(GameInfoTypes["BUILDING_ROMANIA_TRAIT"], 0)
            end
            if player:IsGoldenAge() then
                city:SetNumRealBuilding(GameInfoTypes["BUILDING_ROMANIA_TRAIT"], 1)
            end
        end
    end
end

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
    GameEvents.PlayerDoTurn.Add(RomaniaGACulture)
end
