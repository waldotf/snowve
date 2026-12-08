-------------------------------------------------
-- Training plans (city auto-promotion wishlists)
--
-- Promotions a unit takes from its starting XP when a city trains or buys it, in the plan's order
-- (CvCity::SkirmApplyAutoTrainPromotions, SKIRM_CITY_AUTO_TRAIN_PROMOTIONS). The DLL keeps, per city, one list per
-- unit class (UnitCombat) and one per unit type; a unit takes its unit-type list first, then its class list.
--
-- Plans apply to the whole empire by default. The capital's lists are the empire plan (another city when there is
-- no capital). Editing "All cities" writes every city whose list matched the old empire plan; new, captured and
-- annexed cities get the empire plans. A city whose list differs has its own plan ("Only <city>"); the capital
-- always has the empire plan. Nothing is stored outside the DLL, so saves and other clients see the same plans.
--
-- Edits are sent as city tasks (TASK_SKIRM_*) when the player picks another list, switches between all cities and
-- one city, or closes the panel, not on every click. Lists sent this turn are shown until the DLL has them (g_Sent).
--
-- Opened from the city screen (button next to the city name), the Military Overview (LuaEvents.SkirmTrainingPlansOpen)
-- or a key: SNOWVE_TRAINING_PLANS in the hotkey manager (UI/SnowveHotkeys.lua), Shift+T by default.
-- Loaded from UI/InGame.lua.
--
-- Snowve: copied from the skirm branch (UI/Popups/AutoPromo/SkirmAutoPromoPopup.lua, "Turn auto-promotions into
-- empire-wide Training Plans"); the DLL side is snowve's own (CvCity m_aiAutoPromotions, ApplyAutoPromotions, the
-- City:GetSkirmAutoTrainPromotionWishlist* calls). Changes, marked "Snowve": the hotkey goes through snowve's hotkey
-- manager events (SnowveCustomHotkeyChanged, SnowveHotkeysRequestCustom), and in hot seat the panel's edits are sent
-- at the end of the turn and dropped on a player change, since a city task always goes to the active player's city.
-------------------------------------------------
include( "IconSupport" );

local KIND_CLASS = "c";
local KIND_UNIT = "u";
local CHIPS_PER_ROW = 4;

local g_bTasks = TaskTypes ~= nil
	and TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT ~= nil
	and TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION ~= nil
	and TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT ~= nil
	and TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION_FOR_UNIT_COMBAT ~= nil;

-- Units that are not trained like normal military units
local g_ExcludedUnits = {
	UNIT_HELOT = true,
	UNIT_CARGO_SHIP = true,
	UNIT_CARAVAN = true,
	UNIT_CALIFORNIA = true,
	UNIT_ARTHUR = true,
	UNIT_LANCELOT = true,
	UNIT_GAWAIN = true,
	UNIT_GERAINT = true,
	UNIT_PERCIVAL = true,
	UNIT_BORS = true,
};

-------------------------------------------------
-- Lists
-------------------------------------------------
local function Clone( list )
	local copy = {};
	for i = 1, #list do
		copy[i] = list[i];
	end
	return copy;
end

local function SameList( a, b )
	if #a ~= #b then
		return false;
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false;
		end
	end
	return true;
end

local function IndexOf( list, value )
	for i = 1, #list do
		if list[i] == value then
			return i;
		end
	end
	return nil;
end

-------------------------------------------------
-- Cities and their plans
-------------------------------------------------
local function ActivePlayer()
	return Players[Game.GetActivePlayer()];
end

-- Puppets don't choose production and never get plans
local function IsPlanCity( city )
	return city ~= nil and not city:IsPuppet();
end

local function PlanCities( pPlayer )
	local list = {};
	if pPlayer ~= nil then
		for city in pPlayer:Cities() do
			if IsPlanCity( city ) then
				table.insert( list, city );
			end
		end
	end
	return list;
end

-- The city whose lists are the empire plan: the capital, else the first city that isn't a puppet
local function AnchorCity( pPlayer )
	if pPlayer == nil then
		return nil;
	end
	local capital = pPlayer:GetCapitalCity();
	if IsPlanCity( capital ) then
		return capital;
	end
	return PlanCities( pPlayer )[1];
end

local function SameCity( a, b )
	return a ~= nil and b ~= nil and a:GetOwner() == b:GetOwner() and a:GetID() == b:GetID();
end

local function CityKey( city )
	return city:GetOwner() .. ":" .. city:GetID();
end

local function ReadDllPlan( city, kind, id )
	local ok, list = pcall( function()
		if kind == KIND_CLASS then
			return city:GetSkirmAutoTrainPromotionWishlistForUnitCombat( id );
		end
		return city:GetSkirmAutoTrainPromotionWishlist( id );
	end );
	if ok and type( list ) == "table" then
		return list;
	end
	return {};
