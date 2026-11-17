------------------------------------------------------------------------------
--	FILE:	 Defiance Lanes v0.1.lua
--	PURPOSE: Two-team map made of lanes. Every player shares a lane with one
--	         opponent. Mountain walls keep the lanes apart; a wall leaves a
--	         gap (the back door) at each back edge of the map.
--	Based on Defiance Skirmish v7: West vs East by Bob Thomas (Firaxis),
--	HellBlazers Teamer Map, Leszek Deska's mirroring, put together by Meota.
------------------------------------------------------------------------------
--	Layout, bottom to top: lane 1, wall, lane 2, wall, ... One team starts in
--	the west half, the other in the east half. Each lane is its own
--	point-mirrored duel map: the east half of a lane is the west half of the
--	same lane, turned by 180 degrees. A lane must have an even number of rows
--	for that turn to land on hexes.
------------------------------------------------------------------------------

include("SKIMapGeneratorW");
include("SKIMultilayeredFractalW");
include("SKIFeatureGeneratorW");
include("SKITerrainGeneratorW");

-- Custom option numbers. 1 to 3 are World Age, Temperature and Rainfall;
-- SKIMapGeneratorW reads Lakes as option 4.
local OPT_LANES = 5;
local OPT_LANE_HEIGHT = 6;
local OPT_WIDTH = 7;
local OPT_FRONTLINE = 8;
local OPT_START_DEPTH = 9;
local OPT_WALL_DISTANCE = 10;
local OPT_BACK_DOOR = 11;
local OPT_WONDERS = 12;

local WALL_ROWS = 2;        -- rows of mountains between two lanes
local MIN_LANE_HEIGHT = 4;  -- lanes lower than this are merged
local AUTO_WIDTH = {20, 28, 30, 38}; -- map width by number of lanes

------------------------------------------------------------------------------
function GetMapScriptInfo()
	local world_age, temperature, rainfall, sea_level, resources = GetCoreMapOptions()
	return {
		Name = "[COLOR_POSITIVE_TEXT]Defiance Lanes v0.1[ENDCOLOR]",
		Description = "Every player shares a lane with one opponent. Mountain walls keep the lanes apart, with a gap at each back edge of the map. Each lane is mirrored. Based on Defiance Skirmish v7.",
		SupportsMultiplayer = true,
		IconIndex = 18,
		CustomOptions = {world_age, temperature, rainfall,
			{
				Name = "Lakes",	-- (4)
				Values = {
					"1 Tile Only",
					"[COLOR_POSITIVE_TEXT]Big Lakes[ENDCOLOR]",
				},
				DefaultValue = 2,
				SortPriority = -95,
			},
			{
				Name = "Lanes",	-- (5)
				Values = {
					"[COLOR_POSITIVE_TEXT]Auto - one per player of a team[ENDCOLOR]",
					"1",
					"2",
					"3",
					"4",
				},
				DefaultValue = 1,
				SortPriority = -105,
			},
			{
				Name = "Lane Height",	-- (6) 6 + 2 * value
				Values = {
					"8",
					"[COLOR_POSITIVE_TEXT]10[ENDCOLOR]",
					"12",
					"14",
					"16",
				},
				DefaultValue = 2,
				SortPriority = -104,
			},
			{
				Name = "Land Size X",	-- (7) 18 + 2 * (value - 1)
				Values = {
					"[COLOR_POSITIVE_TEXT]Auto - 20, 28, 30, 38 for 1 to 4 lanes[ENDCOLOR]",
					"20",
					"22",
					"24",
					"26",
					"28",
					"30",
					"32",
					"34",
					"36",
					"38",
					"40",
					"42",
					"44",
					"46",
					"48",
					"50",
					"52",
					"54",
				},
				DefaultValue = 1,
				SortPriority = -103,
			},
			{
				Name = "Frontline Distance", -- (8) fewest tiles between a start and the middle of the map
				Values = {
					"0",
					"1",
					"2",
					"[COLOR_POSITIVE_TEXT]3[ENDCOLOR]",
					"4",
					"5",
					"6",
					"7",
					"8",
					"9",
					"10",
					"11",
					"12",
				},
				DefaultValue = 4,
				SortPriority = -102,
			},
			{
				Name = "Start Zone Depth", -- (9) columns behind the Frontline Distance a start may be in
				Values = {
					"1",
					"2",
					"3",
					"[COLOR_POSITIVE_TEXT]4[ENDCOLOR]",
					"5",
					"6",
					"7",
					"8",
				},
				DefaultValue = 4,
				SortPriority = -101,
			},
			{
				Name = "Wall Distance", -- (10) fewest tiles between a start and a lane wall or map edge
				Values = {
					"0",
					"1",
					"2",
					"[COLOR_POSITIVE_TEXT]3[ENDCOLOR]",
					"4",
					"5",
				},
				DefaultValue = 4,
				SortPriority = -100,
			},
			{
				Name = "Back Door Width", -- (11) columns a wall leaves open at each back edge
				Values = {
					"1",
					"[COLOR_POSITIVE_TEXT]2[ENDCOLOR]",
					"3",
					"4",
				},
				DefaultValue = 2,
				SortPriority = -99,
			},
			{
				Name = "Natural Wonders", -- (12) placed on the whole map before mirroring
				Values = {
					"0",
					"1",
					"2",
					"3",
					"4",
					"5",
					"6",
					"[COLOR_POSITIVE_TEXT]Random 1 to 3[ENDCOLOR]",
				},
				DefaultValue = 8,
				SortPriority = -98,
			},
		},
	}
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
-- The two sides, as lists of player IDs in slot order. With two teams the
-- team of the first player starts in the west. Otherwise players alternate.
------------------------------------------------------------------------------
function GetLaneSides()
	local teams, perTeam, ids = {}, {}, {};
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[i];
		if player ~= nil and player:IsEverAlive() then
			table.insert(ids, i);
			local team = player:GetTeam();
			if perTeam[team] == nil then
				perTeam[team] = {};
				table.insert(teams, team);
			end
			table.insert(perTeam[team], i);
		end
	end
	if #teams == 2 then
		return perTeam[teams[1]], perTeam[teams[2]];
	end
	local west, east = {}, {};
	for n, id in ipairs(ids) do
		if n % 2 == 1 then
			table.insert(west, id);
		else
			table.insert(east, id);
		end
	end
	return west, east;
