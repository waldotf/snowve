include("snowveutilities.lua")

-- The Dalai Lama replacing the Great Prophet is the Civilization_UnitTypeSwaps table (Override/CIV5Units.xml), done in the DLL.
local iCiv = GameInfoTypes["CIVILIZATION_TIBET"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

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

