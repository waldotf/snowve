include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_SCOTLAND"]
local iPol = GameInfoTypes["POLICY_DUMMY_SCOTLAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPol)
end
