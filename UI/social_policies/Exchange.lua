-- Free Granary on Opener
-- Author: Kuba
-- DatCreated: 3.12.2023

--function GranaryOnExchangeOpener(playerID, policyBranchID)
--	print("Granary on exchange opener active")
--	local player = Players[playerID]

--	if	(player:HasPolicy(GameInfo.Policies["POLICY_PATRONAGE"].ID)) then
--		print("Exchange opened")
--		local pCity = player:GetCapitalCity();
--		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GRANARY"], 1)
--	end
--end
--GameEvents.PlayerAdoptPolicyBranch.Add(GranaryOnExchangeOpener);

-- Goods Exchange trade route slot
-- Author: Kuba
-- DatCreated: 3.12.2023

function GoodsExchangeTradeRouteSlot(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(policyID==GameInfo.Policies["POLICY_GOODS_EXCHANGE"].ID) then
		print("Exchanging goods")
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
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(player:HasPolicy(GameInfo.Policies["POLICY_PATRONAGE_FINISHER"].ID)) then
		print("Exchange finished")
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_EXCHANGE_FINISHER"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(ExchangeFinisherTradeRouteSlots);
