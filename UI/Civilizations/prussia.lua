include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_PRUSSIA"]
local iPol = GameInfoTypes["POLICY_DUMMY_PRUSSIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
