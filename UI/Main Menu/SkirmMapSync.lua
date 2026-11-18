-------------------------------------------------
-- Malros maps: list the mod's maps without an installer
--
-- The DLL copies the mod's Maps\<pack>\ folders into Assets\Maps\<pack>\ when it
-- loads (MalrosSyncMapScripts, tools/dll/source/.../CvDllDatabaseUtility.cpp),
-- copying only files that are missing or whose bytes differ. Every DLC activation
-- parses map scripts before it loads the DLL, so on the launch where that copy
-- changes anything (a fresh install, an update that changed, added or removed a
-- map, or a deleted Assets\Maps\<pack>) the map list is out of date. MainMenu.lua
-- calls MalrosRescanMapsIfStale right after Modding.ActivateDLC(); it reloads the
-- DLC, which parses map scripts again, when
-- - MALROS_MAP_FILES_CHANGED > 0 (this launch's copy changed files), or
-- - a folder in MALROS_MAP_PACKS has no script in MapScripts (a copy failed, or
--   the list was built before the copy).
-- At most once per DLL load (MALROS_DLL_LOAD_ID, saved in the MalrosMapSync user
-- data): the DLL stays loaded through the reloads, so its count stays and nothing
-- else would stop a reload on every return to the main menu. A DLL without the
-- defines does nothing here. Same approach as Snowve's SnowveRescanMapsIfStale.
-------------------------------------------------

local function ReadMalrosDefine(name)
	local value = nil;
	for row in DB.Query("SELECT Value FROM Defines WHERE Name = '" .. name .. "'") do
		value = row.Value;
	end
	return value;
end

-- A DLC activation only runs when the set of active DLC changes, so this
-- disallows one optional DLC the player has (PreGame.SetDLCAllowed, what the
-- lobby's DLC checkboxes do), activates the allowed DLC as the staging room does,
-- then allows it again and activates all DLC as the main menu does: two full
-- reloads, each parsing map scripts (about 5 s each in Snowve's test). Never an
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

function MalrosRescanMapsIfStale()
	local loadId = tonumber(ReadMalrosDefine("MALROS_DLL_LOAD_ID"));
	if(loadId == nil) then
		return false;
	end
	local changed = tonumber(ReadMalrosDefine("MALROS_MAP_FILES_CHANGED")) or 0;
	local unlisted = FirstUnlistedPack(tostring(ReadMalrosDefine("MALROS_MAP_PACKS") or ""));
	if(changed == 0 and unlisted == nil) then
		return false;
	end
	local reason = (changed > 0) and (changed .. " map files were copied or removed at this launch")
		or (unlisted .. " is not in the map list");
	local userData = Modding.OpenUserData("MalrosMapSync", 1);
	if(userData.GetValue("RescanLoadId") == loadId) then
		print("Malros maps: " .. reason .. ", already reloaded the DLC this launch");
		return false;
	end
	userData.SetValue("RescanLoadId", loadId);
	print("Malros maps: " .. reason .. "; reloading the DLC to parse map scripts again");
	if(not MalrosReloadDLC()) then
		print("Malros maps: no optional DLC to toggle, so no reload; the maps show from the next launch");
		return false;
	end
	local stillUnlisted = FirstUnlistedPack(tostring(ReadMalrosDefine("MALROS_MAP_PACKS") or ""));
	print("Malros maps: after the reload " .. ((stillUnlisted == nil) and "all map folders are listed" or (stillUnlisted .. " is still not listed")));
	return true;
end
