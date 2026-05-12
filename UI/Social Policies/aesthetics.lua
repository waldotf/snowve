-- AestheticsChanges
-- Author: Fruitstrike
-- DateCreated: 4/24/2015 1:22:18 AM
--------------------------------------------------------------

function addAoWBuilding(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CONSERVATORY"], 1)
end



function AoW_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_RALLYING_CRY"].ID)) then
			addAoWBuilding(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(AoW_OnCityCaptureComplete)

function AoW_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_RALLYING_CRY"].ID)) then
			addAoWBuilding(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(AoW_OnFoundCity)

function AoW_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_RALLYING_CRY"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CONSERVATORY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(AoW_OnPolicyAdopted)




function addAoW2Building(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_SCRIPTORIUM"], 1)
end



function AoW2_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_EPIC_TRAINING"].ID)) then
			addAoW2Building(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(AoW2_OnCityCaptureComplete)

function AoW2_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_EPIC_TRAINING"].ID)) then
			addAoW2Building(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(AoW2_OnFoundCity)

function AoW2_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_EPIC_TRAINING"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_SCRIPTORIUM"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(AoW2_OnPolicyAdopted)







function addAoW3Building(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GALLERY"], 1)
end



function AoW3_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_WAR_HEROES"].ID)) then
			addAoW3Building(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(AoW3_OnCityCaptureComplete)

function AoW3_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_WAR_HEROES"].ID)) then
			addAoW3Building(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(AoW3_OnFoundCity)

function AoW3_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_WAR_HEROES"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GALLERY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(AoW3_OnPolicyAdopted)



