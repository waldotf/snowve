include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_CHILE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
if bIsActive then
GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
	print("working: chile ontechbonus")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CHILE"] then
			if player:GetTeam() == iTeam then
				if (iTech == GameInfoTypes["TECH_OPTICS"]) then
					local pCity = player:GetCapitalCity();
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CHILE_TRAIT"], 1);
				end
			end
		end
	end
end);
end

local oldUnitID = GameInfo.Units.UNIT_GREAT_ADMIRAL.ID
local newUnitID = GameInfo.Units.UNIT_CHILE_GREAT_ADMIRAL.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_CHILE"].ID
replaceUnitType(oldUnitID, newUnitID, iCiv, iCivType)
