include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_JURCHEN"]
local policyId = GameInfoTypes["POLICY_DUMMY_MANCHURIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, policyId)
end
