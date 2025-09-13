function GoodsExchangeTradeRouteSlot(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(policyID==GameInfo.Policies["POLICY_GOODS_EXCHANGE"].ID) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GOODS_EXCHANGE"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(GoodsExchangeTradeRouteSlot);

-- Exchange finisher trade routes
-- Author: Kuba
-- DatCreated: 3.12.2023

function ExchangeFinisherTradeRouteSlots(playerID, policyID)
	local player = Players[playerID]
	if (player:IsEverAlive()) then
	
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(player:HasPolicy(GameInfo.Policies["POLICY_PATRONAGE_FINISHER"].ID)) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_EXCHANGE_FINISHER"], 1)
	end
	end
end
GameEvents.PlayerAdoptPolicy.Add(ExchangeFinisherTradeRouteSlots);

function ExchangeProdRoutes(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(policyID==GameInfo.Policies["POLICY_GOODS_EXCHANGE"].ID) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_EXCHANGE_OPENER"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(ExchangeProdRoutes);