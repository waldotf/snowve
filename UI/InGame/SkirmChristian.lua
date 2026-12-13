-- Skirm Christian Empire. Runs inside the game core's events on every client, so it must stay deterministic.
-- Resurrection: when another player kills a combat unit of a Christian Empire player, Game.Rand gives a 10% chance
-- that a unit of the same type returns in the player's original Capital with 10 HP, the dead unit's experience, level
-- and promotions, and no moves left. UnitPrekill names the killer only for real losses (see SkirmQin.lua); the second
-- call of a delayed death has none, so each death rolls once. Nothing happens while the original Capital belongs to
-- someone else; naval units return only to a coastal Capital. If another combat unit stands in the Capital, the new
-- unit jumps to the nearest valid plot.
-- Communion: a city with a Communion holds one hidden building for the icon (religion type) of its majority religion:
-- Christianity +3 Food, Protestantism +2 Production, Judaism +4 Gold, Islam +2 Science. Updated when the majority
-- religion changes, a Communion is built or sold, a city is captured, at the start of each turn of the owner and when
-- this script loads, for every owner (a captured Communion keeps working).
-- The Pope: each Pope born adds one to the count in the player's script data; the Capital holds that many copies of
-- the hidden BUILDING_CHRISTIAN_POPE_HAPPINESS (+1 Happiness each, NeverCapture), rewritten when the count changes, at
-- the start of each turn and when this script loads, so a lost Capital moves them to the next one.

local iCiv = GameInfoTypes.CIVILIZATION_CHRISTIAN;
local iCommunion = GameInfoTypes.BUILDING_CHRISTIAN_COMMUNION;
local iPope = GameInfoTypes.UNIT_CHRISTIAN_POPE;
local iPopeHappiness = GameInfoTypes.BUILDING_CHRISTIAN_POPE_HAPPINESS;
local iChance = 10;
local iReturnHitPoints = 10;

local tReligionBuildings = {};
local function AddReligion( sReligion, sBuilding )
	local iReligion = GameInfoTypes[ sReligion ];
	local iBuilding = GameInfoTypes[ sBuilding ];
	if iReligion ~= nil and iBuilding ~= nil then
		tReligionBuildings[ iReligion ] = iBuilding;
	end
end
AddReligion( "RELIGION_CHRISTIANITY", "BUILDING_CHRISTIAN_COMMUNION_FOOD" );
AddReligion( "RELIGION_PROTESTANTISM", "BUILDING_CHRISTIAN_COMMUNION_PRODUCTION" );
AddReligion( "RELIGION_JUDAISM", "BUILDING_CHRISTIAN_COMMUNION_GOLD" );
AddReligion( "RELIGION_ISLAM", "BUILDING_CHRISTIAN_COMMUNION_SCIENCE" );

local tPromotions = {};
for row in GameInfo.UnitPromotions() do
	table.insert( tPromotions, row.ID );
end

