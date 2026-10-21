-- Skirm Atlantis. Runs inside the game core's events on every client, so it must stay deterministic.
-- City of Riches: River tiles give +1 Gold after Civil Service. Traits cannot unlock a building in every city by tech,
-- so each city of an Atlantis player gets the hidden BUILDING_ATLANTIS_RIVER_GOLD (Building_RiverPlotYieldChanges)
-- once its team knows Civil Service.
-- River Guardian: +20% Combat Strength on River tiles. Promotions cannot check rivers, so PROMOTION_ATLANTIS_RIVERBANK
-- is added while a unit with PROMOTION_ATLANTIS_RIVER_GUARDIAN stands on a River tile and removed when it leaves.
-- City of Riches, trade: internal land routes of Atlantis bring as much Food and Production as sea routes. A sea route
-- brings a base value once more than a land route (see SkirmAtlantisTrade.lua). Each city of an Atlantis player gets
-- hidden BUILDING_ATLANTIS_TRADE_FOOD / _PRODUCTION copies (+1 each) for that difference over its incoming internal land
-- routes. The city adds its route yields in hundredths and rounds the total down, so the copies are the rounded-down
-- sea total minus the rounded-down land total (3.5 Food + 4 copies = 7, like a Cargo Ship). City % modifiers apply to the
-- copies too, but not to route yields. Updated in the second UnitPrekill call of the trade unit (when doDelayedDeath
-- removes it; makeTradeRoute has created the route by then), so the extra counts from the turn the route starts, and at
-- turn end. International Gold needs nothing: this DLL gives sea routes no extra Gold.
-- When a land route ends, the DLL always gives back a plain UNIT_CARAVAN (CvPlayerTrade::GetTradeUnit). Atlantis players
-- get an Atlantean Cargo Ship in its place right away (UnitCreated fires at the end of CvUnit::init, and the trade code
-- does not use the returned unit), and at turn end for any Caravan that slipped through. Removing the Caravan updates the
-- trade copies too, after the ended route is gone.

include( "SkirmAtlantisTrade" );

local iCivilService = GameInfoTypes.TECH_CIVIL_SERVICE;
local iRiverGold = GameInfoTypes.BUILDING_ATLANTIS_RIVER_GOLD;
local iGuardian = GameInfoTypes.PROMOTION_ATLANTIS_RIVER_GUARDIAN;
local iRiverbank = GameInfoTypes.PROMOTION_ATLANTIS_RIVERBANK;
local iTradeFood = GameInfoTypes.BUILDING_ATLANTIS_TRADE_FOOD;
local iTradeProduction = GameInfoTypes.BUILDING_ATLANTIS_TRADE_PRODUCTION;
local iCaravan = GameInfoTypes.UNIT_CARAVAN;
local iCargoShip = GameInfoTypes.UNIT_ATLANTIS_CARGO_SHIP;

local IsAtlantis = SkirmAtlantisTrade.IsAtlantis;

local function UpdateRiverGold( pPlayer )
	if not IsAtlantis( pPlayer ) then
		return;
	end
	local iWanted = 0;
	if Teams[ pPlayer:GetTeam() ]:IsHasTech( iCivilService ) then
		iWanted = 1;
	end
	for pCity in pPlayer:Cities() do
		if pCity:GetNumRealBuilding( iRiverGold ) ~= iWanted then
			pCity:SetNumRealBuilding( iRiverGold, iWanted );
		end
	end
end

local function SetTradeCopies( pCity, iBuilding, iLand, iBonus )
	local iWanted = math.floor( ( iLand + iBonus ) / 100 ) - math.floor( iLand / 100 );
	if pCity:GetNumRealBuilding( iBuilding ) ~= iWanted then
		pCity:SetNumRealBuilding( iBuilding, iWanted );
	end
end

