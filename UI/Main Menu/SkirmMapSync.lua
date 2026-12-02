-------------------------------------------------
-- Malros maps: list the mod's maps without an installer
--
-- Port of Snowve's SnowveRescanMapsIfStale (megawac1/snowve, snowve-dev,
-- UI/MPGameDefaults.lua), adapted to our map pack folders.
--
-- The DLL copies the mod's Maps\<pack>\ folders into Assets\Maps\<pack>\ when it
-- loads (MalrosSyncMapScripts, tools/dll/source/.../CvDllDatabaseUtility.cpp),
-- copying only files that are missing or whose bytes differ. Every DLC activation
-- parses map scripts before it loads the DLL, so on the launch where that copy
-- changes anything (a fresh install, an update that changed, added or removed a
-- map, or a deleted Assets\Maps\<pack>) the map list is out of date. FrontEnd.lua
-- (before the license screen) and MainMenu.lua call this right after
-- Modding.ActivateDLC(). It reloads the DLC (MalrosReloadDLC), which parses map
-- scripts again, when
-- - MALROS_MAPS_HASH (the DLL's hash of the mod's Maps folder) differs from
--   MapListHash, the hash the list was last updated for (MalrosMapSync user
--   data), or
-- - a folder in MALROS_MAP_PACKS has no script in MapScripts (the copies were
--   deleted, or a copy failed).
-- At most once per game launch (MapRescanLaunch): the DLL stays loaded through
-- the reloads, so nothing else would stop a reload on every return to the main
-- menu. A launch is told apart by when the game started, os.time() - os.clock()
-- (os.clock counts from the game's start). Without os, a missing pack only gets a
-- reload when the maps also changed. Returns true if it reloaded.
-------------------------------------------------

local function ReadMalrosDefine(name)
	local value = nil;
	for row in DB.Query("SELECT Value FROM Defines WHERE Name = '" .. name .. "'") do
		value = row.Value;
	end
	return value;
end

-- A DLC activation only runs when the set of active DLC changes:
-- Modding.DeactivateMods() then Modding.ActivateDLC() at the main menu did
-- nothing (Snowve's test: no SetActiveDLCandMods in stopwatch.log). So this
-- disallows one optional DLC the player has (PreGame.SetDLCAllowed, what the
-- lobby's DLC checkboxes do), activates the allowed DLC as the staging room does,
-- then allows it again and activates all DLC as the main menu does: two full
-- reloads, each parsing map scripts, about 5 s each whichever DLC it is. Never an
-- expansion: Gods and Kings and Brave New World also have IsBaseContentUpgrade 0,
-- and the mod needs both. Returns false if there is no other DLC to toggle.
local MALROS_RELOAD_NEVER_TOGGLE = {
	["0E3751A1F8404E1B9706519BF484E59D"] = true,	-- Expansion: Gods and Kings
	["6DA0763641234018B6436575B4EC336B"] = true,	-- Expansion: Brave New World
};
local function MalrosReloadDLC()
	local probe = nil;
	for row in GameInfo.DownloadableContent() do
		local id = string.upper((string.gsub(tostring(row.PackageID), "[^%w]", "")));
		if(probe == nil and row.IsBaseContentUpgrade == 0 and not MALROS_RELOAD_NEVER_TOGGLE[id]
			and PreGame.IsDLCAllowed(row.PackageID)) then
			probe = row.PackageID;
		end
	end
	if(probe == nil) then
		return false;
	end
	print("Malros maps: reloading the DLC with " .. tostring(probe) .. " off, then all DLC");
	PreGame.SetDLCAllowed(probe, false);
	Modding.ActivateAllowedDLC();
	PreGame.SetDLCAllowed(probe, true);
	Modding.ActivateDLC();
	return true;
end

-- The first folder in the ";"-separated list that has no script in MapScripts, or nil.
local function FirstUnlistedPack(packs)
	local fileNames = {};
	for row in GameInfo.MapScripts() do
		table.insert(fileNames, string.lower((string.gsub(tostring(row.FileName), "/", "\\"))));
	end
	for pack in string.gmatch(packs, "[^;]+") do
		local needle = "\\" .. string.lower(pack) .. "\\";
		local found = false;
		for _, fileName in ipairs(fileNames) do
			if(string.find(fileName, needle, 1, true) ~= nil) then
				found = true;
				break;
			end
		end
		if(not found) then
			return pack;
		end
	end
	return nil;
end

-- When the game was started, in seconds since 1970: the same throughout one launch,
-- within a second either way. nil without os.
local function MalrosLaunchTime()
	if(os == nil or os.time == nil or os.clock == nil) then
		return nil;
	end
	return math.floor(os.time() - os.clock());
end

function MalrosRescanMapsIfStale()
	local userData = Modding.OpenUserData("MalrosMapSync", 1);
	local mapsHash = tonumber(ReadMalrosDefine("MALROS_MAPS_HASH"));
	local packs = tostring(ReadMalrosDefine("MALROS_MAP_PACKS") or "");
	local changed = (mapsHash ~= nil) and (userData.GetValue("MapListHash") ~= mapsHash);
	local unlisted = FirstUnlistedPack(packs);
	if(not changed and unlisted == nil) then
		return false;
	end
	local reason = changed and "the mod's maps changed since the map list was last updated" or (unlisted .. " is not in the map list");
	local launch = MalrosLaunchTime();
	local lastLaunch = userData.GetValue("MapRescanLaunch");
	if(launch ~= nil and lastLaunch ~= nil and math.abs(launch - lastLaunch) <= 2) then
		print("Malros maps: " .. reason .. ", already reloaded the DLC this launch");
		return false;
	end
	if(launch == nil and not changed) then
		print("Malros maps: " .. reason .. ", but without os.time this launch can't be told from the last; no reload");
		return false;
	end
	userData.SetValue("MapRescanLaunch", launch or 0);
	print("Malros maps: " .. reason .. "; reloading the DLC to parse map scripts again");
	-- ContentSwitch.lua's popup text, looked up now: during the reload the text
	-- database is rebuilt, and a key set then showed raw (seen in Snowve).
	local message = Locale.ConvertTextKey("TXT_KEY_MALROS_UPDATING_MAPS");
	if(message == nil or message == "" or message == "TXT_KEY_MALROS_UPDATING_MAPS") then
		message = "Updating the Malros Mod's maps... Please Wait.";
	end
	LuaEvents.MalrosContentSwitchMessage(message);
	local bReloaded = MalrosReloadDLC();
	LuaEvents.MalrosContentSwitchMessage(nil);
	-- Without a reload (no DLC to toggle) the list is still up to date from the next
	-- launch on, since the copies are there now, so this is recorded either way.
	if(mapsHash ~= nil) then
		userData.SetValue("MapListHash", mapsHash);
	end
	if(not bReloaded) then
		print("Malros maps: no optional DLC to toggle, so no reload; the maps show from the next launch");
		return false;
	end
	local stillUnlisted = FirstUnlistedPack(packs);
	print("Malros maps: after the reload " .. ((stillUnlisted == nil) and "all map folders are listed" or (stillUnlisted .. " is still not listed")));
	return true;
end
