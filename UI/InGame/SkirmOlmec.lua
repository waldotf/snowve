-- Skirm Olmec. Runs inside the game core's events on every client, so it must stay deterministic.
-- Pack Hunter (Raptor Scout): +10% when attacking while a friendly Dinosaur (PROMOTION_OLMEC_DINOSAUR) stands on an
-- adjacent tile. The DLL only has AdjacentMod, which counts any friendly unit, so every unit with
-- PROMOTION_OLMEC_PACK_HUNTER gets or loses the hidden PROMOTION_OLMEC_PACK_HUNTER_BONUS (AttackMod 10) here: when one of
-- its owner's units moves (UnitSetXY), is created, upgraded or killed (UnitPrekill, the dying unit no longer counts), and
-- at the start of each turn of its owner.
-- Dinosaurs cannot be upgraded (no Unit_ClassUpgrades rows), and CanHaveUpgrade stops Spearmen and Horsemen from being
-- upgraded into the Triceratops Pikeman and the Rex Rider.
-- Classical era start: the era gives every player two starting defense units (Eras.StartingDefenseUnits; Warriors for
-- humans, the AI may get Spearmen). An Olmec player gets one of them as a Raptor Scout instead, on the same tile. The
-- swap is tried when this script loads on the first turn, and again when the Olmec player founds its first city in the
-- first two turns (in game the starting units were not there yet when the script loaded). It needs at least two land
-- combat units of the same type (Warriors preferred) and no Raptor Scout, so it happens once and loading a save changes
-- nothing. What it finds and does is printed to Lua.log.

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

local function IsClassicalStart()
	return Game.GetStartEra() == GameInfoTypes.ERA_CLASSICAL;
end

local function GiveClassicalRaptor( pPlayer, sWhen )
	local tByType, tOrder = {}, {};
	for pUnit in pPlayer:Units() do
		if pUnit:GetUnitType() == iRaptor then
			print( "SkirmOlmec: player " .. pPlayer:GetID() .. " already has a Raptor Scout (" .. sWhen .. ")" );
			return true;
		end
		if pUnit:IsCombatUnit() and pUnit:GetDomainType() == DomainTypes.DOMAIN_LAND then
			local iType = pUnit:GetUnitType();
			if tByType[ iType ] == nil then
				tByType[ iType ] = {};
				table.insert( tOrder, iType );
			end
			table.insert( tByType[ iType ], pUnit );
		end
	end
	local tUnits = nil;
	for _, iType in ipairs( tOrder ) do
		local tList = tByType[ iType ];
		if #tList >= 2 and ( tUnits == nil or tList[ 1 ]:GetUnitClassType() == iWarriorClass ) then
			tUnits = tList;
		end
	end
	if tUnits == nil then
		print( "SkirmOlmec: player " .. pPlayer:GetID() .. " has no two equal starting units yet (" .. sWhen .. ")" );
		return false;
	end
	local pOld = tUnits[ #tUnits ];
	local iX, iY = pOld:GetX(), pOld:GetY();
	print( "SkirmOlmec: player " .. pPlayer:GetID() .. ": " .. GameInfo.Units[ pOld:GetUnitType() ].Type
		.. " at " .. iX .. "," .. iY .. " becomes a Raptor Scout (" .. sWhen .. ")" );
	pOld:Kill( false, -1 );
	pPlayer:InitUnit( iRaptor, iX, iY, UnitAITypes.UNITAI_EXPLORE );
	return true;
end

if Game.GetElapsedGameTurns() == 0 and IsClassicalStart() then
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iOlmec then
			GiveClassicalRaptor( pPlayer, "script load" );
		end
	end
end

function SkirmOlmecCityFounded( iPlayer, iX, iY )
	if not IsClassicalStart() or Game.GetElapsedGameTurns() > 1 then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil and pPlayer:GetCivilizationType() == iOlmec and pPlayer:GetNumCities() == 1 then
		GiveClassicalRaptor( pPlayer, "first city" );
	end
end
GameEvents.PlayerCityFounded.Add( SkirmOlmecCityFounded );
