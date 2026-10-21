-- Skirm Olmec. Runs inside the game core's events on every client, so it must stay deterministic.
-- Pack Hunter: +10% when attacking while a friendly Dinosaur (PROMOTION_OLMEC_DINOSAUR) stands on an adjacent tile. The DLL
-- only has AdjacentMod, which counts any friendly unit, so every unit with PROMOTION_OLMEC_PACK_HUNTER gets or loses the
-- hidden PROMOTION_OLMEC_PACK_HUNTER_BONUS (AttackMod 10) here: when one of its owner's units moves (UnitSetXY), is
-- created, upgraded or killed (UnitPrekill, the dying unit no longer counts), and at the start of each turn of its owner.
-- Dinosaurs cannot be upgraded (no Unit_ClassUpgrades rows), and CanHaveUpgrade stops Spearmen and Horsemen from being
-- upgraded into the Triceratops Pikeman and the Rex Rider.
-- Death Roar can only be picked by Dinosaurs whose owner has at least one Obsidian Altar.

local iDinosaur = GameInfoTypes.PROMOTION_OLMEC_DINOSAUR;
local iPackHunter = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER;
local iPackBonus = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER_BONUS;
local iDeathRoar = GameInfoTypes.PROMOTION_OLMEC_DEATH_ROAR;
local iAltar = GameInfoTypes.BUILDING_OLMEC_OBSIDIAN_ALTAR;

local tNoUpgradeInto = {
	[ GameInfoTypes.UNIT_OLMEC_RAPTOR_SCOUT ] = true,
	[ GameInfoTypes.UNIT_OLMEC_TRICERATOPS_PIKEMAN ] = true,
	[ GameInfoTypes.UNIT_OLMEC_REX_RIDER ] = true,
};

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

function SkirmOlmecCanHaveUpgrade( iPlayer, iUnit, iUnitClass, iUnitType )
	return not tNoUpgradeInto[ iUnitType ];
end
GameEvents.CanHaveUpgrade.Add( SkirmOlmecCanHaveUpgrade );

function SkirmOlmecCanHavePromotion( iPlayer, iUnit, iPromotion )
	if iPromotion ~= iDeathRoar then
		return true;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return false;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	return pUnit ~= nil and pUnit:IsHasPromotion( iDinosaur ) and pPlayer:CountNumBuildings( iAltar ) > 0;
end
GameEvents.CanHavePromotion.Add( SkirmOlmecCanHavePromotion );
