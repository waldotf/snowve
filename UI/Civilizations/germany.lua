include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_GERMANY"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function GermanyDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_GERMANY"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_GERMANY"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_GERMANY"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(GermanyDummyPolicy)
end
