-- Honor opener: cities founded on or before turn 80 get a free Great General
-- (BUILDING_HONOR_GENERAL gives one through Building_FreeUnits)
function NQMP_Exploration_Colonialism_OnFoundCity(iPlayer, iCityX, iCityY)
	local player = Players[iPlayer]
	if (player:HasPolicy(GameInfo.Policies["POLICY_HONOR"].ID) and Game.GetElapsedGameTurns() <= 80) then
		local pCity = Map.GetPlot(iCityX, iCityY):GetPlotCity()
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_HONOR_GENERAL"], 1)
	end
end
GameEvents.PlayerCityFounded.Add(NQMP_Exploration_Colonialism_OnFoundCity)