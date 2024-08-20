include("skirmutilities.lua")
include("PlotIterators.lua")


local g_MapGetPlot		= Map.GetPlot




local iBuildingGlassWorkshop = GameInfoTypes["BUILDING_GLASS_WORKSHOP"]
local iResourceGlass = GameInfoTypes["RESOURCE_GLASS"]
local iCivBohemia = GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"]
local iPromotionLogistics = GameInfoTypes["PROMOTION_LOGISTICS"]
local iPromotionTabor = GameInfoTypes["PROMOTION_TABOR"]

-- Bohemia: Logistics Promotion with Tabor Support
function ManageLogisticsPromotion(playerID)
    local player = Players[playerID]
	if (player:IsEverAlive()) then

    for unit in player:Units() do
        if unit:IsCombatUnit() and unit:IsRanged() then
            local hasTaborSupport = false
            local plot = unit:GetPlot()

            -- Check if there is a Tabor unit on the same plot
            for i = 0, plot:GetNumUnits() - 1 do
                local otherUnit = plot:GetUnit(i)
                if otherUnit ~= unit and otherUnit:GetOwner() == unit:GetOwner() and otherUnit:IsHasPromotion(iPromotionTabor) then
                    hasTaborSupport = true
                    break
                end
            end

            -- Grant or remove the Logistics promotion based on Tabor support
            unit:SetHasPromotion(iPromotionLogistics, hasTaborSupport)
        end
    end
	end
end

-- Bohemia: Place Glass Resource near City
-- Bohemia: Place Glass Resource near City, Preferably on a Hill
function PlaceGlassResourceNearCity(city)
    local plotX = city:GetX()
    local plotY = city:GetY()
    local hillPlots = {}
    local otherPlots = {}

    -- Iterate through all plots within 2 tiles of the city
    for dx = -2, 2 do
        for dy = -2, 2 do
            local plot = Map.GetPlotXY(plotX, plotY, dx, dy)
            if plot and not plot:IsCity() and plot:GetResourceType() == -1 then
                local distance = Map.PlotDistance(plotX, plotY, plot:GetX(), plot:GetY())
                if distance <= 2 then
                    if plot:IsHills() then
                        table.insert(hillPlots, plot)
                    else
                        table.insert(otherPlots, plot)
                    end
                end
            end
        end
    end

    -- Prioritize placing the glass resource on a hill
    if #hillPlots > 0 then
        local selectedPlot = hillPlots[Game.Rand(#hillPlots, "Selecting random hill plot for glass resource")]
        selectedPlot:SetResourceType(iResourceGlass, 1)
    elseif #otherPlots > 0 then
        local selectedPlot = otherPlots[Game.Rand(#otherPlots, "Selecting random plot for glass resource")]
        selectedPlot:SetResourceType(iResourceGlass, 1)
    end
end

-- Handle the building completion event
function OnBuildingConstructed(playerID, cityID, buildingType)
    if buildingType == iBuildingGlassWorkshop then
        local player = Players[playerID]
        local city = player:GetCityByID(cityID)
        PlaceGlassResourceNearCity(city)
    end
end


function BohemiaUA(iTeam, iTech, bAdopted)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"] and player:IsAlive() then
			if player:GetTeam() == iTeam then 
				local pCity = player:GetCapitalCity();
				if (iTech == GameInfoTypes["TECH_DRAMA"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MONUMENT"], 1)
				elseif (iTech == GameInfoTypes["TECH_PHILOSOPHY"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_LIBRARY"], 1)
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TEMPLE"], 1)
				elseif (iTech == GameInfoTypes["TECH_IRON_WORKING"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BARRACKS"], 1)
				elseif (iTech == GameInfoTypes["TECH_MACHINERY"]) then 
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_WORKSHOP"], 1)
				elseif (iTech == GameInfoTypes["TECH_EDUCATION"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_UNIVERSITY"], 1)
				elseif (iTech == GameInfoTypes["TECH_INDUSTRIALIZATION"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_FACTORY"], 1)
				elseif (iTech == GameInfoTypes["TECH_GUILDS"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MARKET"], 1)
				elseif (iTech == GameInfoTypes["TECH_ARCHITECTURE"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_OPERA_HOUSE"], 1)
				elseif (iTech == GameInfoTypes["TECH_HORSEBACK_RIDING"]) then
					pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_COLOSSEUM"], 1)
				end
			end
		end
	end
end

-- Add the functions to the appropriate events
if JFD_IsCivilisationActive(iCivBohemia) then
	GameEvents.CityConstructed.Add(OnBuildingConstructed)
	GameEvents.PlayerDoTurn.Add(ManageLogisticsPromotion)
	GameEvents.TeamSetHasTech.Add(BohemiaUA)
end