local function UpdateTradeBonus( pPlayer )
	local iPlayer = pPlayer:GetID();
	local iFoodBonus = SkirmAtlantisTrade.GetSeaBonusTimes100( pPlayer, YieldTypes.YIELD_FOOD );
	local iProductionBonus = SkirmAtlantisTrade.GetSeaBonusTimes100( pPlayer, YieldTypes.YIELD_PRODUCTION );
	local tFood, tFoodRoutes, tProduction, tProductionRoutes = {}, {}, {}, {};
	for _, route in ipairs( pPlayer:GetTradeRoutes() ) do
		if route.Domain == DomainTypes.DOMAIN_LAND and route.ToID == iPlayer and route.ToCity ~= nil then
			local iCity = route.ToCity:GetID();
			if route.ToFood > 0 then
				tFood[ iCity ] = ( tFood[ iCity ] or 0 ) + route.ToFood;
				tFoodRoutes[ iCity ] = ( tFoodRoutes[ iCity ] or 0 ) + 1;
			elseif route.ToProduction > 0 then
				tProduction[ iCity ] = ( tProduction[ iCity ] or 0 ) + route.ToProduction;
				tProductionRoutes[ iCity ] = ( tProductionRoutes[ iCity ] or 0 ) + 1;
			end
		end
	end
	for pCity in pPlayer:Cities() do
		local iCity = pCity:GetID();
		SetTradeCopies( pCity, iTradeFood, tFood[ iCity ] or 0, ( tFoodRoutes[ iCity ] or 0 ) * iFoodBonus );
		SetTradeCopies( pCity, iTradeProduction, tProduction[ iCity ] or 0, ( tProductionRoutes[ iCity ] or 0 ) * iProductionBonus );
	end
end

local function ReplaceCaravan( pPlayer, pCaravan )
	local pShip = pPlayer:InitUnit( iCargoShip, pCaravan:GetX(), pCaravan:GetY() );
	if pShip ~= nil then
		pCaravan:Kill( true, -1 );
	end
end

local function ReplaceCaravans( pPlayer )
	local tCaravans = {};
	for pUnit in pPlayer:Units() do
		if pUnit:GetUnitType() == iCaravan and not pUnit:IsDelayedDeath() then
			table.insert( tCaravans, pUnit );
		end
	end
	for _, pCaravan in ipairs( tCaravans ) do
		ReplaceCaravan( pPlayer, pCaravan );
	end
end

local function UpdateRiverbank( pUnit )
	local bOnRiver = false;
	if pUnit:IsHasPromotion( iGuardian ) then
		local pPlot = pUnit:GetPlot();
		bOnRiver = pPlot ~= nil and pPlot:IsRiver();
	end
	if pUnit:IsHasPromotion( iRiverbank ) ~= bOnRiver then
		pUnit:SetHasPromotion( iRiverbank, bOnRiver );
	end
end

function SkirmAtlantisDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if not IsAtlantis( pPlayer ) then
		return;
	end
	UpdateRiverGold( pPlayer );
	UpdateTradeBonus( pPlayer );
	ReplaceCaravans( pPlayer );
	for pUnit in pPlayer:Units() do
		UpdateRiverbank( pUnit );
	end
end
GameEvents.PlayerDoTurn.Add( SkirmAtlantisDoTurn );

function SkirmAtlantisUnitCreated( iPlayer, iUnit )
	local pPlayer = Players[ iPlayer ];
	if not IsAtlantis( pPlayer ) then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil and pUnit:GetUnitType() == iCaravan then
		ReplaceCaravan( pPlayer, pUnit );
	end
end
GameEvents.UnitCreated.Add( SkirmAtlantisUnitCreated );

function SkirmAtlantisUnitPrekill( iPlayer, iUnit, iUnitType, iX, iY, bDelay )
	if bDelay or ( iUnitType ~= iCaravan and iUnitType ~= iCargoShip ) then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if IsAtlantis( pPlayer ) then
		UpdateTradeBonus( pPlayer );
	end
end
GameEvents.UnitPrekill.Add( SkirmAtlantisUnitPrekill );

function SkirmAtlantisTechResearched( iTeam, iTech, iChange )
	if iTech ~= iCivilService then
		return;
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:GetTeam() == iTeam then
			UpdateRiverGold( pPlayer );
		end
	end
end
GameEvents.TeamTechResearched.Add( SkirmAtlantisTechResearched );

function SkirmAtlantisCityFounded( iPlayer, iX, iY )
	UpdateRiverGold( Players[ iPlayer ] );
end
GameEvents.PlayerCityFounded.Add( SkirmAtlantisCityFounded );

function SkirmAtlantisCityCaptured( iOldOwner, bIsCapital, iX, iY, iNewOwner )
	UpdateRiverGold( Players[ iNewOwner ] );
end
GameEvents.CityCaptureComplete.Add( SkirmAtlantisCityCaptured );

function SkirmAtlantisUnitSetXY( iPlayer, iUnit, iX, iY )
	if iX < 0 or iY < 0 then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil then
		UpdateRiverbank( pUnit );
	end
end
GameEvents.UnitSetXY.Add( SkirmAtlantisUnitSetXY );
