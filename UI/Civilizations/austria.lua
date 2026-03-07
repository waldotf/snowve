include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_AUSTRIA"]
local iPol = GameInfoTypes["POLICY_DUMMY_AUSTRIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
