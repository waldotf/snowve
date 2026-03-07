include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_LITE_MOOR"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function MoorsEraUA(playerID)
	for playerID, player in pairs(Players) do
			local player = Players[playerID];
			local pCity = player:GetCapitalCity();
			if pCity ~= nil then
				if (player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_LITE_MOOR"] and player:GetCurrentEra() == GameInfoTypes["ERA_MEDIEVAL"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT"], 1);
					for pCity in player:Cities() do
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT"], 1);
					end
				else
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT"], 0);
					for pCity in player:Cities() do
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT"], 0);
					end
				end
			end
	end
end
function MoorsEraUA2(playerID)
	for playerID, player in pairs(Players) do
			local player = Players[playerID];
			local pCity = player:GetCapitalCity();
			if pCity ~= nil then
				if (player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_LITE_MOOR"] and player:GetCurrentEra() == GameInfoTypes["ERA_RENAISSANCE"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT2"], 1);
					for pCity in player:Cities() do
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT2"], 1);
					end
				else
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT2"], 0);
					for pCity in player:Cities() do
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MOORS_TRAIT2"], 0);
					end
				end
			end
	end
end

if bIsActive then
GameEvents.PlayerDoTurn.Add(MoorsEraUA2)
GameEvents.PlayerDoTurn.Add(MoorsEraUA)
end
