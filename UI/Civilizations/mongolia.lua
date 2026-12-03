include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MONGOL"]
local bIsActive = SnowveIsTraitActive(iCiv)

if bIsActive then
    GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
        for playerID, player in pairs(Players) do
            local player = Players[playerID]
            if SnowvePlayerHasTraitOf(player, GameInfoTypes["CIVILIZATION_MONGOL"]) then
                if player:GetTeam() == iTeam then
                    if (iTech == GameInfoTypes["TECH_CHIVALRY"]) then
                        local pCity = player:GetCapitalCity()
                        pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TOGTVORTOI"], 1)
                        for pCity in player:Cities() do
                            pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TOGTVORTOI"], 1)
                        end
                    end
                end
            end
        end
    end)
end
