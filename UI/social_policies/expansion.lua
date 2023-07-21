-- Author: Fuckyoself
--------------------------------------------------------------

function NQMP_UpdateEntrepreneurship(iPlayer)
	local player = Players[iPlayer]
	local pCapital = player:GetCapitalCity()

	-- destroy extraneous Grand Bazaar


	-- add Grand Bazaar to capital if needed
	if (pCapital:GetNumRealBuilding(GameInfoTypes["BUILDING_ENTREPRENEURSHIP"]) < 1) then
		pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_ENTREPRENEURSHIP"], 1)
	end

end



function NQMP_Entre_OnPolicyAdoptedtwo(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_ENTREPRENEURSHIP"].ID) then
		NQMP_UpdateEntrepreneurship(playerID)
	end

end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Entre_OnPolicyAdoptedtwo)
