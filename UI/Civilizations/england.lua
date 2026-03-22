include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_ENGLAND"]
local iPol = GameInfoTypes["POLICY_DUMMY_ENGLAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
