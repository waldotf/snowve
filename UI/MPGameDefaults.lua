-------------------------------------------------
-- Snowve: the base game's Assets/UI/FrontEnd/Multiplayer/MPGameDefaults.lua
-- (included by MPGameOptions.lua and the multiplayer menus), changed to default
-- the map to Weevee instead of Continents.
--
-- Weevee is not shipped with the mod: players unzip "Weevee v10.5 Map" into the
-- game's Assets/Maps. It is found by its map script Name rather than its
-- FileName, so a different folder name still works; another Weevee version is
-- used if v10.5 is missing, then Continents, then the first multiplayer map.
-------------------------------------------------
local SNOWVE_DEFAULT_MAP_NAME = "Weevee Map - v10.5";
local SNOWVE_DEFAULT_MAP_PREFIX = "Weevee Map";

-- Lobby defaults for Weevee v10.5's own options, set only when that exact script
-- is the default (another version may number its options differently). Option
-- IDs and values are positions in its GetMapScriptInfo().CustomOptions and their
-- Values lists, counting from 1, as Map.GetCustomOption reads them.
local SNOWVE_DEFAULT_MAP_OPTIONS = {
	[6]  = 7,	-- Frontline Distance: 6 (values start at "0")
	[7]  = 7,	-- Back Distance: 6 (values start at "0")
	[9]  = 4,	-- Center Split: Snow
	[11] = 2,	-- Front Mountain %: 25%
};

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
	PreGame.SetNumMinorCivs( worldSize.DefaultMinorCivs );
	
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

	-- Snowve: Weevee v10.5's options (after ResetMapOptions, which clears them)
	local defaultMap = GameInfo.MapScripts{Name = SNOWVE_DEFAULT_MAP_NAME, SupportsMultiplayer = 1}();
	if(defaultMap ~= nil and defaultMap.FileName == mapScriptFileName) then
		for optionID, value in pairs(SNOWVE_DEFAULT_MAP_OPTIONS) do
			PreGame.SetMapOption(optionID, value);
		end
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

