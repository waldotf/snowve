-------------------------------------------------
-- Promotions column of the unit list and the Military Overview
--
-- The Status column of both screens shows the promotions the player chose instead: pickable promotions
-- (CannotBeChosen 0, with an icon) the unit type doesn't start with (Unit_FreePromotions). Promotions from policies
-- or upgrades show too: the game doesn't record where a promotion came from. The heal promotion never shows.
-- Icons 32 px from the left, overlapping when they don't fit; their names go into the row's tooltip.
-- Included by UI/InGame/UnitList.lua and UI/InGame/MilitaryOverview.lua (both need IconSupport).
-------------------------------------------------
include( "IconSupport" );

local MAX_PROMO_ICONS = 10;
local g_Pickable = nil;
local g_FreeByUnit = {};

function SkirmChosenPromotions( unit )
	if g_Pickable == nil then
		g_Pickable = {};
		for promo in GameInfo.UnitPromotions() do
			if not promo.CannotBeChosen and promo.IconAtlas ~= nil and promo.Type ~= "PROMOTION_INSTA_HEAL" then
				table.insert( g_Pickable, promo );
			end
		end
	end
	local unitType = GameInfo.Units[unit:GetUnitType()].Type;
	local free = g_FreeByUnit[unitType];
	if free == nil then
		free = {};
		for row in GameInfo.Unit_FreePromotions{ UnitType = unitType } do
			free[row.PromotionType] = true;
		end
		g_FreeByUnit[unitType] = free;
	end
	local list = {};
	for _, promo in ipairs( g_Pickable ) do
		if not free[promo.Type] and unit:IsHasPromotion( promo.ID ) then
			table.insert( list, promo );
		end
	end
	return list;
end

-- fills instance.PromoBox (Promo1 .. Promo10) and the row tooltip, which starts with sFirstLine if given; returns the
-- number of chosen promotions
function SkirmShowPromotions( instance, unit, sFirstLine )
	local list = SkirmChosenPromotions( unit );
	local n = math.min( #list, MAX_PROMO_ICONS );
	local freeX = instance.PromoBox:GetSizeX();
	local step = 34;
	if n > 1 and (n - 1) * step + 32 > freeX then
		step = math.max( 8, math.floor( (freeX - 32) / (n - 1) ) );
	end
	for i = 1, MAX_PROMO_ICONS do
		local icon = instance["Promo" .. i];
		local promo = list[i];
		if i <= n and IconHookup( promo.PortraitIndex, 32, promo.IconAtlas, icon ) then
			icon:SetOffsetVal( (i - 1) * step, 0 );
			icon:SetHide( false );
		else
			icon:SetHide( true );
		end
	end
	local names = {};
	if sFirstLine ~= nil and sFirstLine ~= "" then
		table.insert( names, sFirstLine );
	end
	for _, promo in ipairs( list ) do
		table.insert( names, Locale.ConvertTextKey( promo.Description ) );
	end
	instance.Button:SetToolTipString( table.concat( names, "[NEWLINE]" ) );
	return #list;
end
