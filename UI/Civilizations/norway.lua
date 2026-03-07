include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_NORSK"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local tundraHammersBuilding = GameInfoTypes["BUILDING_TUNDRA_HAMMERS"]
local philoTech = GameInfoTypes["TECH_PHILOSOPHY"]
if bIsActive then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == iCiv then
			if player:GetTeam() == iTeam then 
				if (iTech == philoTech) then 
					local pCity = player:GetCapitalCity();
					for pCity in player:Cities() do
						pCity:SetNumRealBuilding(tundraHammersBuilding, 1);
					end
				end
			end
		end
	end
end)

GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
    local pPlayer = Players[playerID]
    if pPlayer:GetCivilizationType() == iCiv and pPlayer:IsAlive() and Teams[pPlayer:GetTeam()]:IsHasTech(philoTech) then
        local pPlot = Map.GetPlot(iX, iY)
        local pCity = pPlot:GetPlotCity()
		pCity:SetNumRealBuilding(tundraHammersBuilding, 1);
    end
end
)
end

print("dummy policy loaded - Norway")
function DummyPolicy(player)
	print("working - Norway dummy policy")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_NORSK"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_NORWAY"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_NORWAY"], true)	
			end
		end
	end 
end
if bIsActive then
Events.SequenceGameInitComplete.Add(DummyPolicy)
end
