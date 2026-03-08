include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_JURCHEN"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function JurchenDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JURCHEN"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_MANCHURIA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_MANCHURIA"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(JurchenDummyPolicy)
end


