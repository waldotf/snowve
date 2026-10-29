include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_VIET"]
local policyId = GameInfoTypes["POLICY_DUMMY_VIETNAM"]

local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, policyId)
end
