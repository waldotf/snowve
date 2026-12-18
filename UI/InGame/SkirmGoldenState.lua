-- Skirm Golden State (port of Snowve's california.lua). Runs inside the game core's events on every client, so it must
-- stay deterministic.
-- Gold Rush (TRAIT_CALIFORNIA_DREAMING): each time the Capital grows, Golden Age points equal to 5 times its new
-- population (was the square of it, as Snowve until 852863f6: far too fast late game); during a Golden Age the growth also keeps an extra 10% of the Food box (added here, since SetPopulation
-- fires after this turn's Golden Age started or ended; it uses the new population's threshold).
-- Silicon Valley: a city with it holds BUILDING_CALIFORNIA_SILICON_1 from Economics and BUILDING_CALIFORNIA_SILICON_2
-- from Computers.
-- Las Vegas: the trait part works for every player with the trait (HasTrait), Silicon Valley for every player whose
-- National Epic is Silicon Valley (GetEffectiveCivilizationBuilding).

local iTrait = GameInfoTypes.TRAIT_CALIFORNIA_DREAMING;
local iSilicon = GameInfoTypes.BUILDING_SILICON_VALLEY;
local iSiliconClass = iSilicon and GameInfoTypes[ GameInfo.Buildings[ iSilicon ].BuildingClass ];
local iSilicon1 = GameInfoTypes.BUILDING_CALIFORNIA_SILICON_1;
local iSilicon2 = GameInfoTypes.BUILDING_CALIFORNIA_SILICON_2;
local iEconomics = GameInfoTypes.TECH_ECONOMICS;
local iComputers = GameInfoTypes.TECH_COMPUTERS;
local iGoldenAgeFoodKeptPercent = 10;
-- Golden Age points per Capital growth, per point of its new population (50 when it grows to 10)
local iGoldenAgePointsPerPop = 5;

local function HasGoldRush( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:HasTrait( iTrait );
end

local function HasSilicon( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetEffectiveCivilizationBuilding( iSiliconClass ) == iSilicon;
end

function SkirmGoldenStateGrowth( iX, iY, iOldPopulation, iNewPopulation )
	if iOldPopulation <= 0 or iNewPopulation <= iOldPopulation then
		return;
	end
	local pPlot = Map.GetPlot( iX, iY );
	local pCity = pPlot and pPlot:GetPlotCity();
	if pCity == nil or not pCity:IsCapital() then
		return;
	end
	local pPlayer = Players[ pCity:GetOwner() ];
	if not HasGoldRush( pPlayer ) then
		return;
	end
	pPlayer:ChangeGoldenAgeProgressMeter( iNewPopulation * iGoldenAgePointsPerPop );
	if pPlayer:IsGoldenAge() and iNewPopulation == iOldPopulation + 1 then
		pCity:ChangeFood( math.floor( pCity:GrowthThreshold() * iGoldenAgeFoodKeptPercent / 100 ) );
	end
end

local function UpdateSiliconCity( pPlayer, pCity )
	if not pCity:IsHasBuilding( iSilicon ) then
		return;
	end
	local pTeam = Teams[ pPlayer:GetTeam() ];
	if pTeam:IsHasTech( iEconomics ) and pCity:GetNumRealBuilding( iSilicon1 ) == 0 then
		pCity:SetNumRealBuilding( iSilicon1, 1 );
	end
	if pTeam:IsHasTech( iComputers ) and pCity:GetNumRealBuilding( iSilicon2 ) == 0 then
		pCity:SetNumRealBuilding( iSilicon2, 1 );
	end
end

function SkirmGoldenStateTech( iTeam, iTech, bAdopted )
	if iTech ~= iEconomics and iTech ~= iComputers then
		return;
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if HasSilicon( pPlayer ) and pPlayer:GetTeam() == iTeam then
			for pCity in pPlayer:Cities() do
				UpdateSiliconCity( pPlayer, pCity );
			end
		end
	end
end

function SkirmGoldenStateConstructed( iPlayer, iCity, iBuilding )
	if iBuilding ~= iSilicon then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	local pCity = pPlayer and pPlayer:GetCityByID( iCity );
	if pCity ~= nil then
		UpdateSiliconCity( pPlayer, pCity );
	end
end

local bGoldRush, bSilicon = false, false;
for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	local pPlayer = Players[ iPlayer ];
	bGoldRush = bGoldRush or ( iTrait ~= nil and HasGoldRush( pPlayer ) );
	bSilicon = bSilicon or ( iSilicon ~= nil and HasSilicon( pPlayer ) );
end
if bGoldRush then
	GameEvents.SetPopulation.Add( SkirmGoldenStateGrowth );
end
if bSilicon then
	GameEvents.TeamSetHasTech.Add( SkirmGoldenStateTech );
	GameEvents.CityConstructed.Add( SkirmGoldenStateConstructed );
end
