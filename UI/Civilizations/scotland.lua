include("skirmutilities.lua")
local iCivScotland = GameInfoTypes["CIVILIZATION_SCOTLAND"]
local iPolicyDummyScotland = GameInfoTypes["POLICY_DUMMY_SCOTLAND"]
function DummyPolicy(playerID)
    local player = Players[playerID]
	if (player:IsEverAlive()) then
    if player:GetCivilizationType() == iCivScotland and not player:HasPolicy(iPolicyDummyScotland) then
        player:SetNumFreePolicies(1)
        player:SetNumFreePolicies(0)
        player:SetHasPolicy(iPolicyDummyScotland, true)
    end
	end
end

if JFD_IsCivilisationActive(iCivScotland) then
    Events.SequenceGameInitComplete.Add(DummyPolicy)
end