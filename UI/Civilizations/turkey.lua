include("skirmutilities.lua")

-- include("PlotIterators.lua")
--include("UniqueDiplomacyUtilsV2.lua")
--==========================================================================================================================
-- GLOBALS
--==========================================================================================================================
------------------------------------------------------------------------------------------------------------------------




function DummyPolicy(player)
	print("working - Turkey")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_TURKEY"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_TURKEY"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_TURKEY"], true)	
			end
		end
	end 
end

local TurkeyCaravansaryID = GameInfoTypes["BUILDING_TURKEY_CARAVANSARY"]
local function Turkey_PlayerDoTurn(playerID)
    local player = Players[playerID]
	if (not player:IsAlive()) then return end

    if player:CountNumBuildings(TurkeyCaravansaryID) == 0 then return end
	local playerTRs = player:GetTradeRoutes()
	for city in player:Cities() do
		if city:IsHasBuilding(TurkeyCaravansaryID) then
			local numOutgoingTRs = 0
			for _, tradeRoute in ipairs(playerTRs) do
				if tradeRoute.FromCity == city then
					numOutgoingTRs = numOutgoingTRs + 1
				end
			end
			city:SetNumRealBuilding(GameInfoTypes["BUILDING_GREAT_PEOPLE_DUMMY"], numOutgoingTRs) 
		end
	end
end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_TURKEY"]) then
Events.SequenceGameInitComplete.Add(DummyPolicy)
GameEvents.PlayerDoTurn.Add(Turkey_PlayerDoTurn)
end