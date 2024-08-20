include("skirmutilities.lua")

local iUnitProphetID = GameInfo.Units.UNIT_PROPHET.ID
local iUnitKrivisID = GameInfo.Units.UNIT_KRIVIS.ID
local iCivLithuania = GameInfoTypes["CIVILIZATION_LITHUANIA"]
function KriviOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if pPlayer:IsEverAlive() and pPlayer:GetCivilizationType() == iCivLithuania then
        local pUnit = pPlayer:GetUnitByID(iUnit)
        if pUnit and pUnit:GetUnitType() == iUnitProphetID then
            local newUnit = pPlayer:InitUnit(iUnitKrivisID, pUnit:GetX(), pUnit:GetY())
            newUnit:Convert(pUnit)
        end
    end
end

if JFD_IsCivilisationActive(iCivLithuania) then
    Events.SerialEventUnitCreated.Add(KriviOverride)
end