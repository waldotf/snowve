include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_ROMANIA"]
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

function RomaniaDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_ROMANIA"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_ROMANIA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_ROMANIA"], true)
            end
        end
    end
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(RomaniaGACulture)
    Events.SequenceGameInitComplete.Add(RomaniaDummyPolicy)
end
