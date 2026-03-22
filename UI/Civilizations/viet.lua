include("snowveutilities.lua")

local oldUnitID = GameInfo.Units.UNIT_WORKER.ID
local newUnitID = GameInfo.Units.UNIT_VIETNAM_WORKER.ID
local iCivId = GameInfo.Civilizations["CIVILIZATION_VIET"].ID
local iCiv = GameInfoTypes["CIVILIZATION_VIET"]
local policyId = GameInfoTypes["POLICY_DUMMY_VIETNAM"]
replaceUnitType(oldUnitID, newUnitID, iCiv, iCivId)

local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GiveDummyPolicy(iCiv, policyId)
end
