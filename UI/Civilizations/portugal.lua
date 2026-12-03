include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_PORTUGAL"]
local portoIndia = GameInfoTypes["BUILDING_PORTO_INDIA"]
-- Portugal, or a Las Vegas that rolled the Mercado do Bolhao
local bIsActive = SnowveIsUniqueBuildingActive(iCiv, portoIndia)

function PortoIndiaGold(playerID)
	local player = Players[playerID]
	print('working portugal trait')
	if SnowvePlayerHasUniqueBuilding(player, portoIndia) and player:IsAlive() then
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
