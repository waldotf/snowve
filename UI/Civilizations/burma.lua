-- Burma Aahkyayhkya Sai (Unique Settler)
-- Removes 1 population from city when trained
-- Author: guac
-- Date: 2026-01-19

include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_BURMA"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local burmaSettlerID = GameInfoTypes["UNIT_BURMA_SETTLER"]

function BurmaSettlerPopulationCost(playerID, cityID, unitID)
	local player = Players[playerID]
	local unit = player:GetUnitByID(unitID)
	local unitType = unit:GetUnitType()
	if unitType == burmaSettlerID and player:GetCivilizationType() == iCiv then
		local city = player:GetCityByID(cityID)

		local currentPop = city:GetPopulation()
		if currentPop > 1 then
			city:SetPopulation(currentPop - 1, true)
		end
	end
end

if bIsActive then
	print("Burma is active - registering settler population cost event")
	GameEvents.CityTrained.Add(BurmaSettlerPopulationCost)
end
