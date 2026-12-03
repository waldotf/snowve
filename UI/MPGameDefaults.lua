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
-- The staging room's Reset to Defaults keeps this map when it is the one picked
-- (ResetSnowveStagingRoomOptions), with its script's own option defaults.
local SNOWVE_HOI_MAP_NAME = "Weevee Map (Hoi)";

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

-- Snowve's lobby values for game options whose GameOptions Default differs, set by
-- Reset in the multiplayer lobby and in the single player setup
-- (ApplySnowveLobbyDefaults; single player skips the options it doesn't offer).
-- A setup that is never reset keeps the table's defaults.
local SNOWVE_MP_GAME_OPTIONS = {
	GAMEOPTION_END_TURN_TIMER_ENABLED = true,
	GAMEOPTION_STRAT_REVEAL = true,
	GAMEOPTION_SNOW_PENALTY = true,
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

-------------------------------------------------
-- Snowve: the DLL copies the mod's Maps\*.lua into Assets\Maps\Snowve when it
-- loads (SnowveSyncMapScripts, CvDllDatabaseUtility.cpp), copying only files that
-- are missing or whose bytes differ. Every DLC activation parses map scripts
-- before it loads the DLL, so on the launch where that copy changes anything (a
-- fresh install, an update that changed, added or removed a map, or a deleted
-- Assets\Maps\Snowve) the map list is out of date. FrontEnd.lua (before the
-- license screen) and MainMenu.lua call this right after Modding.ActivateDLC().
-- It reloads the DLC (SnowveReloadDLC), which parses map scripts again, when
-- - the maps= part of SNOWVE_PATCH_PARTS (the DLL's hash of the mod's Maps
--   folder) differs from MapListHash, the hash the list was last updated for
--   (SnowveData user data), or
-- - the default map isn't listed (the copies were deleted, or a copy failed).
-- At most once per game launch (MapRescanLaunch): the DLL stays loaded through
-- the reloads, so nothing else would stop a reload on every return to the main
-- menu. A launch is told apart by when the game started, os.time() - os.clock()
-- (os.clock counts from the game's start). Without os, a missing map only gets a
-- reload when the maps also changed. Returns true if it reloaded.
-------------------------------------------------
local function ReadSnowveDefine(name)
	local value = nil;
	for row in DB.Query("SELECT Value FROM Defines WHERE Name = '" .. name .. "'") do
		value = row.Value;
	end
	return value;
end

-- A DLC activation only runs when the set of active DLC changes:
-- Modding.DeactivateMods() then Modding.ActivateDLC() at the main menu did
-- nothing (no SetActiveDLCandMods in stopwatch.log, both calls in the same
-- millisecond). So this disallows one optional DLC the player has
-- (PreGame.SetDLCAllowed, what the lobby's DLC checkboxes do), activates the
-- allowed DLC as the staging room does, then allows it again and activates all
-- DLC as the main menu does: two full reloads, each parsing map scripts, about
-- 5 s each whichever DLC it is (database rollback, localization, map parse,
-- cache). Never an expansion: Gods and Kings and Brave New World also have
-- IsBaseContentUpgrade 0, and the mod needs both. Returns false if there is no
-- other DLC to toggle.
local SNOWVE_RELOAD_NEVER_TOGGLE = {
	["0E3751A1F8404E1B9706519BF484E59D"] = true,	-- Expansion: Gods and Kings
	["6DA0763641234018B6436575B4EC336B"] = true,	-- Expansion: Brave New World
};
local function SnowveReloadDLC()
	local probe = nil;
	for row in GameInfo.DownloadableContent() do
		local id = string.upper((string.gsub(tostring(row.PackageID), "[^%w]", "")));
		if(probe == nil and row.IsBaseContentUpgrade == 0 and not SNOWVE_RELOAD_NEVER_TOGGLE[id]
			and PreGame.IsDLCAllowed(row.PackageID)) then
			probe = row.PackageID;
		end
	end
	if(probe == nil) then
		return false;
	end
	print("Snowve: reloading the DLC with " .. tostring(probe) .. " off, then all DLC");
	PreGame.SetDLCAllowed(probe, false);
	Modding.ActivateAllowedDLC();
	PreGame.SetDLCAllowed(probe, true);
	Modding.ActivateDLC();
	return true;
end

-- When the game was started, in seconds since 1970: the same throughout one launch,
-- within a second either way. nil without os.
local function SnowveLaunchTime()
	if(os == nil or os.time == nil or os.clock == nil) then
		return nil;
	end
	return math.floor(os.time() - os.clock());
end

function SnowveRescanMapsIfStale()
	local userData = Modding.OpenUserData("SnowveData", 1);
	local parts = ReadSnowveDefine("SNOWVE_PATCH_PARTS");
	local mapsHash = (parts ~= nil) and tonumber(string.match(tostring(parts), "maps=(%x+)") or "", 16) or nil;
	local changed = (mapsHash ~= nil) and (userData.GetValue("MapListHash") ~= mapsHash);
	local listed = GameInfo.MapScripts{Name = SNOWVE_DEFAULT_MAP_NAME}() ~= nil;
	if(not changed and listed) then
		return false;
	end
	local reason = changed and "the mod's maps changed since the map list was last updated" or (SNOWVE_DEFAULT_MAP_NAME .. " is not in the map list");
	local launch = SnowveLaunchTime();
	local lastLaunch = userData.GetValue("MapRescanLaunch");
	if(launch ~= nil and lastLaunch ~= nil and math.abs(launch - lastLaunch) <= 2) then
		print("Snowve: " .. reason .. ", already reloaded the DLC this launch");
		return false;
	end
	if(launch == nil and not changed) then
		print("Snowve: " .. reason .. ", but without os.time this launch can't be told from the last; no reload");
		return false;
	end
	userData.SetValue("MapRescanLaunch", launch or 0);
	print("Snowve: " .. reason .. "; reloading the DLC to parse map scripts again");
	-- ContentSwitch.lua's popup text, looked up now: during the reload the text
	-- database is rebuilt, and a key set then showed raw.
	local message = Locale.ConvertTextKey("TXT_KEY_SNOWVE_UPDATING_MAPS");
	if(message == nil or message == "" or message == "TXT_KEY_SNOWVE_UPDATING_MAPS") then
		message = "Updating Snowve's maps... Please Wait.";
	end
	LuaEvents.SnowveContentSwitchMessage(message);
	local bReloaded = SnowveReloadDLC();
	LuaEvents.SnowveContentSwitchMessage(nil);
	-- Without a reload (no DLC to toggle) the list is still up to date from the next
	-- launch on, since the copies are there now, so this is recorded either way.
	if(mapsHash ~= nil) then
		userData.SetValue("MapListHash", mapsHash);
	end
	if(not bReloaded) then
		print("Snowve: no optional DLC to toggle, so no reload; the maps show from the next launch");
		return false;
	end
	print("Snowve: after the rescan " .. SNOWVE_DEFAULT_MAP_NAME .. " is " .. ((GameInfo.MapScripts{Name = SNOWVE_DEFAULT_MAP_NAME}() ~= nil) and "listed" or "still not listed"));
	return true;
end

-------------------------------------------------
-------------------------------------------------
-- Snowve: the Map Type lists (MPGameOptions.lua, the single player
-- AdvancedSetup.lua) put the mod's own maps first, under a "Snowve Maps"
-- heading, and the rest under "Other Maps". The mod's maps are the ones the DLL
-- copies into Assets\Maps\Snowve (SnowveSyncMapScripts). A heading is a
-- disabled entry whose Void1 is -1, which the selection callbacks ignore.
function IsSnowveMapScript(fileName)
	return fileName ~= nil and string.find(string.lower(fileName), "\\maps\\snowve\\", 1, true) ~= nil;
end

-- Sorts a Map Type list: the mod's maps first, then the rest, each in the
-- screen's own order (less).
function SnowveSortMapEntries(entries, less)
	table.sort(entries, function(a, b)
		local snowveA = IsSnowveMapScript(a.FileName);
		local snowveB = IsSnowveMapScript(b.FileName);
		if(snowveA ~= snowveB) then
			return snowveA;
		end
		return less(a, b);
	end);
end

-- Adds the heading that belongs before sorted entry i, if any: "Snowve Maps"
-- before the first of the mod's maps, "Other Maps" before the first map after
-- them. No headings when the list has none of the mod's maps.
function AddSnowveMapHeading(pullDown, entries, i)
	if(entries[1] == nil or not IsSnowveMapScript(entries[1].FileName)) then
		return;
	end
	-- Civ's ipairs starts at 0 when a table has [0]: the single player list keeps its Random entry there. No heading for it.
	if(i < 1) then
		return;
	end
	local entry = entries[i];
	local previous = entries[i - 1];
	local textKey = nil;
	if(i == 1) then
		textKey = "TXT_KEY_SNOWVE_MAPS_HEADING";
	elseif(not IsSnowveMapScript(entry.FileName) and IsSnowveMapScript(previous.FileName)) then
		textKey = "TXT_KEY_SNOWVE_OTHER_MAPS_HEADING";
	end
	if(textKey == nil) then
		return;
	end
	local controlTable = {};
	pullDown:BuildEntry( "InstanceOne", controlTable );
	controlTable.Button:SetText( "[COLOR_POSITIVE_TEXT]" .. Locale.ConvertTextKey(textKey) .. "[ENDCOLOR]" );
	controlTable.Button:SetToolTipString( "" );
	controlTable.Button:SetVoid1( -1 );
	controlTable.Button:SetDisabled( true );
end

-------------------------------------------------
-------------------------------------------------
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
-- Snowve: true if fileName is the map script named mapName.
local function IsMapScriptNamed(fileName, mapName)
	if(fileName == nil) then
		return false;
	end
	local row = GameInfo.MapScripts{FileName = fileName}();
	return row ~= nil and row.Name == mapName;
end

-- Snowve: true if fileName is the default map (Weevee Map (Standard)).
function IsSnowveDefaultMapScript(fileName)
	return IsMapScriptNamed(fileName, SNOWVE_DEFAULT_MAP_NAME);
end

-- Snowve: called by the Map Type pulldowns (MPGameOptions.lua, the single player
-- AdvancedSetup.lua) after they set the map script. Picking Weevee Map (Standard)
-- from another map resets the map options and applies its presets, as Reset does;
-- picking it again, or any other map, changes nothing. Returns true if it applied
-- them (the lobby then broadcasts the settings).
function ApplySnowveMapPresetsOnPick(previousFileName)
	local fileName = PreGame.GetMapScript();
	if(PreGame.IsRandomMapScript() or fileName == previousFileName or not IsSnowveDefaultMapScript(fileName)) then
		return false;
	end
	PreGame.ResetMapOptions();
	for optionID, value in pairs(SNOWVE_DEFAULT_MAP_OPTIONS) do
		PreGame.SetMapOption(optionID, value);
	end
	return true;
end

-- Snowve: game options that are not settings, left alone by the staging room's Reset to
-- Defaults (ResetSnowveTableGameOptions): Pitboss is the kind of lobby, and the mods are
-- fixed once it is hosted.
local SNOWVE_RESET_KEEPS_GAME_OPTIONS = {
	GAMEOPTION_PITBOSS = true,
	GAMEOPTION_LOCK_MODS = true,
};

-- Snowve: the lobby's number boxes that have no GameOptions row (MPGameOptions.lua).
-- Unset, each reads as its default there and in the DLL; so does -1, which is how
-- ResetSnowveTableGameOptions unsets them (Lua can't remove an option).
local SNOWVE_ROWLESS_INTEGER_OPTIONS = {
	"GAMEOPTION_RESET_TURN_LIMIT",
	"GAMEOPTION_SCIENCE_COST_CITIES",
	"GAMEOPTION_UNIT_COST_PERCENT",
};

-- Snowve: what PreGame.ResetGameOptions does to the lobby's settings, for the staging
-- room, where that call can't be used: it clears every game option, and the staging room
-- keeps the civ drafter's settings and picks (SNOWVEDRAFT_*, SnowveDrafter.lua), the reload
-- markers (SNOWVERELOAD_*, MainMenu.lua) and Pitboss in game options too. So: each
-- GameOptions row back to its Default (what an unset option reads, CvPreGame::GetGameOption),
-- the number boxes without a row unset, and every victory allowed.
local function ResetSnowveTableGameOptions()
	-- DB.Query, not GameInfo: Default is a boolean column, but GAMEOPTION_ALLOW_SAMETURN_BELIEFS
	-- (2) and GAMEOPTION_SCORE_REVEAL_TURN (10) keep integers in it.
	for row in DB.Query("select Type, \"Default\" as DefaultValue from GameOptions") do
		if(not SNOWVE_RESET_KEEPS_GAME_OPTIONS[row.Type]) then
			local value = row.DefaultValue;
			if(value == true) then
				value = 1;
			elseif(type(value) ~= "number") then
				value = tonumber(value) or 0;
			end
			PreGame.SetGameOption(row.Type, value);
		end
	end
	for _, optionType in ipairs(SNOWVE_ROWLESS_INTEGER_OPTIONS) do
		PreGame.SetGameOption(optionType, -1);
	end
	for row in GameInfo.Victories() do
		PreGame.SetVictory(row.ID, true);
	end
end

-- Snowve: the lobby's defaults, shared by the multiplayer Reset
-- (ResetMultiplayerOptions), the single player setup's Reset (AdvancedSetup.lua) and the
-- staging room's Reset to Defaults (ResetSnowveStagingRoomOptions).
-- With bSinglePlayer it leaves out what single player doesn't offer: game options it
-- hides (SupportsSinglePlayer false, such as the turn timer) and the turn timer length.
-- mapScriptFileName: the map to set, the default map (GetSnowveDefaultMapScript) when nil;
-- its options are its script's defaults, plus SNOWVE_DEFAULT_MAP_OPTIONS on Weevee Map
-- (Standard). bInStagingRoom: reset the game options with ResetSnowveTableGameOptions,
-- not PreGame.ResetGameOptions.
function ApplySnowveLobbyDefaults(bSinglePlayer, mapScriptFileName, bInStagingRoom)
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
	if(mapScriptFileName == nil) then
		mapScriptFileName = GetSnowveDefaultMapScript();
	end
	if(mapScriptFileName ~= nil) then
		PreGame.SetMapScript(mapScriptFileName);
	end

	-- Default Game Pace
	PreGame.SetGameSpeed(3);

	-- Default Start Era
	PreGame.SetEra(0);

	-- Reset Max Turns
	PreGame.SetMaxTurns(0);

	if(bInStagingRoom) then
		ResetSnowveTableGameOptions();
	else
		PreGame.ResetGameOptions();
	end
	PreGame.ResetMapOptions();

	-- Snowve: Weevee Map (Standard)'s options (after ResetMapOptions, which clears them)
	if(IsSnowveDefaultMapScript(mapScriptFileName)) then
		for optionID, value in pairs(SNOWVE_DEFAULT_MAP_OPTIONS) do
			PreGame.SetMapOption(optionID, value);
		end
	end
	
	-- Snowve: game options and victories that differ from the table's defaults
	for optionType, bValue in pairs(SNOWVE_MP_GAME_OPTIONS) do
		local option = GameInfo.GameOptions[optionType];
		if(not bSinglePlayer or (option ~= nil and option.SupportsSinglePlayer)) then
			PreGame.SetGameOption(optionType, bValue);
		end
	end
	if(not bSinglePlayer) then
		PreGame.SetPitbossTurnTime(SNOWVE_MP_TURN_TIME);
	end
	local diplomaticVictory = GameInfo.Victories["VICTORY_DIPLOMATIC"];
	if(diplomaticVictory ~= nil) then
		PreGame.SetVictory(diplomaticVictory.ID, false);
	end
end

-- Snowve: turn mode for a reset: sequential in hotseat, simultaneous online.
local function ApplySnowveTurnModeDefault()
	if (PreGame.IsHotSeatGame()) then
		PreGame.SetGameOption("GAMEOPTION_DYNAMIC_TURNS", false);
		PreGame.SetGameOption("GAMEOPTION_SIMULTANEOUS_TURNS", false);
	else
		PreGame.SetGameOption("GAMEOPTION_DYNAMIC_TURNS", false);
		PreGame.SetGameOption("GAMEOPTION_SIMULTANEOUS_TURNS", true);
	end
end

-- Snowve: the staging room's Reset to Defaults (host, game options tab; StagingRoom.lua).
-- The lobby defaults on Weevee Map (Standard), or on Weevee Map (Hoi) when that is the
-- map, which keeps it with its script's option defaults (Hoi has no presets). Leaves alone
-- what isn't on the game options tab: the players' slots, civs, teams and names, the civ
-- drafter's settings and picks, Pitboss, the allowed DLC, and the game's name and privacy.
-- The caller refreshes the screen and broadcasts the settings.
function ResetSnowveStagingRoomOptions()
	local mapScriptFileName = nil;
	if(not PreGame.IsRandomMapScript() and IsMapScriptNamed(PreGame.GetMapScript(), SNOWVE_HOI_MAP_NAME)) then
		mapScriptFileName = PreGame.GetMapScript();
	end
	ApplySnowveLobbyDefaults(false, mapScriptFileName, true);
	ApplySnowveTurnModeDefault();
end

function ResetMultiplayerOptions()

	-- Default custom civ names
	PreGame.SetLeaderName( 0, "");
	PreGame.SetCivilizationDescription( 0, "");
	PreGame.SetCivilizationShortDescription( 0, "");
	PreGame.SetCivilizationAdjective( 0, "");

	ApplySnowveLobbyDefaults(false);

	-- Default Game Options
	ApplySnowveTurnModeDefault();
end

-------------------------------------------------
-------------------------------------------------