end
------------------------------------------------------------------------------
-- Number of lanes: the Lanes option, or with Auto the size of the larger team.
function GetNumLanes()
	local lanes = Map.GetCustomOption(OPT_LANES) - 1; -- 0 is Auto
	if lanes < 1 then
		local ok, west, east = pcall(GetLaneSides);
		if ok and west ~= nil and east ~= nil then
			lanes = math.max(#west, #east);
		end
		if lanes < 1 then
			print("Lanes: could not count the players, using 2 lanes.");
			lanes = 2;
		end
	end
	return lanes;
end
------------------------------------------------------------------------------
function GetMapInitData(worldSize)
	-- The grid is sized for the lanes. The players are set up before the map,
	-- so the number of lanes can follow the team size.
	local lanes = GetNumLanes();

	local laneHeight = 6 + Map.GetCustomOption(OPT_LANE_HEIGHT) * 2;
	local height = lanes * laneHeight + (lanes - 1) * WALL_ROWS;

	local width = AUTO_WIDTH[math.min(lanes, #AUTO_WIDTH)];
	local widthOption = Map.GetCustomOption(OPT_WIDTH);
	if widthOption > 1 then
		width = 18 + (widthOption - 1) * 2;
	end

	print("Lanes: grid", width, "x", height, "for", lanes, "lanes of", laneHeight, "rows");
	local world = GameInfo.Worlds[worldSize];
	if (world ~= nil) then
		return {
			Width = width,
			Height = height,
			WrapX = false,
		};
	end
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
-- Lane layout. Worked out from the grid, so it also holds when the grid was
-- not sized for this number of lanes.
------------------------------------------------------------------------------
local g_layout = nil;
local g_laneOrder = nil; -- lane number of each pair of opponents

function GetLaneLayout()
	if g_layout ~= nil then
		return g_layout;
	end
	local iW, iH = Map.GetGridSize();
	local west, east = GetLaneSides();

	local numLanes = GetNumLanes();
	-- Too many lanes for this grid: fewer lanes, shared by several players.
	local maxLanes = math.max(1, math.floor((iH + WALL_ROWS) / (MIN_LANE_HEIGHT + WALL_ROWS)));
	if numLanes > maxLanes then
		numLanes = maxLanes;
	end
	local laneHeight = math.floor((iH - (numLanes - 1) * WALL_ROWS) / numLanes);
	laneHeight = laneHeight - (laneHeight % 2); -- even, see the file header

	local lanes, laneOfRow = {}, {};
	for k = 1, numLanes do
		local y0 = (k - 1) * (laneHeight + WALL_ROWS);
		lanes[k] = {y0 = y0, y1 = y0 + laneHeight - 1};
		for y = y0, y0 + laneHeight - 1 do
			laneOfRow[y] = k;
		end
	end

	g_layout = {
		width = iW,
		height = iH,
		numLanes = numLanes,
		laneHeight = laneHeight,
		lanes = lanes,
		laneOfRow = laneOfRow,
		-- Rows from usedHeight up are left over and filled with mountains.
		usedHeight = numLanes * laneHeight + (numLanes - 1) * WALL_ROWS,
		backDoor = math.min(Map.GetCustomOption(OPT_BACK_DOOR), math.floor(iW / 2) - 1),
		west = west,
		east = east,
	};
	print("Lanes:", numLanes, "lanes of", laneHeight, "rows on a", iW, "x", iH, "grid; back door", g_layout.backDoor);
	return g_layout;
end
------------------------------------------------------------------------------
-- The back door: the columns a wall leaves open at each back edge.
function IsBackDoorPlot(x, y)
	local layout = GetLaneLayout();
	if layout.laneOfRow[y] ~= nil or y >= layout.usedHeight then
		return false;
	end
	return x < layout.backDoor or x >= layout.width - layout.backDoor;
end
------------------------------------------------------------------------------
function IsWallPlot(x, y)
	local layout = GetLaneLayout();
	if layout.laneOfRow[y] ~= nil then
		return false;
	end
	return not IsBackDoorPlot(x, y);
end
------------------------------------------------------------------------------
-- Where a plot goes when its lane is turned by 180 degrees. Wall rows turn
-- with the whole map, so a back door lands on a back door.
function GetMirroredXY(x, y)
	local layout = GetLaneLayout();
	local lane = layout.lanes[layout.laneOfRow[y]];
	if lane ~= nil then
		return layout.width - 1 - x, lane.y0 + lane.y1 - y;
	elseif y < layout.usedHeight then
		return layout.width - 1 - x, layout.usedHeight - 1 - y;
	end
	return layout.width - 1 - x, y;
end
------------------------------------------------------------------------------
function getMirroredPlot(plot)
	local x, y = GetMirroredXY(plot:GetX(), plot:GetY());
	return Map.GetPlot(x, y);
end
------------------------------------------------------------------------------
-- How far a row is from the middle of its lane: 0 in the middle, close to 1
-- next to a wall. Wall rows count as 1.
function GetLaneLatitude(y)
	local layout = GetLaneLayout();
	local lane = layout.lanes[layout.laneOfRow[y]];
	if lane == nil then
		return 1;
	end
	return math.abs((lane.y0 + lane.y1) / 2 - y) / (layout.laneHeight / 2);
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
function MultilayeredFractal:GeneratePlotsByRegion()
	-- Sirian's MultilayeredFractal controlling function.
	-- You -MUST- customize this function for each script using MultilayeredFractal.
	--
	-- This implementation is specific to Lanes.
	local iW, iH = Map.GetGridSize();

	-- Fill all rows with land plots.
	self.wholeworldPlotTypes = table.fill(PlotTypes.PLOT_LAND, iW * iH);

	-- Apply hills and mountains.
	local world_age = Map.GetCustomOption(1)
	if world_age == 4 then
		world_age = 1 + Map.Rand(3, "Random World Age - Lua");
	end
	local args = {world_age = world_age};
	self:ApplyTectonics(args)

	-- Lane walls. The back doors stay passable.
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local i = y * iW + x + 1;
			if IsWallPlot(x, y) then
				self.wholeworldPlotTypes[i] = PlotTypes.PLOT_MOUNTAIN;
			elseif IsBackDoorPlot(x, y) and self.wholeworldPlotTypes[i] == PlotTypes.PLOT_MOUNTAIN then
				self.wholeworldPlotTypes[i] = PlotTypes.PLOT_HILLS;
			end
		end
	end

	-- Plot Type generation completed. Return global plot array.
	return self.wholeworldPlotTypes
end
------------------------------------------------------------------------------
function GeneratePlotTypes()
	print("Setting Plot Types (Lua Lanes) ...");

	local layered_world = MultilayeredFractal.Create();
	local plot_list = layered_world:GeneratePlotsByRegion();

	SetPlotTypes(plot_list);

	local args = {bExpandCoasts = false};
	GenerateCoasts(args);
end
----------------------------------------------------------------------------------

----------------------------------------------------------------------------------
-- Makes the walls solid again and the back doors passable. Lakes and Natural
-- Wonders are placed without regard to the walls.
function EnforceLaneWalls()
	local layout = GetLaneLayout();
	local iW, iH = Map.GetGridSize();
	for y = 0, iH - 1 do
		if layout.laneOfRow[y] == nil then
			for x = 0, iW - 1 do
				local plot = Map.GetPlot(x, y);
				if IsWallPlot(x, y) then
					if plot:GetPlotType() ~= PlotTypes.PLOT_MOUNTAIN then
						plot:SetPlotType(PlotTypes.PLOT_MOUNTAIN, false, false);
					end
					if plot:GetFeatureType() ~= FeatureTypes.NO_FEATURE then
						plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1);
					end
					if plot:GetResourceType(-1) ~= -1 then
						plot:SetResourceType(-1, 0);
					end
					if plot:GetImprovementType() ~= -1 then
						plot:SetImprovementType(-1);
					end
				else
					if plot:IsWater() then
						plot:SetPlotType(PlotTypes.PLOT_LAND, false, false);
					elseif plot:GetPlotType() == PlotTypes.PLOT_MOUNTAIN then
						plot:SetPlotType(PlotTypes.PLOT_HILLS, false, false);
					end
					local featureType = plot:GetFeatureType();
					if featureType ~= FeatureTypes.NO_FEATURE and plot:IsImpassable() then
						plot:SetFeatureType(FeatureTypes.NO_FEATURE, -1);
					end
				end
			end
		end
	end
end
----------------------------------------------------------------------------------
local BaseAddLakes = AddLakes;

function AddLakes()
	BaseAddLakes();
	EnforceLaneWalls();
end
----------------------------------------------------------------------------------

----------------------------------------------------------------------------------
local g_bSideTundra = false;

function TerrainGenerator:GetLatitudeAtPlot(iX, iY)
	-- Every lane has its own climate, like a duel map: warm in the middle rows, cold next to the walls.
	local lat = GetLaneLatitude(iY);
	if g_bSideTundra then
		local latX = math.abs((self.iWidth / 2) - iX) / (self.iWidth / 2);
		lat = math.max(lat, latX);
	end
	lat = lat + (128 - self.variation:GetHeight(iX, iY))/(255.0 * 5.0);
	lat = 0.8 * (math.clamp(lat, 0, 1));
	return lat;
end
----------------------------------------------------------------------------------
function GenerateTerrain()
	print("Generating Terrain (Lua Lanes) ...");
	g_bSideTundra = (Map.Rand(2, "Side Tundra Chance") == 1);

	-- Get Temperature setting input by user.
	local temp = Map.GetCustomOption(2)
	if temp == 4 then
		temp = 1 + Map.Rand(3, "Random Temperature - Lua");
	end

	local args = {temperature = temp};
	local terraingen = TerrainGenerator.Create(args);

	terrainTypes = terraingen:GenerateTerrain();

	SetTerrainTypes(terrainTypes);
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
function FeatureGenerator:GetLatitudeAtPlot(iX, iY)
	local lat = GetLaneLatitude(iY);
	if g_bSideTundra then
		local latX = math.abs((self.iGridW/2) - iX)/(self.iGridW/2);
		lat = math.max(lat, latX);
	end

	local adjusted_lat = 0.8 * lat;

	return adjusted_lat
end
------------------------------------------------------------------------------
function FeatureGenerator:AddIceAtPlot(plot, iX, iY, lat)
	return
end
------------------------------------------------------------------------------
function FeatureGenerator:AddJunglesAtPlot(plot, iX, iY, lat)
	local jungle_height = self.jungles:GetHeight(iX, iY);
	local climate_info = GameInfo.Climates[Map.GetClimate()];

	-- Very small chance to ignore latitude restriction (about 1%)
	local ignore_lat = (Map.Rand(100, "Jungle Latitude Ignore") == 1);

	if jungle_height <= self.iJungleTop and (ignore_lat or jungle_height >= self.iJungleBottom + (self.iJungleRange * lat)) then
		if(plot:CanHaveFeature(self.featureJungle)) then
			plot:SetFeatureType(self.featureJungle, -1);
		end
	end
end
------------------------------------------------------------------------------
function AddFeatures()
	print("Adding Features (Lua Lanes) ...");

	-- Get Rainfall setting input by user.
	local rain = Map.GetCustomOption(3)
	if rain == 4 then
		rain = 1 + Map.Rand(3, "Random Rainfall - Lua");
	end

	local args = {rainfall = rain}
	local featuregen = FeatureGenerator.Create(args);

	featuregen:AddFeatures(false);
end
------------------------------------------------------------------------------
function GetRiverValueAtPlot(plot)
	-- Custom method to force rivers to flow away from the map center.
	local iW, iH = Map.GetGridSize()
	local x = plot:GetX()
	local y = plot:GetY()
	local random_factor = Map.Rand(3, "River direction random factor - Skirmish LUA");
	local direction_influence_value = (math.abs(iW - (x - (iW / 2))) + ((math.abs(y - (iH / 2))) / 3)) * random_factor;

	local numPlots = PlotTypes.NUM_PLOT_TYPES;
	local sum = ((numPlots - plot:GetPlotType()) * 20) + direction_influence_value;

	local numDirections = DirectionTypes.NUM_DIRECTION_TYPES;
	for direction = 0, numDirections - 1 do
		local adjacentPlot = Map.PlotDirection(plot:GetX(), plot:GetY(), direction);
		if (adjacentPlot ~= nil) then
			sum = sum + (numPlots - adjacentPlot:GetPlotType());
		else
			sum = sum + (numPlots * 10);
		end
	end
	sum = sum + Map.Rand(10, "River Rand");

	return sum;
end
------------------------------------------------------------------------------
function DoRiver(startPlot, thisFlowDirection, originalFlowDirection, riverID)
	-- Customizing to handle problems in top row of the map. Only this aspect has been altered.

	local iW, iH = Map.GetGridSize()
	thisFlowDirection = thisFlowDirection or FlowDirectionTypes.NO_FLOWDIRECTION;
	originalFlowDirection = originalFlowDirection or FlowDirectionTypes.NO_FLOWDIRECTION;

	-- pStartPlot = the plot at whose SE corner the river is starting
	if (riverID == nil) then
		riverID = nextRiverID;
		nextRiverID = nextRiverID + 1;
	end

	local otherRiverID = _rivers[startPlot]
	if (otherRiverID ~= nil and otherRiverID ~= riverID and originalFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION) then
		return; -- Another river already exists here; can't branch off of an existing river!
	end

	local riverPlot;
	
	local bestFlowDirection = FlowDirectionTypes.NO_FLOWDIRECTION;
	if (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTH) then
	
		riverPlot = startPlot;
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_EAST);
		if ( adjacentPlot == nil or riverPlot:IsWOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater() ) then
			return;
		end

		_rivers[riverPlot] = riverID;
		riverPlot:SetWOfRiver(true, thisFlowDirection);
		riverPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_NORTHEAST);
		
	elseif (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTHEAST) then
	
		riverPlot = startPlot;
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_SOUTHEAST);
		if ( adjacentPlot == nil or riverPlot:IsNWOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater() ) then
			return;
		end

		_rivers[riverPlot] = riverID;
		riverPlot:SetNWOfRiver(true, thisFlowDirection);
		-- riverPlot does not change
	
	elseif (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_SOUTHEAST) then
	
		riverPlot = Map.PlotDirection(startPlot:GetX(), startPlot:GetY(), DirectionTypes.DIRECTION_EAST);
		if (riverPlot == nil) then
			return;
		end
		
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_SOUTHWEST);
		if (adjacentPlot == nil or riverPlot:IsNEOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater()) then
			return;
		end

		_rivers[riverPlot] = riverID;
		riverPlot:SetNEOfRiver(true, thisFlowDirection);
		-- riverPlot does not change
	
	elseif (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_SOUTH) then
	
		riverPlot = Map.PlotDirection(startPlot:GetX(), startPlot:GetY(), DirectionTypes.DIRECTION_SOUTHWEST);
		if (riverPlot == nil) then
			return;
		end
		
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_EAST);
		if (adjacentPlot == nil or riverPlot:IsWOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater()) then
			return;
		end
		
		_rivers[riverPlot] = riverID;
		riverPlot:SetWOfRiver(true, thisFlowDirection);
		-- riverPlot does not change
	
	elseif (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST) then

		riverPlot = startPlot;
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_SOUTHEAST);
		if (adjacentPlot == nil or riverPlot:IsNWOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater()) then
			return;
		end
		
		_rivers[riverPlot] = riverID;
		riverPlot:SetNWOfRiver(true, thisFlowDirection);
		-- riverPlot does not change

	elseif (thisFlowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTHWEST) then
		
		riverPlot = startPlot;
		local adjacentPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_SOUTHWEST);
		
		if ( adjacentPlot == nil or riverPlot:IsNEOfRiver() or riverPlot:IsWater() or adjacentPlot:IsWater()) then
			return;
		end

		_rivers[riverPlot] = riverID;
		riverPlot:SetNEOfRiver(true, thisFlowDirection);
		riverPlot = Map.PlotDirection(riverPlot:GetX(), riverPlot:GetY(), DirectionTypes.DIRECTION_WEST);

	else
		-- River is starting here, set the direction in the next step
		riverPlot = startPlot;		
	end

	if (riverPlot == nil or riverPlot:IsWater()) then
		-- The river has flowed off the edge of the map or into the ocean. All is well.
		return; 
	end

	-- Storing X,Y positions as locals to prevent redundant function calls.
	local riverPlotX = riverPlot:GetX();
	local riverPlotY = riverPlot:GetY();
	
	-- Table of methods used to determine the adjacent plot.
	local adjacentPlotFunctions = {
		[FlowDirectionTypes.FLOWDIRECTION_NORTH] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_NORTHWEST); 
		end,
		
		[FlowDirectionTypes.FLOWDIRECTION_NORTHEAST] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_NORTHEAST);
		end,
		
		[FlowDirectionTypes.FLOWDIRECTION_SOUTHEAST] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_EAST);
		end,
		
		[FlowDirectionTypes.FLOWDIRECTION_SOUTH] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_SOUTHWEST);
		end,
		
		[FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_WEST);
		end,
		
		[FlowDirectionTypes.FLOWDIRECTION_NORTHWEST] = function() 
			return Map.PlotDirection(riverPlotX, riverPlotY, DirectionTypes.DIRECTION_NORTHWEST);
		end	
	}
	
	if(bestFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION) then

		-- Attempt to calculate the best flow direction.
		local bestValue = math.huge;
		for flowDirection, getAdjacentPlot in pairs(adjacentPlotFunctions) do
			
			if (GetOppositeFlowDirection(flowDirection) ~= originalFlowDirection) then
				
				if (thisFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION or
					flowDirection == TurnRightFlowDirections[thisFlowDirection] or 
					flowDirection == TurnLeftFlowDirections[thisFlowDirection]) then
				
					local adjacentPlot = getAdjacentPlot();
					
					if (adjacentPlot ~= nil) then
					
						local value = GetRiverValueAtPlot(adjacentPlot);
						if (flowDirection == originalFlowDirection) then
							value = (value * 3) / 4;
						end
						
						if (value < bestValue) then
							bestValue = value;
							bestFlowDirection = flowDirection;
						end

					-- Custom addition for Highlands, to fix river problems in top row of the map. Any other all-land map may need similar special casing.
					elseif adjacentPlot == nil and riverPlotY == iH - 1 then -- Top row of map, needs special handling
						if flowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTH or
						   flowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTHWEST or
						   flowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTHEAST then
							
							local value = Map.Rand(5, "River Rand");
							if (flowDirection == originalFlowDirection) then
								value = (value * 3) / 4;
							end
							if (value < bestValue) then
								bestValue = value;
								bestFlowDirection = flowDirection;
							end
						end

					-- Custom addition for Highlands, to fix river problems in left column of the map. Any other all-land map may need similar special casing.
					elseif adjacentPlot == nil and riverPlotX == 0 then -- Left column of map, needs special handling
						if flowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTH or
						   flowDirection == FlowDirectionTypes.FLOWDIRECTION_SOUTH or
						   flowDirection == FlowDirectionTypes.FLOWDIRECTION_NORTHWEST or
						   flowDirection == FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST then
							
							local value = Map.Rand(5, "River Rand");
							if (flowDirection == originalFlowDirection) then
								value = (value * 3) / 4;
							end
							if (value < bestValue) then
								bestValue = value;
								bestFlowDirection = flowDirection;
							end
						end
					end
				end
			end
		end
		
		-- Try a second pass allowing the river to "flow backwards".
		if(bestFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION) then
		
			local bestValue = math.huge;
			for flowDirection, getAdjacentPlot in pairs(adjacentPlotFunctions) do
			
				if (thisFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION or
					flowDirection == TurnRightFlowDirections[thisFlowDirection] or 
					flowDirection == TurnLeftFlowDirections[thisFlowDirection]) then
				
					local adjacentPlot = getAdjacentPlot();
					
					if (adjacentPlot ~= nil) then
						
						local value = GetRiverValueAtPlot(adjacentPlot);
						if (value < bestValue) then
							bestValue = value;
							bestFlowDirection = flowDirection;
						end
					end	
				end
			end
		end
	end
	
	--Recursively generate river.
	if (bestFlowDirection ~= FlowDirectionTypes.NO_FLOWDIRECTION) then
		if  (originalFlowDirection == FlowDirectionTypes.NO_FLOWDIRECTION) then
			originalFlowDirection = bestFlowDirection;
		end
		
		DoRiver(riverPlot, bestFlowDirection, originalFlowDirection, riverID);
	end
