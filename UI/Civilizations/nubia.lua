-- Nubia iron tile

include("snowveutilities.lua")


local iCiv = GameInfoTypes["CIVILIZATION_NUBIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
if bIsActive then

-- Apply iron bonus when mining is researched
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	print("working: Nubia ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == iCiv then
			if player:GetTeam() == iTeam then 
				if (iTech == GameInfoTypes["TECH_MINING"]) then 
					local pCity = player:GetCapitalCity();
					if pCity then
						local pPlot = Map.GetPlot(pCity:GetX(), pCity:GetY());
						pPlot:SetResourceType(GameInfoTypes["RESOURCE_IRON"], 4)
					end
				end
			end
		end
	end
end);

-- Apply iron bonus if mining is already discovered when capital is settled
GameEvents.PlayerCityFounded.Add(function(playerID, cityID, plotX, plotY)
	local player = Players[playerID];
	if player:GetCivilizationType() == iCiv then
		if cityID == player:GetCapitalCity():GetID() then
			local team = Teams[player:GetTeam()];
			if team:GetTebs(GameInfoTypes["TECH_MINING"]) then
				local pPlot = Map.GetPlot(plotX, plotY);
				pPlot:SetResourceType(GameInfoTypes["RESOURCE_IRON"], 4)
			end
		end
	end
end);

end