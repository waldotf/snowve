-- Snowve: counts the UI refresh events the engine fires on this PC (no DLL build needed)
-- Paste into the FireTuner Lua console, InGame context (not the default).
-- Every 5 s it prints how many times per second each event fired. Each one makes EUI redraw:
--   CityInfoDirty : every city banner + the top panel + the civ list
--   GameDataDirty : the top panel + the civ list + the MP player list
--   UnitInfoDirty : the unit panel (if a unit is selected)
--   Teleports     : per-tile unit teleports sent to the renderer (Quick Movement)
-- It only counts, so it's safe in MP. Compare: you idle in MP while others move vs single player.

local clock = os.clock
local c = { CityInfo = 0, GameData = 0, UnitInfo = 0, SpecificCity = 0, Teleport = 0, FOW = 0 }
local t0 = clock()

local function report()
	local now = clock()
	local dt = now - t0
	if dt >= 5 then
		print(string.format("[SnowveDirty] per s: CityInfo %.1f | GameData %.1f | UnitInfo %.1f | SpecificCity %.1f | Teleports %.1f | HexFOW %.1f",
			c.CityInfo / dt, c.GameData / dt, c.UnitInfo / dt, c.SpecificCity / dt, c.Teleport / dt, c.FOW / dt))
		for k in pairs(c) do c[k] = 0 end
		t0 = now
	end
end

function SnowveD_City()     c.CityInfo = c.CityInfo + 1; report() end
function SnowveD_Game()     c.GameData = c.GameData + 1; report() end
function SnowveD_Unit()     c.UnitInfo = c.UnitInfo + 1; report() end
function SnowveD_Specific() c.SpecificCity = c.SpecificCity + 1; report() end
function SnowveD_Teleport() c.Teleport = c.Teleport + 1; report() end
function SnowveD_FOW()      c.FOW = c.FOW + 1; report() end

Events.SerialEventCityInfoDirty.Add(SnowveD_City)
Events.SerialEventGameDataDirty.Add(SnowveD_Game)
Events.SerialEventUnitInfoDirty.Add(SnowveD_Unit)
Events.SpecificCityInfoDirty.Add(SnowveD_Specific)
Events.SerialEventUnitTeleportedToHex.Add(SnowveD_Teleport)
Events.HexFOWStateChanged.Add(SnowveD_FOW)
print("[SnowveDirty] on. To stop: Events.SerialEventCityInfoDirty.Remove(SnowveD_City); Events.SerialEventGameDataDirty.Remove(SnowveD_Game); Events.SerialEventUnitInfoDirty.Remove(SnowveD_Unit); Events.SpecificCityInfoDirty.Remove(SnowveD_Specific); Events.SerialEventUnitTeleportedToHex.Remove(SnowveD_Teleport); Events.HexFOWStateChanged.Remove(SnowveD_FOW)")
