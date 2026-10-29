-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Pokemon. Runs inside the game core's events on every client, so it must stay deterministic.
-- Evolution: upgrading units costs 33% less Gold. Traits have no upgrade cost modifier, so the capital of each Pokemon
-- player holds the hidden BUILDING_POKEMON_EVOLUTION (UnitUpgradeCostMod -33, counted once per copy). It is NeverCapture
-- and kept in the current capital: set when a city is founded or captured, at the start of each turn of the owner and
-- when this script loads.
-- Pokemon Gym: when a Gym is built or bought, the city gets a random melee, ranged or siege unit, the most expensive
-- one of that kind the player could train ignoring resources (like Deus Vult); kinds without such a unit are left out.
-- The hidden BUILDING_POKEMON_GYM_USED marks the city so this happens once per city; it is kept on capture.

local iPokemon = GameInfoTypes.CIVILIZATION_POKEMON;
local iEvolution = GameInfoTypes.BUILDING_POKEMON_EVOLUTION;
local iGym = GameInfoTypes.BUILDING_POKEMON_GYM;
local iGymUsed = GameInfoTypes.BUILDING_POKEMON_GYM_USED;

-- Kinds of units a Gym can give, in a fixed order for Game.Rand.
local tKinds = {
	GameInfoTypes.UNITCOMBAT_MELEE,
	GameInfoTypes.UNITCOMBAT_ARCHER,
	GameInfoTypes.UNITCOMBAT_SIEGE,
};
local tKindOf = {};
for row in GameInfo.Units() do
	if row.Combat > 0 and not row.Found and not row.FoundAbroad and row.CombatClass ~= nil then
		local iKind = GameInfoTypes[ row.CombatClass ];
		for _, iWanted in ipairs( tKinds ) do
			if iKind == iWanted then
				tKindOf[ row.ID ] = iKind;
			end
		end
	end
end

local function IsPokemon( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iPokemon;
end

local function SetCount( pCity, iBuilding, iWanted )
	if pCity:GetNumRealBuilding( iBuilding ) ~= iWanted then
		pCity:SetNumRealBuilding( iBuilding, iWanted );
	end
end

local function UpdatePlayer( pPlayer )
	if pPlayer == nil then
		return;
	end
	local bPokemon = IsPokemon( pPlayer );
	for pCity in pPlayer:Cities() do
		local iWanted = 0;
		if bPokemon and pCity:IsCapital() then
			iWanted = 1;
		end
		SetCount( pCity, iEvolution, iWanted );
	end
end

-- Most expensive unit of each kind the player can train, ignoring resources; ties go to the lower unit ID.
local function BestUnits( pPlayer )
	local tBest = {};
	local tCost = {};
	for row in GameInfo.Units() do
		local iKind = tKindOf[ row.ID ];
		if iKind ~= nil and pPlayer:CanTrain( row.ID, false, true, false, false ) then
			if tCost[ iKind ] == nil or row.Cost > tCost[ iKind ] then
				tBest[ iKind ] = row.ID;
				tCost[ iKind ] = row.Cost;
			end
		end
	end
	local tUnits = {};
	for _, iKind in ipairs( tKinds ) do
		if tBest[ iKind ] ~= nil then
			table.insert( tUnits, tBest[ iKind ] );
		end
	end
	return tUnits;
end

local function GymCompleted( pPlayer, pCity )
	if pCity:GetNumRealBuilding( iGymUsed ) > 0 then
		return;
	end
	pCity:SetNumRealBuilding( iGymUsed, 1 );
	local tUnits = BestUnits( pPlayer );
	if #tUnits == 0 then
		return;
	end
	local iUnit = tUnits[ Game.Rand( #tUnits, "Pokemon Gym unit" ) + 1 ];
	local pUnit = pPlayer:InitUnit( iUnit, pCity:GetX(), pCity:GetY() );
	if pUnit ~= nil then
		pUnit:JumpToNearestValidPlot();
	end
end

function SkirmPokemonDoTurn( iPlayer )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmPokemonDoTurn );

function SkirmPokemonCityFounded( iPlayer, iX, iY )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerCityFounded.Add( SkirmPokemonCityFounded );

-- The old owner may have lost the capital (the Palace moves), the new owner may have taken a city.
function SkirmPokemonCityCaptured( iOldOwner, bIsCapital, iX, iY )
	UpdatePlayer( Players[ iOldOwner ] );
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot ~= nil then
		UpdatePlayer( Players[ pPlot:GetOwner() ] );
	end
end
GameEvents.CityCaptureComplete.Add( SkirmPokemonCityCaptured );

function SkirmPokemonCityConstructed( iPlayer, iCity, iBuilding )
	if iBuilding ~= iGym then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return;
	end
	local pCity = pPlayer:GetCityByID( iCity );
	if pCity ~= nil then
		GymCompleted( pPlayer, pCity );
	end
end
GameEvents.CityConstructed.Add( SkirmPokemonCityConstructed );

for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	UpdatePlayer( Players[ iPlayer ] );
end
