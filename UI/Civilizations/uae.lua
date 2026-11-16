include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_UAE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function ZabonahRouteGold(iPlayer)
	local pPlayer = Players[iPlayer]
	if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_UAE"] then
		for pUnit in pPlayer:Units() do
				local pPlot = pUnit:GetPlot()
				local tTradeRoutes = pPlayer:GetInternationalTradeRoutePlotToolTip(pPlot);
				local bIsRoute = #tTradeRoutes > 0

				if (bIsRoute and pUnit:GetCombatLimit() > 0) then
					pPlayer:ChangeGold(3)
					pUnit:ChangeExperience(1)

					if iPlayer == Game.GetActivePlayer() then
						if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_UAE"] then
							local iX = pPlot:GetX()
							local iY = pPlot:GetY()
							local pHexPos = ToHexFromGrid{x=iX, y=iY}
							local pWorldPos = HexToWorld(pHexPos)

							Events.AddPopupTextEvent(pWorldPos, "[COLOR_YIELD_GOLD]+3 [ICON_GOLD] Gold[ENDCOLOR]")
						end
					end
				end
		end
		
	end
end

-- Cargo Ship plunder gold (was DetectPlunder on GameEvents.CanSaveUnit) is in the DLL: CvUnit::kill.

function UAEWonderBuilt(playerID, cityID, buildingID)
	local player = Players[playerID]
	local cultureBuilding = GameInfoTypes["BUILDING_DUMMY_CULTURE"];
	if player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_UAE"] then 
    local city = player:GetCityByID(cityID)
		if (isNationalWonder(buildingID)) then
			city:ChangeWeLoveTheKingDayCounter(6)
			local iNumToSet = city:GetNumBuilding(cultureBuilding)+3
			city:SetNumRealBuilding(cultureBuilding, iNumToSet)
		end
	end
end

if bIsActive then
Events.UnitSelectionChanged.Add(ZabonahRouteHighlight)
GameEvents.PlayerDoTurn.Add(ZabonahRouteGold)
GameEvents.CityConstructed.Add(UAEWonderBuilt)
end
