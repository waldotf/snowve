include("snowveutilities.lua")
include("PlotIterators")

-- Switzerland policies
-- Author: Ashwin (copying from Lekmod 31.9)
-- DateCreated: 9/14/2023


local civSwiss = GameInfoTypes["CIVILIZATION_SWISS"];
local skiResort = GameInfoTypes["BUILDING_SWISS_SKI_RESORT"];
-- Switzerland, or a Las Vegas that rolled the Ski Resort
local swissIsActive = SnowveIsUniqueBuildingActive(civSwiss, skiResort);
local skiResortM = GameInfoTypes["BUILDING_SWISS_SKI_RESORT_MOUNTAIN"];

local swissTrait = GameInfoTypes["BUILDING_SWISS_TRAIT"];

local mountaineer = GameInfoTypes["PROMOTION_SWISS_MOUNTAINEER"];
local mountaineerActive = GameInfoTypes["PROMOTION_SWISS_MOUNTAINEER_ACTIVE"];

local reislaufer = GameInfoTypes["UNIT_SWISS_REISLAUFER"];

function Mountaineer(playerID, unitID, x, y)
	local player = Players[playerID];
	local unit = player:GetUnitByID(unitID);
	
	if unit:IsHasPromotion(mountaineer) then
		local pPlot = Map.GetPlot(unit:GetX(),unit:GetY());
			
		local isNearMountain = false;
			
		for pAdjacentPlot in PlotAreaSweepIterator(pPlot, 1, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
			if pAdjacentPlot:IsMountain() then
				isNearMountain = true;
			end
			if isNearMountain then
				break;
			end
		end
		
		if isNearMountain then
			unit:SetHasPromotion(mountaineerActive, true);
		else
			unit:SetHasPromotion(mountaineerActive, false);
		end
	end	
end

function SkiResortMountainCheck(playerID, cityID, buildingID)
	local player = Players[playerID]
	if player:IsAlive() and SnowvePlayerHasUniqueBuilding(player, skiResort) then 
    local city = player:GetCityByID(cityID)
		if buildingID == skiResort then
            adjacentMountains = 0
            local pPlot = Map.GetPlot(city:GetX(),city:GetY())
            for pAdjacentPlot in PlotAreaSweepIterator(pPlot, 2, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
                if pAdjacentPlot:IsMountain() then
                    adjacentMountains = adjacentMountains + 1
                end
            end
            city:SetNumRealBuilding(skiResortM, adjacentMountains)
        end

	end
end

if swissIsActive then
-- Moved into the DLL (CvUnit.cpp DoSnowveCivUnitMoveEffects): UnitSetXY fired on every step of every unit.
GameEvents.CityConstructed.Add(SkiResortMountainCheck)
end