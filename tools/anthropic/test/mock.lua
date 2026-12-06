-- Minimal stand-ins for the Civ V Lua API, enough to run UI/InGame/SkirmClaude.lua outside the game.
-- Run with tools/anthropic/test/run.ps1 (check-lua --run mock.lua SkirmClaude.lua prompts.lua).
LOG = {};
local function Log( s ) table.insert( LOG, s ); print( "    [game] " .. s ); end

-- GameInfo ---------------------------------------------------------------------------------------------------------
local function Table( tRows )
	local t = { _rows = tRows };
	for i, r in ipairs( tRows ) do
		r.ID = r.ID or ( i - 1 );
		t[ r.ID ] = r;
		if r.Type then t[ r.Type ] = r; end
	end
	setmetatable( t, { __call = function( self, tFilter )
		local i = 0;
		return function()
			while true do
				i = i + 1;
				local r = tRows[ i ];
				if r == nil then return nil; end
				local bOk = true;
				if tFilter then for k, v in pairs( tFilter ) do if r[ k ] ~= v then bOk = false; end end end
				if bOk then return r; end
			end
		end;
	end } );
	return t;
end

TEXT = {};
local function T( sType, sName ) TEXT[ "TXT_KEY_" .. sType ] = sName; return "TXT_KEY_" .. sType; end

