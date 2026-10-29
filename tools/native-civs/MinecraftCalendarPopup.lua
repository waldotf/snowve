-- Maya-style mandatory choice, opened only by its own notification. UI only.
include("IconSupport");
include("SkirmMinecraftCore");
local M = SkirmMinecraft;
local instances = {};
local activePopup;
local selected;
local activeID = -1;
local selectionTurn = -1;
local open = false;
local waiting = false;
local waitTime = 0;
local elapsed = 0;
local timerHeld = false;
local yieldIcon = {FOOD="[ICON_FOOD]", PRODUCTION="[ICON_PRODUCTION]", GOLD="[ICON_GOLD]", CULTURE="[ICON_CULTURE]", FAITH="[ICON_PEACE]", GOLDEN_AGE="[ICON_GOLDEN_AGE]", TILES="[ICON_CULTURE]"};

local function Close()
	if open then
		open = false;
		ContextPtr:SetHide(true);
		activePopup = nil;
	end
	selected = nil;
	waiting = false;
end

local function Refresh()
	local playerID = Game.GetActivePlayer();
	local turn = Game.GetGameTurn();
	if playerID ~= activeID or turn ~= selectionTurn then
		Close();
		activeID = playerID;
		selectionTurn = turn;
	end
	local player = Players[playerID];
	local capital = M.IsMinecraft(player) and M.GetCapital(player) or nil;
	if capital == nil or not player:IsHuman() or not player:IsTurnActive() or not M.IsPending(player) then
		Close();
		return;
	end
	if not open then return; end
	Controls.Round:SetText(Locale.ConvertTextKey("TXT_KEY_SKIRM_MINECRAFT_CYCLE",
		1 + math.floor(M.GetState(player, M.iBonus) / M.ROUND_BONUS), M.CountPicked(player)));
	for i, option in ipairs(M.OPTIONS) do
		local instance = instances[i];
		local allowed = M.IsAllowed(player, option);
		if selected == option and not allowed then selected = nil; end
		local text = M.GetText(player, option);
		instance.Name:SetText(text);
		instance.Button:SetToolTipString(text);
		instance.Button:SetDisabled(not allowed or waiting);
		instance.Button:SetAlpha(allowed and 1 or 0.4);
		instance.SelectionAnim:SetHide(selected ~= option);
		local icon = yieldIcon[option.Key];
		instance.YieldIcon:SetHide(icon == nil);
		instance.Icon64:SetHide(icon ~= nil);
		if icon ~= nil then
			instance.YieldIcon:SetText(icon);
		elseif option.Key == "UNIT" and M.GetFreeUnit(player) ~= nil then
			local offset, atlas = UI.GetUnitPortraitIcon(M.GetFreeUnit(player).ID, playerID);
			IconHookup(offset, 64, atlas, instance.Icon64);
		elseif option.Key == "ENGINEER" and GameInfoTypes.UNIT_ENGINEER ~= nil then
			local offset, atlas = UI.GetUnitPortraitIcon(GameInfoTypes.UNIT_ENGINEER, playerID);
			IconHookup(offset, 64, atlas, instance.Icon64);
		else
			IconHookup(5, 64, "MINECRAFT_ATLAS", instance.Icon64);
		end
	end
	Controls.ConfirmButton:SetDisabled(waiting or selected == nil);
end

for i, option in ipairs(M.OPTIONS) do
	local instance = {};
	ContextPtr:BuildInstanceForControl("CreativeOption", instance, Controls.ItemStack);
	instance.Button:RegisterCallback(Mouse.eLClick, function()
		local player = Players[Game.GetActivePlayer()];
		if not waiting and M.IsMinecraft(player) and M.IsPending(player) and M.IsAllowed(player, option) then
			selected = option; Refresh();
		end
	end);
	instances[i] = instance;
end
Controls.ItemStack:CalculateSize();
Controls.ItemStack:ReprocessAnchoring();
Controls.ItemScrollPanel:CalculateInternalSize();
Controls.ConfirmButton:RegisterCallback(Mouse.eLClick, function()
	if waiting or selected == nil then return; end
	waiting = true; waitTime = 0;
	if not M.SendChoice(Players[activeID], selected, selectionTurn) then waiting = false; end
	Refresh();
end);

-- The native calendar channel carries a dedicated Minecraft marker and turn.
Events.SerialEventGameMessagePopup.Add(function(info)
    if info.Type ~= ButtonPopupTypes.BUTTONPOPUP_CHOOSE_MAYA_BONUS or info.Data2 ~= 1296257618 then return; end
    Refresh();
    local player = Players[Game.GetActivePlayer()];
    if info.Data1 ~= Game.GetActivePlayer() or info.Data3 ~= Game.GetGameTurn()
        or not M.IsMinecraft(player) or not player:IsTurnActive() or not M.IsPending(player)
        or M.GetCapital(player) == nil or open then return; end
    activePopup = info;
    open = true;
    Refresh();
    ContextPtr:SetHide(false);
end);
ContextPtr:SetInputHandler(function(message)
	-- Once opened, the current choice must be confirmed; Escape and Enter do not
	-- dismiss it. Expired eligibility, a lost capital or a player switch can close it.
	return open and message == KeyEvents.KeyDown;
end);
ContextPtr:SetShowHideHandler(function(hidden, initializing)
    if initializing then return; end
    if not hidden and not timerHeld then
        UI.incTurnTimerSemaphore(); timerHeld = true;
        if activePopup then Events.SerialEventGameMessagePopupShown(activePopup); end
    elseif hidden and timerHeld then
        UI.decTurnTimerSemaphore(); timerHeld = false;
        if activePopup then Events.SerialEventGameMessagePopupProcessed.CallImmediate(ButtonPopupTypes.BUTTONPOPUP_CHOOSE_MAYA_BONUS, 0); end
    end
end);
Events.ActivePlayerTurnStart.Add(Refresh);
Events.ActivePlayerTurnEnd.Add(Close);
Events.GameplaySetActivePlayer.Add(function()
	Close(); activeID = -1; Refresh();
end);
Events.SerialEventGameDataDirty.Add(Refresh);
Events.SerialEventCityInfoDirty.Add(Refresh);
ContextPtr:SetUpdate(function(delta)
	elapsed = elapsed + delta;
	if waiting then waitTime = waitTime + delta; if waitTime >= 8 then waiting = false; end end
	if elapsed >= 0.25 then elapsed = 0; Refresh(); end
end);
ContextPtr:SetHide(true);
Refresh();


IconHookup(0, 80, "MINECRAFT_ATLAS", Controls.CivilizationIcon);
