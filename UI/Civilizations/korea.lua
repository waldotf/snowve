include("skirmutilities.lua")

-- korea ua to spawn buildings in cap based on national wonder tech (fix later I guess) ( no its perfect )


function KoreaUA(iTeam, iTech, bAdopted)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_KOREA"] and player:IsAlive() then
			if player:GetTeam() == iTeam then 
				local pCity = player:GetCapitalCity();
				if (iTech == GameInfoTypes["TECH_DRAMA"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MONUMENT"], 1)
				elseif (iTech == GameInfoTypes["TECH_PHILOSOPHY"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_LIBRARY"], 1)
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TEMPLE"], 1)
				elseif (iTech == GameInfoTypes["TECH_IRON_WORKING"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BARRACKS"], 1)
				elseif (iTech == GameInfoTypes["TECH_MACHINERY"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_WORKSHOP"], 1)
				elseif (iTech == GameInfoTypes["TECH_EDUCATION"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_UNIVERSITY"], 1)
				elseif (iTech == GameInfoTypes["TECH_INDUSTRIALIZATION"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_FACTORY"], 1)
				elseif (iTech == GameInfoTypes["TECH_GUILDS"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MARKET"], 1)
				elseif (iTech == GameInfoTypes["TECH_ARCHITECTURE"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_OPERA_HOUSE"], 1)
				elseif (iTech == GameInfoTypes["TECH_HORSEBACK_RIDING"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_COLOSSEUM"], 1)
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CARAVANSARY"], 1)
				end
			end
		end
	end
end


function KoreaPolicy(player)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_KOREA"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_KOREA"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_KOREA"], true)	
			end
		end
	end 
end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_KOREA"]) then
GameEvents.TeamSetHasTech.Add(KoreaUA)
Events.SequenceGameInitComplete.Add(KoreaPolicy)
end
