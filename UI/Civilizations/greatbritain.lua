include("skirmutilities.lua")


local buildingDummyGBProduction = GameInfoTypes["BUILDING_DUMMY_GB_PRODUCTION"]
local unitRoyalMarineID = GameInfoTypes["UNIT_ROYAL_MARINE"]

function Kingdaycheck(playerID)
local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_GE_UNITED_KINGDOM"]) then 
	    for city in player:Cities() do
		local KingDayCounter = city:GetWeLoveTheKingDayCounter()
		    if KingDayCounter > 0 then 
		        city:SetNumRealBuilding(buildingDummyGBProduction, 1)
			else
			    city:SetNumRealBuilding(buildingDummyGBProduction, 0)
			end
		end
	end
end

function GreatBritain_CityTrained(playerID, cityID, unitID)
    local player = Players[playerID]
	if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_GE_UNITED_KINGDOM"]) then 
	local unit = player:GetUnitByID(unitID)
	local city = player:GetCityByID(cityID)
	if city:GetWeLoveTheKingDayCounter() > 0 then
	
	--UU
	if unit:GetUnitType() == unitRoyalMarineID then
		unit:SetHasPromotion(GameInfoTypes["PROMOTION_BLITZ"], true)
		unit:SetBaseCombatStrength(25)
	end
	end
end
end

function CapitalWLTKD(playerID)
local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_GE_UNITED_KINGDOM"]) then 
	local city = player:GetCapitalCity();
	    if city:GetWeLoveTheKingDayCounter() > 0 then
		    if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_GB"]) then
			player:SetNumFreePolicies(1)
			player:SetNumFreePolicies(0)
			player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_GB"], true)	
			end
	    else
		    player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_GB"], false)	
		end
    end
end

if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_JFD_GE_UNITED_KINGDOM"]) then
GameEvents.PlayerDoTurn.Add(Kingdaycheck)
GameEvents.PlayerDoTurn.Add(CapitalWLTKD)
GameEvents.CityTrained.Add(GreatBritain_CityTrained)
end