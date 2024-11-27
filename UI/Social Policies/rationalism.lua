-- Author: Fuckyoself
--------------------------------------------------------------



function UpdateHumanism(iPlayer)
	local player = Players[iPlayer]
	local pCapital = player:GetCapitalCity()

	-- destroy extraneous Grand Bazaar

	-- add Grand Bazaar to capital if needed
	if (pCapital:GetNumRealBuilding(GameInfoTypes["BUILDING_HUMANISM"]) < 1) then
		pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_HUMANISM"], 1)
	end

end



function Humanism_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if (policyID == GameInfo.Policies["POLICY_HUMANISM"].ID) then
		UpdateHumanism(playerID)
	end
    end
end
GameEvents.PlayerAdoptPolicy.Add(Humanism_OnPolicyAdopted)
