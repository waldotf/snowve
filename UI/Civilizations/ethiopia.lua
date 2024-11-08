include("skirmutilities.lua")


local ETHIOPIA_PLAYER_ID = GameInfoTypes.CIVILIZATION_ETHIOPIA
local PROMOTION_ETHIOPIA = GameInfoTypes.PROMOTION_ETHIOPIA -- Create a custom promotion in XML and replace with the actual promotion ID.

-- Check if Ethiopia has the smallest army score on their team
function CheckSmallestArmy(playerID)
    local player = Players[playerID]
    if player:GetCivilizationType() == ETHIOPIA_PLAYER_ID then
        local team = Teams[player:GetTeam()]
        local smallestArmyPlayer = player
        local smallestArmyScore = player:GetMilitaryMight()

        -- Iterate over team members to find the smallest army
        for otherPlayerID, otherPlayer in pairs(Players) do
            if otherPlayer:IsAlive() and otherPlayer:GetTeam() == player:GetTeam() then
                local armyScore = otherPlayer:GetMilitaryMight()
                if armyScore < smallestArmyScore then
                    smallestArmyPlayer = otherPlayer
                    smallestArmyScore = armyScore
                end
            end
        end

        -- Apply promotion if Ethiopia has the smallest army
        for unit in player:Units() do
            if smallestArmyPlayer == player then
                unit:SetHasPromotion(PROMOTION_ETHIOPIA, true)
            else
                unit:SetHasPromotion(PROMOTION_ETHIOPIA, false)
            end
        end
    end
end




if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_ETHIOPIA"]) then
GameEvents.PlayerDoTurn.Add(CheckSmallestArmy)
end