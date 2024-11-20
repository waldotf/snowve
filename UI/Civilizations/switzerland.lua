include("skirmutilities.lua")
include("PlotIterators.lua")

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

if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_SWISS"]) then
GameEvents.UnitSetXY.Add(Mountaineer);
end