include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_PRUSSIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function PrussiaDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_PRUSSIA"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_PRUSSIA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_PRUSSIA"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(PrussiaDummyPolicy)
end
