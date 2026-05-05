-- 7_CommerceChanges
-- Author: Fruitstrike
-- DateCreated: 5/4/2015(My 12th birthday :D) 10:37:07 PM
--------------------------------------------------------------

function NQMP_UpdateGrandBazaar(iPlayer)
	local player = Players[iPlayer]
	local pCapital = player:GetCapitalCity()

	-- destroy extraneous Grand Bazaar

	-- add Grand Bazaar to capital if needed
	if (pCapital:GetNumRealBuilding(GameInfoTypes["BUILDING_GRAND_BAZAAR"]) < 1) then
		pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_GRAND_BAZAAR"], 1)
	end

end



function NQMP_Horoscope_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if (policyID == GameInfo.Policies["POLICY_SILK"].ID) then
		NQMP_UpdateGrandBazaar(playerID)
	end
    end
end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Horoscope_OnPolicyAdopted)

function addCommerceBuilding(player, iX, iY)
	local plot = Map.GetPlot(iX, iY);
	local cCity = plot:GetPlotCity();
	cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_ENTREPRENEURSHIP"], 1)
end

function NQMP_Entre_OnCityCaptureComplete(iOldOwner, bIsCapital, iX, iY, iNewOwner, iPop, bConquest)
	local player = Players[iNewOwner]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_ENTREPRENEURSHIP"].ID)) then
			addCommerceBuilding(player, iX, iY)
		end
	end
end
GameEvents.CityCaptureComplete.Add(NQMP_Entre_OnCityCaptureComplete)

function NQMP_Entr_OnFoundCity(iPlayer, iX, iY)
	local player = Players[iPlayer]
	if (player:IsEverAlive()) then
		if (player:HasPolicy(GameInfo.Policies["POLICY_ENTREPRENEURSHIP"].ID)) then
			addCommerceBuilding(player, iX, iY)
		end
	end
end
GameEvents.PlayerCityFounded.Add(NQMP_Entr_OnFoundCity)

function Skirm_Entre(playerID, policyID)
	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_ENTREPRENEURSHIP"].ID) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_ENTREPRENEURSHIP"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(Skirm_Entre)


--------------------------------------------

