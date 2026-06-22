-- Skirm MP diagnostics overlay (requires SKIRM_MP_DIAGNOSTICS in shipped DLL; turn-loading hardening is SKIRM_OPTIMIZATIONS_9)
include("FLuaVector");

local function ShowDiagnosticsOverlay()
	if not Game.IsNetworkMultiPlayer() then
		return;
	end
	if Game.GetSkirmMpDiagnosticsSnapshot == nil then
		return;
	end

	local events = Game.GetSkirmMpDiagnosticsSnapshot(12);
	local summary = "[Skirm MP diag] Shift+` flush. Keys: TIMER_EXPIRED, FORCE_TC_BLOCKED(n), AUTO_END_SKIP(n), ORDER_SUMMARY, moveGraceExpired in snapshot";
	for i, ev in ipairs(events) do
		summary = summary .. string.format(" | t%d/%s", ev.Turn or 0, ev.Message or "?");
	end
	summary = summary .. " | log=" .. Game.GetSkirmMpDiagnosticsPath();
	Network.SendChat(summary);

	if Game.FlushSkirmMpDiagnostics ~= nil then
		Game.FlushSkirmMpDiagnostics();
	end
end

function SkirmMpDiagnosticsInputHandler(uiMsg, wParam, lParam)
	if uiMsg == KeyEvents.KeyUp and wParam == Keys.VK_OEM_3 then
		if UIManager:GetControl() and UIManager:GetShift() and Game.IsNetworkMultiPlayer() then
			ShowDiagnosticsOverlay();
			return true;
		end
	end
	return false;
end

ContextPtr:SetInputHandler(SkirmMpDiagnosticsInputHandler, true);

function GameCoreUpdateEnd()
	if Game.IsNetworkMultiPlayer() and Game.GetSkirmMpDiagnosticsSnapshot ~= nil then
		-- Lightweight hook point for future UI; stall detection runs in DLL.
	end
end
