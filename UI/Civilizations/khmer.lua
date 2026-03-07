include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_KHMER"]
local iPol = GameInfoTypes["POLICY_DUMMY_KHMER"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
