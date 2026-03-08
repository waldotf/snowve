include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_PORTUGAL"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function PortoIndiaGold(playerID)
	local player = Players[playerID]
	print('working portugal trait')
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_PORTUGAL"] and player:IsAlive() then
		for city in player:Cities() do
			if city and city:IsHasBuilding(GameInfoTypes["BUILDING_PORTO_INDIA"]) then
				local numBuildings = city:GetNumBuilding(GameInfoTypes["BUILDING_PORTO_TRAIT"])
				print('adding porto trait building number', numBuildings)
				city:SetNumRealBuilding(GameInfoTypes["BUILDING_PORTO_TRAIT"], numBuildings + 1) 
			end
		end
	end
end

if bIsActive then
	GameEvents.PlayerDoTurn.Add(PortoIndiaGold)
end
