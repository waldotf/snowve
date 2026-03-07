include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_KHMER"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function KhmerDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_KHMER"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_KHMER"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_KHMER"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(KhmerDummyPolicy)
end
