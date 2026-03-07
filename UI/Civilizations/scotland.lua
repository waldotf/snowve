include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_SCOTLAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function ScotlandDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_SCOTLAND"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_SCOTLAND"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_SCOTLAND"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(ScotlandDummyPolicy)
end