GameInfo = {
	UnitClasses = Table{
		{ Type = "UNITCLASS_WARRIOR", Description = T( "UC_WARRIOR", "Warrior" ), DefaultUnit = "UNIT_WARRIOR" },
		{ Type = "UNITCLASS_ARCHER", Description = T( "UC_ARCHER", "Archer" ), DefaultUnit = "UNIT_ARCHER" },
		{ Type = "UNITCLASS_SPEARMAN", Description = T( "UC_SPEARMAN", "Spearman" ), DefaultUnit = "UNIT_SPEARMAN" },
		{ Type = "UNITCLASS_SETTLER", Description = T( "UC_SETTLER", "Settler" ), DefaultUnit = "UNIT_SETTLER" },
		{ Type = "UNITCLASS_WORKER", Description = T( "UC_WORKER", "Worker" ), DefaultUnit = "UNIT_WORKER" },
		{ Type = "UNITCLASS_MECH", Description = T( "UC_MECH", "Giant Death Robot" ), DefaultUnit = "UNIT_MECH" },
		{ Type = "UNITCLASS_HORSEMAN", Description = T( "UC_HORSEMAN", "Horseman" ), DefaultUnit = "UNIT_HORSEMAN" },
	},
	Units = Table{
		{ Type = "UNIT_WARRIOR", Class = "UNITCLASS_WARRIOR", Description = T( "U_WARRIOR", "Warrior" ), Cost = 40, Combat = 8, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_ARCHER", Class = "UNITCLASS_ARCHER", Description = T( "U_ARCHER", "Archer" ), Cost = 56, Combat = 5, RangedCombat = 7, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_SPEARMAN", Class = "UNITCLASS_SPEARMAN", Description = T( "U_SPEARMAN", "Spearman" ), Cost = 56, Combat = 11, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_SETTLER", Class = "UNITCLASS_SETTLER", Description = T( "U_SETTLER", "Settler" ), Cost = 106, Combat = 0, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_WORKER", Class = "UNITCLASS_WORKER", Description = T( "U_WORKER", "Worker" ), Cost = 70, Combat = 0, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_MECH", Class = "UNITCLASS_MECH", Description = T( "U_MECH", "Giant Death Robot" ), Cost = 720, Combat = 150, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_ANTHROPIC_DEATH_BOT", Class = "UNITCLASS_MECH", Description = T( "U_DB", "Death Bot" ), Cost = 650, Combat = 90, RangedCombat = 0, Domain = "DOMAIN_LAND" },
		{ Type = "UNIT_HORSEMAN", Class = "UNITCLASS_HORSEMAN", Description = T( "U_HORSEMAN", "Horseman" ), Cost = 60, Combat = 12, RangedCombat = 0, Domain = "DOMAIN_LAND" },
	},
	BuildingClasses = Table{
		{ Type = "BUILDINGCLASS_LIBRARY", Description = T( "BC_LIBRARY", "Library" ), DefaultBuilding = "BUILDING_LIBRARY" },
		{ Type = "BUILDINGCLASS_GRANARY", Description = T( "BC_GRANARY", "Granary" ), DefaultBuilding = "BUILDING_GRANARY" },
		{ Type = "BUILDINGCLASS_MONUMENT", Description = T( "BC_MONUMENT", "Monument" ), DefaultBuilding = "BUILDING_MONUMENT" },
	},
	Buildings = Table{
		{ Type = "BUILDING_LIBRARY", BuildingClass = "BUILDINGCLASS_LIBRARY", Description = T( "B_LIBRARY", "Library" ), Cost = 75 },
		{ Type = "BUILDING_ANTHROPIC_SLOP_MACHINE", BuildingClass = "BUILDINGCLASS_LIBRARY", Description = T( "B_SLOP", "Slop Machine" ), Cost = 75 },
		{ Type = "BUILDING_GRANARY", BuildingClass = "BUILDINGCLASS_GRANARY", Description = T( "B_GRANARY", "Granary" ), Cost = 60 },
		{ Type = "BUILDING_MONUMENT", BuildingClass = "BUILDINGCLASS_MONUMENT", Description = T( "B_MONUMENT", "Monument" ), Cost = 40 },
	},
	Projects = Table{}, Processes = Table{ { Type = "PROCESS_WEALTH", Description = T( "P_WEALTH", "Wealth" ) } },
	Technologies = Table{
		{ Type = "TECH_WRITING", Description = T( "T_WRITING", "Writing" ) },
		{ Type = "TECH_ARCHERY", Description = T( "T_ARCHERY", "Archery" ) },
		{ Type = "TECH_MINING", Description = T( "T_MINING", "Mining" ) },
	},
	PolicyBranchTypes = Table{ { Type = "POLICY_BRANCH_TRADITION", Description = T( "PB_TRADITION", "Tradition" ) } },
	Policies = Table{ { Type = "POLICY_ARISTOCRACY", PolicyBranchType = "POLICY_BRANCH_TRADITION", Description = T( "PO_ARISTOCRACY", "Aristocracy" ) } },
	Improvements = Table{
		{ Type = "IMPROVEMENT_FARM", Description = T( "I_FARM", "Farm" ) },
		{ Type = "IMPROVEMENT_MINE", Description = T( "I_MINE", "Mine" ) },
	},
	Routes = Table{ { Type = "ROUTE_ROAD", Description = T( "R_ROAD", "Road" ) } },
	Builds = Table{
		{ Type = "BUILD_FARM", ImprovementType = "IMPROVEMENT_FARM", Description = T( "BU_FARM", "Build Farm" ) },
		{ Type = "BUILD_MINE", ImprovementType = "IMPROVEMENT_MINE", Description = T( "BU_MINE", "Build Mine" ) },
		{ Type = "BUILD_ROAD", RouteType = "ROUTE_ROAD", Description = T( "BU_ROAD", "Build Road" ) },
		{ Type = "BUILD_REMOVE_FOREST", Description = T( "BU_CHOP", "Remove Forest" ) },
	},
	Resources = Table{ { Type = "RESOURCE_IRON", Description = T( "RES_IRON", "Iron" ) } },
	UnitCombatInfos = Table{ { Type = "UNITCOMBAT_MELEE" }, { Type = "UNITCOMBAT_ARCHER" }, { Type = "UNITCOMBAT_MOUNTED" } },
	Civilizations = Table{ { Type = "CIVILIZATION_ANTHROPIC" }, { Type = "CIVILIZATION_FRANCE" } },
	Civilization_UnitClassOverrides = Table{ { CivilizationType = "CIVILIZATION_ANTHROPIC", UnitClassType = "UNITCLASS_MECH", UnitType = "UNIT_ANTHROPIC_DEATH_BOT" } },
	Civilization_BuildingClassOverrides = Table{ { CivilizationType = "CIVILIZATION_ANTHROPIC", BuildingClassType = "BUILDINGCLASS_LIBRARY", BuildingType = "BUILDING_ANTHROPIC_SLOP_MACHINE" } },
	UnitPromotions = Table{ { Type = "PROMOTION_DRILL_1", Description = T( "PR_DRILL1", "Drill I" ) }, { Type = "PROMOTION_ACCURACY_1", Description = T( "PR_ACC1", "Accuracy I" ) } },
};
GameInfoTypes = {};
for _, t in pairs( GameInfo ) do
	for _, r in ipairs( t._rows ) do if r.Type then GameInfoTypes[ r.Type ] = r.ID; end end
end
GameInfoTypes.MISSION_FORTIFY = 101; GameInfoTypes.MISSION_SLEEP = 102; GameInfoTypes.MISSION_HEAL = 103;
GameInfoTypes.MISSION_SKIP = 104; GameInfoTypes.MISSION_ALERT = 105; GameInfoTypes.MISSION_PILLAGE = 106;
GameInfoTypes.CONTROL_ENDTURN = 201; GameInfoTypes.CONTROL_FORCEENDTURN = 202;
GameInfoTypes.FEATURE_FOREST = 1; GameInfoTypes.TERRAIN_GRASS = 0; GameInfoTypes.TERRAIN_PLAINS = 1;
GameInfoActions = {
	[ 1 ] = { Type = "PROMOTION_DRILL_1", SubType = 7, CommandData = GameInfoTypes.PROMOTION_DRILL_1 },
	[ 2 ] = { Type = "PROMOTION_ACCURACY_1", SubType = 7, CommandData = GameInfoTypes.PROMOTION_ACCURACY_1 },
	[ 3 ] = { Type = "COMMAND_UPGRADE", SubType = 2 },
};

