-- Skirm Red Fort. Runs inside the game core's turn and construction events on every client, so it must stay deterministic.
-- The Red Fort makes defensive buildings in all cities of its team 25% more effective. This DLL adds GlobalDefenseMod as
-- flat Defense to every city instead of a percentage (the Great Wall relies on that), so the percentage is added here:
-- each city gets hidden BUILDING_RED_FORT_DEFENSE copies worth 25% of its building Defense, rounded down.

local iRedFort = GameInfoTypes.BUILDING_RED_FORT;
local iBonus = GameInfoTypes.BUILDING_RED_FORT_DEFENSE;
local iBonusDefense = GameInfo.Buildings[ iBonus ].Defense; -- per copy, in hundredths like City:GetBuildingDefense()
local iPercent = 25;

local function TeamHasRedFort( iTeam )
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetTeam() == iTeam and pPlayer:CountNumBuildings( iRedFort ) > 0 then
			return true;
		end
	end
	return false;
end

local function UpdateCity( pCity, bActive )
	local iCopies = pCity:GetNumRealBuilding( iBonus );
	local iWanted = 0;
	if bActive then
		local iBase = pCity:GetBuildingDefense() - iCopies * iBonusDefense;
		iWanted = math.floor( iBase * iPercent / ( 100 * iBonusDefense ) );
		if iWanted < 0 then
			iWanted = 0;
		end
	end
	if iWanted ~= iCopies then
		pCity:SetNumRealBuilding( iBonus, iWanted );
	end
end

local function UpdatePlayer( pPlayer )
	local bActive = TeamHasRedFort( pPlayer:GetTeam() );
	for pCity in pPlayer:Cities() do
		UpdateCity( pCity, bActive );
	end
end

local function UpdateTeam( iTeam )
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetTeam() == iTeam then
			UpdatePlayer( pPlayer );
		end
	end
end

function SkirmRedFortDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil and pPlayer:IsAlive() and iPlayer < GameDefines.MAX_MAJOR_CIVS then
		UpdatePlayer( pPlayer );
	end
end
GameEvents.PlayerDoTurn.Add( SkirmRedFortDoTurn );

-- Apply the bonus right away when the Red Fort or another building with Defense is finished, not only next turn.
function SkirmRedFortCityConstructed( iPlayer, iCity, iBuilding )
	if iBuilding == iBonus or iPlayer >= GameDefines.MAX_MAJOR_CIVS then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return;
	end
	if iBuilding == iRedFort then
		UpdateTeam( pPlayer:GetTeam() );
		return;
	end
	local building = GameInfo.Buildings[ iBuilding ];
	if building ~= nil and building.Defense > 0 then
		local pCity = pPlayer:GetCityByID( iCity );
		if pCity ~= nil then
			UpdateCity( pCity, TeamHasRedFort( pPlayer:GetTeam() ) );
		end
	end
end
GameEvents.CityConstructed.Add( SkirmRedFortCityConstructed );
