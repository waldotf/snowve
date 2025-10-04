include("skirmutilities.lua")
include("PlotIterators.lua")

local Players 			= Players
local Teams 			= Teams



function Spartiate(playerID, unitID, x, y)
    local unitSpartaID= GameInfoTypes["UNIT_SPARTA"]
	local player = Players[playerID];
	local unit = player:GetUnitByID(unitID);
	local playerTeam = Teams[player:GetTeam()]
	
	if unit:GetUnitType() == unitSpartaID then
		local unitPlot = unit:GetPlot()
			

		local numEnemies = 0
		for pAdjacentPlot in PlotAreaSweepIterator(unitPlot, 1, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
		    local adjUnit = pAdjacentPlot:GetUnit()
			if adjUnit then
						local adjUnitOwner = Players[adjUnit:GetOwner()]
						local adjUnitOwnerTeamID = adjUnitOwner:GetTeam()
						if playerTeam:IsAtWar(adjUnitOwnerTeamID) then
							numEnemies = numEnemies + 1
							if numEnemies == 4 then
							    break;
							end
						end
			end
		end
		
		if numEnemies == 3 then
			unit:SetBaseCombatStrength(13)
		elseif numEnemies == 4 then
            unit:SetBaseCombatStrength(16)
		else
		    unit:SetBaseCombatStrength(11)
		end
	end	
end

function SpartanBarracks_PlayerDoTurn(playerID)
	local player = Players[playerID]
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SPARTA"] and player:IsAlive() then
	
	for city in player:Cities() do
	    if (city:GetNumBuilding(GameInfoTypes["BUILDING_SPARTA_PRODUCTION"]) > 0) then
			city:SetNumRealBuilding(GameInfoTypes["BUILDING_SPARTA_PRODUCTION"], 0)
		end
	    if city:IsHasBuilding(GameInfoTypes["BUILDING_SPARTAN_BARRACKS"]) then
		local yieldFaithID = GameInfoTypes["YIELD_FAITH"]
		local yieldFaith = math.floor(city:GetYieldRate(yieldFaithID) / 5)
		city:SetNumRealBuilding(GameInfoTypes["BUILDING_SPARTA_PRODUCTION"], yieldFaith)
		end
		end
    end
end





if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_SPARTA"]) then
GameEvents.UnitSetXY.Add(Spartiate)
GameEvents.PlayerDoTurn.Add(SpartanBarracks_PlayerDoTurn)
end