GameDefines = { MOVE_DENOMINATOR = 60, MAX_CIV_PLAYERS = 2, MAX_PLAYERS = 2, MAX_HIT_POINTS = 100 };
MissionTypes = { MISSION_RANGE_ATTACK = 1, MISSION_FOUND = 2, MISSION_BUILD = 3, MISSION_ROUTE_TO = 4 };
GameMessageTypes = { GAMEMESSAGE_PUSH_MISSION = 1, GAMEMESSAGE_DO_COMMAND = 2 };
DomainTypes = { DOMAIN_LAND = 0, DOMAIN_SEA = 1 };
OrderTypes = { ORDER_TRAIN = 0, ORDER_CONSTRUCT = 1, ORDER_CREATE = 2, ORDER_MAINTAIN = 3 };
YieldTypes = { YIELD_GOLD = 2, YIELD_FAITH = 5 };
EndTurnBlockingTypes = { NO_ENDTURN_BLOCKING_TYPE = -1, ENDTURN_BLOCKING_UNITS = 1, ENDTURN_BLOCKING_RESEARCH = 2, ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS = 3, ENDTURN_BLOCKING_PRODUCTION = 4 };
ActionSubTypes = { ACTIONSUBTYPE_PROMOTION = 7 };
ButtonPopupTypes = { BUTTONPOPUP_CHOOSETECH = 1, BUTTONPOPUP_CHOOSEPRODUCTION = 2,
	BUTTONPOPUP_FOUND_PANTHEON = 3, BUTTONPOPUP_FOUND_RELIGION = 4, BUTTONPOPUP_CITY_CAPTURED = 5,
	BUTTONPOPUP_CHOOSE_FREE_GREAT_PERSON = 6, BUTTONPOPUP_CHOOSE_FAITH_GREAT_PERSON = 7,
	BUTTONPOPUP_CHOOSE_IDEOLOGY = 8, BUTTONPOPUP_CHOOSE_GOODY_HUT_REWARD = 9,
	BUTTONPOPUP_CHOOSE_INTERNATIONAL_TRADE_ROUTE = 10,
};
KeyEvents = { KeyDown = 256, KeyUp = 257 };
Keys = { VK_ESCAPE = 27, VK_LEFT = 37, VK_UP = 38, VK_RIGHT = 39, VK_DOWN = 40 };
Mouse = { eLClick = 1, eRClick = 2 };
function Vector2( x, y ) return { x = x, y = y }; end

Locale = { ConvertTextKey = function( k ) return TEXT[ k ] or k; end };
function include() end

-- Map ----------------------------------------------------------------------------------------------------------------
local W, H = 20, 20;
local tPlots = {};
local function MakePlot( x, y )
	local p = { x = x, y = y, units = {}, hills = false, river = false, feature = -1, terrain = 0, owner = -1, resource = -1 };
	function p:GetX() return self.x; end
	function p:GetY() return self.y; end
	function p:IsHills() return self.hills; end
	function p:IsRiver() return self.river; end
	function p:IsCoastalLand() return false; end
	function p:IsWater() return self.water == true; end
	function p:IsMountain() return self.mountain == true; end
	function p:IsImpassable() return false; end
	function p:GetTeam() return self.owner; end
	function p:MovementCost() return self.hills and 120 or 60; end
	function p:GetFeatureType() return self.feature; end
	function p:GetTerrainType() return self.terrain; end
	function p:GetResourceType() return self.resource; end
	function p:GetOwner() return self.owner; end
	function p:IsRevealed() return true; end
	function p:IsVisible() return true; end
	function p:IsCity() return self.city ~= nil; end
	function p:GetPlotCity() return self.city; end
	function p:GetNumUnits() local n = 0; for _, pl in pairs( Players ) do for _, u in ipairs( pl.units ) do if u.x == self.x and u.y == self.y then n = n + 1; end end end return n; end
	function p:IsBeingWorked() return false; end
	function p:GetImprovementType() return -1; end
	function p:IsFighting() return false; end
	return p;
end
for x = 0, W - 1 do for y = 0, H - 1 do tPlots[ x * 100 + y ] = MakePlot( x, y ); end end
Map = {
	GetPlot = function( x, y ) return tPlots[ x * 100 + y ]; end,
	GetGridSize = function() return W, H; end,
	IsWrapX = function() return false; end,
	IsWrapY = function() return false; end,
	PlotDistance = function( x1, y1, x2, y2 )
		-- offset (odd rows shifted right) to cube distance
		local function cube( x, y ) local q = x - ( y - ( y % 2 ) ) / 2; return q, y, -q - y; end
		local a1, b1, c1 = cube( x1, y1 ); local a2, b2, c2 = cube( x2, y2 );
		return math.max( math.abs( a1 - a2 ), math.abs( b1 - b2 ), math.abs( c1 - c2 ) );
	end,
};
for x = 0, W - 1 do for y = 0, H - 1 do if x <= 9 then tPlots[ x * 100 + y ].owner = 0; end end end
Map.GetPlot( 6, 7 ).hills = true;
Map.GetPlot( 4, 6 ).river = true;
Map.GetPlot( 3, 6 ).river = true;

