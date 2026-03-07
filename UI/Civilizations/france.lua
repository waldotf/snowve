include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_FRANCE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
    GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
        for playerID, player in pairs(Players) do
            local player = Players[playerID]
            if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_FRANCE"] then
                if player:GetTeam() == iTeam then
                    if (iTech == GameInfoTypes["TECH_WRITING"]) then
                        local pCity = player:GetCapitalCity()
                        pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_LIGHT"], 1)
                    end
                end
            end
        end
    end)
end
