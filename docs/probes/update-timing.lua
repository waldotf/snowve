-- Snowve: game-core update timing probe (no DLL build needed)
-- Paste into the FireTuner Lua console, InGame context (not the default).
-- Uses the DLL's GameCoreUpdateBegin / GameCoreUpdateEnd hooks (CvGame::update).
-- Every 5 s it prints to the tuner / Lua.log:
--   updates/s : how many CvGame::update calls ran per second
--   gap       : time between the starts of two updates (about one frame if updates are tied to frames)
--   core      : time spent inside one CvGame::update
-- It only reads the clock. It changes no game state, so it's safe in MP and only affects this PC.

local clock = os.clock
local t0, last, tBegin = clock(), nil, 0
local n, sumGap, maxGap, sumDur, maxDur = 0, 0, 0, 0, 0

function SnowveT_Begin()
	local now = clock()
	if last then
		local g = now - last
		sumGap = sumGap + g
		if g > maxGap then maxGap = g end
	end
	last = now
	tBegin = now
end

function SnowveT_End()
	local now = clock()
	local d = now - tBegin
	n = n + 1
	sumDur = sumDur + d
	if d > maxDur then maxDur = d end
	if now - t0 >= 5 then
		print(string.format("[SnowveT] updates/s %.1f | gap avg %.1f ms, max %.1f ms | core avg %.2f ms, max %.2f ms | MP=%s",
			n / (now - t0), sumGap / math.max(n, 1) * 1000, maxGap * 1000,
			sumDur / math.max(n, 1) * 1000, maxDur * 1000, tostring(Game.IsNetworkMultiPlayer())))
		t0, n, sumGap, maxGap, sumDur, maxDur = now, 0, 0, 0, 0, 0
	end
end

GameEvents.GameCoreUpdateBegin.Add(SnowveT_Begin)
GameEvents.GameCoreUpdateEnd.Add(SnowveT_End)
print("[SnowveT] timing on. To stop, run: GameEvents.GameCoreUpdateBegin.Remove(SnowveT_Begin); GameEvents.GameCoreUpdateEnd.Remove(SnowveT_End)")