-- Units, cities, players ---------------------------------------------------------------------------------------------
local iNextUnit = 1;
local function MakeUnit( iOwner, sType, x, y, t )
	t = t or {};
	local row = GameInfo.Units[ sType ];
	local u = { id = iNextUnit, owner = iOwner, type = row.ID, class = GameInfoTypes[ row.Class ], x = x, y = y, hp = t.hp or 100,
		moves = ( t.moves or 2 ) * 60, maxMoves = ( t.moves or 2 ) * 60, ranged = row.RangedCombat > 0, combat = row.Combat, rangedCombat = row.RangedCombat,
		found = sType == "UNIT_SETTLER", work = sType == "UNIT_WORKER", promo = t.promo };
	iNextUnit = iNextUnit + 1;
	function u:GetID() return self.id; end
	function u:GetOwner() return self.owner; end
	function u:GetUnitType() return self.type; end
	function u:GetUnitClassType() return self.class; end
	function u:GetPlot() return Map.GetPlot( self.x, self.y ); end
	function u:GetX() return self.x; end
	function u:GetY() return self.y; end
	function u:IsDead() return false; end
	function u:IsDelayedDeath() return false; end
	function u:IsCombatUnit() return self.combat > 0; end
	function u:IsRanged() return self.ranged; end
	function u:IsCanAttackRanged() return self.ranged; end
	function u:IsRangedSupportFire() return false; end
	function u:IsCanAttack() return self.combat > 0; end
	function u:IsOutOfAttacks() return self.attacked == true; end
	function u:IsInCombat() return false; end
	function u:GetMaxHitPoints() return 100; end
	function u:IsOnlyDefensive() return false; end
	function u:IsImmobile() return false; end
	function u:IsFound() return self.found; end
	function u:WorkRate() return self.work and 100 or 0; end
	function u:MovesLeft() return self.moves; end
	function u:MaxMoves() return self.maxMoves; end
	function u:Range() return self.ranged and 2 or 0; end
	function u:CanEnterTerritory() return true; end
	function u:IsEverFortifyable() return self:IsCombatUnit(); end
	function u:GetDomainType() return 0; end
	function u:IsHurt() return self.hp < 100; end
	function u:GetCurrHitPoints() return self.hp; end
	function u:GetDamage() return 100 - self.hp; end
	function u:IsReadyToMove() return self.moves > 0; end
	function u:IsInvisible() return false; end
	function u:IsPromotionReady() return self.promo == true; end
	function u:CanUpgradeRightNow( iOnly ) assert( iOnly == nil or type( iOnly ) == "number", "CanUpgradeRightNow flag must be a number" ); return false; end
	function u:GetUnitCombatType() return self.ranged and 1 or 0; end
	function u:GetBaseCombatStrength() return self.combat; end
	function u:GetBaseRangedCombatStrength() return self.rangedCombat; end
	function u:CanStartMission( iMission, iData1, iData2, plot, iVisible )
		assert( iVisible == nil or type( iVisible ) == "number", "CanStartMission flag must be a number" );
		if GameInfoActions[ iMission ] and GameInfoActions[ iMission ].SubType == ActionSubTypes.ACTIONSUBTYPE_MISSION then
			assert( type( iVisible ) == "number", "CanStartMission expects an integer visibility flag" );
		end
		return iMission ~= GameInfoTypes.MISSION_FORTIFY or self.combat > 0;
	end
	function u:CanFound( p ) return self.found and Map.PlotDistance( p:GetX(), p:GetY(), 5, 5 ) >= 3; end
	function u:CanBuild( p, iBuild, iVisible, iGold )
		-- The DLL reads both flags with luaL_optint: booleans raise an error in the game
		assert( iVisible == nil or type( iVisible ) == "number", "CanBuild flags must be numbers" );
		assert( iGold == nil or type( iGold ) == "number", "CanBuild flags must be numbers" );
		return self.work and ( iBuild ~= GameInfoTypes.BUILD_MINE or p.hills );
	end
	function u:CanRangeStrikeAt( x, y ) return self.ranged and Map.PlotDistance( self.x, self.y, x, y ) <= 2; end
	function u:GetRangeCombatDamage() return 30; end
	function u:GetMaxAttackStrength() return self.combat * 100; end
	function u:GetMaxDefenseStrength() return self.combat * 100; end
	function u:GetCombatDamage( a, b ) return math.floor( 30 * a / math.max( b, 1 ) ); end
	return u;
end

