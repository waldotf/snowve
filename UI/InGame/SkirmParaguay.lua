-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Paraguay. Runs inside the game core's events on every client, so it must stay deterministic.
-- Baluarte Guaraní: enemy land units spend 1 extra Movement for each tile they enter in Paraguayan territory, and
-- Paraguayan land units spend 50% more Movement for each tile they enter in enemy territory. "Enemy" means at war.
-- The DLL has no column for this: Buildings.BorderObstacle (the old Great Wall) is still read, but nothing in the shipped
-- DLL uses it for movement any more (NQMP Great Wall fix). So the extra cost is taken here, after the step:
-- CvUnit::move deducts the step's cost with changeMoves and then calls setXY, which fires UnitSetXY. The extra cost never
-- takes more than the Movement left. The pathfinder and the AI do not know about it.
-- For the 50%, StepCost repeats CvUnitMovement::GetCostsForMove for a land step. Plot:MovementCost cannot be used: its
-- binding reads the unit and the plot with lua_tointeger, so the DLL would get null pointers. If the unit has Movement
-- left, the step did not use up all Movement (rough terrain, river crossing, Zone of Control, embarking), so only the
-- terrain and route costs remain. Enemy roads only count with IsEnemyRoute (CvPlot::isValidRoute).
-- UnitSetXY only gives the new position, so the last position of every unit is kept in tPositions. It is rebuilt from
-- the units on the map when the script loads (a loaded game, a player rejoining), and it then always equals the
-- current positions, the same on every client. Steps between non-adjacent plots (airlifts, rebasing, being moved out of
-- a territory) are not charged.

local TRAIT = "TRAIT_PARAGUAY";
local MOVE_DENOMINATOR = GameDefines.MOVE_DENOMINATOR;
local ENEMY_EXTRA_MOVES = MOVE_DENOMINATOR;	-- 1 Movement
local OWN_EXTRA_PERCENT = 50;

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = TRAIT } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

local function IsParaguay( pPlayer )
	return pPlayer ~= nil and tLeaders[ pPlayer:GetLeaderType() ] == true;
end

local tPositions = {};

local function GetUnits( iPlayer )
	local tUnits = tPositions[ iPlayer ];
	if tUnits == nil then
		tUnits = {};
		tPositions[ iPlayer ] = tUnits;
	end
	return tUnits;
end

for iPlayer = 0, GameDefines.MAX_CIV_PLAYERS do	-- the Barbarians come last
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil and pPlayer:IsAlive() then
		local tUnits = GetUnits( iPlayer );
		for pUnit in pPlayer:Units() do
			local pPlot = pUnit:GetPlot();
			if pPlot ~= nil then
				tUnits[ pUnit:GetID() ] = pPlot:GetPlotIndex();
			end
		end
	end
end

local function IsValidRoute( pPlot, pUnit, pTeam )
	local iRoute = pPlot:GetRouteType();
	if iRoute < 0 or pPlot:IsRoutePillaged() then
		return false;
	end
	local iOwner = pPlot:GetOwner();
	return iOwner < 0 or not pTeam:IsAtWar( Players[ iOwner ]:GetTeam() ) or pUnit:IsEnemyRoute();
end

local function RouteCost( pPlot, pTeam, iBaseMoves )
	local iRoute = pPlot:GetRouteType();
	local route = GameInfo.Routes[ iRoute ];
	return route.Movement + pTeam:GetRouteChange( iRoute ), route.FlatMovement * iBaseMoves;
end

