include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_GOTH"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function GothDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_GOTH"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_GOTH"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_GOTH"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(GothDummyPolicy)
end
