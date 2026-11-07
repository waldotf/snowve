-------------------------------------------------
-- Shared by the unit list (UI/UnitList.lua) and the Military Overview (UI/MilitaryOverview.lua):
-- the "Dist." column and sort order for the target tile (UI/SnowveTargetTile.lua), and the "Air units only" filter.
--
-- Sort order while a tile is tagged: air units in strike range (farthest first), then air units out of range
-- (closest first, distance dimmed), then all other units; units out of moves or attacks last.
-- Tab (UI/SnowveTargetTile.lua) selects the in-range planes in the same order.
-------------------------------------------------
SNOWVE_DIST_ALPHA_OUT = 0.4;

-- Fills sortEntry.dBucket / dKey / dSpent; returns the distance (nil for non-air units or no target) and whether
-- the unit can strike the tile.
function SnowveTargetDistance( unit, sortEntry, target )
	sortEntry.dBucket = 3;
	sortEntry.dKey = 0;
	sortEntry.dSpent = (not unit:CanMove()) or ((unit:IsCombatUnit() or unit:GetDomainType() == DomainTypes.DOMAIN_AIR) and unit:IsOutOfAttacks());
	if target == nil or unit:GetDomainType() ~= DomainTypes.DOMAIN_AIR then
		return nil, false;
	end
	local plot = unit:GetPlot();
	local iDist = Map.PlotDistance( plot:GetX(), plot:GetY(), target.x, target.y );
	if iDist <= unit:Range() then
		sortEntry.dBucket = 1;
		sortEntry.dKey = -iDist;
		return iDist, true;
	end
	sortEntry.dBucket = 2;
	sortEntry.dKey = iDist;
	return iDist, false;
end

function SnowveSetDistanceLabel( label, iDist, bInRange )
	if iDist == nil then
		label:SetText( "" );
	else
		label:SetText( tostring( iDist ) );
		if bInRange then
			label:SetAlpha( 1.0 );
		else
			label:SetAlpha( SNOWVE_DIST_ALPHA_OUT );
		end
	end
end

function SnowveDistanceLess( entryA, entryB, nameA, nameB )
	if entryA.dSpent ~= entryB.dSpent then
		return entryB.dSpent;
	end
	if entryA.dBucket ~= entryB.dBucket then
		return entryA.dBucket < entryB.dBucket;
	end
	if entryA.dKey ~= entryB.dKey then
		return entryA.dKey < entryB.dKey;
	end
	if nameA ~= nameB then
		return Locale.Compare( nameA, nameB ) == -1;
	end
	return entryA.unit:GetID() < entryB.unit:GetID();
end

-- iterator over the player's units, only air units when bAirOnly
function SnowveListedUnits( pPlayer, bAirOnly )
	local list = {};
	for unit in pPlayer:Units() do
		if not bAirOnly or unit:GetDomainType() == DomainTypes.DOMAIN_AIR then
			table.insert( list, unit );
		end
	end
	local i = 0;
	return function()
		i = i + 1;
		return list[i];
	end
end
