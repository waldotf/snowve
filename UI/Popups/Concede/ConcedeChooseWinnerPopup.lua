local function GetActivePlayer()
	local iPlayer = Game.GetActivePlayer();
	if iPlayer == nil or iPlayer < 0 then
		return nil;
	end
	return Players[iPlayer];
end

local function CollectAliveCivTeams()
	local teams = {};
	local seen = {};

	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if pPlayer ~= nil and pPlayer:IsEverAlive() and not pPlayer:IsBarbarian() and not pPlayer:IsMinorCiv() then
			local iTeam = pPlayer:GetTeam();
			if not seen[iTeam] then
				seen[iTeam] = true;
				table.insert(teams, iTeam);
			end
		end
	end

	table.sort(teams);
	return teams;
end

local function GetTeamButtonLabel(iTeam)
	local pTeam = Teams[iTeam];
	if pTeam ~= nil then
		local strName = pTeam:GetName();
		if strName ~= nil and strName ~= "" then
			return Locale.Lookup("TXT_KEY_SKIRM_CONCEDE_TEAM_WINS", strName);
		end
	end
	return Locale.Lookup("TXT_KEY_SKIRM_CONCEDE_TEAM_WINS", Locale.ConvertTextKey("TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", iTeam + 1));
end

local function SyncVisibility(bShow)
	ContextPtr:SetHide(not bShow);
	if Controls.Root then
		Controls.Root:SetHide(not bShow);
	end
end

local function ClosePopup()
	UIManager:DequeuePopup(ContextPtr);
	SyncVisibility(false);
end

local function RefreshTeamButtons()
	local teams = CollectAliveCivTeams();

	if Controls.Team0Button ~= nil then
		if teams[1] ~= nil then
			Controls.Team0Button:SetText(GetTeamButtonLabel(teams[1]));
			Controls.Team0Button:SetHide(false);
			Controls.Team0Button:SetDisabled(false);
		else
			Controls.Team0Button:SetHide(true);
		end
	end

	if Controls.Team1Button ~= nil then
		if teams[2] ~= nil then
			Controls.Team1Button:SetText(GetTeamButtonLabel(teams[2]));
			Controls.Team1Button:SetHide(false);
			Controls.Team1Button:SetDisabled(false);
		else
			Controls.Team1Button:SetHide(true);
		end
	end
end

local function OnChooseTeam(iTeamIndex)
	local pPlayer = GetActivePlayer();
	if pPlayer ~= nil and pPlayer.RequestSkirmChooseWinner ~= nil then
		pPlayer:RequestSkirmChooseWinner(iTeamIndex);
	end
	ClosePopup();
end

local function OnForceScrap()
	local pPlayer = GetActivePlayer();
	if pPlayer ~= nil and pPlayer.RequestSkirmScrapGame ~= nil then
		pPlayer:RequestSkirmScrapGame();
	end
	ClosePopup();
end

Controls.Team0Button:RegisterCallback(Mouse.eLClick, function() OnChooseTeam(0); end);
Controls.Team1Button:RegisterCallback(Mouse.eLClick, function() OnChooseTeam(1); end);
Controls.CloseButton:RegisterCallback(Mouse.eLClick, ClosePopup);
if Controls.ForceScrapButton ~= nil then
	Controls.ForceScrapButton:RegisterCallback(Mouse.eLClick, OnForceScrap);
end

local function IsPopupOpen()
	return Controls.Root ~= nil and not Controls.Root:IsHidden();
end

local function OpenPopup()
	RefreshTeamButtons();
	SyncVisibility(true);
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost);
end

function InputHandler(uiMsg, wParam)
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE and IsPopupOpen() then
		ClosePopup();
		return true;
	end
	return false;
end

ContextPtr:SetInputHandler(InputHandler);

local function ShowHideHandler(bIsHide, bInitState)
	if bInitState then
		SyncVisibility(false);
	end
end

ContextPtr:SetShowHideHandler(ShowHideHandler);

LuaEvents.SKIRM_OpenConcedeChooseWinnerPopup.Add(OpenPopup);

SyncVisibility(false);
