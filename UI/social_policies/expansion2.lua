
function NQMP_UpdateHumanism(iPlayer)
	local player = Players[iPlayer]
	local pCapital = player:GetCapitalCity()

	-- destroy extraneous Grand Bazaar

	-- add Grand Bazaar to capital if needed
	if (pCapital:GetNumRealBuilding(GameInfoTypes["BUILDING_HUMANISM"]) < 1) then
		pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_HUMANISM"], 1)
	end

end



function NQMP_Humanism_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_HUMANISM"].ID) then
		NQMP_UpdateHumanism(playerID)
	end

end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Humanism_OnPolicyAdopted)