include("skirmutilities.lua")


function RomaniaGACulture(playerID)
local player = Players[playerID]
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_ROMANIA"] and player:IsAlive() then
	local city = player:GetCapitalCity();
		if player:IsGoldenAge() then
			city:SetNumRealBuilding(GameInfoTypes["BUILDING_ROMANIA_TRAIT"], 1)
		else
			city:SetNumRealBuilding(GameInfoTypes["BUILDING_ROMANIA_TRAIT"], 0)
		end
	end
end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_ROMANIA"]) then
GameEvents.PlayerDoTurn.Add(RomaniaGACulture)
end