include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_ETHIOPIA"]
local iPol = GameInfoTypes["POLICY_DUMMY_ETHIOPIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
