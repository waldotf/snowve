include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_CB_AGUINALDOPH"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local iBuilding = GameInfoTypes["BUILDING_PHILIPPINES_TRAIT"]
local iNumCities = 2

function PhilippineExpandsBonus(playerID, iX, iY)
    local pPlayer = Players[playerID]
    if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CB_AGUINALDOPH"] and pPlayer:IsAlive() and pPlayer:CountNumBuildings(iBuilding) < iNumCities then
        local pPlot = Map.GetPlot(iX, iY)
        local pCity = pPlot:GetPlotCity()
        if not pCity:IsCapital() then
            pCity:SetNumRealBuilding(iBuilding, 1)
        end
    end
end

function PhilippineMovementBonus(playerID, unitID, unitX, unitY)
	local player = Players[playerID]
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CB_AGUINALDOPH"] and player:IsAlive() then
		local inFriendlyTerritory = false
		local unit = player:GetUnitByID(unitID)
		if not unit:IsDead() then
			if unit ~= nil then
				if (unit:GetUnitClassType() == GameInfoTypes["UNITCLASS_WORKER"] or unit:GetUnitClassType() == GameInfoTypes["UNITCLASS_SETTLER"] or unit:GetDomainType() == GameInfoTypes["DOMAIN_SEA"]) then
					if Map.GetPlot(unit:GetX(), unit:GetY()):GetOwner() == playerID then
						inFriendlyTerritory = true
					end
				end
			end
		end
		
		if inFriendlyTerritory then
			if not unit:IsHasPromotion(GameInfoTypes["PROMOTION_GOOD_FIGHT"]) then
				unit:SetHasPromotion(GameInfoTypes["PROMOTION_GOOD_FIGHT"], true)
			end
		else
			if unit:IsHasPromotion(GameInfoTypes["PROMOTION_GOOD_FIGHT"]) then
				unit:SetHasPromotion(GameInfoTypes["PROMOTION_GOOD_FIGHT"], false)
			end
		end
	end
end
if bIsActive then
GameEvents.UnitSetXY.Add(PhilippineMovementBonus) 
GameEvents.PlayerCityFounded.Add(PhilippineExpandsBonus)
end
