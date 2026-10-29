-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm R'lyeh. Runs inside the game core's events on every client, so it must stay deterministic.
-- Blood Shrine: +1 Science for every 3 Citizens, at most 2. Building_YieldChangesPerPop has no cap, so a city with a
-- Blood Shrine holds that many copies of the hidden BUILDING_RLYEH_BLOOD_SHRINE_SCIENCE (+1 Science each), whoever owns
-- it, like any building effect. Updated when the population changes (SetPopulation), the Blood Shrine is built, bought
-- or sold, the city is captured (the copies are NeverCapture, the Blood Shrine may survive) and at the start of each
-- turn of the owner.
-- Amorphous (Shoggoth, kept on upgrade): no Cover I or II. CanHavePromotion keeps them out of the promotion choice. A
-- Swordsman that already has them keeps them when it is upgraded into a Shoggoth, so they are taken away and the unit
-- gets one level back for each, to choose another promotion. CvUnit::DoUpgrade fires UnitUpgraded before convert copies
-- the promotions, then kills the old unit (DLL source on the snowve branch): its UnitPrekill finds the converted unit on
-- the same plot. Goody hut upgrades convert before UnitUpgraded. The start of each turn checks all units once more.
-- Cover is free only for other civs' unique units, so every Cover of an R'lyeh unit was chosen with a level.

local iRlyeh = GameInfoTypes.CIVILIZATION_RLYEH;
local iBloodShrine = GameInfoTypes.BUILDING_RLYEH_BLOOD_SHRINE;
local iShrineScience = GameInfoTypes.BUILDING_RLYEH_BLOOD_SHRINE_SCIENCE;
local iAmorphous = GameInfoTypes.PROMOTION_RLYEH_AMORPHOUS;
local tCover = { GameInfoTypes.PROMOTION_COVER_2, GameInfoTypes.PROMOTION_COVER_1 };
local tIsCover = {};
for _, iPromotion in ipairs( tCover ) do
	tIsCover[ iPromotion ] = true;
end

local function IsRlyeh( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iRlyeh;
end

local function UpdateShrineScience( pCity )
	if pCity == nil then
		return;
	end
	local iWanted = 0;
	if pCity:IsHasBuilding( iBloodShrine ) then
		iWanted = math.min( 2, math.floor( pCity:GetPopulation() / 3 ) );
	end
	if pCity:GetNumRealBuilding( iShrineScience ) ~= iWanted then
		pCity:SetNumRealBuilding( iShrineScience, iWanted );
	end
end

local function UpdateShrineScienceAt( iX, iY )
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot ~= nil then
		UpdateShrineScience( pPlot:GetPlotCity() );
	end
end

local function RemoveCover( pUnit )
	if pUnit == nil or not pUnit:IsHasPromotion( iAmorphous ) then
		return;
	end
	local iRemoved = 0;
	for _, iPromotion in ipairs( tCover ) do
		if pUnit:IsHasPromotion( iPromotion ) then
			pUnit:SetHasPromotion( iPromotion, false );
			iRemoved = iRemoved + 1;
		end
	end
	if iRemoved > 0 then
		pUnit:SetLevel( math.max( 1, pUnit:GetLevel() - iRemoved ) );
		pUnit:SetPromotionReady( pUnit:GetExperience() >= pUnit:ExperienceNeeded() and pUnit:CanAcquirePromotionAny() );
	end
end

function SkirmRlyehDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	for pCity in pPlayer:Cities() do
		UpdateShrineScience( pCity );
	end
	if IsRlyeh( pPlayer ) then
		for pUnit in pPlayer:Units() do
			RemoveCover( pUnit );
		end
	end
end
GameEvents.PlayerDoTurn.Add( SkirmRlyehDoTurn );

function SkirmRlyehSetPopulation( iX, iY, iOldPopulation, iNewPopulation )
	UpdateShrineScienceAt( iX, iY );
end
GameEvents.SetPopulation.Add( SkirmRlyehSetPopulation );

local function UpdateShrineScienceOf( iPlayer, iCity, iBuilding )
	if iBuilding ~= iBloodShrine then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil then
		UpdateShrineScience( pPlayer:GetCityByID( iCity ) );
	end
end

function SkirmRlyehCityConstructed( iPlayer, iCity, iBuilding )
	UpdateShrineScienceOf( iPlayer, iCity, iBuilding );
end
GameEvents.CityConstructed.Add( SkirmRlyehCityConstructed );

function SkirmRlyehCitySoldBuilding( iPlayer, iCity, iBuilding )
	UpdateShrineScienceOf( iPlayer, iCity, iBuilding );
end
GameEvents.CitySoldBuilding.Add( SkirmRlyehCitySoldBuilding );

function SkirmRlyehCityCaptured( iOldOwner, bIsCapital, iX, iY )
	UpdateShrineScienceAt( iX, iY );
end
GameEvents.CityCaptureComplete.Add( SkirmRlyehCityCaptured );

function SkirmRlyehCanHavePromotion( iPlayer, iUnit, iPromotion )
	if not tIsCover[ iPromotion ] then
		return true;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return true;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	return pUnit == nil or not pUnit:IsHasPromotion( iAmorphous );
end
GameEvents.CanHavePromotion.Add( SkirmRlyehCanHavePromotion );

function SkirmRlyehUnitUpgraded( iPlayer, iOldUnit, iNewUnit )
	local pPlayer = Players[ iPlayer ];
	if IsRlyeh( pPlayer ) then
		RemoveCover( pPlayer:GetUnitByID( iNewUnit ) );
	end
end
GameEvents.UnitUpgraded.Add( SkirmRlyehUnitUpgraded );

function SkirmRlyehUnitPrekill( iPlayer, iUnit, iUnitType, iX, iY )
	if not IsRlyeh( Players[ iPlayer ] ) then
		return;
	end
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot == nil then
		return;
	end
	for i = 0, pPlot:GetNumUnits() - 1 do
		local pUnit = pPlot:GetUnit( i );
		if pUnit ~= nil and pUnit:GetOwner() == iPlayer and pUnit:GetID() ~= iUnit then
			RemoveCover( pUnit );
		end
	end
end
GameEvents.UnitPrekill.Add( SkirmRlyehUnitPrekill );
