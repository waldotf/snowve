include("skirmutilities.lua")

local unitSkaldID = GameInfoTypes["UNIT_SKALD"]
local buildingSkaldID = GameInfoTypes["BUILDING_SKALD_DUMMY"]

function SkaldGarrison(playerID)
	local player = Players[playerID]
	if player:IsEverAlive()then
		for city in player:Cities() do
			local skaldIsHere = false
			for city in player:Cities() do
				local plot = city:Plot()
				for i = 0, plot:GetNumUnits() - 1, 1 do
					if plot:GetUnit(i):GetUnitType() == unitSkaldID then
						skaldIsHere = true
						break
					end
				end
					
				if skaldIsHere then
					if not city:IsHasBuilding(buildingSkaldID) then
						city:SetNumRealBuilding(buildingSkaldID, 1)
					end
				else
					if city:IsHasBuilding(buildingSkaldID) then
						city:SetNumRealBuilding(buildingSkaldID, 0)
					end
				end
			end
		end
	end	
end

if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_JFD_ICELAND_ARNARSON"]) then
GameEvents.PlayerDoTurn.Add(SkaldGarrison)
end