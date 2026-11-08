-- Skirm Quebec. Runs inside the game core's construction checks on every client, so it must stay deterministic.
-- Cabane a Sucre: can only be built or bought in a city that owns a Lumbermill (pillaged or not). A city owns the tiles
-- whose GetCityPurchaseID is its ID. The trait's Gold spent and border yields are in the DLL (Trait_GoldSpentYieldChanges,
-- Trait_BorderCivCityYieldChanges, Trait_OwnBorderCityYieldChanges).

local iCabane = GameInfoTypes.BUILDING_CABANE;
local iLumbermill = GameInfoTypes.IMPROVEMENT_LUMBERMILL;

local function OwnsLumbermill( pCity, iPlayer )
	local iCity = pCity:GetID();
	for i = 0, pCity:GetNumCityPlots() - 1 do
		local pPlot = pCity:GetCityIndexPlot( i );
		if pPlot ~= nil and pPlot:GetImprovementType() == iLumbermill
			and pPlot:GetOwner() == iPlayer and pPlot:GetCityPurchaseID() == iCity then
			return true;
		end
	end
	return false;
end

function SkirmQuebecCityCanConstruct( iPlayer, iCity, iBuilding )
	if iBuilding ~= iCabane then
		return true;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return true;
	end
	local pCity = pPlayer:GetCityByID( iCity );
	if pCity == nil then
		return true;
	end
	return OwnsLumbermill( pCity, iPlayer );
end
GameEvents.CityCanConstruct.Add( SkirmQuebecCityCanConstruct );