local function MakeCity( iOwner, sName, x, y )
	local c = { owner = iOwner, name = sName, x = x, y = y, prod = false };
	function c:GetX() return self.x; end
	function c:GetY() return self.y; end
	function c:GetProductionBuilding() return -1; end
	function c:GetReligiousMajority() return -1; end
	Map.GetPlot( x, y ).city = c;
	function c:GetID() return 1; end
	function c:GetName() return self.name; end
	function c:GetOwner() return self.owner; end
	function c:Plot() return Map.GetPlot( self.x, self.y ); end
	function c:IsCapital() return true; end
	function c:IsProduction() return self.prod; end
	function c:CanTrain( id ) return id ~= GameInfoTypes.UNIT_MECH and id ~= GameInfoTypes.UNIT_ANTHROPIC_DEATH_BOT; end
	function c:CanConstruct( id ) return id ~= GameInfoTypes.BUILDING_LIBRARY; end
	function c:CanCreate() return false; end
	function c:CanMaintain() return true; end
	function c:IsCanPurchase() return true; end
	function c:GetUnitProductionTurnsLeft() return 4; end
	function c:GetBuildingProductionTurnsLeft() return 6; end
	function c:GetProductionTurnsLeft() return 3; end
	function c:GetProductionNameKey() return "TXT_KEY_U_WARRIOR"; end
	function c:GetPopulation() return 3; end
	function c:GetStrengthValue() return 1000; end
	function c:GetMaxHitPoints() return 200; end
	function c:GetDamage() return 0; end
	return c;
end

local function MakePlayer( iID, sCiv, tUnits, tCities, iTeam )
	local p = { id = iID, units = tUnits, cities = tCities, team = iTeam };
	function p:IsAlive() return true; end
	function p:GetID() return self.id; end
	function p:GetTeam() return self.team; end
	function p:GetCivilizationType() return GameInfoTypes[ sCiv ]; end
	function p:GetCivilizationAdjectiveKey() return sCiv == "CIVILIZATION_FRANCE" and "French" or "Anthropic"; end
	function p:GetCivilizationShortDescriptionKey() return "Anthropic"; end
	function p:GetCivilizationDescriptionKey() return "Anthropic"; end
	function p:Units() local i = 0; return function() i = i + 1; return self.units[ i ]; end; end
	function p:Cities() local i = 0; return function() i = i + 1; return self.cities[ i ]; end; end
	function p:GetUnitByID( id ) for _, u in ipairs( self.units ) do if u.id == id then return u; end end end
	function p:GetCityByID() return self.cities[ 1 ]; end
	function p:GetCapitalCity() return self.cities[ 1 ]; end
	function p:GetNumCities() return #self.cities; end
	function p:CanFound( x, y ) return Map.PlotDistance( x, y, 5, 5 ) >= 3; end
	function p:GetFirstReadyUnit() return self.units[ 1 ]; end
	function p:CanResearch( id ) return id ~= GameInfoTypes.TECH_MINING; end
	function p:CanEverResearch() return true; end
	function p:GetResearchCost( id ) return 100 + id * 10; end
	function p:GetNumFreeTechs() return 0; end
	function p:GetResearchTurnsLeft() return 5; end
	function p:CanAdoptPolicy() return true; end
	function p:HasPolicy() return false; end
	function p:IsPolicyBranchUnlocked() return true; end
	function p:CanUnlockPolicyBranch() return false; end
	function p:IsTurnActive() return true; end
	function p:GetEndTurnBlockingType() return EndTurnBlockingTypes.NO_ENDTURN_BLOCKING_TYPE; end
	function p:GetGold() return 120; end
	function p:CalculateGoldRate() return 5; end
	function p:GetScience() return 9; end
	function p:GetTotalJONSCulturePerTurn() return 4; end
	function p:GetExcessHappiness() return 6; end
	function p:GetCurrentResearch() return 0; end
	function p:IsEverAlive() return true; end
	function p:GetStartingPlot() return Map.GetPlot( 5, 5 ); end
	return p;
end

MY_UNITS = {
	MakeUnit( 0, "UNIT_WARRIOR", 5, 6 ),
	MakeUnit( 0, "UNIT_ARCHER", 6, 5 ),
	MakeUnit( 0, "UNIT_SETTLER", 4, 4 ),
	MakeUnit( 0, "UNIT_WORKER", 5, 4 ),
	MakeUnit( 0, "UNIT_WARRIOR", 2, 2, { hp = 40, promo = true } ),
	MakeUnit( 0, "UNIT_ARCHER", 6, 6, { promo = true } ),
};
ENEMY_UNITS = {
	MakeUnit( 1, "UNIT_SPEARMAN", 7, 5, { hp = 60 } ),
	MakeUnit( 1, "UNIT_HORSEMAN", 12, 12 ),
};
Players = {
	[ 0 ] = MakePlayer( 0, "CIVILIZATION_ANTHROPIC", MY_UNITS, { MakeCity( 0, "Rome", 5, 5 ) }, 0 ),
	[ 1 ] = MakePlayer( 1, "CIVILIZATION_FRANCE", ENEMY_UNITS, { MakeCity( 1, "Paris", 12, 5 ) }, 1 ),
};
Teams = { [ 0 ] = { IsAtWar = function( self, t ) return t == 1; end, IsHasTech = function() return false; end } };

