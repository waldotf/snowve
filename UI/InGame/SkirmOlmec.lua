-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Olmec. Runs inside the game core's events on every client, so it must stay deterministic.
-- The Dinosaur promotions Pack Hunter, Thick Hide and Apex Predator can be picked by units with PROMOTION_OLMEC_DINOSAUR
-- only (CanHavePromotion; recon, melee and mounted units of other kinds would see them too), each after the one before
-- (also PromotionPrereq in the data). A Dinosaur upgraded to a Lancer or Cavalry loses PROMOTION_OLMEC_DINOSAUR, keeps the
-- ones it has and can pick no further ones.
-- Dinosaurs of an Olmec player have the hidden PROMOTION_OLMEC_HOME_TERRITORY (MovesChange 1) while they stand in their
-- owner's territory, updated together with the Pack Hunter bonus below. A unit that has not moved yet gets its new
-- maximum moves right away; a unit that already moved keeps its moves until its next turn starts.
-- Dinosaurs trained or bought in a city with an Obsidian Altar get Pack Hunter for free in
-- GameEvents.CityTrained (fired for training, Gold and Faith purchases). The building's TrainedFreePromotion cannot be
-- used: it would reach every unit of the listed combat classes.
-- Its +10% when attacking while a friendly Dinosaur (PROMOTION_OLMEC_DINOSAUR) stands on an adjacent tile: the DLL only
-- has AdjacentMod, which counts any friendly unit, so every unit with PROMOTION_OLMEC_PACK_HUNTER gets or loses the
-- hidden PROMOTION_OLMEC_PACK_HUNTER_BONUS (AttackMod 10) here: when one of its owner's units moves (UnitSetXY), is
-- created, trained, upgraded or killed (UnitPrekill, the dying unit no longer counts), and at the start of each turn of
-- its owner. UnitSetXY fires for every step of every unit, so for players other than the Olmec it and UnitCreated only
-- update when the unit itself is a Dinosaur or has Pack Hunter (a unit gifted to a City-State, for example).
-- CvUnit::kill also fires UnitSetXY, after it took the unit off the map (coordinates below 0, no plot). Nothing is changed
-- then: CvUnit::setMoves reads the unit's plot without checking it, so SetMoves on that unit would crash the game.

local iDinosaur = GameInfoTypes.PROMOTION_OLMEC_DINOSAUR;
local iHomeTerritory = GameInfoTypes.PROMOTION_OLMEC_HOME_TERRITORY;
local iPackHunter = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER;
local iPackBonus = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER_BONUS;
local iThickHide = GameInfoTypes.PROMOTION_OLMEC_THICK_HIDE;
local iApexPredator = GameInfoTypes.PROMOTION_OLMEC_APEX_PREDATOR;
local iAltar = GameInfoTypes.BUILDING_OLMEC_OBSIDIAN_ALTAR;
local iOlmec = GameInfoTypes.CIVILIZATION_OLMEC;

local function UpdateHomeTerritoryPromotion( pUnit, pPlayer )
	if not pUnit:IsHasPromotion( iDinosaur ) then
		return;
	end
	local pPlot = pUnit:GetPlot();
	if pPlot == nil then
		return;
	end
	local bWanted = pPlayer:GetCivilizationType() == iOlmec and pPlot:GetOwner() == pPlayer:GetID();
	if pUnit:IsHasPromotion( iHomeTerritory ) ~= bWanted then
		local iOldMoves = pUnit:MaxMoves();
		local bFullMoves = pUnit:GetMoves() >= iOldMoves;
		pUnit:SetHasPromotion( iHomeTerritory, bWanted );
		if bFullMoves then
			pUnit:SetMoves( pUnit:MaxMoves() );
		end
	end
end

local function HasDinosaurNeighbor( pUnit, iOwner, iExcluded )
	local iX, iY = pUnit:GetX(), pUnit:GetY();
	for iDirection = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1 do
		local pPlot = Map.PlotDirection( iX, iY, iDirection );
		if pPlot ~= nil then
			for i = 0, pPlot:GetNumUnits() - 1 do
				local pOther = pPlot:GetUnit( i );
				if pOther ~= nil and pOther:GetOwner() == iOwner and pOther:GetID() ~= iExcluded
						and pOther:IsHasPromotion( iDinosaur ) then
					return true;
				end
			end
		end
	end
	return false;
