include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_VENEZ"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
        for playerID, player in pairs(Players) do
            local player = Players[playerID]
            if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_VENEZ"] then
                if player:GetTeam() == iTeam then
                    if (iTech == GameInfoTypes["TECH_COMPASS"]) then
                        local pCity = player:GetCapitalCity()
                        pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_VENEZ_TRAIT"], 1)
                    end
                end
            end
        end
    end)
end
