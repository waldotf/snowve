-- Add Governor's Mansion to newly founded cities
function NQMP_Exploration_Colonialism_OnFoundCity(iPlayer, iCityX, iCityY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
	if (player:HasPolicy(GameInfo.Policies["POLICY_MERCHANT_NAVY"].ID)) then
		for loopCity in player:Cities() do
			if (loopCity:GetX() == iCityX) then
				if (loopCity:GetY() == iCityY) then
					loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GOVERNORS_MANSION"], 1)
				end
			end
		end
	end
	end
end
GameEvents.PlayerCityFounded.Add(NQMP_Exploration_Colonialism_OnFoundCity)











function addTreasureFleetsBuilding(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TREASURE_FLEETS"], 1)
end

function NQMP_Exploration_TreasureFleets_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_TREASURE_FLEETS"].ID)) then
			addTreasureFleetsBuilding(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(NQMP_Exploration_TreasureFleets_OnCityCaptureComplete)

function NQMP_Exploration_TreasureFleets_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_TREASURE_FLEETS"].ID)) then
			addTreasureFleetsBuilding(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(NQMP_Exploration_TreasureFleets_OnFoundCity)

function NQMP_Patronage_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_TREASURE_FLEETS"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TREASURE_FLEETS"], 1)
		end
	end

end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Patronage_OnPolicyAdopted)







function addNavalTraditionBuilding(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_NAVDUMMY"], 1)
end

function NQMP_Exploration_NavalTradition_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_NAVAL_TRADITION"].ID)) then
			addNavalTraditionBuildingBuilding(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(NQMP_Exploration_NavalTradition_OnCityCaptureComplete_OnCityCaptureComplete)

function NQMP_Exploration_NavalTradition_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_NAVAL_TRADITION"].ID)) then
			addNavalTraditionBuilding(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(NQMP_Exploration_NavalTradition_OnFoundCity)

function NQMP_NavalTradition_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_NAVAL_TRADITION"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_NAVDUMMY"], 1)
		end
	end

end
GameEvents.PlayerAdoptPolicy.Add(NQMP_NavalTradition_OnPolicyAdopted)