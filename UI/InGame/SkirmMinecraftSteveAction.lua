-- Steve uses ordinary unit-panel icon slots, with no separate overlay buttons.
-- Clicking only sends a synchronized request; it never creates/replaces a worker.
include("IconSupport");
include("SkirmMinecraftCore");
local M = SkirmMinecraft;
local elapsed = 0;
local waiting = false;
local waitTime = 0;
local sentUnit = -1;
local sentTurn = -1;
local sentHurry = false;
local stack;
local instantAction;
local hurryAction;
local Refresh;

local function Send(hurry)
	if waiting then return; end
	local unit = UI.GetHeadSelectedUnit();
	local unitID = unit ~= nil and unit:GetID() or -1;
	local turn = Game.GetGameTurn();
	if M.SendSteveChoice(Players[Game.GetActivePlayer()], unit, hurry) then
		waiting = true; waitTime = 0;
		sentUnit = unitID; sentTurn = turn; sentHurry = hurry;
	end
	Refresh();
end

local function Attach()
	local native = ContextPtr:LookUpControl("/InGame/WorldView/UnitPanel/PrimaryStack");
	if native == nil then return false; end
	if native ~= stack then
		if instantAction ~= nil then instantAction.Button:SetHide(true); hurryAction.Button:SetHide(true); end
		stack = native;
		instantAction = {};
		hurryAction = {};
		ContextPtr:BuildInstanceForControl("SteveAction", instantAction, stack);
		ContextPtr:BuildInstanceForControl("SteveAction", hurryAction, stack);
		instantAction.Button:RegisterCallback(Mouse.eLClick, function() Send(false); end);
		hurryAction.Button:RegisterCallback(Mouse.eLClick, function() Send(true); end);
	end
	return true;
end

Refresh = function()
	if not Attach() then return; end
	local player = Players[Game.GetActivePlayer()];
	local unit = UI.GetHeadSelectedUnit();
	local eligible = M.IsMinecraft(player) and player:IsHuman() and player:IsTurnActive() and not UI.IsCityScreenUp();
	local instant = eligible and M.GetSteveBuild(player, unit) ~= nil;
	local hurry = eligible and M.GetSteveHurryCity(player, unit) ~= nil;
	if waiting and (unit == nil or unit:GetID() ~= sentUnit or Game.GetGameTurn() ~= sentTurn
	or (not sentHurry and not instant) or (sentHurry and not hurry)) then waiting = false; end
	local oldHeight = stack:GetSizeY();
	local small = OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled();
	local buttonSize = small and 36 or 50;
	local iconSize = small and 45 or 64;
	for _, action in ipairs({instantAction, hurryAction}) do
		action.Button:SetSizeVal(buttonSize, buttonSize);
		action.Icon:SetSizeVal(iconSize, iconSize);
		action.Button:SetDisabled(waiting);
	end
	instantAction.Button:SetHide(not instant);
	hurryAction.Button:SetHide(not hurry);
	IconHookup(5, iconSize, "MINECRAFT_ATLAS", instantAction.Icon);
	IconHookup(55, iconSize, "UNIT_ACTION_ATLAS", hurryAction.Icon);
	instantAction.Button:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_BUILD_MINECRAFT_INSTANT")
		.. "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_BUILD_MINECRAFT_INSTANT_HELP"));
	hurryAction.Button:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_SKIRM_MINECRAFT_STEVE_HURRY")
		.. "[NEWLINE]" .. Locale.ConvertTextKey("TXT_KEY_SKIRM_MINECRAFT_STEVE_HURRY_TT"));
	stack:CalculateSize();
	stack:ReprocessAnchoring();
	local background = ContextPtr:LookUpControl("/InGame/WorldView/UnitPanel/PrimaryStretchy");
	if background ~= nil then
		local size = background:GetSize();
		background:SetSizeVal(size.x, math.max(0, size.y + stack:GetSizeY() - oldHeight));
		if instant or hurry then background:SetHide(false); end
	end
	if instant or hurry then stack:SetHide(false); end
end;

Events.SerialEventUnitInfoDirty.Add(Refresh);
Events.UnitSelectionChanged.Add(Refresh);
Events.GameplaySetActivePlayer.Add(Refresh);
Events.SerialEventEnterCityScreen.Add(Refresh);
Events.SerialEventExitCityScreen.Add(Refresh);
ContextPtr:SetUpdate(function(delta)
	elapsed = elapsed + delta;
	if waiting then waitTime = waitTime + delta; if waitTime >= 8 then waiting = false; end end
	if elapsed >= 0.25 then elapsed = 0; Refresh(); end
end);
ContextPtr:SetHide(false);
Refresh();
