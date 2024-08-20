include("skirmutilities.lua")

local iCivTibet = GameInfoTypes["CIVILIZATION_TIBET"]
local iUnitProphetID = GameInfo.Units.UNIT_PROPHET.ID
local iUnitDalaiLamaID = GameInfo.Units.UNIT_DALAILAMA.ID
function TibetOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer:IsEverAlive() and pPlayer:GetCivilizationType() == iCivTibet then
        local pUnit = pPlayer:GetUnitByID(iUnit)
        if pUnit and pUnit:GetUnitType() == iUnitProphetID then
            local newUnit = pPlayer:InitUnit(iUnitDalaiLamaID, pUnit:GetX(), pUnit:GetY())
            newUnit:Convert(pUnit)
        end
    end
end

if JFD_IsCivilisationActive(iCivTibet) then
    Events.SerialEventUnitCreated.Add(TibetOverride)
end