end

-- [city key][kind .. id] = list sent this turn that the DLL may not have applied yet
local g_Sent = {};

local function ReadPlan( city, kind, id )
	local list = ReadDllPlan( city, kind, id );
	local sent = g_Sent[CityKey( city )];
	local key = kind .. id;
	if sent ~= nil and sent[key] ~= nil then
		if SameList( sent[key], list ) then
			sent[key] = nil;
		else
			return Clone( sent[key] );
		end
	end
	return list;
end

local function WritePlan( city, kind, id, list )
	if SameList( ReadPlan( city, kind, id ), list ) then
		return;
	end
	local cityID = city:GetID();
	local taskClear = ( kind == KIND_CLASS ) and TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT or TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT;
	local taskAppend = ( kind == KIND_CLASS ) and TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION_FOR_UNIT_COMBAT or TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION;
	Network.SendDoTask( cityID, taskClear, id, -1, false, false, false, false );
	for _, promoID in ipairs( list ) do
		Network.SendDoTask( cityID, taskAppend, id, promoID, false, false, false, false );
	end
	local key = CityKey( city );
	g_Sent[key] = g_Sent[key] or {};
	g_Sent[key][kind .. id] = Clone( list );
end

-------------------------------------------------
-- Units and unit classes
-------------------------------------------------
local function ClassOfUnit( unit )
	local info = unit.CombatClass and GameInfo.UnitCombatInfos[unit.CombatClass];
	return info and info.ID or -1;
end

local function IsMilitaryUnit( unit )
	if unit.Found or unit.DefaultUnitAI == "UNITAI_WORKER" or unit.DefaultUnitAI == "UNITAI_SETTLE" then
		return false;
	end
	local combat = ( unit.Combat or 0 ) + ( unit.RangedCombat or 0 );
	if ( unit.WorkRate or 0 ) > 0 and combat <= 0 then
		return false;
	end
	return unit.MilitaryProduction == true or combat > 0;
end

-- The player can train it now: has the tech, not obsolete, not replaced by a unique unit
local function CanTrainNow( pPlayer, unit )
	local ok, bCan = pcall( function() return pPlayer:CanTrain( unit.ID, true, true, true, false ); end );
	if not ( ok and bCan ) then
		return false;
	end
	if unit.ObsoleteTech ~= nil then
		local tech = GameInfoTypes[unit.ObsoleteTech];
		if tech ~= nil and Teams[pPlayer:GetTeam()]:IsHasTech( tech ) then
			return false;
		end
	end
	return true;
end

-------------------------------------------------
-- Promotions
-------------------------------------------------
local g_Pickable = nil;

-- Promotions a player can pick, with an icon (as in UI/InGame/SkirmUnitPromotions.lua); the heal never goes in a plan
local function Pickable()
	if g_Pickable == nil then
		g_Pickable = {};
		for promo in GameInfo.UnitPromotions() do
			if not promo.CannotBeChosen and promo.IconAtlas ~= nil and promo.Type ~= "PROMOTION_INSTA_HEAL" then
				table.insert( g_Pickable, promo.ID );
			end
		end
	end
	return g_Pickable;
end

local function IsAllowed( city, kind, id, promoID )
	local ok, bAllowed = pcall( function()
		if kind == KIND_CLASS then
			return city:IsSkirmAutoTrainPromotionAllowedForUnitCombat( id, promoID );
		end
		return city:IsSkirmAutoTrainPromotionAllowed( id, promoID );
	end );
	return ok and bAllowed == true;
end

local g_Prereqs = {};

-- { andID = promotion that is required, ors = promotions of which one is required }
local function Prereqs( promoID )
	local prereqs = g_Prereqs[promoID];
	if prereqs == nil then
		prereqs = { ors = {} };
		local row = GameInfo.UnitPromotions[promoID];
		if row ~= nil then
			local andRow = row.PromotionPrereq and GameInfo.UnitPromotions[row.PromotionPrereq];
			prereqs.andID = andRow and andRow.ID;
			for i = 1, 9 do
				local orType = row["PromotionPrereqOr" .. i];
				local orRow = orType and GameInfo.UnitPromotions[orType];
				if orRow ~= nil then
					table.insert( prereqs.ors, orRow.ID );
				end
			end
		end
		g_Prereqs[promoID] = prereqs;
	end
	return prereqs;
end

local function PrereqsMet( promoID, taken )
	local prereqs = Prereqs( promoID );
	if prereqs.andID ~= nil and not taken[prereqs.andID] then
		return false;
	end
	if #prereqs.ors == 0 then
		return true;
	end
	for _, orID in ipairs( prereqs.ors ) do
		if taken[orID] then
			return true;
		end
	end
	return false;
