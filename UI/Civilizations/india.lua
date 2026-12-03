include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_INDIA"]
local bIsActive = SnowveIsTraitActive(iCiv)
if bIsActive then
	GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
		print("working: india ontechbonus")
		for playerID, player in pairs(Players) do
			local player = Players[playerID];
			if SnowvePlayerHasTraitOf(player, iCiv) then
				if player:GetTeam() == iTeam then 
					if (iTech == GameInfoTypes["TECH_THEOLOGY"]) then 
						local pCity = player:GetCapitalCity();
							pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_INDIA_TRAIT_2"], 1);
					end
				end
			end
		end
	end);
end

if bIsActive then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	print("working: india ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if SnowvePlayerHasTraitOf(player, iCiv) then
			if player:GetTeam() == iTeam then 
				if (iTech == GameInfoTypes["TECH_CHIVALRY"]) then 
				local pCity = player:GetCapitalCity();
					for pCity in player:Cities() do
						pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_INDIA_TRAIT_3"], 1);
					end
				end
			end
		end
	end
end);
end
