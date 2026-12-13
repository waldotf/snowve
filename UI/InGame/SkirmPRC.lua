-- Skirm PRC (port of Snowve's prc.lua, without the Lighthouse). Runs inside the game core's events on every client, so
-- it must stay deterministic.
-- Township and Village Enterprise: a city with a TVE holds one hidden BUILDING_TVE_LUXURY (+2 Production) per luxury
-- building in it (Stone Works, Mint, Gemcutter, Censer, Grocer, Brewery, Textile Mill, Circus classes, unique ones
-- included), no cap. Updated on build/sell, capture and at the start of the owner's turn. Las Vegas: works for every
-- player whose Factory is the TVE (GetEffectiveCivilizationBuilding).

local iTVE = GameInfoTypes.BUILDING_TVE;
local iTVEClass = iTVE and GameInfoTypes[ GameInfo.Buildings[ iTVE ].BuildingClass ];
local iTVELuxury = GameInfoTypes.BUILDING_TVE_LUXURY;

local tLuxuryClasses = {
	BUILDINGCLASS_STONE_WORKS = true,
	BUILDINGCLASS_MINT = true,
	BUILDINGCLASS_GEMCUTTER = true,
	BUILDINGCLASS_CENSER = true,
	BUILDINGCLASS_GROCER = true,
	BUILDINGCLASS_BREWERY = true,
	BUILDINGCLASS_TEXTILE = true,
	BUILDINGCLASS_CIRCUS = true,
};
local tLuxuryBuildings = {};
for row in GameInfo.Buildings() do
	if tLuxuryClasses[ row.BuildingClass ] then
		table.insert( tLuxuryBuildings, row.ID );
	end
end

local function HasTVE( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetEffectiveCivilizationBuilding( iTVEClass ) == iTVE;
end

local function UpdateCity( pCity )
	local iCount = 0;
	if pCity:IsHasBuilding( iTVE ) then
		for _, iBuilding in ipairs( tLuxuryBuildings ) do
			if pCity:IsHasBuilding( iBuilding ) then
				iCount = iCount + 1;
			end
		end
	end
	if pCity:GetNumRealBuilding( iTVELuxury ) ~= iCount then
		pCity:SetNumRealBuilding( iTVELuxury, iCount );
	end
end

function SkirmPRCDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if HasTVE( pPlayer ) then
		for pCity in pPlayer:Cities() do
			UpdateCity( pCity );
		end
	end
end

function SkirmPRCBuildingChanged( iPlayer, iCity, iBuilding )
	local pPlayer = Players[ iPlayer ];
	if iBuilding ~= iTVELuxury and HasTVE( pPlayer ) then
		local pCity = pPlayer:GetCityByID( iCity );
		if pCity ~= nil then
			UpdateCity( pCity );
		end
	end
end

function SkirmPRCCityCaptured( iOldOwner, bCapital, iX, iY, iNewOwner )
	if HasTVE( Players[ iNewOwner ] ) then
		local pCity = Map.GetPlot( iX, iY ):GetPlotCity();
		if pCity ~= nil then
			UpdateCity( pCity );
		end
	end
end

if iTVE ~= nil and iTVELuxury ~= nil then
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if HasTVE( Players[ iPlayer ] ) then
			GameEvents.CityConstructed.Add( SkirmPRCBuildingChanged );
			GameEvents.CitySoldBuilding.Add( SkirmPRCBuildingChanged );
			GameEvents.CityCaptureComplete.Add( SkirmPRCCityCaptured );
			GameEvents.PlayerDoTurn.Add( SkirmPRCDoTurn );
			break;
		end
	end
end
