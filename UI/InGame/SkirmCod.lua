-- Skirm Call of Duty. Runs inside the game core's events on every client, so it must stay deterministic.
-- Tactical Insertion: gunpowder units (UNITCOMBAT_GUN and UNITCOMBAT_PARADROPPER) get the +50% promotion from the trait
-- in XML. Here they are removed at the start of the owner's turn once 10 turns have passed since GetGameTurnCreated.
-- CvUnit::convert copies the creation turn, so an upgraded unit keeps its count.
-- Killstreak: GameEvents.UnitKilledInCombat (killer, killed, unit type) fires only for units killed in combat, not for
-- captured, upgraded, disbanded or removed units (CvUnit::setDamage, nuke and city-capture paths in the DLL source).
-- Each enemy unit killed in combat adds one, each own unit killed in combat resets to 0. At 25 a Nuclear Missile is
-- created in the Capital (the Malros database has no UNIT_ATOMIC_BOMB) and the count starts again. The count is kept as copies of the hidden BUILDING_COD_KILLSTREAK
-- in the Capital so it survives saving and loading; it is moved when the Capital changes.

local iCod = GameInfoTypes.CIVILIZATION_COD;
local iStreakBuilding = GameInfoTypes.BUILDING_COD_KILLSTREAK;
local iBomb = GameInfoTypes.UNIT_NUCLEAR_MISSILE;
local iLifetime = 10;
local iStreakGoal = 25;

local tGunpowder = {};
for row in GameInfo.Units() do
	if row.CombatClass == "UNITCOMBAT_GUN" or row.CombatClass == "UNITCOMBAT_PARADROPPER" then
		tGunpowder[ row.ID ] = true;
	end
end

local tStreak = {};

local function IsCod( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iCod;
end

-- Reads the stored count from all cities (normally only the Capital holds it).
local function ReadStreak( pPlayer )
	local iCount = 0;
	for pCity in pPlayer:Cities() do
		iCount = iCount + pCity:GetNumRealBuilding( iStreakBuilding );
	end
	return iCount;
end

-- Stores the count in the Capital and nowhere else.
local function WriteStreak( pPlayer, iCount )
	local pCapital = pPlayer:GetCapitalCity();
	for pCity in pPlayer:Cities() do
		local iWanted = 0;
		if pCapital ~= nil and pCity:GetID() == pCapital:GetID() then
			iWanted = iCount;
		end
		if pCity:GetNumRealBuilding( iStreakBuilding ) ~= iWanted then
			pCity:SetNumRealBuilding( iStreakBuilding, iWanted );
		end
	end
end

local function SetStreak( iPlayer, iCount )
	tStreak[ iPlayer ] = iCount;
	WriteStreak( Players[ iPlayer ], iCount );
end

local function GrantBomb( iPlayer )
	local pPlayer = Players[ iPlayer ];
	local pCapital = pPlayer:GetCapitalCity();
	if pCapital == nil or iBomb == nil then
		return false;
	end
	pPlayer:InitUnit( iBomb, pCapital:GetX(), pCapital:GetY() );
	pPlayer:AddNotification( NotificationTypes.NOTIFICATION_GENERIC, Locale.ConvertTextKey( "TXT_KEY_COD_KILLSTREAK_NUKE" ), Locale.ConvertTextKey( "TXT_KEY_COD_KILLSTREAK_NUKE_SHORT" ), pCapital:GetX(), pCapital:GetY() );
	return true;
end

function SkirmCodUnitKilledInCombat( iKiller, iKilled, iUnitType )
	if iKiller ~= iKilled and IsCod( Players[ iKiller ] ) then
		local iCount = ( tStreak[ iKiller ] or 0 ) + 1;
		if iCount >= iStreakGoal and GrantBomb( iKiller ) then
			iCount = 0;
		end
		SetStreak( iKiller, iCount );
	end
	if IsCod( Players[ iKilled ] ) and ( tStreak[ iKilled ] or 0 ) ~= 0 then
		SetStreak( iKilled, 0 );
	end
end
GameEvents.UnitKilledInCombat.Add( SkirmCodUnitKilledInCombat );

local function RemoveExpired( pPlayer )
	local iTurn = Game.GetGameTurn();
	local tExpired = {};
	for pUnit in pPlayer:Units() do
		if tGunpowder[ pUnit:GetUnitType() ] and iTurn - pUnit:GetGameTurnCreated() >= iLifetime then
			table.insert( tExpired, pUnit );
		end
	end
	for _, pUnit in ipairs( tExpired ) do
		pUnit:Kill( true, -1 );
	end
end

function SkirmCodDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if not IsCod( pPlayer ) then
		return;
	end
	RemoveExpired( pPlayer );
	-- Moves the stored count to the current Capital, e.g. after the old one was lost.
	WriteStreak( pPlayer, tStreak[ iPlayer ] or 0 );
end
GameEvents.PlayerDoTurn.Add( SkirmCodDoTurn );

for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	local pPlayer = Players[ iPlayer ];
	if IsCod( pPlayer ) then
		tStreak[ iPlayer ] = ReadStreak( pPlayer );
	end
end
