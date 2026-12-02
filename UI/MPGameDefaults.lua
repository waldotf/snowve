-------------------------------------------------
-- Malros: the base game's Assets/UI/FrontEnd/Multiplayer/GameSetup/MPGameDefaults.lua
-- (included by MainMenu.lua, MultiplayerSelect.lua, MPGameSetupScreen.lua and
-- MPGameOptions.lua), changed to the skirmish lobby defaults. Same approach as
-- Snowve's (megawac1/snowve, snowve-dev, UI/MPGameDefaults.lua).
--
-- ResetMultiplayerOptions runs when a player picks Internet, LAN or Hot Seat in
-- the multiplayer menu and when the host clicks Defaults in the game setup, so a
-- new lobby starts with these settings:
-- a 3v3 (the usual skirmish): Defiance Skirmish v7 with Frontline Distance 5 and
-- Mirrored Map No, Small (6 player slots), Quick,
-- Classical era, no City-States, no barbarians, turn timer, quick combat and
-- movement, simultaneous turns, no Diplomatic Victory.
-------------------------------------------------

-- The default map is found by its file name (MapScripts Name holds the colour tags).
-- The copy in the mod's pack folder (the DLL's and the installer's) comes first.
local MALROS_DEFAULT_MAP_FILE = "\\defiance skirmish v7.lua";
local MALROS_DEFAULT_MAP_PACK = "\\maps\\defiance map pack v2.0.3\\";

-- Defiance Skirmish v7's options, set only when that map is the default. Option IDs
-- and values are positions in its GetMapScriptInfo().CustomOptions and their Values
-- lists, counting from 1, as Map.GetCustomOption reads them. Every other option keeps
-- the map's own default.
local MALROS_DEFAULT_MAP_OPTIONS = {
	[6] = 6,	-- Frontline Distance: 5 (values start at "0")
	[8] = 2,	-- Mirrored Map: No
};

-- Game options set on top of the GameOptions table's defaults.
local MALROS_MP_GAME_OPTIONS = {
	GAMEOPTION_NO_BARBARIANS = true,
	GAMEOPTION_END_TURN_TIMER_ENABLED = true,
	GAMEOPTION_QUICK_COMBAT = true,
	GAMEOPTION_QUICK_MOVEMENT = true,
};

-------------------------------------------------
-------------------------------------------------
-- FileName of Defiance Skirmish v7, preferring the mod's pack folder; nil if it isn't listed.
function GetMalrosDefaultMapScript()
	local fallback = nil;
	for row in GameInfo.MapScripts() do
		local fileName = string.lower(tostring(row.FileName));
		local suffix = string.sub(fileName, -#MALROS_DEFAULT_MAP_FILE);
		if(suffix == MALROS_DEFAULT_MAP_FILE) then
			if(string.find(fileName, MALROS_DEFAULT_MAP_PACK, 1, true) ~= nil) then
				return row.FileName;
			end
			fallback = fallback or row.FileName;
		end
	end
	return fallback;
end

function ResetMultiplayerOptions()

	-- Default custom civ names
	PreGame.SetLeaderName( 0, "");
	PreGame.SetCivilizationDescription( 0, "");
	PreGame.SetCivilizationShortDescription( 0, "");
	PreGame.SetCivilizationAdjective( 0, "");

	-- Default Map Size (Malros: Small, as in every 3v3 replay: its 6 DefaultPlayers are the
	-- lobby's slots. Defiance's own Land Size X/Y defaults, 30x28, are the 3v3 size; 2v2 games
	-- are played on Tiny, 1v1 on Duel.)
	local worldSize = GameInfo.Worlds["WORLDSIZE_SMALL"];
	if(worldSize == nil) then
		worldSize = GameInfo.Worlds()(); -- Get first world size found.
	end
	PreGame.SetRandomWorldSize( false );
	PreGame.SetWorldSize( worldSize.ID );
	PreGame.SetNumMinorCivs( 0 );	-- Malros: no City-States (was worldSize.DefaultMinorCivs)

	-- Default Map Type (Malros: Defiance Skirmish v7, then Continents)
	PreGame.SetLoadWBScenario(false);
	PreGame.SetRandomMapScript(false);
	local defianceFileName = GetMalrosDefaultMapScript();
	if(defianceFileName ~= nil) then
		PreGame.SetMapScript(defianceFileName);
	else
		local mapScript = GameInfo.MapScripts{FileName = "Assets\\Maps\\Continents.lua"}();
		if(mapScript ~= nil) then
			PreGame.SetMapScript(mapScript.FileName);
		else
			-- This shouldn't happen.  The backup plan is to find the first map script that supports multiplayer.
			for row in GameInfo.MapScripts{SupportsMultiplayer = 1} do
				PreGame.SetMapScript(row.FileName);
				break;
			end
		end
	end

	-- Default Game Pace (Malros: Quick)
	local gameSpeed = GameInfo.GameSpeeds["GAMESPEED_QUICK"];
	PreGame.SetGameSpeed((gameSpeed ~= nil) and gameSpeed.ID or 3);

	-- Default Start Era (Malros: Classical)
	local era = GameInfo.Eras["ERA_CLASSICAL"];
	PreGame.SetEra((era ~= nil) and era.ID or 0);

	-- Reset Max Turns
	PreGame.SetMaxTurns(0);

	PreGame.ResetGameOptions();
	PreGame.ResetMapOptions();

	-- Malros: Defiance Skirmish v7's options (after ResetMapOptions, which clears them)
	if(defianceFileName ~= nil) then
		for optionID, value in pairs(MALROS_DEFAULT_MAP_OPTIONS) do
			PreGame.SetMapOption(optionID, value);
		end
	end

	-- Malros: game options that differ from the table's defaults
	for optionType, bValue in pairs(MALROS_MP_GAME_OPTIONS) do
		if(GameInfo.GameOptions[optionType] ~= nil) then
			PreGame.SetGameOption(optionType, bValue);
		end
	end

	-- Malros: no Diplomatic Victory (skirmishes end by domination)
	local diplomaticVictory = GameInfo.Victories["VICTORY_DIPLOMATIC"];
	if(diplomaticVictory ~= nil) then
		PreGame.SetVictory(diplomaticVictory.ID, false);
	end

	-- Default Game Options (Malros: simultaneous turns online and on LAN, as the base game's hot seat stays)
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
