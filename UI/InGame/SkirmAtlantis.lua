-- Skirm Atlantis. Runs inside the game core's events on every client, so it must stay deterministic.
-- City of Riches: River tiles give +1 Gold after Civil Service. Traits cannot unlock a building in every city by tech,
-- so each city of an Atlantis player gets the hidden BUILDING_ATLANTIS_RIVER_GOLD (Building_RiverPlotYieldChanges)
-- once its team knows Civil Service.
-- River Guardian: +20% Combat Strength on River tiles. Promotions cannot check rivers, so PROMOTION_ATLANTIS_RIVERBANK
-- is added while a unit with PROMOTION_ATLANTIS_RIVER_GUARDIAN stands on a River tile and removed when it leaves.
-- City of Riches, trade: the Atlantean Cargo Ship is a land unit, so its Trade Routes are land routes, and the DLL doubles
-- the Food and Production of internal routes only for sea routes (domain modifier, multiplied in). Each city of an
-- Atlantis player gets hidden BUILDING_ATLANTIS_TRADE_FOOD / _PRODUCTION copies worth what its incoming internal land
-- routes bring (rounded down), so they yield as much as a Cargo Ship's. PlayerDoTurn runs after the cities grew, so the
-- extra starts and ends one turn after the route. International Gold needs nothing: this DLL applies the domain modifier
-- before it sets the base value, so land and sea routes give the same Gold.
-- When a land route ends, the DLL always gives back a plain UNIT_CARAVAN (CvPlayerTrade::GetTradeUnit). Atlantis players
-- get an Atlantean Cargo Ship in its place right away (UnitCreated fires at the end of CvUnit::init, and the trade code
-- does not use the returned unit), and at turn end for any Caravan that slipped through.

local TRAIT = "TRAIT_ATLANTIS";
local iCivilService = GameInfoTypes.TECH_CIVIL_SERVICE;
local iRiverGold = GameInfoTypes.BUILDING_ATLANTIS_RIVER_GOLD;
local iGuardian = GameInfoTypes.PROMOTION_ATLANTIS_RIVER_GUARDIAN;
local iRiverbank = GameInfoTypes.PROMOTION_ATLANTIS_RIVERBANK;
local iTradeFood = GameInfoTypes.BUILDING_ATLANTIS_TRADE_FOOD;
local iTradeProduction = GameInfoTypes.BUILDING_ATLANTIS_TRADE_PRODUCTION;
local iCaravan = GameInfoTypes.UNIT_CARAVAN;
local iCargoShip = GameInfoTypes.UNIT_ATLANTIS_CARGO_SHIP;

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = TRAIT } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

local function IsAtlantis( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and tLeaders[ pPlayer:GetLeaderType() ] == true;
end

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

local function UpdateTradeBonus( pPlayer )
	local iPlayer = pPlayer:GetID();
	local tFood = {};
	local tProduction = {};
	for _, route in ipairs( pPlayer:GetTradeRoutes() ) do
		if route.Domain == DomainTypes.DOMAIN_LAND and route.ToID == iPlayer and route.ToCity ~= nil then
			local iCity = route.ToCity:GetID();
			tFood[ iCity ] = ( tFood[ iCity ] or 0 ) + route.ToFood;
			tProduction[ iCity ] = ( tProduction[ iCity ] or 0 ) + route.ToProduction;
		end
	end
	for pCity in pPlayer:Cities() do
		local iCity = pCity:GetID();
		local iFood = math.floor( ( tFood[ iCity ] or 0 ) / 100 );
		local iProduction = math.floor( ( tProduction[ iCity ] or 0 ) / 100 );
		if pCity:GetNumRealBuilding( iTradeFood ) ~= iFood then
			pCity:SetNumRealBuilding( iTradeFood, iFood );
		end
		if pCity:GetNumRealBuilding( iTradeProduction ) ~= iProduction then
			pCity:SetNumRealBuilding( iTradeProduction, iProduction );
		end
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