-- Engine calls -------------------------------------------------------------------------------------------------------
local pSelected = nil;
UI = {
	SelectUnit = function( u ) pSelected = u; end,
	LookAt = function( p ) Log( "LookAt " .. p:GetX() .. "," .. p:GetY() ); end,
	ActivateNotification = function() Log( "ActivateNotification" ); end,
};
local function EnemyAt( p )
	for i, e in ipairs( ENEMY_UNITS ) do if e.x == p:GetX() and e.y == p:GetY() then return e, i; end end
end
local function Hit( e, i, iDmg )
	e.hp = e.hp - iDmg;
	if e.hp <= 0 then table.remove( ENEMY_UNITS, i ); return true; end
end
Game = {
	GetActivePlayer = function() return 0; end,
	GetGameTurn = function() return 40; end,
	IsProcessingMessages = function() return false; end,
	SelectionListMove = function( p, a, bShift )
		if MOCK_ORDER then MOCK_ORDER( "move", pSelected, p, bShift ); end
		local e, i = EnemyAt( p );
		if e and Map.PlotDistance( pSelected.x, pSelected.y, p:GetX(), p:GetY() ) <= 2 then
			local bKill = Hit( e, i, 45 );
			pSelected.hp = pSelected.hp - 15; pSelected.moves = 0; pSelected.attacked = true;
			if bKill then pSelected.x, pSelected.y = p:GetX(), p:GetY(); end
			Log( "Melee unit#" .. pSelected.id .. " hits " .. p:GetX() .. "," .. p:GetY() .. ( bKill and " (kill)" or "" ) );
			return;
		end
		Log( "Move unit#" .. pSelected.id .. " to " .. p:GetX() .. "," .. p:GetY() .. ( bShift and " (queued)" or "" ) );
	end,
	SelectionListGameNetMessage = function( m, iMission, d1, d2, iFlags, _, bShift )
		if MOCK_ORDER then MOCK_ORDER( "mission", pSelected, iMission, bShift ); end
		if iMission == MissionTypes.MISSION_ESTABLISH_TRADE_ROUTE then
			return Log( "TradeRoute " .. d1 .. " " .. d2 .. " " .. iFlags );
		end
		if iMission == MissionTypes.MISSION_RANGE_ATTACK then
			local e, i = EnemyAt( Map.GetPlot( d1, d2 ) );
			if e then local bKill = Hit( e, i, 30 ); pSelected.moves = 0; pSelected.attacked = true; Log( "Ranged unit#" .. pSelected.id .. " hits " .. d1 .. "," .. d2 .. ( bKill and " (kill)" or "" ) ); return; end
		end
		Log( "Mission " .. iMission .. " unit#" .. pSelected.id .. " data " .. tostring( d1 ) .. "," .. tostring( d2 ) .. ( bShift and " (queued)" or "" ) ); end,
	CityPushOrder = function( c, o, id, _, bAppend ) Log( "CityPushOrder " .. c:GetName() .. " order " .. o .. " id " .. id .. ( bAppend and " (append)" or "" ) ); end,
	CityPurchaseUnit = function( c, id, y ) Log( "PurchaseUnit " .. id .. " yield " .. y ); end,
	CityPurchaseBuilding = function( c, id, y ) Log( "PurchaseBuilding " .. id .. " yield " .. y ); end,
	DoControl = function( i ) Log( "DoControl " .. i ); end,
	CanHandleAction = function( i ) return pSelected and pSelected.promo; end,
	HandleAction = function( i ) Log( "HandleAction " .. i ); end,
};
Network = {
	SendResearch = function( t ) Log( "SendResearch " .. t ); end,
	SendUpdatePolicies = function( id, bPolicy ) Log( "SendUpdatePolicies " .. id .. " " .. tostring( bPolicy ) ); end,
	SendChat = function( s, t, p ) Log( "SendChat '" .. s .. "' team " .. t ); end,
	HasSentNetTurnComplete = function() return false; end,
};
PreGame = { IsMultiplayerGame = function() return true; end };

-- UI -----------------------------------------------------------------------------------------------------------------
local function Control()
	local c = { text = "" };
	return setmetatable( c, { __index = function( t, k )
		if k == "SetText" then return function( self, s ) self.text = s; end; end
		if k == "GetSizeY" then return function() return 20; end; end
		if k == "IsHidden" then return function() return true; end; end
		if k == "RegisterCallback" then return function( self, a, b ) self.callback = b or a; end; end
		return function() end;
	end } );
