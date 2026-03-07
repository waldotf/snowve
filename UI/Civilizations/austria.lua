include("snowveutilities.lua")

function AustriaDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_AUSTRIA"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_AUSTRIA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_AUSTRIA"], true)
            end
        end
    end
end

Events.SequenceGameInitComplete.Add(AustriaDummyPolicy)