local function StepCost( pUnit, pFromPlot, pPlot )
	if pUnit:FlatMovementCost() then
		return MOVE_DENOMINATOR;
	end
	local iFeature = pPlot:GetFeatureType();
	local iTerrain = pPlot:GetTerrainType();
	local iRegular = 1;
	if not pUnit:IgnoreTerrainCost() then
		if iFeature >= 0 then
			iRegular = GameInfo.Features[ iFeature ].Movement;
		else
			iRegular = GameInfo.Terrains[ iTerrain ].Movement;
		end
		if pPlot:IsHills() and not pPlot:IsCity() then
			iRegular = iRegular + GameDefines.HILLS_EXTRA_MOVEMENT;
		end
		if iRegular > 0 then
			iRegular = math.max( 1, iRegular - pUnit:GetExtraMoveDiscount() );
		end
	end
	iRegular = iRegular * MOVE_DENOMINATOR;
	if pPlot:IsHills() and pUnit:IsHillsDoubleMove() then
		iRegular = math.floor( iRegular / 2 );
	elseif ( iFeature < 0 and pUnit:IsTerrainDoubleMove( iTerrain ) ) or ( iFeature >= 0 and pUnit:IsFeatureDoubleMove( iFeature ) ) then
		iRegular = math.floor( iRegular / 2 );
	end

	local iCost = iRegular;
	local pTeam = Teams[ pUnit:GetTeam() ];
	if IsValidRoute( pFromPlot, pUnit, pTeam ) and IsValidRoute( pPlot, pUnit, pTeam )
		and ( pTeam:IsBridgeBuilding() or not pFromPlot:IsRiverCrossingToPlot( pPlot ) ) then
		local iBaseMoves = math.floor( pUnit:MaxMoves() / MOVE_DENOMINATOR );
		local iFromRoute, iFromFlat = RouteCost( pFromPlot, pTeam, iBaseMoves );
		local iToRoute, iToFlat = RouteCost( pPlot, pTeam, iBaseMoves );
		iCost = math.min( iCost, math.max( iFromRoute, iToRoute ), math.max( iFromFlat, iToFlat ) );
	end
	return math.max( 1, iCost );
end

local function GetExtraMoves( pUnit, pFromPlot, pPlot, pMover, pOwner )
	if not Teams[ pMover:GetTeam() ]:IsAtWar( pOwner:GetTeam() ) then
		return 0;
	end
	local iExtra = 0;
	if IsParaguay( pOwner ) then
		iExtra = iExtra + ENEMY_EXTRA_MOVES;
	end
	if IsParaguay( pMover ) then
		iExtra = iExtra + math.floor( StepCost( pUnit, pFromPlot, pPlot ) * OWN_EXTRA_PERCENT / 100 );
	end
	return iExtra;
end

function SkirmParaguayUnitSetXY( iPlayer, iUnit, iX, iY )
	local tUnits = GetUnits( iPlayer );
	local iFrom = tUnits[ iUnit ];
	local pPlot = nil;
	if iX >= 0 and iY >= 0 then
		pPlot = Map.GetPlot( iX, iY );
	end
	if pPlot == nil then
		tUnits[ iUnit ] = nil;
		return;
	end
	tUnits[ iUnit ] = pPlot:GetPlotIndex();
	if iFrom == nil then
		return;
	end
	local pFromPlot = Map.GetPlotByIndex( iFrom );
	if pFromPlot == nil or pFromPlot:IsWater() or pPlot:IsWater()
		or Map.PlotDistance( pFromPlot:GetX(), pFromPlot:GetY(), iX, iY ) ~= 1 then
		return;
	end
	local iOwner = pPlot:GetOwner();
	if iOwner < 0 or iOwner == iPlayer then
		return;
	end
	local pMover = Players[ iPlayer ];
	local pOwner = Players[ iOwner ];
	if pMover == nil or pOwner == nil or not ( IsParaguay( pMover ) or IsParaguay( pOwner ) ) then
		return;
	end
	local pUnit = pMover:GetUnitByID( iUnit );
	if pUnit == nil or pUnit:GetDomainType() ~= DomainTypes.DOMAIN_LAND or pUnit:IsEmbarked() then
		return;
	end
	local iMoves = pUnit:MovesLeft();
	if iMoves <= 0 then
		return;
	end
	local iExtra = GetExtraMoves( pUnit, pFromPlot, pPlot, pMover, pOwner );
	if iExtra > 0 then
		pUnit:ChangeMoves( -math.min( iExtra, iMoves ) );
	end
end
GameEvents.UnitSetXY.Add( SkirmParaguayUnitSetXY );
