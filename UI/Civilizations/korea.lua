include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_KOREA"]
local bIsActive = SnowveIsTraitActive(iCiv)

-- The player's own building of that building's class (a Las Vegas with the Korean UA and a rolled UB in
-- one of these classes gets its UB), or the building itself
local function KoreaFreeBuilding(player, buildingType)
    local building = GameInfo.Buildings[buildingType]
    if player.GetEffectiveCivilizationBuilding then
        local ownBuilding = player:GetEffectiveCivilizationBuilding(GameInfoTypes[building.BuildingClass])
        if ownBuilding ~= nil and ownBuilding >= 0 then
            return ownBuilding
        end
    end
    return building.ID
end

function KoreaUA(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID]
        if SnowvePlayerHasTraitOf(player, GameInfoTypes["CIVILIZATION_KOREA"]) and player:IsAlive() then
            if player:GetTeam() == iTeam then
                local pCity = player:GetCapitalCity()
                if (iTech == GameInfoTypes["TECH_DRAMA"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_MONUMENT"), 1)
                elseif (iTech == GameInfoTypes["TECH_PHILOSOPHY"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_LIBRARY"), 1)
                elseif (iTech == GameInfoTypes["TECH_BRONZE_WORKING"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_BARRACKS"), 1)
                elseif (iTech == GameInfoTypes["TECH_THEOLOGY"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_TEMPLE"), 1)
                elseif (iTech == GameInfoTypes["TECH_MACHINERY"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_WORKSHOP"), 1)
                elseif (iTech == GameInfoTypes["TECH_EDUCATION"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_UNIVERSITY"), 1)
                elseif (iTech == GameInfoTypes["TECH_INDUSTRIALIZATION"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_FACTORY"), 1)
                elseif (iTech == GameInfoTypes["TECH_GUILDS"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_MARKET"), 1)
                elseif (iTech == GameInfoTypes["TECH_ARCHITECTURE"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_OPERA_HOUSE"), 1)
                elseif (iTech == GameInfoTypes["TECH_HORSEBACK_RIDING"]) then
                    pCity:SetNumRealBuilding(KoreaFreeBuilding(player, "BUILDING_COLOSSEUM"), 1)
                end
            end
        end
    end
end

if bIsActive then
    GameEvents.TeamSetHasTech.Add(KoreaUA)
end
