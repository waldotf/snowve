include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_GERMANY"]
local iPol = GameInfoTypes["POLICY_DUMMY_GERMANY"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
