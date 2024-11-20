include("skirmutilities.lua")



local OldUnitType = "UNIT_WORKER"
local oldUnitID = GameInfo.Units.UNIT_WORKER.ID
local newUnitID = GameInfo.Units.UNIT_ARGENTINA_WORKER.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_ARGENTINA"].ID

function ArgentinaWorkerOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer];
    if (pPlayer:IsEverAlive()) then
        if (pPlayer:GetCivilizationType() == iCivType) then
       	    if pPlayer:GetUnitByID(iUnit) ~= nil then
		pUnit = pPlayer:GetUnitByID(iUnit);
                if (pUnit:GetUnitType() == oldUnitID) then
                    local newUnit = pPlayer:InitUnit(newUnitID, pUnit:GetX(), pUnit:GetY())
                    newUnit:Convert(pUnit);
                end
            end
        end
    end
end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_ARGENTINA"]) then
	Events.SerialEventUnitCreated.Add(ArgentinaWorkerOverride)
end