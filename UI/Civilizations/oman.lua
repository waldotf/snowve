include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_OMAN"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local direction_types = {
	DirectionTypes.DIRECTION_NORTHEAST,
	DirectionTypes.DIRECTION_NORTHWEST,
	DirectionTypes.DIRECTION_EAST,
	DirectionTypes.DIRECTION_SOUTHEAST,
	DirectionTypes.DIRECTION_SOUTHWEST,
	DirectionTypes.DIRECTION_WEST,
	}

function JFD_MinaaAttrition(playerID)
	local player = Players[playerID]
	if player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_OMAN"] then
		for city in player:Cities() do
			if city and city:IsHasBuilding(GameInfoTypes["BUILDING_MC_OMANI_MINAA"]) then
				local plot = Map.GetPlot(city:GetX(), city:GetY())
				for loop, direction in ipairs(direction_types) do
					local adjPlot = Map.PlotDirection(plot:GetX(), plot:GetY(), direction)
					if adjPlot:GetUnit() and adjPlot:GetUnit():GetOwner() ~= playerID then
						local unit = adjPlot:GetUnit()
						local unitOwner = Players[adjPlot:GetUnit():GetOwner()]
						if Teams[player:GetTeam()]:IsAtWar(unitOwner:GetTeam()) and unit:GetUnitCombatType() == GameInfoTypes["UNITCOMBAT_NAVALRANGED"] or unit:GetUnitCombatType() == GameInfoTypes["UNITCOMBAT_NAVALMELEE"] or unit:GetUnitCombatType() == GameInfoTypes["UNITCOMBAT_SUBMARINE"] or unit:GetUnitCombatType() == GameInfoTypes["UNITCOMBAT_CARRIER"] then
							unit:ChangeDamage(30)
						end
					end
				end
			end
		end
	end
end
if bIsActive then
GameEvents.PlayerDoTurn.Add(JFD_MinaaAttrition)
end

function JFD_MinaaNavalProduction(playerID)
	local player = Players[playerID]
	if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_OMAN"] and player:IsAlive() then
		for city in player:Cities() do
			if city:IsHasBuilding(GameInfoTypes["BUILDING_MC_OMANI_MINAA"]) then
				local numDomesticRoutes = JFD_GetNumDomesticRoutesFromThisCity(player, city)
				if city and city:IsHasBuilding(GameInfoTypes["BUILDING_MC_OMANI_MINAA"]) then
					city:SetNumRealBuilding(GameInfoTypes["BUILDING_OMAN_TRAIT"], numDomesticRoutes) 
				end
			end
		end
	end
end

if bIsActive then
	GameEvents.PlayerDoTurn.Add(JFD_MinaaNavalProduction)	
end