end
------------------------------------------------------------------------------
function AddRivers()

	-- Customization for Lanes: rivers start inside a lane, away from its walls, the map edges and the middle columns,
	-- and get an "original flow direction" away from the middle of the lane.
	local iW, iH = Map.GetGridSize()
	local layout = GetLaneLayout();
	print("Lanes - Adding Rivers");
	local passConditions = {
		function(plot)
			return plot:IsHills() or plot:IsMountain();
		end,

		function(plot)
			return (not plot:IsCoastalLand()) and (Map.Rand(8, "HBTMapGenerator AddRivers") == 0);
		end,

		function(plot)
			local area = plot:Area();
			local plotsPerRiverEdge = GameDefines["PLOTS_PER_RIVER_EDGE"];
			return (plot:IsHills() or plot:IsMountain()) and (area:GetNumRiverEdges() <	((area:GetNumTiles() / plotsPerRiverEdge) + 1));
		end,

		function(plot)
			local area = plot:Area();
			local plotsPerRiverEdge = GameDefines["PLOTS_PER_RIVER_EDGE"];
			return (area:GetNumRiverEdges() < (area:GetNumTiles() / plotsPerRiverEdge) + 1);
		end
	}
	for iPass, passCondition in ipairs(passConditions) do
		local riverSourceRange;
		local seaWaterRange;
		if (iPass <= 2) then
			riverSourceRange = GameDefines["RIVER_SOURCE_MIN_RIVER_RANGE"];
			seaWaterRange = GameDefines["RIVER_SOURCE_MIN_SEAWATER_RANGE"];
		else
			riverSourceRange = (GameDefines["RIVER_SOURCE_MIN_RIVER_RANGE"] / 2);
			seaWaterRange = (GameDefines["RIVER_SOURCE_MIN_SEAWATER_RANGE"] / 2);
		end
		for i, plot in Plots() do
			local current_x = plot:GetX()
			local current_y = plot:GetY()
			local lane = layout.lanes[layout.laneOfRow[current_y]];
			if lane == nil or current_y <= lane.y0 or current_y >= lane.y1 then
				-- Wall, or a lane row next to a wall, ignore it.
			elseif current_x < 1 or current_x >= iW - 2 then
				-- Plot too close to edge, ignore it.
			elseif current_x >= (iW / 2) - 1 and current_x <= (iW / 2) + 1 then
				-- Plot in buffer zone, ignore it.
			elseif (not plot:IsWater()) then
				if(passCondition(plot)) then
					if (not Map.FindWater(plot, riverSourceRange, true)) then
						if (not Map.FindWater(plot, seaWaterRange, false)) then
							local inlandCorner = plot:GetInlandCorner();
							if(inlandCorner) then
								local start_x = inlandCorner:GetX()
								local start_y = inlandCorner:GetY()
								local orig_direction;
								if start_y < (lane.y0 + lane.y1) / 2 then -- South half of the lane
									if start_x < iW / 2 then -- West half of map
										orig_direction = FlowDirectionTypes.FLOWDIRECTION_NORTHWEST;
									else -- East half
										orig_direction = FlowDirectionTypes.FLOWDIRECTION_NORTHEAST;
									end
								else -- North half of the lane
									if start_x < iW / 2 then -- West half of map
										orig_direction = FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST;
									else -- NE corner
										orig_direction = FlowDirectionTypes.FLOWDIRECTION_SOUTHEAST;
									end
								end
								DoRiver(inlandCorner, nil, orig_direction, nil);
							end
						end
					end
				end
			end
		end
	end
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
function AssignStartingPlots:GenerateRegions(args)
	print("Map Generation - Dividing the map in to Regions");
	-- This is a customized version for Lanes: one start region per player, inside the player's lane and half.
	-- West players get the regions 1 to #west, east players the regions after them. The players at the same place
	-- of the two lists share a lane.
	local args = args or {};
	local iW, iH = Map.GetGridSize();
	local layout = GetLaneLayout();
	local res = 4; -- Hard-coded Legendary Start

	self.resource_setting = res; -- Each map script has to pass in parameter for Resource setting chosen by user.
	self.method = 3; -- Flag the map as using a Rectangular division method.

	-- Determine number of civilizations and city states present in this game.
	self.iNumCivs, self.iNumCityStates, self.player_ID_list, self.bTeamGame, self.teams_with_major_civs, self.number_civs_per_team = GetPlayerAndTeamInfo()
	self.iNumCityStatesUnassigned = self.iNumCityStates;
	print("-"); print("Civs:", self.iNumCivs); print("City States:", self.iNumCityStates);

	-- Columns a west start may be in, counted from the middle of the map. East is the mirror image.
	local frontline = Map.GetCustomOption(OPT_FRONTLINE) - 1;
	local depth = Map.GetCustomOption(OPT_START_DEPTH);
	local half = math.floor(iW / 2);
	local zoneEastX = math.max(1, half - 1 - frontline);
	local zoneWestX = math.max(1, zoneEastX - depth + 1);
	local zoneWidth = zoneEastX - zoneWestX + 1;

	-- Rows a start may be in: away from the lane walls, but at least two rows.
	local wallDistance = Map.GetCustomOption(OPT_WALL_DISTANCE) - 1;
	wallDistance = math.max(0, math.min(wallDistance, math.floor((layout.laneHeight - 2) / 2)));
	local zoneHeight = layout.laneHeight - 2 * wallDistance;

	-- Which lane each pair of opponents gets is random.
	local laneNumbers = {};
	for k = 1, layout.numLanes do
		table.insert(laneNumbers, k);
	end
	g_laneOrder = GetShuffledCopyOfTable(laneNumbers);

	local function DefineRegion(iWestX, laneNumber)
		local iSouthY = layout.lanes[laneNumber].y0 + wallDistance;
		-- Obtain "Start Placement Fertility" inside the rectangle.
		-- Data returned is: fertility table, sum of all fertility, plot count.
		local fert_table, fertCount, plotCount = self:MeasureStartPlacementFertilityInRectangle(iWestX, iSouthY, zoneWidth, zoneHeight)
		-- Assemble the Rectangle data table. AreaID -1 means ignore area IDs.
		local rect_table = {iWestX, iSouthY, zoneWidth, zoneHeight, -1, fertCount, plotCount};
		-- One region, not divided further.
		self:DivideIntoRegions(1, fert_table, rect_table)
	end

	for index = 1, #layout.west do
		DefineRegion(zoneWestX, g_laneOrder[(index - 1) % layout.numLanes + 1]);
	end
	for index = 1, #layout.east do
		DefineRegion(iW - 1 - zoneEastX, g_laneOrder[(index - 1) % layout.numLanes + 1]);
	end
