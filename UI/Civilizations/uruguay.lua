include("skirmutilities.lua")



local iCiv = GameInfoTypes["CIVILIZATION_URUGUAY"]

if JFD_IsCivilisationActive(iCiv) then
	GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
		print("working: india ontechbonus")
		for playerID, player in pairs(Players) do
			local player = Players[playerID];
			if player:GetCivilizationType() == iCiv then
				if player:GetTeam() == iTeam then 
					if (iTech == GameInfoTypes["TECH_CHIVALRY"]) then 
						for pCity in player:Cities() do
						pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_URUGUAY_TRAIT"], 1);
					    end
					end
				end
			end
		end
	end);
end


