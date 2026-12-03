include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_NABATEA"]
local kokh = GameInfoTypes["BUILDING_MC_KOKH"]
-- Nabataea, or a Las Vegas that rolled the Rock-Cut Tomb
local bIsActive = SnowveIsUniqueBuildingActive(iCiv, kokh)
local iZabonah = GameInfoTypes.UNIT_MC_ZABONAH

function JFD_TombProduction(playerID)
	local player = Players[playerID]
	if SnowvePlayerHasUniqueBuilding(player, kokh) and player:IsAlive() then
		for city in player:Cities() do
			if city:IsHasBuilding(GameInfoTypes["BUILDING_MC_KOKH"]) then
				local numDomesticRoutes = JFD_GetNumDomesticRoutesFromThisCity(player, city)
				if city and city:IsHasBuilding(GameInfoTypes["BUILDING_MC_KOKH"]) then
					city:SetNumRealBuilding(GameInfoTypes["BUILDING_NABATEA_TRAIT"], numDomesticRoutes) 
				end
			end
		end
	end
end

if bIsActive then
	GameEvents.PlayerDoTurn.Add(JFD_TombProduction)
end