end
Controls = setmetatable( {}, { __index = function( t, k ) local c = Control(); rawset( t, k, c ); return c; end } );
ContextPtr = {
	BuildInstanceForControl = function( self, sName, t )
		t.Text = { SetText = function( _, s ) if MOCK_REPLY then MOCK_REPLY( s ); end; print( "  " .. string.gsub( s, "%[[%u_]+%]", "" ) ); end, GetSizeY = function() return 20; end };
		t.Box = Control();
	end,
	SetInputHandler = function() end, SetUpdate = function( self, f ) UPDATE = f; end, SetHide = function() end,
	LookUpControl = function() return nil; end,
};
local function Event()
	local t = {};
	return setmetatable( { Add = function( f ) table.insert( t, f ); end }, {
		__index = function() return function() end; end,
		__call = function( _, ... ) for _, f in ipairs( t ) do f( ... ); end end,
	} );
end
Events = setmetatable( {}, { __index = function( t, k ) local e = Event(); rawset( t, k, e ); return e; end } );
UIManager = { DequeuePopup = function() end };
local tUserData = {};
Modding = { OpenUserData = function() return { GetValue = function( k ) return tUserData[ k ]; end, SetValue = function( k, v ) tUserData[ k ] = v; end }; end };
math.randomseed( 1 );

MOCK_MAKE_UNIT = MakeUnit;