local function IsChristian( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iCiv;
end

local function SetCount( pCity, iBuilding, iWanted )
	if pCity:GetNumRealBuilding( iBuilding ) ~= iWanted then
		pCity:SetNumRealBuilding( iBuilding, iWanted );
	end
end

---------------------------------------------------------------------------------------------------
-- Resurrection

local function GetOriginalCapital( iPlayer )
	local pPlayer = Players[ iPlayer ];
	for pCity in pPlayer:Cities() do
		if pCity:IsOriginalCapital() and pCity:GetOriginalOwner() == iPlayer then
			return pCity;
		end
	end
	return nil;
end

local function HasOtherCombatUnit( pPlot, pUnit )
	for i = 0, pPlot:GetNumUnits() - 1 do
		local pOther = pPlot:GetUnit( i );
		if pOther ~= nil and pOther:GetID() ~= pUnit:GetID() and pOther:IsCombatUnit() and pOther:GetDomainType() == pUnit:GetDomainType() then
			return true;
		end
	end
	return false;
end

function SkirmChristianUnitPrekill( iPlayer, iUnit, iUnitType, iX, iY, bDelay, iByPlayer )
	if iByPlayer == nil or iByPlayer < 0 or iByPlayer == iPlayer then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if not IsChristian( pPlayer ) then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit == nil or not pUnit:IsCombatUnit() then
		return;
	end
	local pCapital = GetOriginalCapital( iPlayer );
	if pCapital == nil then
		return;
	end
	if pUnit:GetDomainType() == DomainTypes.DOMAIN_SEA and not pCapital:IsCoastal( GameDefines.MIN_WATER_SIZE_FOR_OCEAN ) then
		return;
	end
	if Game.Rand( 100, "Skirm Christian Resurrection" ) >= iChance then
		return;
	end

	local iExperience = pUnit:GetExperience();
	local iLevel = pUnit:GetLevel();
	local tHas = {};
	for _, iPromotion in ipairs( tPromotions ) do
		if pUnit:IsHasPromotion( iPromotion ) then
			table.insert( tHas, iPromotion );
		end
	end

	local pNew = pPlayer:InitUnit( iUnitType, pCapital:GetX(), pCapital:GetY() );
	if pNew == nil then
		return;
	end
	for _, iPromotion in ipairs( tHas ) do
		pNew:SetHasPromotion( iPromotion, true );
	end
	pNew:SetLevel( iLevel );
	pNew:SetExperience( iExperience );
	pNew:SetDamage( GameDefines.MAX_HIT_POINTS - iReturnHitPoints );
	pNew:SetMoves( 0 );
	if HasOtherCombatUnit( pCapital:Plot(), pNew ) then
		pNew:JumpToNearestValidPlot();
	end
	pPlayer:AddNotification( NotificationTypes.NOTIFICATION_GENERIC,
		Locale.ConvertTextKey( "TXT_KEY_CHRISTIAN_RESURRECTION_NOTIFICATION", pNew:GetNameKey() ),
		Locale.ConvertTextKey( "TXT_KEY_CHRISTIAN_RESURRECTION_NOTIFICATION_SHORT" ),
		pNew:GetX(), pNew:GetY() );
end
GameEvents.UnitPrekill.Add( SkirmChristianUnitPrekill );

---------------------------------------------------------------------------------------------------
-- Communion

local function UpdateCommunion( pCity )
	if pCity == nil then
		return;
	end
	local iWanted = nil;
	if pCity:IsHasBuilding( iCommunion ) then
		iWanted = tReligionBuildings[ pCity:GetReligiousMajority() ];
	end
	for _, iBuilding in pairs( tReligionBuildings ) do
		SetCount( pCity, iBuilding, iBuilding == iWanted and 1 or 0 );
	end
end

local function UpdateCommunionAt( iX, iY )
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot ~= nil then
		UpdateCommunion( pPlot:GetPlotCity() );
	end
end

---------------------------------------------------------------------------------------------------
-- The Pope

local function GetPopes( pPlayer )
	return tonumber( pPlayer:GetScriptData() ) or 0;
end

local function WritePopeHappiness( pPlayer )
	if not IsChristian( pPlayer ) then
		return;
	end
	local iPopes = GetPopes( pPlayer );
	local pCapital = pPlayer:GetCapitalCity();
	for pCity in pPlayer:Cities() do
		local iWanted = 0;
		if pCapital ~= nil and pCity:GetID() == pCapital:GetID() then
			iWanted = iPopes;
		end
		SetCount( pCity, iPopeHappiness, iWanted );
	end
end

function SkirmChristianUnitCreated( iPlayer, iUnit, iX, iY )
	local pPlayer = Players[ iPlayer ];
	if not IsChristian( pPlayer ) then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit == nil or pUnit:GetUnitType() ~= iPope then
		return;
	end
	pPlayer:SetScriptData( tostring( GetPopes( pPlayer ) + 1 ) );
	WritePopeHappiness( pPlayer );
end
GameEvents.UnitCreated.Add( SkirmChristianUnitCreated );

---------------------------------------------------------------------------------------------------
-- Events

local function UpdatePlayer( pPlayer )
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	for pCity in pPlayer:Cities() do
		UpdateCommunion( pCity );
	end
	WritePopeHappiness( pPlayer );
end

function SkirmChristianDoTurn( iPlayer )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmChristianDoTurn );

function SkirmChristianCityConvertsReligion( iOwner, iReligion, iX, iY )
	UpdateCommunionAt( iX, iY );
end
GameEvents.CityConvertsReligion.Add( SkirmChristianCityConvertsReligion );

function SkirmChristianCityCaptured( iOldOwner, bIsCapital, iX, iY, iNewOwner )
	UpdateCommunionAt( iX, iY );
	WritePopeHappiness( Players[ iOldOwner ] );
end
GameEvents.CityCaptureComplete.Add( SkirmChristianCityCaptured );

function SkirmChristianCityConstructed( iPlayer, iCity, iBuilding )
	if iBuilding ~= iCommunion then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer ~= nil then
		UpdateCommunion( pPlayer:GetCityByID( iCity ) );
	end
end
GameEvents.CityConstructed.Add( SkirmChristianCityConstructed );
GameEvents.CitySoldBuilding.Add( SkirmChristianCityConstructed );

for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	UpdatePlayer( Players[ iPlayer ] );
end
