-- Skirm Olmec. Runs inside the game core's events on every client, so it must stay deterministic.
-- Pack Hunter, the first Dinosaur promotion, can be picked by Dinosaurs only (CanHavePromotion; recon, melee and mounted
-- units of other kinds would see it too). Dinosaurs trained or bought in a city with an Obsidian Altar get it for free in
-- GameEvents.CityTrained (fired for training, Gold and Faith purchases). The building's TrainedFreePromotion cannot be
-- used: it would reach every unit of the listed combat classes.
-- Its +10% when attacking while a friendly Dinosaur (PROMOTION_OLMEC_DINOSAUR) stands on an adjacent tile: the DLL only
-- has AdjacentMod, which counts any friendly unit, so every unit with PROMOTION_OLMEC_PACK_HUNTER gets or loses the
-- hidden PROMOTION_OLMEC_PACK_HUNTER_BONUS (AttackMod 10) here: when one of its owner's units moves (UnitSetXY), is
-- created, trained, upgraded or killed (UnitPrekill, the dying unit no longer counts), and at the start of each turn of
-- its owner.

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
	local bWanted = pPlayer:GetCivilizationType() == iOlmec and pPlot ~= nil
		and pPlot:GetOwner() == pPlayer:GetID() or false;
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

function SkirmOlmecUnitSetXY( iPlayer, iUnit, iX, iY )
	UpdatePlayer( iPlayer, -1 );
end
GameEvents.UnitSetXY.Add( SkirmOlmecUnitSetXY );

function SkirmOlmecUnitCreated( iPlayer, iUnit )
	UpdatePlayer( iPlayer, -1 );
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
