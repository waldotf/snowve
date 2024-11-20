include("skirmutilities.lua")

local ETHIOPIA_PLAYER_ID = GameInfoTypes.CIVILIZATION_ETHIOPIA
local PROMOTION_ETHIOPIA = GameInfoTypes.PROMOTION_ETHIOPIA 

function CheckSmallestArmy(playerID)
    local player = Players[playerID]
    
    -- Ensure we are only working with Ethiopia
    if player:GetCivilizationType() == ETHIOPIA_PLAYER_ID then
        local team = Teams[player:GetTeam()]
        local isSmallestArmy = true
        local playerArmyScore = player:GetMilitaryMight()
        
        -- Check if Ethiopia has the smallest (not equal) army score on the team
        for otherPlayerID, otherPlayer in pairs(Players) do
            if otherPlayer:IsAlive() and otherPlayer:GetTeam() == player:GetTeam() and otherPlayerID ~= playerID then
                local armyScore = otherPlayer:GetMilitaryMight()
                if armyScore <= playerArmyScore then
                    isSmallestArmy = false
                    break
                end
            end
        end
        
        -- Apply or remove the promotion based on smallest army condition
        for unit in player:Units() do
            unit:SetHasPromotion(PROMOTION_ETHIOPIA, isSmallestArmy)
        end
    else
        -- If this is not Ethiopia, ensure the promotion is removed
        for unit in player:Units() do
            unit:SetHasPromotion(PROMOTION_ETHIOPIA, false)
        end
    end
end

-- Run the function only if Ethiopia is an active civilization
if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_ETHIOPIA"]) then
    GameEvents.PlayerDoTurn.Add(CheckSmallestArmy)
end