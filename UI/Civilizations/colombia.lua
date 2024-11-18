include("skirmutilities.lua")


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_COLOMBIA"]) then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_COLOMBIA"] then
			if player:GetTeam() == iTeam then
				if (iTech == GameInfoTypes["TECH_CHEMISTRY"]) then
					for pCity in player:Cities() do
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_COLOMBIA_TRAIT"], 1) end
				end
			end
		end
	end
end);

end
