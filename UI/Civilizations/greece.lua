--include("skirmutilities.lua")

--local yieldFaithID = GameInfoTypes["YIELD_FAITH"]
--local buildingGreeceXPID = GameInfoTypes["BUILDING_GREECE_XP"]
--function Greece_PlayerDoTurn(playerID)
	--local player = Players[playerID]
	--if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_GREECE"] and player:IsAlive() then
		--for city in player:Cities() do
			--local numFaith = city:GetBaseYieldRate(yieldFaithID)
			--city:SetNumRealBuilding(buildingGreeceXPID, numFaith)
		--end
	--end
--end


--if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_GREECE"]) then
--GameEvents.PlayerDoTurn.Add(Greece_PlayerDoTurn)
--end