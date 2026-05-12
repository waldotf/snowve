
function ExchangeProdRoutes(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(policyID==GameInfo.Policies["POLICY_GOODS_EXCHANGE"].ID) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_EXCHANGE_OPENER"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(ExchangeProdRoutes);