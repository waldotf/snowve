include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_NORSK"]
local bIsActive = SnowveIsTraitActive(iCiv)
local tundraHammersBuilding = GameInfoTypes["BUILDING_TUNDRA_HAMMERS"]
local philoTech = GameInfoTypes["TECH_PHILOSOPHY"]

if bIsActive then
	GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
		for playerID, player in pairs(Players) do
			local player = Players[playerID]
			if SnowvePlayerHasTraitOf(player, iCiv) then
				if player:GetTeam() == iTeam then
					if (iTech == philoTech) then
						local pCity = player:GetCapitalCity()
						for pCity in player:Cities() do
							pCity:SetNumRealBuilding(tundraHammersBuilding, 1)
						end
					end
				end
			end
		end
	end)

	GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
		local pPlayer = Players[playerID]
		if SnowvePlayerHasTraitOf(pPlayer, iCiv) and pPlayer:IsAlive() and Teams[pPlayer:GetTeam()]:IsHasTech(philoTech) then
			local pPlot = Map.GetPlot(iX, iY)
			local pCity = pPlot:GetPlotCity()
			pCity:SetNumRealBuilding(tundraHammersBuilding, 1)
		end
	end)

end
