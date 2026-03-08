include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_LEXICO"]
local iPolLexico = GameInfoTypes["POLICY_DUMMY_LEXICO"]
local iPolMexico = GameInfoTypes["POLICY_DUMMY_MEXICO"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, iPolLexico)
    GiveDummyPolicy(iCiv, iPolMexico)
end


