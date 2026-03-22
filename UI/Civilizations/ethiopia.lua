include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_ETHIOPIA"]
local iPol = GameInfoTypes["POLICY_DUMMY_ETHIOPIA"]
local iFoodBuilding = GameInfoTypes["BUILDING_DUMMY_ETHIOPIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local function EthiopiaSyncWonderFood(player)
    local capital = player:GetCapitalCity()
    if not capital then
        return
    end

    local foodStacks = capital:GetNumBuilding(iFoodBuilding)
    for city in player:Cities() do
        if city:GetNumBuilding(iFoodBuilding) ~= foodStacks then
            city:SetNumRealBuilding(iFoodBuilding, foodStacks)
        end
    end
end

function EthiopiaNationalWonderBuilt(playerID, cityID, buildingID)
    local player = Players[playerID]
    if not player:IsAlive() or player:GetCivilizationType() ~= iCiv then
        return
    end

    if isNationalWonder(buildingID) then
        for city in player:Cities() do
            local iNumToSet = city:GetNumBuilding(iFoodBuilding) + 1
            city:SetNumRealBuilding(iFoodBuilding, iNumToSet)
        end
    end
end

function EthiopiaWonderFoodSync(playerID)
    local player = Players[playerID]
    if player:IsAlive() and player:GetCivilizationType() == iCiv then
        EthiopiaSyncWonderFood(player)
    end
end

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
    GameEvents.CityConstructed.Add(EthiopiaNationalWonderBuilt)
    GameEvents.PlayerDoTurn.Add(EthiopiaWonderFoodSync)
end
