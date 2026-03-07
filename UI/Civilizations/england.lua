include("snowveutilities.lua")

function EnglandDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_ENGLAND"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_ENGLAND"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_ENGLAND"], true)
            end
        end
    end
end

Events.SequenceGameInitComplete.Add(EnglandDummyPolicy)
