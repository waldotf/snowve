include("skirmutilities.lua")


local iCiv = GameInfoTypes["CIVILIZATION_COLOMBIA"]

if JFD_IsCivilisationActive(iCiv) then
	GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
		print("working: india ontechbonus")
		for playerID, player in pairs(Players) do
			local player = Players[playerID];
			if player:GetCivilizationType() == iCiv then
				if player:GetTeam() == iTeam then 
					if (iTech == GameInfoTypes["TECH_CHEMISTRY"]) then 
						local pCity = player:GetCapitalCity();
						pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_COLOMBIA_TRAIT"], 1);

					end
				end
			end
		end
	end);
end