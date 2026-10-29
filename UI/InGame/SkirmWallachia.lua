-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Wallachia. Runs inside the game core's events on every client, so it must stay deterministic.
-- After JFD's The Principality of Wallachia (Vlad III Tepes), Steam Workshop 820785818.
-- House of Dracul: a tile that a Wallachian player owns within 3 tiles of one of its cities, with a pillaged improvement
-- or route, counts for that city. GameEvents.PlayerDoTurn fires after the cities' own turn (CvPlayer::doTurn runs
-- doTurnPostDiplomacy, which calls CvCity::doTurn, before the hook), so for each such tile the city then loses 1 more turn
-- of Resistance and of Razing, and 2 Production go to the unit it is training (City:ChangeProduction adds to the unit at
-- the head of the queue, and the Production stays with that unit if the player switches). Razing stops at 1 turn left:
-- CvCity::IsRazing is RazingTurns > 0, so 0 here would end the razing instead of finishing it; DoRazingTurn destroys the
-- city on the next turn. Combat units trained or bought in the city get 2 XP per such tile (GameEvents.CityTrained).
-- Units cannot pillage their owner's tiles (CvUnit::canPillage), so the tiles were pillaged by an enemy or before the
-- city was conquered; a pillaged Forest of the Impaled is not destroyed, so it counts too. Melee and Gun units pillage
-- without Movement cost through the trait's free promotion, and the Forest of the Impaled's damage to adjacent enemies
-- is the improvement's NearbyEnemyDamage (both data only).

local iWallachia = GameInfoTypes.CIVILIZATION_WALLACHIA;

local PILLAGED_TILE_PRODUCTION = 2;
local PILLAGED_TILE_XP = 2;

-- Civilization types do not change during a game; without a Wallachian player nothing here is needed.
local bAnyWallachian = false;
for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil and pPlayer:GetCivilizationType() == iWallachia then
		bAnyWallachian = true;
	end
end
if not bAnyWallachian then
	return;
end

local function IsWallachian( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iWallachia;
end

-- House of Dracul

local function CountPillagedTiles( pCity, iPlayer )
	local iCount = 0;
	for i = 0, pCity:GetNumCityPlots() - 1 do
		local pPlot = pCity:GetCityIndexPlot( i );
		if pPlot ~= nil and pPlot:GetOwner() == iPlayer and not pPlot:IsCity()
				and ( pPlot:IsImprovementPillaged() or pPlot:IsRoutePillaged() ) then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

local function DoHouseOfDracul( pPlayer, iPlayer )
	for pCity in pPlayer:Cities() do
		local iPillaged = CountPillagedTiles( pCity, iPlayer );
		if iPillaged > 0 then
			local iResistance = pCity:GetResistanceTurns();
			if iResistance > 0 then
				pCity:ChangeResistanceTurns( -math.min( iPillaged, iResistance ) );
			end
			local iRazing = pCity:GetRazingTurns();
			if iRazing > 1 then
				pCity:ChangeRazingTurns( -math.min( iPillaged, iRazing - 1 ) );
			end
			if pCity:GetProductionUnit() ~= -1 then
				pCity:ChangeProduction( iPillaged * PILLAGED_TILE_PRODUCTION );
			end
		end
	end
end

function SkirmWallachiaCityTrained( iPlayer, iCity, iUnit, bGold, bFaith )
	local pPlayer = Players[ iPlayer ];
	if not IsWallachian( pPlayer ) then
		return;
	end
	local pCity = pPlayer:GetCityByID( iCity );
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pCity == nil or pUnit == nil or not pUnit:IsCombatUnit() then
		return;
	end
	local iPillaged = CountPillagedTiles( pCity, iPlayer );
	if iPillaged > 0 then
		pUnit:ChangeExperience( iPillaged * PILLAGED_TILE_XP );
	end
end
GameEvents.CityTrained.Add( SkirmWallachiaCityTrained );

function SkirmWallachiaDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if IsWallachian( pPlayer ) then
		DoHouseOfDracul( pPlayer, iPlayer );
	end
end
GameEvents.PlayerDoTurn.Add( SkirmWallachiaDoTurn );
