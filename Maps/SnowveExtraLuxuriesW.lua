------------------------------------------------------------------------------
--	FILE:	 SnowveExtraLuxuriesW.lua
--	PURPOSE: Lekmod luxuries the Weevee maps' luxury code doesn't list, so the
--	         maps can place them.
------------------------------------------------------------------------------
--	AssignStartingPlots only assigns and places luxuries it has weights for
--	(__InitLuxuryWeights) and plot lists for (GetIndicesForLuxuryType), and the
--	Weevee helpers list only the base game's, the expansions' and Barathor's.
--	Each map adds the ones it places with SnowveAddExtraLuxuries from its luxury
--	setup, and asks SnowveExtraLuxuryLists first in GetIndicesForLuxuryType.
--
--	Regions: the luxury_region_weights lists, 1 tundra, 2 jungle, 3 forest,
--	4 desert, 5 hills, 6 plains, 7 grass, 8 hybrid. PlotLists: the lists of
--	GenerateLuxuryPlotListsInRegion, 6 jungle hills, 7 forest hills, 8 flat
--	jungle, 15 flat forest not on tundra. Placement rules from the game's
--	Resources, Resource_FeatureBooleans and Resource_FeatureTerrainBooleans.
------------------------------------------------------------------------------
SNOWVE_EXTRA_LUXURIES = {
	-- Jungle or forest over plains or grass, flat or hills: cocoa's weights,
	-- plus a hills weight, since cocoa is flat only. Leans to jungle: twice
	-- cocoa's weight in jungle regions (80, so about a quarter of them), and
	-- both jungle lists (flat, then hills) before the forest ones.
	RESOURCE_RUBBER = {
		IDField = "rubber_ID",
		Regions = {[2] = 80, [3] = 10, [5] = 8, [8] = 5},
		Fallback = 5,
		CityState = 5,
		PlotLists = {8, 6, 15, 7},
	},
	-- Jungle or forest over plains or grass, flat only: citrus's weights.
	RESOURCE_COCONUT = {
		IDField = "coconut_ID",
		Regions = {[2] = 40, [3] = 10, [8] = 5},
		Fallback = 5,
		CityState = 5,
		PlotLists = {8, 15},
	},
};
------------------------------------------------------------------------------
-- Adds each of types (Resources Type names) to asp's luxury weights, and
-- remembers its plot lists. A type the game doesn't have is skipped.
function SnowveAddExtraLuxuries(asp, types)
	if asp.snowveExtraLuxuryLists == nil then
		asp.snowveExtraLuxuryLists = {};
	end
	local i = 1;
	while i <= #types do
		local def = SNOWVE_EXTRA_LUXURIES[types[i]];
		local id = GameInfoTypes[types[i]];
		if def ~= nil and id ~= nil then
			asp[def.IDField] = id;
			local list = 1;
			while list <= 8 do
				local weight = def.Regions[list];
				if weight ~= nil and asp.luxury_region_weights[list] ~= nil then
					table.insert(asp.luxury_region_weights[list], {id, weight});
				end
				list = list + 1;
			end
			if asp.luxury_fallback_weights ~= nil then
				table.insert(asp.luxury_fallback_weights, {id, def.Fallback});
			end
			if asp.luxury_city_state_weights ~= nil then
				table.insert(asp.luxury_city_state_weights, {id, def.CityState});
			end
			asp.snowveExtraLuxuryLists[id] = def.PlotLists;
		end
		i = i + 1;
	end
end
------------------------------------------------------------------------------
-- The plot lists for an added luxury, as GetIndicesForLuxuryType returns them
-- (unused ones -1), or nil for any other resource.
function SnowveExtraLuxuryLists(asp, resource_ID)
	if asp.snowveExtraLuxuryLists == nil or resource_ID == nil then
		return nil;
	end
	local lists = asp.snowveExtraLuxuryLists[resource_ID];
	if lists == nil then
		return nil;
	end
	return lists[1] or -1, lists[2] or -1, lists[3] or -1, lists[4] or -1;
end
