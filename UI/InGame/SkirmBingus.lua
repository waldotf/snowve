-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Bingus. Runs inside the game core's events on every client, so it must stay deterministic.
-- Bingus: +1 Happiness from cities on rivers, like the Sacred Waters belief. Traits have no Happiness per River city,
-- so each city of a Bingus player whose tile is on a River holds the hidden BUILDING_BINGUS_RIVER (Happiness 1, local
-- Happiness capped at the city's population like Sacred Waters). It is NeverCapture, so a conquered city loses it;
-- it is set when a city is founded or captured, at the start of each turn of the owner and when this script loads.
-- Bingus Colosseum: +2 Production and +1 Food while the city has no Granary. Buildings cannot require a missing
-- building, so a city with a Bingus Colosseum and no building of the Granary class holds the hidden
-- BUILDING_BINGUS_COLOSSEUM_PRODUCTION (+2 Production, +1 Food), whoever owns it, like any building effect. Updated
-- when a building is built, bought or sold, the city is captured (the copy is NeverCapture, the Colosseum may survive), at
-- the start of each turn of the owner and when this script loads.

local iBingus = GameInfoTypes.CIVILIZATION_BINGUS;
local iRiverHappiness = GameInfoTypes.BUILDING_BINGUS_RIVER;
local iColosseum = GameInfoTypes.BUILDING_BINGUS_COLOSSEUM;
local iColosseumProduction = GameInfoTypes.BUILDING_BINGUS_COLOSSEUM_PRODUCTION;

local tGranaries = {};
for row in GameInfo.Buildings{ BuildingClass = "BUILDINGCLASS_GRANARY" } do
	table.insert( tGranaries, row.ID );
end
local tWatched = { [ iColosseum ] = true };
for _, iBuilding in ipairs( tGranaries ) do
	tWatched[ iBuilding ] = true;
end

local function IsBingus( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iBingus;
end

local function SetCount( pCity, iBuilding, iWanted )
	if pCity:GetNumRealBuilding( iBuilding ) ~= iWanted then
		pCity:SetNumRealBuilding( iBuilding, iWanted );
	end
end

local function HasGranary( pCity )
	for _, iBuilding in ipairs( tGranaries ) do
		if pCity:IsHasBuilding( iBuilding ) then
			return true;
		end
	end
	return false;
end

local function UpdateCity( pCity )
	if pCity == nil then
		return;
	end
	local iRiver = 0;
	if IsBingus( Players[ pCity:GetOwner() ] ) and pCity:Plot():IsRiver() then
		iRiver = 1;
	end
	SetCount( pCity, iRiverHappiness, iRiver );
	local iProduction = 0;
	if pCity:IsHasBuilding( iColosseum ) and not HasGranary( pCity ) then
		iProduction = 1;
	end
	SetCount( pCity, iColosseumProduction, iProduction );
end

local function UpdateCityAt( iX, iY )
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot ~= nil then
		UpdateCity( pPlot:GetPlotCity() );
	end
end

local function UpdatePlayer( pPlayer )
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	for pCity in pPlayer:Cities() do
		UpdateCity( pCity );
	end
end

function SkirmBingusDoTurn( iPlayer )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmBingusDoTurn );

function SkirmBingusCityFounded( iPlayer, iX, iY )
	UpdateCityAt( iX, iY );
end
GameEvents.PlayerCityFounded.Add( SkirmBingusCityFounded );

function SkirmBingusCityCaptured( iOldOwner, bIsCapital, iX, iY )
	UpdateCityAt( iX, iY );
end
GameEvents.CityCaptureComplete.Add( SkirmBingusCityCaptured );

local function UpdateCityOf( iPlayer, iCity, iBuilding )
	if not tWatched[ iBuilding ] then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil then
		UpdateCity( pPlayer:GetCityByID( iCity ) );
	end
end

function SkirmBingusCityConstructed( iPlayer, iCity, iBuilding )
	UpdateCityOf( iPlayer, iCity, iBuilding );
end
GameEvents.CityConstructed.Add( SkirmBingusCityConstructed );

function SkirmBingusCitySoldBuilding( iPlayer, iCity, iBuilding )
	UpdateCityOf( iPlayer, iCity, iBuilding );
end
GameEvents.CitySoldBuilding.Add( SkirmBingusCitySoldBuilding );

for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	UpdatePlayer( Players[ iPlayer ] );
end
