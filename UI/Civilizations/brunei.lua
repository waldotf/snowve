-- Brunei Production from Lakes

include("snowveutilities.lua")


local iCiv = GameInfoTypes["CIVILIZATION_BRUNE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
if bIsActive then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	print("working: Brunei ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == iCiv then
			if player:GetTeam() == iTeam then 
				if (iTech == GameInfoTypes["TECH_OPTICS"]) then 
					local pCity = player:GetCapitalCity();
					for pCity in player:Cities() do
						pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BRUNE"], 1);
					end
				end
			end
		end
	end
end);

GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
    local pPlayer = Players[playerID]
    if pPlayer:GetCivilizationType() == iCiv and pPlayer:IsAlive() and Teams[pPlayer:GetTeam()]:IsHasTech(GameInfoTypes["TECH_OPTICS"]) then
        local pPlot = Map.GetPlot(iX, iY)
        local pCity = pPlot:GetPlotCity()
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BRUNE"], 1);
    end
end
)
end