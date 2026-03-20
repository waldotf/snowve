include("snowveutilities.lua")

local iProphetID = GameInfo.Units.UNIT_PROPHET.ID
local iProphetOverride = GameInfo.Units.UNIT_DALAILAMA.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_TIBET"].ID
local iCiv = GameInfoTypes["CIVILIZATION_TIBET"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function TibetOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer];
    if (pPlayer:IsEverAlive()) then
        if (pPlayer:GetCivilizationType() == iCivType) then
      	    if pPlayer:GetUnitByID(iUnit) ~= nil then
		pUnit = pPlayer:GetUnitByID(iUnit);
               if (pUnit:GetUnitType() == iProphetID) then
                   local newUnit = pPlayer:InitUnit(iProphetOverride, pUnit:GetX(), pUnit:GetY())
                    newUnit:Convert(pUnit);
                end
            end
        end
    end
end

if bIsActive then
	Events.SerialEventUnitCreated.Add(TibetOverride)
end

if bIsActive then
local tTibetTechBuildings = {
    [GameInfoTypes["TECH_DRAMA"]] = GameInfoTypes["BUILDING_TIBET"],
    [GameInfoTypes["TECH_ACOUSTICS"]] = GameInfoTypes["BUILDING_TIBET2"],
    [GameInfoTypes["TECH_RADIO"]] = GameInfoTypes["BUILDING_TIBET3"],
    [GameInfoTypes["TECH_GLOBALIZATION"]] = GameInfoTypes["BUILDING_TIBET4"]
}

GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    local iBuilding = tTibetTechBuildings[iTech]
    if not iBuilding then
        return
    end

    for playerID, player in pairs(Players) do
        local player = Players[playerID];
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TIBET"] then
            if player:GetTeam() == iTeam then
                local pCity = player:GetCapitalCity();
                pCity:SetNumRealBuilding(iBuilding, 1);
            end
        end
    end
end)
end

