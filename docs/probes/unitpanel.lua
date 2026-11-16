-- Snowve: unit panel rebuild probe (no DLL build needed)
-- Paste into the FireTuner Lua console, UnitPanel context (not the default).
-- Every 5 s (while the panel is being refreshed) it prints to the tuner / Lua.log:
--   refreshes/s : how often the engine fired SerialEventUnitInfoDirty
--   rebuild     : time one OnInfoPaneDirty call took (avg / max)
--   ms per s    : total UI-thread time spent rebuilding the panel each second
-- It only reads the clock and changes no game state, so it's safe in MP.

local clock = os.clock
local orig = OnInfoPaneDirty
local n, tot, mx, t0 = 0, 0, 0, clock()

function SnowveUP_Probe()
	local s = clock()
	orig()
	local d = clock() - s
	n = n + 1; tot = tot + d
	if d > mx then mx = d end
	local now = clock()
	if now - t0 >= 5 then
		print(string.format("[SnowveUP] refreshes/s %.1f | rebuild avg %.2f ms, max %.2f ms | %.0f ms per s | unit selected=%s",
			n / (now - t0), tot / n * 1000, mx * 1000, tot / (now - t0) * 1000, tostring(UI.GetHeadSelectedUnit() ~= nil)))
		n, tot, mx, t0 = 0, 0, 0, now
	end
end

Events.SerialEventUnitInfoDirty.Remove(orig)
Events.SerialEventUnitInfoDirty.Add(SnowveUP_Probe)
print("[SnowveUP] on. To stop, run: Events.SerialEventUnitInfoDirty.Remove(SnowveUP_Probe); Events.SerialEventUnitInfoDirty.Add(OnInfoPaneDirty)")
