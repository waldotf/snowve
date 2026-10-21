-- Skirm Olmec. Runs inside the game core's events on every client, so it must stay deterministic.
-- Pack Hunter (Raptor Scout): +10% when attacking while a friendly Dinosaur (PROMOTION_OLMEC_DINOSAUR) stands on an
-- adjacent tile. The DLL only has AdjacentMod, which counts any friendly unit, so every unit with
-- PROMOTION_OLMEC_PACK_HUNTER gets or loses the hidden PROMOTION_OLMEC_PACK_HUNTER_BONUS (AttackMod 10) here: when one of
-- its owner's units moves (UnitSetXY), is created, upgraded or killed (UnitPrekill, the dying unit no longer counts), and
-- at the start of each turn of its owner.
-- Dinosaurs cannot be upgraded (no Unit_ClassUpgrades rows), and CanHaveUpgrade stops Spearmen and Horsemen from being
-- upgraded into the Triceratops Pikeman and the Rex Rider.
-- Classical era start: the era gives every player two starting defense units (Eras.StartingDefenseUnits, Warriors). An
-- Olmec player gets one Warrior and one Raptor Scout instead: when this script loads on the first turn of a game that
-- started in the Classical era (the starting units are created before it runs), one Warrior of each Olmec player with at
-- least two Warriors and no Raptor Scout is replaced by a Raptor Scout on the same tile. Loading a save changes nothing:
-- the Olmec player then already has the Raptor Scout.

local iDinosaur = GameInfoTypes.PROMOTION_OLMEC_DINOSAUR;
local iPackHunter = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER;
local iPackBonus = GameInfoTypes.PROMOTION_OLMEC_PACK_HUNTER_BONUS;
local iOlmec = GameInfoTypes.CIVILIZATION_OLMEC;
local iRaptor = GameInfoTypes.UNIT_OLMEC_RAPTOR_SCOUT;
local iWarriorClass = GameInfoTypes.UNITCLASS_WARRIOR;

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

local function GiveClassicalRaptor( pPlayer )
	local tWarriors = {};
	for pUnit in pPlayer:Units() do
		if pUnit:GetUnitType() == iRaptor then
			return;
		end
		if pUnit:GetUnitClassType() == iWarriorClass then
			table.insert( tWarriors, pUnit );
		end
	end
	if #tWarriors < 2 then
		return;
	end
	local pWarrior = tWarriors[ #tWarriors ];
	local iX, iY = pWarrior:GetX(), pWarrior:GetY();
	pWarrior:Kill( false, -1 );
	pPlayer:InitUnit( iRaptor, iX, iY, UnitAITypes.UNITAI_EXPLORE );
end

if Game.GetElapsedGameTurns() == 0 and Game.GetStartEra() == GameInfoTypes.ERA_CLASSICAL then
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iOlmec then
			GiveClassicalRaptor( pPlayer );
		end
	end
end