end

local function UpdatePlayer( iPlayer, iExcluded )
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	for pUnit in pPlayer:Units() do
		UpdateHomeTerritoryPromotion( pUnit, pPlayer );
		if pUnit:IsHasPromotion( iPackHunter ) then
			local bWanted = pUnit:GetID() ~= iExcluded and pUnit:GetPlot() ~= nil
				and HasDinosaurNeighbor( pUnit, iPlayer, iExcluded );
			if pUnit:IsHasPromotion( iPackBonus ) ~= bWanted then
				pUnit:SetHasPromotion( iPackBonus, bWanted );
			end
		end
	end
end

local function NeedsUpdate( iPlayer, iUnit )
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return false;
	end
	if pPlayer:GetCivilizationType() == iOlmec then
		return true;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	return pUnit ~= nil and ( pUnit:IsHasPromotion( iDinosaur ) or pUnit:IsHasPromotion( iPackHunter ) );
end

function SkirmOlmecUnitSetXY( iPlayer, iUnit, iX, iY )
	if iX < 0 or iY < 0 or not NeedsUpdate( iPlayer, iUnit ) then
		return;
	end
	UpdatePlayer( iPlayer, -1 );
end
GameEvents.UnitSetXY.Add( SkirmOlmecUnitSetXY );

function SkirmOlmecUnitCreated( iPlayer, iUnit )
	if NeedsUpdate( iPlayer, iUnit ) then
		UpdatePlayer( iPlayer, -1 );
	end
end
GameEvents.UnitCreated.Add( SkirmOlmecUnitCreated );

function SkirmOlmecUnitUpgraded( iPlayer, iOldUnit, iNewUnit )
	UpdatePlayer( iPlayer, iOldUnit );
end
GameEvents.UnitUpgraded.Add( SkirmOlmecUnitUpgraded );

function SkirmOlmecUnitPrekill( iPlayer, iUnit )
	UpdatePlayer( iPlayer, iUnit );
end
GameEvents.UnitPrekill.Add( SkirmOlmecUnitPrekill );

function SkirmOlmecDoTurn( iPlayer )
	UpdatePlayer( iPlayer, -1 );
end
GameEvents.PlayerDoTurn.Add( SkirmOlmecDoTurn );

function SkirmOlmecCityTrained( iPlayer, iCity, iUnit )
	local pPlayer = Players[ iPlayer ];
	local pCity = pPlayer and pPlayer:GetCityByID( iCity );
	local pUnit = pPlayer and pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil then
		UpdateHomeTerritoryPromotion( pUnit, pPlayer );
	end
	if pCity == nil or pUnit == nil or not pUnit:IsHasPromotion( iDinosaur ) or not pCity:IsHasBuilding( iAltar ) then
		return;
	end
	if not pUnit:IsHasPromotion( iPackHunter ) then
		pUnit:SetHasPromotion( iPackHunter, true );
	end
	UpdatePlayer( iPlayer, -1 );
end
GameEvents.CityTrained.Add( SkirmOlmecCityTrained );

function SkirmOlmecCanHavePromotion( iPlayer, iUnit, iPromotion )
	if iPromotion ~= iPackHunter and iPromotion ~= iThickHide and iPromotion ~= iApexPredator then
		return true;
	end
	local pPlayer = Players[ iPlayer ];
	local pUnit = pPlayer and pPlayer:GetUnitByID( iUnit );
	if pUnit == nil or not pUnit:IsHasPromotion( iDinosaur ) then
		return false;
	end
	if iPromotion == iPackHunter then
		return true;
	elseif iPromotion == iThickHide then
		return pUnit:IsHasPromotion( iPackHunter );
	else
		return pUnit:IsHasPromotion( iPackHunter ) and pUnit:IsHasPromotion( iThickHide );
	end
end
GameEvents.CanHavePromotion.Add( SkirmOlmecCanHavePromotion );
