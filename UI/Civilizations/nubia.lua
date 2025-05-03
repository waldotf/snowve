-- Nubia iron tile

include("snowveutilities.lua")


local iCiv = GameInfoTypes["CIVILIZATION_NUBIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
if bIsActive then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	print("working: Nubia ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == iCiv then
			if player:GetTeam() == iTeam then 
				if (iTech == GameInfoTypes["TECH_MINING"]) then 
					local pCity = player:GetCapitalCity();
					local pPlot = Map.GetPlot(pCity:GetX(), pCity:GetY());
					pPlot:SetResourceType(GameInfoTypes["RESOURCE_IRON"], 4)
				end
			end
		end
	end
end);
end