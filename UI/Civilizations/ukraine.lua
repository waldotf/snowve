include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_UKRAINE"]
local bIsActive = SnowveIsTraitActive(iCiv)

if bIsActive then
    GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
        for playerID, player in pairs(Players) do
            local player = Players[playerID]
            if SnowvePlayerHasTraitOf(player, GameInfoTypes["CIVILIZATION_UKRAINE"]) then
                if player:GetTeam() == iTeam then
                    if (iTech == GameInfoTypes["TECH_ARCHERY"]) then
                        local pCity = player:GetCapitalCity()
                        pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_UKRAINE_TRAIT"], 1)
                    end
                end
            end
        end
    end)
end
