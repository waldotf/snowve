include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_IRELAND"]
local iPol = GameInfoTypes["POLICY_DUMMY_IRELAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
