-- Nubia iron tile

include("snowveutilities.lua")


local iCiv = GameInfoTypes["CIVILIZATION_NUBIA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local iMiningTech = GameInfoTypes["TECH_MINING"]

local function SetNubiaCityIron(pCity)
	if not pCity then
		return
	end

	local pPlot = Map.GetPlot(pCity:GetX(), pCity:GetY())
	if pPlot then
		pPlot:SetResourceType(GameInfoTypes["RESOURCE_IRON"], 4)
	end
end

if bIsActive then

-- Apply iron bonus when mining is researched
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	if not Teams[iTeam]:IsHasTech(iMiningTech) then
		return
	end

	print("working: Nubia ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == iCiv then
			if player:GetTeam() == iTeam then 
				if (iTech == iMiningTech) then 
					SetNubiaCityIron(player:GetCapitalCity())
				end
			end
		end
	end
end);

GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
	local pPlayer = Players[playerID]
	if pPlayer:GetCivilizationType() == iCiv and pPlayer:IsAlive() and Teams[pPlayer:GetTeam()]:IsHasTech(iMiningTech) then
		local pPlot = Map.GetPlot(iX, iY)
		if pPlot then
			local pCity = pPlot:GetPlotCity()
			-- only the capital gets the iron bonus, not every founded city
			if pCity and pCity:IsCapital() then
				SetNubiaCityIron(pCity)
			end
		end
	end
end)
end