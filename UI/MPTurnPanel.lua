-------------------------------------------------
-- Multiplayer Turn Panel / Streamer Panel
--
-- Overrides the base game's MPTurnPanel. The turn timer is unchanged, but the
-- turn queue (the row of civ icons showing each player's turn status) is
-- replaced by the Streamer Panel: the active player's adopted social policies
-- and the beliefs of their pantheon / religion. The layout and wording follow
-- the Streamer Panel on the ffa branch (Lua/tmp/ui/MiniMapPanel).
-------------------------------------------------
include( "IconSupport" );
include( "TurnStatusBehavior" ); -- for the turn timer helpers and tooltip strings

-------------------------------------------------
-- Local Variables
-------------------------------------------------
local turnEnded = true; -- indicates that we have ended our turn, changing the colors of the turn timer.

-- Past this many characters the policy line switches to abbreviated branch
-- names so it still fits the panel (same threshold as the ffa branch's panel).
local POLICY_LINE_MAX_CHARS = 75;
-- Beliefs shown on the first religion line; the rest go on the second.
local BELIEFS_ON_FIRST_LINE = 3;

local g_LastSignature = nil;

-- Whether the panel is shown. Toggled by the checkbox in MiniMapPanel's map
-- options panel, which saves the choice here; a missing value means it was never switched off.
local g_StreamerUserData = Modding.OpenUserData( "SnowveData", 1 );
local g_StreamerEnabled = g_StreamerUserData.GetValue( "bEnabledStreamerPanel" ) ~= 0;

-- A branch's finisher has no PolicyBranchType of its own, so map it back.
local g_FinisherBranch = {};
for branch in GameInfo.PolicyBranchTypes() do
	if branch.FreeFinishingPolicy ~= nil then
		g_FinisherBranch[ branch.FreeFinishingPolicy ] = branch.Type;
	end
end

-- Belief categories, in display order.
local g_BeliefCategories = { "Pantheon", "Founder", "Follower", "Enhancer", "Reformation" };

-----------------------------------------------------
-- Utility Functions
-------------------------------------------------
function GetPlayer ()
	local iPlayerID = Game.GetActivePlayer();
	if (iPlayerID < 0) then
		print("Error - player index not correct");
		return nil;
	end

	if (not Players[iPlayerID]:IsHuman()) then
		return nil;
	end;

	return Players[iPlayerID];
end

-------------------------------------------------------------------------
-- Streamer Panel Functions
-------------------------------------------------------------------------

----------------------------------------------
-- "Tradition 3, Liberty 2": every branch the player has opened, with the number
-- of policies picked in it. Returns the line and a tooltip naming the policies.
function GetStreamerPolicyText( pPlayer )
	local byBranch = {};
	for policy in GameInfo.Policies() do
		-- Policies outside any branch (openers, and the hidden dummy policies
		-- this mod grants from Lua) are skipped; finishers are kept for the tooltip.
		local branchType = policy.PolicyBranchType or g_FinisherBranch[ policy.Type ];
		if branchType ~= nil and pPlayer:HasPolicy( policy.ID ) then
			if byBranch[ branchType ] == nil then
				byBranch[ branchType ] = {};
			end
			table.insert( byBranch[ branchType ], policy );
		end
	end

	local full = {};
	local abbreviated = {};
	local toolTip = {};
	for branch in GameInfo.PolicyBranchTypes() do
		local policies = byBranch[ branch.Type ];
		if policies ~= nil or pPlayer:IsPolicyBranchUnlocked( branch.ID ) then
			local iCount = 0;
			local names = {};
			if policies ~= nil then
				for _, policy in ipairs( policies ) do
					-- the finisher is free, so it is named but not counted as a pick
					if policy.PolicyBranchType ~= nil then
						iCount = iCount + 1;
					end
					table.insert( names, Locale.ConvertTextKey( policy.Description ) );
				end
			end

			local branchName = Locale.ConvertTextKey( branch.Description );
			table.insert( full, branchName .. " " .. iCount );
			table.insert( abbreviated, string.sub( branchName, 1, 3 ) .. " " .. iCount );

			local tip = "[COLOR_YELLOW]" .. branchName .. "[ENDCOLOR]";
			if #names > 0 then
				tip = tip .. ": " .. table.concat( names, ", " );
			end
			table.insert( toolTip, tip );
		end
	end

	if #full == 0 then
		-- nothing picked yet, grey it out
		return "[COLOR_GREY]" .. Locale.ConvertTextKey( "TXT_KEY_VP_POLICIES" ) .. ": " .. Locale.ConvertTextKey( "TXT_KEY_RO_BELIEFS_NONE" ) .. "[ENDCOLOR]", "";
	end

	local text = table.concat( full, ", " );
	if string.len( text ) > POLICY_LINE_MAX_CHARS then
		text = table.concat( abbreviated, ", " );
	end
	return text, table.concat( toolTip, "[NEWLINE]" );
end

----------------------------------------------
-- What the panel shows: the religion (or pantheon) that is the majority in the
-- most of the player's cities. Returns the religion ID, ReligionTypes.RELIGION_PANTHEON
-- for the pantheon, or nil when none of the player's cities follows anything.
-- Ties go to the player's own religion, then any religion over the pantheon,
-- then the lower religion ID, so the choice does not flicker.
function GetStreamerMajorityReligion( pPlayer )
	local counts = {};
	for pCity in pPlayer:Cities() do
		local eReligion = pCity:GetReligiousMajority();
		if eReligion ~= nil and eReligion >= ReligionTypes.RELIGION_PANTHEON then
			counts[ eReligion ] = ( counts[ eReligion ] or 0 ) + 1;
		end
	end

	local eOwn = pPlayer:HasCreatedReligion() and pPlayer:GetReligionCreatedByPlayer() or nil;
	local function Better( eA, eB )
		if counts[ eA ] ~= counts[ eB ] then
			return counts[ eA ] > counts[ eB ];
		end
		if ( eA == eOwn ) ~= ( eB == eOwn ) then
			return eA == eOwn;
		end
		local bPantheonA = eA == ReligionTypes.RELIGION_PANTHEON;
		if bPantheonA ~= ( eB == ReligionTypes.RELIGION_PANTHEON ) then
			return not bPantheonA;
		end
		return eA < eB;
	end

	local eBest = nil;
	for eReligion in pairs( counts ) do
		if eBest == nil or Better( eReligion, eBest ) then
			eBest = eReligion;
		end
	end
	return eBest;
end

----------------------------------------------
-- The two religion lines: beliefs by name, ordered pantheon, founder, follower,
-- enhancer, reformation. Returns line 1, line 2 and a tooltip describing each belief.
-- The religion shown is the one followed by most of the player's cities (see above).
function GetStreamerReligionText( pPlayer )
	local greyNone = ": " .. Locale.ConvertTextKey( "TXT_KEY_RO_BELIEFS_NONE" ) .. "[ENDCOLOR]";

	local eMajority = GetStreamerMajorityReligion( pPlayer );
	if eMajority == nil and pPlayer:HasCreatedReligion() then
		-- no city follows anything yet (e.g. no cities): fall back to the player's own
		eMajority = pPlayer:GetReligionCreatedByPlayer();
	end
	if eMajority ~= nil and eMajority > ReligionTypes.RELIGION_PANTHEON then
		local eReligion = eMajority;

		local beliefs = {};
		for _, iBelief in ipairs( Game.GetBeliefsInReligion( eReligion ) ) do
			local belief = GameInfo.Beliefs[ iBelief ];
			if belief ~= nil then
				table.insert( beliefs, belief );
			end
		end

		local line1 = {};
		local line2 = {};
		local toolTip = {};
		local used = {};
		local function AddBelief( belief )
			used[ belief.ID ] = true;
			local name = Locale.ConvertTextKey( belief.ShortDescription );
			if #line1 < BELIEFS_ON_FIRST_LINE then
				table.insert( line1, name );
			else
				table.insert( line2, name );
			end
			table.insert( toolTip, "[COLOR_YELLOW]" .. name .. "[ENDCOLOR][NEWLINE]" .. Locale.ConvertTextKey( belief.Description ) );
		end

		for _, category in ipairs( g_BeliefCategories ) do
			for _, belief in ipairs( beliefs ) do
				if belief[ category ] and not used[ belief.ID ] then
					AddBelief( belief );
				end
			end
		end
		-- anything that fits none of the categories still gets shown
		for _, belief in ipairs( beliefs ) do
			if not used[ belief.ID ] then
				AddBelief( belief );
			end
		end

		local text1 = table.concat( line1, ", " );
		if #line2 > 0 then
			text1 = text1 .. ",";
		end

		local religion = GameInfo.Religions[ eReligion ];
		local title = Locale.ConvertTextKey( Game.GetReligionName( eReligion ) );
		if religion ~= nil and religion.IconString ~= nil then
			title = religion.IconString .. " " .. title;
		end
		local iFounder = Game.GetFounder( eReligion, -1 );
		if iFounder ~= nil and iFounder >= 0 and iFounder ~= pPlayer:GetID() and Players[ iFounder ] ~= nil then
			-- someone else's religion, so say whose it is
			title = title .. " (" .. Players[ iFounder ]:GetName() .. ")";
		end
		table.insert( toolTip, 1, title );

		return text1, table.concat( line2, ", " ), table.concat( toolTip, "[NEWLINE][NEWLINE]" );
	end

	if pPlayer:HasCreatedPantheon() then
		local belief = GameInfo.Beliefs[ pPlayer:GetBeliefInPantheon() ];
		if belief ~= nil then
			local name = Locale.ConvertTextKey( belief.ShortDescription );
			return Locale.ConvertTextKey( "TXT_KEY_RELIGION_PANTHEON" ) .. ": " .. name,
				"[COLOR_GREY]" .. Locale.ConvertTextKey( "TXT_KEY_RO_WR_RELIGION" ) .. greyNone,
				"[COLOR_YELLOW]" .. name .. "[ENDCOLOR][NEWLINE]" .. Locale.ConvertTextKey( belief.Description );
		end
	end

	return "[COLOR_GREY]" .. Locale.ConvertTextKey( "TXT_KEY_RELIGION_PANTHEON" ) .. greyNone, "", "";
end

----------------------------------------------
-- Refresh the panel for the active player. Called from frequent events, so the
-- controls are only touched when what would be displayed has actually changed.
function UpdateStreamerPanel()
	local iPlayerID = Game.GetActivePlayer();
	if iPlayerID < 0 then
		return;
	end

	local pPlayer = Players[ iPlayerID ];
	if pPlayer == nil or not g_StreamerEnabled then
		return;
	end

	local policyText, policyToolTip = GetStreamerPolicyText( pPlayer );
	local religion1Text, religion2Text, religionToolTip = GetStreamerReligionText( pPlayer );

	local signature = table.concat( { iPlayerID, policyText, policyToolTip, religion1Text, religion2Text, religionToolTip }, "|" );
	if signature == g_LastSignature then
		return;
	end
	g_LastSignature = signature;

	Controls.StreamerPoliciesText:SetText( policyText );
	Controls.StreamerPoliciesText:SetToolTipString( policyToolTip );
	Controls.StreamerBeliefs1Text:SetText( religion1Text );
	Controls.StreamerBeliefs1Text:SetToolTipString( religionToolTip );
	Controls.StreamerBeliefs2Text:SetText( religion2Text );
	Controls.StreamerBeliefs2Text:SetToolTipString( religionToolTip );
end
Events.SerialEventGameDataDirty.Add( UpdateStreamerPanel );
Events.NewGameTurn.Add( UpdateStreamerPanel );

----------------------------------------------
-- The Streamer Panel checkbox in the map options panel was clicked.
function OnStreamerPanelToggled( bEnabled )
	g_StreamerEnabled = bEnabled;
	Controls.StreamerPanel:SetHide( not bEnabled );
	if bEnabled then
		UpdateStreamerPanel();
	end

	-- Resize overall multiplayer hud elements stack
	Controls.MultiplayerStack:CalculateSize();
	Controls.MultiplayerStack:ReprocessAnchoring();
end
LuaEvents.StreamerPanelToggled.Add( OnStreamerPanelToggled );

-------------------------------------------------------------------------
-- Turn Timer Functions
-------------------------------------------------------------------------
function showEndTurnTimer()
	return Game.IsOption(GameOptionTypes.GAMEOPTION_END_TURN_TIMER_ENABLED);
end

-------------------------------------------------------------------------
-- Turn Timer Speed Button
--
-- The host clicks it to step the turn timer through 1x, 1.5x, 2x, 4x, 8x,
-- 16x and back to 1x. The click goes out as gift unit code -9, which every
-- client applies in CvDllNetMessageHandler::ResponseGiftUnit; the DLL keeps
-- the speed and puts it back to 1x at the start of each turn. Everyone else
-- sees the button disabled. It is plain text in the middle of the timer
-- circle; the "Timer Speed Button" checkbox in the map options panel
-- (UI/MiniMapPanel) hides it through LuaEvents.TimerSpeedButtonToggled,
-- saved as bEnabledTimerSpeedButton in the SnowveData user data.
-------------------------------------------------------------------------
local g_TimerSpeedSignature = nil;
local g_TimerSpeedEnabled = g_StreamerUserData.GetValue( "bEnabledTimerSpeedButton" ) ~= 0;

function GetTimerSpeedText( iPercent )
	if iPercent % 100 == 0 then
		return string.format( "%dx", iPercent / 100 );
	end
	return string.format( "%.1fx", iPercent / 100 );
end

----------------------------------------------
-- Called from frequent events (every timer tick), so the controls are only
-- touched when the speed or who is host has changed.
function UpdateTimerSpeedButton()
	if Controls.TimerSpeedButton:IsHidden() then
		return;
	end

	local iPercent = Game.GetTurnTimerSpeedPercent();
	local bIsHost = Matchmaking.IsHost();
	local signature = tostring( iPercent ) .. "|" .. tostring( bIsHost );
	if signature == g_TimerSpeedSignature then
		return;
	end
	g_TimerSpeedSignature = signature;

	local speedText = GetTimerSpeedText( iPercent );
	Controls.TimerSpeedButton:SetText( speedText );
	Controls.TimerSpeedButton:SetDisabled( not bIsHost );
	if bIsHost then
		Controls.TimerSpeedButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_TURN_TIMER_SPEED_HOST_TT", speedText ) );
	else
		Controls.TimerSpeedButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_TURN_TIMER_SPEED_TT", speedText ) );
	end
end
Events.SerialEventGameDataDirty.Add( UpdateTimerSpeedButton );
Events.NewGameTurn.Add( UpdateTimerSpeedButton );

----------------------------------------------
function OnTimerSpeedClicked()
	if Matchmaking.IsHost() then
		Network.SendGiftUnit( -1, -9 );
	end
end
Controls.TimerSpeedButton:RegisterCallback( Mouse.eLClick, OnTimerSpeedClicked );

----------------------------------------------
-- Shown only with a turn timer and while the map option is on.
function RefreshTimerSpeedButton()
	Controls.TimerSpeedButton:SetHide( not ( g_TimerSpeedEnabled and showEndTurnTimer() ) );
	UpdateTimerSpeedButton();
end

----------------------------------------------
-- The Timer Speed Button checkbox in the map options panel was clicked.
function OnTimerSpeedButtonToggled( bEnabled )
	g_TimerSpeedEnabled = bEnabled;
	RefreshTimerSpeedButton();
end
LuaEvents.TimerSpeedButtonToggled.Add( OnTimerSpeedButtonToggled );


-------------------------------------------------------------------------
-- Event Handlers
-------------------------------------------------------------------------

----------------------------------------------
function OnActivePlayerTurnEnd()
	turnEnded = true;
end
Events.ActivePlayerTurnEnd.Add( OnActivePlayerTurnEnd );

----------------------------------------------
function OnRemotePlayerTurnEnd()
    -- Someone changed their player turn end status.  Update our end turn status because this event could be for us.
    local pPlayer = GetPlayer();
    if( pPlayer == nil or pPlayer:HasReceivedNetTurnComplete() or not pPlayer:IsAlive() or not pPlayer:IsTurnActive() ) then
		turnEnded = true;
	else
		turnEnded = false;
	end
end
Events.RemotePlayerTurnEnd.Add( OnRemotePlayerTurnEnd );

----------------------------------------------
function OnEndTurnTimerUpdate(percentComplete)
	if( turnEnded == true ) then
		Controls.EndTurnTimeMeter_TurnEnded:SetHide( false );
		Controls.EndTurnTimeMeter_TurnEnded:SetPercents( percentComplete, percentComplete );
		Controls.EndTurnTimeMeter:SetHide( true );
		Controls.EndTurnTimerButton:SetToolTipString(TurnTimerWaitingTooltipString);
		Controls.EndTurnTimerMyTurnAnim:SetHide( true );
	else
		Controls.EndTurnTimeMeter_TurnEnded:SetHide( true );
		Controls.EndTurnTimeMeter:SetHide( false );
		Controls.EndTurnTimeMeter:SetPercents( percentComplete, percentComplete );
		Controls.EndTurnTimerButton:SetToolTipString(TurnTimerActiveTooltipString);
		Controls.EndTurnTimerMyTurnAnim:SetHide( false );
	end
	timeLeft = math.ceil(getEndTurnTimerLength() - (getEndTurnTimerLength() * percentComplete));
	if timeLeft < 1 then
		timeLeft = 0;
	end
	
	-- Format the time remaining string based on how much time we have left.
	local secs = timeLeft % 60;
	local mins = timeLeft / 60;
	local hours = timeLeft / 3600;
	local days = timeLeft / 86400;
	local timeString = "unknown time";
	if(days >= 1) then
		-- Days remaining
		hours = hours % 24; -- cap hours
		timeString = string.format("%id %ih", days, hours);
	elseif(hours >= 1) then
		-- hours left
		mins = mins % 60; -- cap mins
		timeString = string.format("%ih %im", hours, mins);
	elseif(mins >= 1) then
		-- mins left
		timeString = string.format("%im %is", mins, secs);
	else
		-- secs left
		timeString = string.format("%is", secs);
	end
	
	Controls.TimerCountDown:SetText(timeString);
	
	-- Resize Turn Time Text Panel
	local timeTextSizeX;
  local timeTextSizeY;
  local padSizeX = 40;
  local padSizeY = 20;
  timeTextSizeX = Controls.TimerCountDown:GetSizeX() + padSizeX;
  timeTextSizeY = Controls.TimerCountDown:GetSizeY() + padSizeY;
  Controls.TurnTimeRoot:SetSizeX(timeTextSizeX);
  Controls.TurnTimeRoot:SetSizeY(timeTextSizeY);
  Controls.TurnTimeGridFrame:SetSizeX(timeTextSizeX);
  Controls.TurnTimeGridFrame:SetSizeY(timeTextSizeY);
  Controls.TurnTimeRoot:ReprocessAnchoring();
  
  -- Resize overall multiplayer hud elements stack because we resized the Turn Time Panel.
  Controls.MultiplayerStack:CalculateSize(); 
  Controls.MultiplayerStack:ReprocessAnchoring();

  UpdateTimerSpeedButton();
end
Events.EndTurnTimerUpdate.Add(OnEndTurnTimerUpdate);

----------------------------------------------
function OnPlayerChangedEvent()
	if not Controls.TurnTimeRoot:IsHidden() then
		OnEndTurnTimerUpdate(0);
	end
	UpdateStreamerPanel();
end
Events.GameplaySetActivePlayer.Add( OnPlayerChangedEvent );

----------------------------------------------
-- Human player's turn (remote or local)
function OnActivePlayerTurnStart()
	-- Show the turn timer if needed
	turnEnded = false;

	-- Play "It's Your Turn" Sound in multiplayer games.
	if(PreGame.IsMultiplayerGame()) then
		Events.AudioPlay2DSound("AS2D_EVENT_ACTIVE_PLAYER_TURN_START");
	end

	UpdateStreamerPanel();
end
Events.ActivePlayerTurnStart.Add( OnActivePlayerTurnStart );

----------------------------------------------
function ShowHide( isHide )
	Controls.TurnTimeRoot:SetHide(not showEndTurnTimer());
	RefreshTimerSpeedButton();
	-- The stack was sized at load with the turn timer still visible; without a turn timer that left
	-- its 40px box + 5px padding as a gap under the Streamer Panel. Re-size so the panel sits flush
	-- with the bottom of the screen.
	Controls.MultiplayerStack:CalculateSize();
	Controls.MultiplayerStack:ReprocessAnchoring();
	if not isHide then
		UpdateStreamerPanel();
	end
end
ContextPtr:SetShowHideHandler( ShowHide );


-------------------------------------------------------------------------
-- Callbacks
-------------------------------------------------------------------------
function OnEndTurnTimerClicked()
	UI.interruptTurnTimer();
end
Controls.EndTurnTimerButton:RegisterCallback( Mouse.eLClick, OnEndTurnTimerClicked );


-------------------------------------------------------------------------
-- Initial Execution
-------------------------------------------------------------------------
OnStreamerPanelToggled( g_StreamerEnabled );