end

-- Lines of promotions: each promotion goes under the first prerequisite on the list, up to the line's first promotion.
-- { { items = { promotion IDs, by step in the line } } }, lines in database order
local function BuildLines( promoIDs )
	local listed = {};
	for _, promoID in ipairs( promoIDs ) do
		listed[promoID] = true;
	end
	local function Parent( promoID )
		local prereqs = Prereqs( promoID );
		if prereqs.andID ~= nil and listed[prereqs.andID] then
			return prereqs.andID;
		end
		for _, orID in ipairs( prereqs.ors ) do
			if listed[orID] then
				return orID;
			end
		end
		return nil;
	end
	local lines, byRoot = {}, {};
	for _, promoID in ipairs( promoIDs ) do
		local root, depth = promoID, 0;
		while depth < 10 do
			local parent = Parent( root );
			if parent == nil then
				break;
			end
			root = parent;
			depth = depth + 1;
		end
		local line = byRoot[root];
		if line == nil then
			line = { root = root, entries = {} };
			byRoot[root] = line;
			table.insert( lines, line );
		end
		table.insert( line.entries, { id = promoID, depth = depth } );
	end
	table.sort( lines, function( a, b ) return a.root < b.root; end );
	for _, line in ipairs( lines ) do
		table.sort( line.entries, function( a, b )
			if a.depth ~= b.depth then
				return a.depth < b.depth;
			end
			return a.id < b.id;
		end );
		line.items = {};
		for _, entry in ipairs( line.entries ) do
			table.insert( line.items, entry.id );
		end
	end
	return lines;
end

-- How many promotions a unit's starting XP pays for (CvUnit::experienceNeeded: 10, 30, 60, ... XP)
local function PromotionsForXP( pPlayer, iXP )
	local iPerLevel = GameDefines.EXPERIENCE_PER_LEVEL or 10;
	local iModifier = 0;
	pcall( function() iModifier = pPlayer:GetLevelExperienceModifier() or 0; end );
	local n = 0;
	while n < 20 do
		local iNeeded = iPerLevel * ( n + 1 ) * ( n + 2 ) / 2;
		if iModifier ~= 0 then
			iNeeded = math.ceil( iNeeded * ( 100 + iModifier ) / 100 );
		end
		if iXP < iNeeded then
			break;
		end
		n = n + 1;
	end
	return n;
end

-- Which entries of the list a unit takes with n promotions, as the DLL walks it: in list order, again and again,
-- each entry whose prerequisites it already has. Returns [index] = true.
local function TakenEntries( list, n )
	local taken, byIndex, count = {}, {}, 0;
	local bProgress = true;
	while count < n and bProgress do
		bProgress = false;
		for i, promoID in ipairs( list ) do
			if count >= n then
				break;
			end
			if not taken[promoID] and PrereqsMet( promoID, taken ) then
				taken[promoID] = true;
				byIndex[i] = true;
				count = count + 1;
				bProgress = true;
			end
		end
	end
	return byIndex;
end

-------------------------------------------------
-- Panel state
-------------------------------------------------
local S = {
	bOpen = false,
	cityOwner = -1,		-- the city the panel was opened from (none outside the city screen)
	cityID = -1,
	targets = {},		-- unit classes, see CollectTargets
	kind = nil,			-- the list shown: KIND_CLASS or KIND_UNIT, and its ID
	id = -1,
	scope = "empire",	-- "empire": all cities; "city": only the city the panel was opened from
	work = {},			-- the list as edited
	base = {},			-- the list as it was when last sent or loaded
	empireBase = {},	-- the empire plan when loaded
	expandedClass = -1,	-- the unit class whose unit types are listed
};

local function OpenedCity()
	if S.cityOwner < 0 then
		return nil;
	end
	local pPlayer = Players[S.cityOwner];
	local city = pPlayer and pPlayer:GetCityByID( S.cityID );
	if IsPlanCity( city ) and city:GetOwner() == Game.GetActivePlayer() then
		return city;
	end
	return nil;
end

-- The opened city when it can have its own plan (any city but the anchor)
local function OwnPlanCity()
	local city = OpenedCity();
	if city ~= nil and not SameCity( city, AnchorCity( ActivePlayer() ) ) then
		return city;
	end
	return nil;
end

-- The list the panel shows for a target: the one being edited, the city's own, or the empire plan
local function ShownPlan( kind, id )
	if kind == S.kind and id == S.id then
		return S.work;
	end
	local city = OwnPlanCity() or AnchorCity( ActivePlayer() );
	return city and ReadPlan( city, kind, id ) or {};
