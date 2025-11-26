-- Add Governor's Mansion to newly founded cities
function NQMP_Exploration_Colonialism_OnFoundCity(iPlayer, iCityX, iCityY)
print("NQMP_Exploration_Colonialism_OnFoundCity");
	local player = Players[iPlayer]
	local currentTurn = Game.GetElapsedGameTurns()
	if (player:HasPolicy(GameInfo.Policies["POLICY_HONOR"].ID) and currentTurn <= 80) then
		local pPlot = Map.GetPlot(iCityX, iCityY)
		local pCity = pPlot:GetPlotCity()
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_HONOR_GENERAL"], 1)
	elseif currentTurn > 80 then
		print("NQMP Colonialism: Honor General bonus skipped after turn 80 (turn " .. currentTurn .. ")")
	end
	--[[
	exploration late settle code
	if (player:HasPolicy(GameInfo.Policies["POLICY_MERCHANT_NAVY"].ID)) then
		for loopCity in player:Cities() do
			if (loopCity:GetX() == iCityX) then
				if (loopCity:GetY() == iCityY) then
					loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GOVERNORS_MANSION"], 1)
				end
			end
		end
	end
	--]]
end
GameEvents.PlayerCityFounded.Add(NQMP_Exploration_Colonialism_OnFoundCity)