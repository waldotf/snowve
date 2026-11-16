-------------------------------------------------
-- Snowve: the base game's Assets/UI/FrontEnd/Multiplayer/MPGameDefaults.lua
-- (included by MPGameOptions.lua and the multiplayer menus), changed to default
-- the map to Weevee instead of Continents.
--
-- Weevee ships with the mod (Maps/). The default is "Weevee Map (Standard)",
-- Weevee v10.5 under the mod's name for it, found by its map script Name. If it
-- isn't loaded, any other "Weevee Map..." script is used (Weevee Map (Hoi), or a
-- version unzipped into Assets/Maps), then Continents, then the first
-- multiplayer map.
-------------------------------------------------
local SNOWVE_DEFAULT_MAP_NAME = "Weevee Map (Standard)";
local SNOWVE_DEFAULT_MAP_PREFIX = "Weevee Map";

-- Lobby defaults for Weevee Map (Standard)'s own options, set only when that exact script
-- is the default (another version may number its options differently). Option
-- IDs and values are positions in its GetMapScriptInfo().CustomOptions and their
-- Values lists, counting from 1, as Map.GetCustomOption reads them.
local SNOWVE_DEFAULT_MAP_OPTIONS = {
	[4]  = 4,	-- Resources: Legendary Start - Strat Balance
	[6]  = 7,	-- Frontline Distance: 6 (values start at "0")
	[7]  = 7,	-- Back Distance: 6 (values start at "0")
	[9]  = 4,	-- Center Split: Snow
	[11] = 2,	-- Front Mountain %: 25%
};

-- Snowve's multiplayer values for game options whose GameOptions Default differs.
-- Set here rather than in the table so single player keeps the table's defaults
-- (the AI options especially). gameoptions.md lists every lobby default.
local SNOWVE_MP_GAME_OPTIONS = {
	GAMEOPTION_END_TURN_TIMER_ENABLED = true,
	GAMEOPTION_STRAT_REVEAL = true,
	GAMEOPTION_SNOW_PENALTY = true,
	GAMEOPTION_SIMULTANEOUS_PLAYER_TURN_ACTIVATION_ORDER_RANDOMIZED = true,
	GAMEOPTION_AI_GIMP_NO_RELIGION_SPREAD = true,
	GAMEOPTION_AI_GIMP_NO_MINOR_RELIGION_SPREAD = true,
	GAMEOPTION_AI_GIMP_NO_WORLD_WONDER = true,
	GAMEOPTION_AI_GIMP_ALWAYS_WHITE_PEACE = true,
	GAMEOPTION_AI_GIMP_NO_BUILDING_SETTLERS = true,
	GAMEOPTION_AI_NO_VOTE = true,
	GAMEOPTION_AI_HANDICAP_START = true,
};

-- Turn timer length. With GAMEOPTION_RELATIVE_TURN_TIMER on (its default) this is a
-- percent of the per-city and per-unit extra time, not hours or seconds
-- (CvGame::getMaxTurnLen), so 100 is the standard relative timer.
local SNOWVE_MP_TURN_TIME = 100;

-- FileName of the default map script, or nil if no multiplayer map script is loaded.
function GetSnowveDefaultMapScript()
	local mapScript = GameInfo.MapScripts{Name = SNOWVE_DEFAULT_MAP_NAME, SupportsMultiplayer = 1}();
	if(mapScript == nil) then
		for row in GameInfo.MapScripts{SupportsMultiplayer = 1} do
			if(row.Name ~= nil and string.sub(row.Name, 1, #SNOWVE_DEFAULT_MAP_PREFIX) == SNOWVE_DEFAULT_MAP_PREFIX) then
				mapScript = row;
				break;
			end
		end
	end
	if(mapScript == nil) then
		mapScript = GameInfo.MapScripts{FileName = "Assets\\Maps\\Continents.lua"}();
	end
	if(mapScript == nil) then
		-- This shouldn't happen.  The backup plan is to find the first map script that supports multiplayer.
		mapScript = GameInfo.MapScripts{SupportsMultiplayer = 1}();
	end
	return mapScript and mapScript.FileName or nil;
end

-------------------------------------------------
-------------------------------------------------
function ResetMultiplayerOptions()

	-- Default custom civ names
	PreGame.SetLeaderName( 0, "");
	PreGame.SetCivilizationDescription( 0, "");
	PreGame.SetCivilizationShortDescription( 0, "");
	PreGame.SetCivilizationAdjective( 0, "");
	
		-- Default Map Size
	local worldSize = GameInfo.Worlds["WORLDSIZE_SMALL"];
	if(worldSize == nil) then
		worldSize = GameInfo.Worlds()(); -- Get first world size found.
	end
	PreGame.SetRandomWorldSize( false );
	PreGame.SetWorldSize( worldSize.ID );
	PreGame.SetNumMinorCivs( 0 );	-- Snowve: no City States by default (was worldSize.DefaultMinorCivs)
	
	-- Default Map Type
	PreGame.SetLoadWBScenario(false);
	PreGame.SetRandomMapScript(false);
	local mapScriptFileName = GetSnowveDefaultMapScript();
	if(mapScriptFileName ~= nil) then
		PreGame.SetMapScript(mapScriptFileName);
	end

	-- Default Game Pace
	PreGame.SetGameSpeed(3);

	-- Default Start Era
	PreGame.SetEra(0);

	-- Reset Max Turns
	PreGame.SetMaxTurns(0);

	PreGame.ResetGameOptions();
	PreGame.ResetMapOptions();

	-- Snowve: Weevee Map (Standard)'s options (after ResetMapOptions, which clears them)
	local defaultMap = GameInfo.MapScripts{Name = SNOWVE_DEFAULT_MAP_NAME, SupportsMultiplayer = 1}();
	if(defaultMap ~= nil and defaultMap.FileName == mapScriptFileName) then
		for optionID, value in pairs(SNOWVE_DEFAULT_MAP_OPTIONS) do
			PreGame.SetMapOption(optionID, value);
		end
	end
	
	-- Snowve: game options and victories that differ from the table's defaults
	for optionType, bValue in pairs(SNOWVE_MP_GAME_OPTIONS) do
		PreGame.SetGameOption(optionType, bValue);
	end
	PreGame.SetPitbossTurnTime(SNOWVE_MP_TURN_TIME);
	local diplomaticVictory = GameInfo.Victories["VICTORY_DIPLOMATIC"];
	if(diplomaticVictory ~= nil) then
		PreGame.SetVictory(diplomaticVictory.ID, false);
	end

	-- Default Game Options
	if (PreGame.IsHotSeatGame()) then
		PreGame.SetGameOption("GAMEOPTION_DYNAMIC_TURNS", false);
		PreGame.SetGameOption("GAMEOPTION_SIMULTANEOUS_TURNS", false);
	else
		PreGame.SetGameOption("GAMEOPTION_DYNAMIC_TURNS", false);
		PreGame.SetGameOption("GAMEOPTION_SIMULTANEOUS_TURNS", true);
	end
end

-------------------------------------------------
-------------------------------------------------