-- Choice fixtures are installed by prompts_choices so the other suites keep their original world.
function MOCK_CHOICES()
	local function Extend( sTable, rows )
		local t = GameInfo[ sTable ]._rows;
		for _, row in ipairs( rows ) do table.insert( t, row ); end
		GameInfo[ sTable ] = Table( t );
		for _, row in ipairs( rows ) do GameInfoTypes[ row.Type ] = row.ID; end
	end
	for _, entry in ipairs( {
		{ "PROPHET", "Great Prophet", true }, { "MISSIONARY", "Missionary" },
		{ "CARAVAN", "Caravan" }, { "ENGINEER", "Great Engineer", true },
	} ) do
		local suffix, name, person = unpack( entry );
		local class, unit = "UNITCLASS_" .. suffix, "UNIT_" .. suffix;
		Extend( "UnitClasses", { { Type = class, Description = name, DefaultUnit = unit } } );
		Extend( "Units", { { Type = unit, Class = class, Description = name, Cost = 0, Combat = 0,
			RangedCombat = 0, Domain = "DOMAIN_LAND", Special = person and "SPECIALUNIT_PEOPLE" or nil } } );
		local u = MakeUnit( 0, unit, 5, 5 );
		function u:GetReligion() return 1; end
		table.insert( MY_UNITS, u );
	end
	GameInfo.Beliefs = Table{
		{ Type = "BELIEF_WAR", ShortDescription = "God of War" }, { Type = "BELIEF_CRAFT", ShortDescription = "God of Craftsmen" },
		{ Type = "BELIEF_TITHE", ShortDescription = "Tithe" }, { Type = "BELIEF_FEED", ShortDescription = "Feed the World" },
		{ Type = "BELIEF_CATHEDRALS", ShortDescription = "Cathedrals" }, { Type = "BELIEF_JIZYA", ShortDescription = "Jizya" },
	};
	GameInfo.Religions = Table{ { Description = "Pantheon" }, { Description = "Catholicism" }, { Description = "Islam" } };
	GameInfo.Belief_ResourceYieldChanges = Table{};
	GameInfo.GoodyHuts = Table{ { ChooseDescription = "Gold" }, { ChooseDescription = "Culture" } };
	Extend( "PolicyBranchTypes", {
		{ Type = "POLICY_BRANCH_FREEDOM", Description = "Freedom" },
		{ Type = "POLICY_BRANCH_ORDER", Description = "Order" },
		{ Type = "POLICY_BRANCH_AUTOCRACY", Description = "Autocracy" },
	} );
	Game.GetAvailablePantheonBeliefs = function() return { 0, 1 }; end;
	Game.GetAvailableFounderBeliefs = function() return { 2 }; end;
	Game.GetAvailableFollowerBeliefs = function() return { 3, 4 }; end;
	Game.GetAvailableEnhancerBeliefs = function() return { 5 }; end;
	Game.GetBeliefsInReligion = function() return { 2, 3 }; end;
	Game.GetNumReligionsStillToFound = function() return 2; end;
	Game.GetReligionName = function( id ) return GameInfo.Religions[ id ].Description; end;
	GameDefines.MAX_MAJOR_CIVS = 2;
	ReligionTypes = { RELIGION_PANTHEON = 0 };
	BeliefTypes = { NO_BELIEF = -1 };
	TaskTypes = { TASK_ANNEX_PUPPET = 1, TASK_CREATE_PUPPET = 2, TASK_RAZE = 3, TASK_CHANGE_WORKING_PLOT = 4 };
	CityAIFocusTypes = { CITY_AI_FOCUS_TYPE_PRODUCTION = 2, NO_CITY_AI_FOCUS_TYPE = -1 };
	SkirmishTradeRoute = { MISSION_FLAG_TRADE_ROUTE_AUTO_REPEAT = 32 };
	YieldTypes.YIELD_SCIENCE = 3;
	Locale.Lookup = Locale.ConvertTextKey;
	Locale.Compare = function( a, b ) return a == b and 0 or ( a < b and -1 or 1 ); end;
	ActionSubTypes.ACTIONSUBTYPE_MISSION = 8;
	for i, s in ipairs( { "HURRY", "SPREAD_RELIGION", "FOUND_RELIGION", "ENHANCE_RELIGION", "ESTABLISH_TRADE_ROUTE" } ) do
		MissionTypes[ "MISSION_" .. s ] = 20 + i;
		GameInfoActions[ 20 + i ] = { Type = "MISSION_" .. s, SubType = 8, MissionData = 20 + i };
	end
	local fCan = Game.CanHandleAction;
	Game.CanHandleAction = function( i ) return i >= 21 or fCan( i ); end;

	local p = Players[ 0 ];
	function p:CanCreatePantheon() return not self.pantheon; end
	function p:HasCreatedPantheon() return self.pantheon == true; end
	function p:HasCreatedReligion() return self.religion ~= nil; end
	function p:GetReligionCreatedByPlayer() return self.religion or -1; end
	function p:IsTraitBonusReligiousBelief() return false; end
	function p:MayNotAnnex() return false; end
	function p:CanRaze() return true; end
	function p:GetUnhappinessForecast( annex, puppet ) return annex and 6 or 3; end
	function p:GetUnhappiness() return 2; end
	function p:GetLateGamePolicyTree() return self.ideology or -1; end
	function p:GetNumFreeGreatPeople() return self.freePeople or 0; end
	function p:GetNumFaithGreatPeople() return self.faithPeople or 0; end
	function p:IsPolicyBranchFinished() return true; end
	function p:CanGetGoody() return true; end
	function p:CanTrain() return true; end
	function p:GetCityByID( id )
		for _, city in ipairs( self.cities ) do if city:GetID() == id then return city; end end
	end
	Players[ 1 ].HasCreatedReligion = function() return false; end;
	local rome = p:GetCapitalCity();
	function rome:GetProductionBuilding() return GameInfoTypes.BUILDING_MONUMENT; end
	GameInfo.BuildingClasses.BUILDINGCLASS_MONUMENT.MaxGlobalInstances = 1;
	function rome:CanBuyPlotAt( x, y ) return x == 6 and y == 5; end
	function rome:GetBuyPlotCost() return 30; end
	function rome:GetReligiousMajority() return -1; end
	function rome:IsHolyCityAnyReligion() return false; end
	function rome:CanWork( plot ) return plot == Map.GetPlot( 6, 5 ); end
	function rome:GetCityPlotIndex( plot ) return self:CanWork( plot ) and 3 or -1; end
	function rome:IsWorkingPlot() return false; end
	function rome:IsForcedAvoidGrowth() return self.avoidGrowth == true; end
	Map.GetPlot( 6, 5 ).resource = GameInfoTypes.RESOURCE_IRON;
	local paris = Players[ 1 ]:GetCapitalCity();
	local berlin = MakeCity( 1, "Berlin", 11, 6 );
	table.insert( Players[ 1 ].cities, berlin );
	function p:GetPotentialInternationalTradeRouteDestinations()
		return {
			{ X = berlin.x, Y = berlin.y, TradeConnectionType = 0, Yields = { {}, {}, { Mine = 200 }, { Mine = 100 } } },
			{ X = paris.x, Y = paris.y, TradeConnectionType = 0, Yields = { {}, {}, { Mine = 400 }, { Mine = 200 } } },
		};
	end
	for _, city in ipairs( { rome, paris, berlin } ) do
		local plot = city:Plot();
		function plot:GetPlotIndex() return self.y * W + self.x; end
	end
	local captured = MakeCity( 0, "Lyon", 8, 5 );
	function captured:GetID() return 2; end
	table.insert( p.cities, captured );
	for _, name in ipairs( { "FoundPantheon", "FoundReligion", "EnhanceReligion", "GreatPersonChoice",
		"FaithGreatPersonChoice", "IdeologyChoice", "DoTask", "LiberateMinor", "GoodyChoice", "SetCityAIFocus",
		"SetCityAvoidGrowth", "CityBuyPlot" } ) do
		Network[ "Send" .. name ] = function( ... )
			local t = {};
			for i = 1, select( "#", ... ) do t[ i ] = tostring( select( i, ... ) ); end
			Log( "Send" .. name .. " " .. table.concat( t, " " ) );
			if name == "FoundPantheon" then p.pantheon = true; end
			if name == "FoundReligion" then p.religion = select( 2, ... ); end
			if name == "GreatPersonChoice" then p.freePeople = p.freePeople - 1; end
			if name == "IdeologyChoice" then p.ideology = select( 2, ... ); end
			if name == "SetCityAvoidGrowth" then rome.avoidGrowth = select( 2, ... ); end
		end;
	end
end