end

local function HasOwnPlan( kind, id )
	local city = OwnPlanCity();
	if city == nil then
		return false;
	end
	if kind == S.kind and id == S.id then
		return S.scope == "city" and not SameList( S.work, S.empireBase );
	end
	local anchor = AnchorCity( ActivePlayer() );
	return not SameList( ReadPlan( city, kind, id ), ReadPlan( anchor, kind, id ) );
end

local function HasAnyPlan( kind, id, anchor, city )
	return ( anchor ~= nil and #ReadPlan( anchor, kind, id ) > 0 ) or ( city ~= nil and #ReadPlan( city, kind, id ) > 0 );
end

-- Unit classes with a unit the player can train now, or with a plan; each with its unit types (trainable now or
-- with a plan). { { id, name, units = { { id, name, bTrainable } } } }, by name.
local function CollectTargets()
	local pPlayer = ActivePlayer();
	local anchor = AnchorCity( pPlayer );
	local city = OwnPlanCity();
	local classes, byID = {}, {};
	local function GetClass( classID )
		if byID[classID] == nil then
			local info = GameInfo.UnitCombatInfos[classID];
			byID[classID] = { id = classID, name = info and Locale.ConvertTextKey( info.Description ) or tostring( classID ), units = {} };
			table.insert( classes, byID[classID] );
		end
		return byID[classID];
	end
	for unit in GameInfo.Units() do
		if not g_ExcludedUnits[unit.Type] and IsMilitaryUnit( unit ) then
			local classID = ClassOfUnit( unit );
			if classID >= 0 then
				local bTrainable = CanTrainNow( pPlayer, unit );
				if bTrainable or HasAnyPlan( KIND_UNIT, unit.ID, anchor, city ) then
					table.insert( GetClass( classID ).units, { id = unit.ID, name = Locale.ConvertTextKey( unit.Description ), bTrainable = bTrainable } );
				end
			end
		end
	end
	for info in GameInfo.UnitCombatInfos() do
		if byID[info.ID] == nil and HasAnyPlan( KIND_CLASS, info.ID, anchor, city ) then
			GetClass( info.ID );
		end
	end
	table.sort( classes, function( a, b ) return Locale.Compare( a.name, b.name ) == -1; end );
	for _, class in ipairs( classes ) do
		table.sort( class.units, function( a, b ) return Locale.Compare( a.name, b.name ) == -1; end );
	end
	return classes;
end

local function FindClass( classID )
	for _, class in ipairs( S.targets ) do
		if class.id == classID then
			return class;
		end
	end
	return nil;
end

local function TargetName( kind, id )
	if kind == KIND_CLASS then
		local class = FindClass( id );
		return class and class.name or "";
	end
	local unit = GameInfo.Units[id];
	return unit and Locale.ConvertTextKey( unit.Description ) or "";
end

-- The unit whose starting XP the panel shows: the unit type, or the class's first unit the player can train
local function SampleUnit( kind, id )
	if kind == KIND_UNIT then
		return GameInfo.Units[id];
	end
	local class = FindClass( id );
	if class ~= nil then
		for _, unit in ipairs( class.units ) do
			if unit.bTrainable then
				return GameInfo.Units[unit.id];
			end
		end
	end
	return nil;
end

-------------------------------------------------
-- Sending
-------------------------------------------------
local function Commit()
	if S.kind == nil or SameList( S.work, S.base ) then
		return;
	end
	local pPlayer = ActivePlayer();
	if S.scope == "city" then
		local city = OwnPlanCity();
		if city ~= nil then
			WritePlan( city, S.kind, S.id, S.work );
		end
	else
		local anchor = AnchorCity( pPlayer );
		for _, city in ipairs( PlanCities( pPlayer ) ) do
			if SameCity( city, anchor ) or SameList( ReadPlan( city, S.kind, S.id ), S.empireBase ) then
				WritePlan( city, S.kind, S.id, S.work );
			end
		end
		S.empireBase = Clone( S.work );
	end
	S.base = Clone( S.work );
end

-- A new city of the player gets the empire plans
local function GiveEmpirePlans( city )
	local anchor = AnchorCity( Players[city:GetOwner()] );
	if anchor == nil or SameCity( anchor, city ) then
		return;
	end
	for info in GameInfo.UnitCombatInfos() do
		local list = ReadPlan( anchor, KIND_CLASS, info.ID );
		if #list > 0 then
			WritePlan( city, KIND_CLASS, info.ID, list );
		end
	end
	for unit in GameInfo.Units() do
		local list = ReadPlan( anchor, KIND_UNIT, unit.ID );
		if #list > 0 then
			WritePlan( city, KIND_UNIT, unit.ID, list );
		end
	end
end

-------------------------------------------------
-- Drawing
-------------------------------------------------
local RefreshAll;
local LoadTarget;

local function RefreshScroll( scroll, stack )
	stack:CalculateSize();
	stack:ReprocessAnchoring();
	scroll:CalculateInternalSize();
	scroll:ReprocessAnchoring();
end

local function TargetLabel( kind, id, name, bIndent )
	local text = name;
	if kind == S.kind and id == S.id then
		text = "[COLOR_YELLOW]" .. text .. "[ENDCOLOR]";
	end
	local n = #ShownPlan( kind, id );
	if n > 0 then
		text = text .. "  [COLOR_POSITIVE_TEXT]" .. n .. "[ENDCOLOR]";
	end
	if HasOwnPlan( kind, id ) then
		text = text .. "  [COLOR_CYAN]" .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_OWN_MARK" ) .. "[ENDCOLOR]";
	end
	if bIndent then
		text = "   " .. text;
	end
	return text;
end

local function RefreshTargets()
	Controls.TargetStack:DestroyAllChildren();
	local city = OwnPlanCity();
	for _, class in ipairs( S.targets ) do
		local row = {};
		ContextPtr:BuildInstanceForControl( "TargetInstance", row, Controls.TargetStack );
		row.TargetLabel:SetText( TargetLabel( KIND_CLASS, class.id, class.name, false ) );
		local classID = class.id;
		row.TargetButton:RegisterCallback( Mouse.eLClick, function() LoadTarget( KIND_CLASS, classID ); end );
		row.TargetButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_CLASS_TT", class.name ) );
		for _, unit in ipairs( class.units ) do
			if class.id == S.expandedClass or #ShownPlan( KIND_UNIT, unit.id ) > 0 then
				local unitRow = {};
				ContextPtr:BuildInstanceForControl( "TargetInstance", unitRow, Controls.TargetStack );
				unitRow.TargetLabel:SetText( TargetLabel( KIND_UNIT, unit.id, unit.name, true ) );
				local unitID = unit.id;
				unitRow.TargetButton:RegisterCallback( Mouse.eLClick, function() LoadTarget( KIND_UNIT, unitID ); end );
				unitRow.TargetButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_UNIT_TT", unit.name, class.name ) );
			end
		end
	end
	RefreshScroll( Controls.TargetScroll, Controls.TargetStack );
end

local function MoveEntry( i, delta )
	local j = i + delta;
	if j < 1 or j > #S.work then
		return;
	end
	S.work[i], S.work[j] = S.work[j], S.work[i];
	RefreshAll();
end

local function RemoveEntry( i )
	table.remove( S.work, i );
	RefreshAll();
end

local function ToggleEntry( promoID )
	local i = IndexOf( S.work, promoID );
	if i ~= nil then
		table.remove( S.work, i );
	elseif #S.work < 48 then
		table.insert( S.work, promoID );
	end
	RefreshAll();
end

-- The XP line, and [index] = true for the entries a unit takes (nil when the XP is unknown)
local function XPInfo()
	local pPlayer = ActivePlayer();
	local city = OpenedCity() or AnchorCity( pPlayer );
	local unit = SampleUnit( S.kind, S.id );
	if city == nil or unit == nil then
		return "", nil;
	end
	local iXP = city:GetProductionExperience( unit.ID );
	local n = PromotionsForXP( pPlayer, iXP );
	local list = S.work;
	if S.kind == KIND_UNIT then
		-- the unit's class list comes after its own list
		list = Clone( S.work );
		local classID = ClassOfUnit( unit );
		if classID >= 0 then
			for _, promoID in ipairs( ShownPlan( KIND_CLASS, classID ) ) do
				table.insert( list, promoID );
			end
		end
	end
	local unitName = Locale.ConvertTextKey( unit.Description );
	local text;
	if n == 0 then
		text = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_XP_NONE", unitName, city:GetName(), iXP );
	else
		text = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_XP", unitName, city:GetName(), iXP, n );
	end
	return text, TakenEntries( list, n );
end

local function RefreshPlan( takenByIndex )
	Controls.PlanStack:DestroyAllChildren();
	for i, promoID in ipairs( S.work ) do
		local promo = GameInfo.UnitPromotions[promoID];
		local row = {};
		ContextPtr:BuildInstanceForControl( "PlanRowInstance", row, Controls.PlanStack );
		row.PlanNumber:SetText( i .. "." );
		if promo ~= nil and IconHookup( promo.PortraitIndex, 32, promo.IconAtlas, row.PlanIcon ) then
			row.PlanIcon:SetHide( false );
		else
			row.PlanIcon:SetHide( true );
		end
		local name = promo and Locale.ConvertTextKey( promo.Description ) or tostring( promoID );
		row.PlanName:SetText( name );
		if promo ~= nil and promo.Help ~= nil then
			row.PlanRow:SetToolTipString( name .. "[NEWLINE]" .. Locale.ConvertTextKey( promo.Help ) );
		end
		if takenByIndex == nil then
			row.PlanStatus:SetText( "" );
		elseif takenByIndex[i] then
			row.PlanStatus:SetText( "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_TAKEN" ) .. "[ENDCOLOR]" );
			row.PlanStatus:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_TAKEN_TT" ) );
		else
			row.PlanStatus:SetText( "[COLOR_GREY]" .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SPARE" ) .. "[ENDCOLOR]" );
			row.PlanStatus:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SPARE_TT" ) );
		end
		local index = i;
		row.PlanUp:SetDisabled( i == 1 );
		row.PlanDown:SetDisabled( i == #S.work );
		row.PlanUp:RegisterCallback( Mouse.eLClick, function() MoveEntry( index, -1 ); end );
		row.PlanDown:RegisterCallback( Mouse.eLClick, function() MoveEntry( index, 1 ); end );
		row.PlanRemove:RegisterCallback( Mouse.eLClick, function() RemoveEntry( index ); end );
	end
	Controls.PlanEmptyLabel:SetHide( #S.work > 0 or S.kind == nil );
	RefreshScroll( Controls.PlanScroll, Controls.PlanStack );
end

local function RefreshChips()
	Controls.ChipStack:DestroyAllChildren();
	local city = AnchorCity( ActivePlayer() );
	if S.kind == nil or city == nil then
		RefreshScroll( Controls.ChipScroll, Controls.ChipStack );
		return;
	end
	local allowed = {};
	for _, promoID in ipairs( Pickable() ) do
		if IsAllowed( city, S.kind, S.id, promoID ) then
			table.insert( allowed, promoID );
		end
	end
	for _, line in ipairs( BuildLines( allowed ) ) do
		local rowControls = nil;
		for n, promoID in ipairs( line.items ) do
			if ( n - 1 ) % CHIPS_PER_ROW == 0 then
				rowControls = {};
				ContextPtr:BuildInstanceForControl( "ChipRowInstance", rowControls, Controls.ChipStack );
			end
			local promo = GameInfo.UnitPromotions[promoID];
			local chip = {};
			ContextPtr:BuildInstanceForControl( "ChipInstance", chip, rowControls.ChipRowStack );
			if IconHookup( promo.PortraitIndex, 32, promo.IconAtlas, chip.ChipIcon ) then
				chip.ChipIcon:SetHide( false );
			else
				chip.ChipIcon:SetHide( true );
			end
			local name = Locale.ConvertTextKey( promo.Description );
			local index = IndexOf( S.work, promoID );
			if index ~= nil then
				chip.ChipLabel:SetText( "[COLOR_POSITIVE_TEXT]" .. name .. "[ENDCOLOR]" );
				chip.ChipNumber:SetText( "[COLOR_POSITIVE_TEXT]" .. index .. "[ENDCOLOR]" );
			else
				chip.ChipLabel:SetText( name );
				chip.ChipNumber:SetText( "" );
			end
			local tip = name;
			if promo.Help ~= nil then
				tip = tip .. "[NEWLINE]" .. Locale.ConvertTextKey( promo.Help );
			end
			chip.ChipButton:SetToolTipString( tip );
			local id = promoID;
			chip.ChipButton:RegisterCallback( Mouse.eLClick, function() ToggleEntry( id ); end );
		end
		if rowControls ~= nil then
			rowControls.ChipRowStack:CalculateSize();
		end
	end
	RefreshScroll( Controls.ChipScroll, Controls.ChipStack );
end

local function RefreshHeader()
	local city = OwnPlanCity();
	local cityName = city and city:GetName() or "";
	Controls.TargetHeader:SetText( S.kind and TargetName( S.kind, S.id ) or "" );
	Controls.ScopeCityButton:SetHide( city == nil or S.kind == nil );
	Controls.ScopeEmpireButton:SetHide( S.kind == nil );
	local empireText = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SCOPE_EMPIRE" );
	local cityText = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SCOPE_CITY", cityName );
	if S.scope == "city" then
		Controls.ScopeEmpireLabel:SetText( empireText );
		Controls.ScopeCityLabel:SetText( "[COLOR_YELLOW]" .. cityText .. "[ENDCOLOR]" );
		Controls.ScopeEmpireButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_BACK_TO_EMPIRE_TT", cityName ) );
	else
		Controls.ScopeEmpireLabel:SetText( "[COLOR_YELLOW]" .. empireText .. "[ENDCOLOR]" );
		Controls.ScopeCityLabel:SetText( cityText );
		Controls.ScopeEmpireButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SCOPE_EMPIRE_TT" ) );
	end
	Controls.ScopeCityButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_SCOPE_CITY_TT", cityName ) );
end

RefreshAll = function()
	RefreshHeader();
	local info, takenByIndex = "", nil;
	if AnchorCity( ActivePlayer() ) == nil then
		info = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_NO_CITY" );
	elseif S.kind == nil then
		info = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_PICK" );
	else
		info, takenByIndex = XPInfo();
		if S.kind == KIND_UNIT then
			local unit = GameInfo.Units[S.id];
			local class = unit and FindClass( ClassOfUnit( unit ) );
			if class ~= nil then
				info = Locale.ConvertTextKey( "TXT_KEY_SKIRM_TRAINING_PLANS_UNIT_FIRST", class.name ) .. " " .. info;
			end
		end
	end
	Controls.InfoLabel:SetText( info );
	RefreshTargets();
	RefreshPlan( takenByIndex );
	RefreshChips();
end

LoadTarget = function( kind, id )
	Commit();
	S.kind, S.id = kind, id;
	local anchor = AnchorCity( ActivePlayer() );
	local empire = anchor and ReadPlan( anchor, kind, id ) or {};
	S.empireBase = Clone( empire );
	local city = OwnPlanCity();
	local own = city and ReadPlan( city, kind, id );
	if own ~= nil and not SameList( own, empire ) then
		S.scope = "city";
		S.work = Clone( own );
	else
		S.scope = "empire";
		S.work = Clone( empire );
	end
	S.base = Clone( S.work );
	if kind == KIND_CLASS then
		S.expandedClass = id;
	else
		local unit = GameInfo.Units[id];
		S.expandedClass = unit and ClassOfUnit( unit ) or -1;
	end
	RefreshAll();
end

-- "All cities": while the city has its own plan, it takes the empire plan again
Controls.ScopeEmpireButton:RegisterCallback( Mouse.eLClick, function()
	if S.kind == nil or S.scope == "empire" then
		return;
	end
	local city = OwnPlanCity();
	if city ~= nil then
		WritePlan( city, S.kind, S.id, S.empireBase );
	end
	S.scope = "empire";
	S.work = Clone( S.empireBase );
	S.base = Clone( S.work );
	RefreshAll();
end );

-- "Only <city>": edits from now on go to this city alone
Controls.ScopeCityButton:RegisterCallback( Mouse.eLClick, function()
	if S.kind == nil or S.scope == "city" or OwnPlanCity() == nil then
		return;
	end
	Commit();
	S.scope = "city";
	S.base = Clone( S.work );
	RefreshAll();
end );

-------------------------------------------------
-- Opening and closing
-------------------------------------------------
-- The list to show first: the class of the unit the city is building, else the first class with a plan, else the first
local function FirstTarget()
	local city = OpenedCity();
	local unitID = city and city:GetProductionUnit();
	if unitID ~= nil and unitID >= 0 then
		local unit = GameInfo.Units[unitID];
		local classID = unit and ClassOfUnit( unit ) or -1;
		if FindClass( classID ) ~= nil then
			return classID;
		end
	end
	for _, class in ipairs( S.targets ) do
		if #ShownPlan( KIND_CLASS, class.id ) > 0 then
			return class.id;
		end
	end
	return S.targets[1] and S.targets[1].id;
end

local function ClosePanel()
	if not S.bOpen then
		return;
	end
	Commit();
	S.bOpen = false;
	S.kind = nil;
	Controls.AutoPromotionPanelBlocker:SetHide( true );
end

local function OpenPanel( city )
	if not g_bTasks or ActivePlayer() == nil then
		return;
	end
	if IsPlanCity( city ) and city:GetOwner() == Game.GetActivePlayer() then
		S.cityOwner, S.cityID = city:GetOwner(), city:GetID();
	else
		S.cityOwner, S.cityID = -1, -1;
	end
	S.bOpen = true;
	S.kind = nil;
	S.work, S.base, S.empireBase = {}, {}, {};
	S.targets = CollectTargets();
	Controls.AutoPromotionPanelBlocker:SetHide( false );
	local classID = FirstTarget();
	if classID ~= nil then
		LoadTarget( KIND_CLASS, classID );
	else
		RefreshAll();
	end
end

local function TogglePanel()
	if S.bOpen then
		ClosePanel();
	elseif UI.IsCityScreenUp() and not UI.IsCityScreenViewingMode() then
		OpenPanel( UI.GetHeadSelectedCity() );
	else
		OpenPanel( nil );
	end
end

Controls.AutoPromoCloseButton:RegisterCallback( Mouse.eLClick, ClosePanel );
Controls.OverlayAutoPromotionButton:RegisterCallback( Mouse.eLClick, function()
	OpenPanel( UI.GetHeadSelectedCity() );
end );
LuaEvents.SkirmTrainingPlansOpen.Add( function()
	if not S.bOpen then
		TogglePanel();
	end
end );

-------------------------------------------------
-- City screen button
-------------------------------------------------
local function UpdateCityScreenButton()
	local city = UI.GetHeadSelectedCity();
	local bShow = g_bTasks and UI.IsCityScreenUp() and not UI.IsCityScreenViewingMode()
		and IsPlanCity( city ) and city:GetOwner() == Game.GetActivePlayer();
	Controls.OverlayRoot:SetHide( not bShow );
end

Events.SerialEventEnterCityScreen.Add( UpdateCityScreenButton );
Events.SerialEventCityScreenDirty.Add( function()
	-- dirty events can come while UI.IsCityScreenUp() is briefly false; only the exit event hides the button
	if UI.IsCityScreenUp() then
		UpdateCityScreenButton();
	end
end );
Events.SerialEventExitCityScreen.Add( function()
	Controls.OverlayRoot:SetHide( true );
	if S.bOpen and S.cityOwner >= 0 then
		ClosePanel();
	end
end );

-------------------------------------------------
-- New cities get the empire plans
-------------------------------------------------
-- [player] = { [city ID] = true } for the cities (not puppets) already seen; built when a player is first seen, so
-- cities that exist then (as in a loaded game) keep their plans
local g_KnownCities = {};

local function KnownCities( iPlayer )
	local known = g_KnownCities[iPlayer];
	if known == nil then
		known = {};
		for _, city in ipairs( PlanCities( Players[iPlayer] ) ) do
			known[city:GetID()] = true;
		end
		g_KnownCities[iPlayer] = known;
	end
	return known;
end

local function CheckNewCities()
	local iPlayer = Game.GetActivePlayer();
	local pPlayer = Players[iPlayer];
	if not g_bTasks or pPlayer == nil then
		return;
	end
	local known = KnownCities( iPlayer );
	for _, city in ipairs( PlanCities( pPlayer ) ) do
		if not known[city:GetID()] then
			known[city:GetID()] = true;
			GiveEmpirePlans( city );
		end
	end
end

Events.SerialEventCityCreated.Add( function( hexPos, iPlayer, iCityID )
	if iPlayer == Game.GetActivePlayer() then
		CheckNewCities();
	end
end );
Events.ActivePlayerTurnStart.Add( function()
	-- lists sent last turn are in the DLL by now
	g_Sent = {};
	CheckNewCities();
end );
KnownCities( Game.GetActivePlayer() );

-------------------------------------------------
-- Keys
-------------------------------------------------
-- the hotkey manager's SNOWVE_TRAINING_PLANS (virtual key code, nil = unbound) and its modifiers
local g_iKey = Keys.T or 84;
local g_bCtrl, g_bAlt, g_bShift = false, false, true;

LuaEvents.SnowveCustomHotkeyChanged.Add( function( sType, iKey, bCtrl, bAlt, bShift ) -- Snowve: snowve's hotkey manager
	if sType ~= "SNOWVE_TRAINING_PLANS" then
		return;
	end
	g_iKey = iKey;
	g_bCtrl, g_bAlt, g_bShift = bCtrl == true, bAlt == true, bShift == true;
end );

-- Escape closes the panel; Enter does nothing (it would also fire on the focused button)
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg ~= KeyEvents.KeyDown then
		return false;
	end
	if S.bOpen and wParam == Keys.VK_ESCAPE then
		ClosePanel();
		return true;
	end
	if g_iKey ~= nil and wParam == g_iKey and UIManager:GetShift() == g_bShift
		and UIManager:GetAlt() == g_bAlt and UIManager:GetControl() == g_bCtrl then
		TogglePanel();
		return true;
	end
	return false;
end );

-- Snowve: hot seat. Edits are city tasks, which go to the active player's city with that ID, so they are sent while
-- the player who made them is still active, and an open panel is dropped (not sent) when the player changes.
Events.ActivePlayerTurnEnd.Add( ClosePanel );
Events.GameplaySetActivePlayer.Add( function()
	S.bOpen = false;
	S.kind = nil;
	Controls.AutoPromotionPanelBlocker:SetHide( true );
	g_Sent = {};
	UpdateCityScreenButton();
end );

LuaEvents.SnowveHotkeysRequestCustom(); -- Snowve: snowve's hotkey manager
if UI.IsCityScreenUp() then
	UpdateCityScreenButton();
end
ContextPtr:SetHide( false );
