-- Skirm Nabataea (port of Snowve's nabatea.lua). Runs inside the game core's events on every client, so it must stay
-- deterministic. Rock-Cut Tomb (Kokh): at the start of the owner's turn, every city with a Kokh holds one hidden
-- BUILDING_NABATEA_TRAIT per trade route that starts in that city. Las Vegas: works for every player whose
-- Circus is the Kokh (GetEffectiveCivilizationBuilding), so also for a Las Vegas roll.

local iKokh = GameInfoTypes.BUILDING_MC_KOKH;
local iTrait = GameInfoTypes.BUILDING_NABATEA_TRAIT;
local iKokhClass = iKokh and GameInfoTypes[ GameInfo.Buildings[ iKokh ].BuildingClass ];

local function HasKokh( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetEffectiveCivilizationBuilding( iKokhClass ) == iKokh;
end

local function CountRoutesFrom( pPlayer, pCity )
	local iCity = pCity:GetID();
	local iCount = 0;
	for _, tRoute in ipairs( pPlayer:GetTradeRoutes() ) do
		if tRoute.ToCity ~= nil and tRoute.FromCity ~= nil and tRoute.FromCity:GetID() == iCity then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

function SkirmNabataeaDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if not HasKokh( pPlayer ) then
		return;
	end
	for pCity in pPlayer:Cities() do
		if pCity:IsHasBuilding( iKokh ) then
			local iCount = CountRoutesFrom( pPlayer, pCity );
			if pCity:GetNumRealBuilding( iTrait ) ~= iCount then
				pCity:SetNumRealBuilding( iTrait, iCount );
			end
		end
	end
end

if iKokh ~= nil and iTrait ~= nil then
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if HasKokh( Players[ iPlayer ] ) then
			GameEvents.PlayerDoTurn.Add( SkirmNabataeaDoTurn );
			break;
		end
	end
end