end
------------------------------------------------------------------------------
function AssignStartingPlots:BalanceAndAssign()
	-- This function determines what level of Bonus Resource support a location
	-- may need, identifies compatibility with civ-specific biases, and places starts.

	-- Normalize each start plot location.
	local iNumStarts = table.maxn(self.startingPlots);
	for region_number = 1, iNumStarts do
		print("Normalize Region: ", region_number);
		self:NormalizeStartLocation(region_number)
	end

	-- Assign Civs to start plots: each player gets the region defined for them in GenerateRegions.
	local layout = GetLaneLayout();
	for index, player_ID in ipairs(layout.west) do
		local x = self.startingPlots[index][1];
		local y = self.startingPlots[index][2];
		print("Player #", player_ID, "starts in the west of lane", layout.laneOfRow[y]);
		Players[player_ID]:SetStartingPlot(Map.GetPlot(x, y))
	end
	for index, player_ID in ipairs(layout.east) do
		local x = self.startingPlots[index + #layout.west][1];
		local y = self.startingPlots[index + #layout.west][2];
		print("Player #", player_ID, "starts in the east of lane", layout.laneOfRow[y]);
		Players[player_ID]:SetStartingPlot(Map.GetPlot(x, y))
	end
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
function AssignStartingPlots:CanPlaceCityStateAt(x, y, area_ID, force_it, ignore_collisions)
	-- No city states on this map.
	return false
end
------------------------------------------------------------------------------

------------------------------------------------------------------------------
-- Removes the river edges on wall rows and between a lane and the wall below
-- it. They would give one side of a lane fresh water the other side lacks,
-- because walls and lanes are mirrored separately.
function ClearRiversAtWalls()
	local layout = GetLaneLayout();
	local iW, iH = Map.GetGridSize();
	local none = FlowDirectionTypes.NO_FLOWDIRECTION;
	for y = 0, iH - 1 do
		local laneNumber = layout.laneOfRow[y];
		for x = 0, iW - 1 do
			local plot = Map.GetPlot(x, y);
			if laneNumber == nil then
				plot:SetWOfRiver(false, none);
				plot:SetNWOfRiver(false, none);
				plot:SetNEOfRiver(false, none);
			elseif y == layout.lanes[laneNumber].y0 then
				-- The edges to the row below belong to this plot.
				plot:SetNWOfRiver(false, none);
				plot:SetNEOfRiver(false, none);
			end
		end
	end
end
------------------------------------------------------------------------------
-- Copies the west half of every lane, turned by 180 degrees, onto its east
-- half: plots, terrain, features, resources, improvements and rivers.
-- Mirroring after Leszek Deska (2010).
function MirrorLanes()
	local layout = GetLaneLayout();
	local iW, iH = Map.GetGridSize();
	local half = math.floor(iW / 2);

	-- plot types, terrain, features (with Natural Wonders), resources, improvements
	for x = 0, half - 1 do
		for y = 0, layout.usedHeight - 1 do
			local plot = Map.GetPlot(x, y);
			local mirrorPlot = getMirroredPlot(plot);
			mirrorPlot:SetPlotType(plot:GetPlotType(), false, false)
			mirrorPlot:SetTerrainType(plot:GetTerrainType(), false, false)
			mirrorPlot:SetFeatureType(plot:GetFeatureType())
			mirrorPlot:SetResourceType(plot:GetResourceType(-1), plot:GetNumResource())
			mirrorPlot:SetImprovementType(plot:GetImprovementType())
		end
	end

	-- rivers: note the river edges of the west half, drop those of the east half, then set the mirrored edges.
	-- A plot holds its east, south-east and south-west edge. Turned by 180 degrees these are the west, north-west and
	-- north-east edge of the mirrored plot, which its neighbours in those directions hold.
	local none = FlowDirectionTypes.NO_FLOWDIRECTION;
	local edges = {};
	for y = 0, iH - 1 do
		for x = 0, iW - 1 do
			local plot = Map.GetPlot(x, y);
			if x < half then
				if plot:IsWOfRiver() then
					local dir = FlowDirectionTypes.FLOWDIRECTION_NORTH;
					if plot:GetRiverEFlowDirection() == FlowDirectionTypes.FLOWDIRECTION_NORTH then
						dir = FlowDirectionTypes.FLOWDIRECTION_SOUTH;
					end
					table.insert(edges, {plot, DirectionTypes.DIRECTION_WEST, "W", dir});
				end
				if plot:IsNWOfRiver() then
					local dir = FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST;
					if plot:GetRiverSEFlowDirection() == FlowDirectionTypes.FLOWDIRECTION_SOUTHWEST then
						dir = FlowDirectionTypes.FLOWDIRECTION_NORTHEAST;
					end
					table.insert(edges, {plot, DirectionTypes.DIRECTION_NORTHWEST, "NW", dir});
				end
				if plot:IsNEOfRiver() then
					local dir = FlowDirectionTypes.FLOWDIRECTION_SOUTHEAST;
					if plot:GetRiverSWFlowDirection() == FlowDirectionTypes.FLOWDIRECTION_SOUTHEAST then
						dir = FlowDirectionTypes.FLOWDIRECTION_NORTHWEST;
					end
					table.insert(edges, {plot, DirectionTypes.DIRECTION_NORTHEAST, "NE", dir});
				end
			else
				plot:SetWOfRiver(false, none);
				plot:SetNWOfRiver(false, none);
				plot:SetNEOfRiver(false, none);
			end
		end
	end
	for index, edge in ipairs(edges) do
		local mirrorPlot = getMirroredPlot(edge[1]);
		local holder = Map.PlotDirection(mirrorPlot:GetX(), mirrorPlot:GetY(), edge[2]);
		if holder ~= nil then
			if edge[3] == "W" then
				holder:SetWOfRiver(true, edge[4]);
			elseif edge[3] == "NW" then
				holder:SetNWOfRiver(true, edge[4]);
			else
				holder:SetNEOfRiver(true, edge[4]);
			end
		end
	end
end
------------------------------------------------------------------------------
-- Puts every east player on the mirrored start of the west player of the
-- same lane. An east player without an opponent keeps the own start.
function MirrorStartingPlots()
	local layout = GetLaneLayout();
	for index, player_ID in ipairs(layout.east) do
		local opponent_ID = layout.west[index];
		if opponent_ID ~= nil then
			local startPlot = Players[opponent_ID]:GetStartingPlot();
			if startPlot ~= nil then
				Players[player_ID]:SetStartingPlot(getMirroredPlot(startPlot));
			end
		end
	end
end
------------------------------------------------------------------------------
function StartPlotSystem()
	-- Get Resources setting input by user.
	local res = 4; -- Hard-coded Legendary Start

	print("Creating start plot database.");
	local start_plot_database = AssignStartingPlots.Create()

	print("Dividing the map in to Regions.");
	print("Resource Setting: ", res);
	start_plot_database:GenerateRegions()

	print("Choosing start locations for civilizations.");
	start_plot_database:ChooseLocations()

	print("Normalizing start locations and assigning them to Players.");
	start_plot_database:BalanceAndAssign()

	print("Placing Natural Wonders.");
	local wonders = Map.GetCustomOption(OPT_WONDERS) - 1;
	if wonders > 6 then
		wonders = 1 + Map.Rand(3, "Number of Natural Wonders - Lanes LUA");
	end
	print("Natural Wonders To Place: ", wonders);
	local wonderargs = {
		wonderamt = wonders,
	};
	start_plot_database:PlaceNaturalWonders(wonderargs)

	print("Placing Resources and City States.");
	start_plot_database:PlaceResourcesAndCityStates()

	print("Mirroring the lanes.");
	EnforceLaneWalls();
	ClearRiversAtWalls();
	MirrorLanes();
	MirrorStartingPlots();

	Map:RecalculateAreas();
	Game.SetOption(1, true);
end
------------------------------------------------------------------------------
