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
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID];
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TIBET"] then
            if player:GetTeam() == iTeam then
                if (iTech == GameInfoTypes["TECH_DRAMA"]) then
                    local pCity = player:GetCapitalCity();
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TIBET"], 1);
                end
            end
        end
    end
end)
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID];
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TIBET"] then
            if player:GetTeam() == iTeam then
                if (iTech == GameInfoTypes["TECH_ACOUSTICS"]) then
                    local pCity = player:GetCapitalCity();
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TIBET2"], 1);
                end
            end
        end
    end
end)
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID];
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TIBET"] then
            if player:GetTeam() == iTeam then
                if (iTech == GameInfoTypes["TECH_RADIO"]) then
                    local pCity = player:GetCapitalCity();
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TIBET3"], 1);
                end
            end
        end
    end
end)
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID];
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TIBET"] then
            if player:GetTeam() == iTeam then
                if (iTech == GameInfoTypes["TECH_GLOBALIZATION"]) then
                    local pCity = player:GetCapitalCity();
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TIBET4"], 1);
                end
            end
        end
    end
end)
end

