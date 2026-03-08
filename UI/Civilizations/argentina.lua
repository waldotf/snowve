include("snowveutilities.lua")

local oldUnitID = GameInfo.Units.UNIT_WORKER.ID
local newUnitID = GameInfo.Units.UNIT_ARGENTINA_WORKER.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_ARGENTINA"].ID
local iCiv = GameInfoTypes["CIVILIZATION_ARGENTINA"]
replaceUnitType(oldUnitID, newUnitID, iCiv, iCivType)
