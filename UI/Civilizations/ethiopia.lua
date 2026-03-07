include("snowveutilities.lua")

function EthiopiaDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_ETHIOPIA"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_ETHIOPIA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_ETHIOPIA"], true)
            end
        end
    end
end

Events.SequenceGameInitComplete.Add(EthiopiaDummyPolicy)
