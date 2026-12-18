------------------------------------------------- 
-- Staging Room Screen
-------------------------------------------------
include( "IconSupport" );
include( "SupportFunctions"  );
include( "InstanceManager" );
include( "UniqueBonuses" );
include( "MPGameOptions" );
include( "TurnStatusBehavior" ); -- for turn status button behavior
include( "SkirmCivTiers" ); -- tier lists of the drafter
include( "SkirmDraftPicks" ); -- civ choice limited to the drafted civs
include( "SkirmCivSpikes" ); -- era spikes the drafter balances between the teams
include( "SkirmPatchCheck" ); -- lobby patch check, see the file header
include( "SkirmScienceCost" ); -- Tech cost free cities box, see the file header
include( "SkirmReadyGuard" ); -- Ready only with every slot filled, connected and pinged, see the file header

-------------------------------------------------
-- Globals
-------------------------------------------------
local m_SlotInstances = {};
local g_ChatInstances = {};
-- The staging room is itself a popup, and the Civilopedia is queued with a higher priority, so the popup queue
-- hides the staging room while the Civilopedia is open and shows it again when it closes. It is still the same
-- lobby: ShowHideHandler keeps the chat and skips the new-lobby resets then.
local g_bPediaOpen = false;

local g_AdvancedOptionIM = InstanceManager:new( "GameOption", "Text", Controls.AdvancedOptions );
local g_AdvancedOptionsList = {};

local m_HostID;
local m_bIsHost;

local m_PlayerNames = {};
local m_bLaunchReady = false;
local m_bTeamsValid = false;
local m_SlotPlayerIDs = {};

local m_bEditOptions = false;

local g_fCountdownTimer = -1;  --Start game countdown timer.  Set to -1 when not in use.
local CIV_PULLDOWN_SEARCH_VOID = -2;
local CIV_PEDIA_BUTTON_TOOLTIP = "Open in the Civilopedia";

-- CURSORSTART
local MALROS_TIER_DRAFT_SEED_OPTION = "MALROS_TIER_DRAFT_SEED";
local MALROS_GAME_RANK_OPTION = "MALROS_GAME_RANK";
-- The host stores the draft itself in game options: per pair the tier and the civs, and how many civs
-- each player gets (2 or 3). The engine compares only as many characters as the stored option name
-- has, so a stored "X_1" also answers "X_10"; none of these names starts with another one.
local DRAFT_CIVS_OPTION = "SKIRMDRAFT_CIVS";
local DRAFT_MAX_PAIRS = 12; -- GetMalrosTierDraftPairCount allows at most 12 pairs
local DRAFT_MAX_CIVS_PER_PLAYER = 3;

local function GetMalrosTierDraftPairCount()
	if PreGame.IsRandomWorldSize() then
		return 4; -- Fallback for random map size
	end
	
	local mapSize = PreGame.GetWorldSize();
	if mapSize == nil or mapSize < 0 then
		return 4; -- Fallback default
	end
	local count = mapSize + 1;
	if count < 1 then count = 1 end
	if count > 12 then count = 12 end
	return count;
end

local MALROS_GAME_RANK_ROLL_SALT = 524287;
local MALROS_TIER_DISTANCE_LIMIT = 1;
local g_LastDisplayedTierDraftKey = nil;
local g_TierDraftPairIM = nil;
local g_HostLobbyDraftInitialized = false;
local g_LobbyTierPulldownInitialized = false;
local g_LobbyTierPulldownSyncing = false;
local MALROS_GAME_RANK_RANDOM_VALUE = 0;
local g_TierDraftTierOrder = { "S", "A", "B", "C", "D", "F" };
local g_GameRankTierOrder = { "S", "A", "B", "C", "D", "F" };
local g_TierDraftTierIndex = {};
for tierIndex, tierKey in ipairs( g_TierDraftTierOrder ) do
	g_TierDraftTierIndex[ tierKey ] = tierIndex;
end
-- CURSOREND

-- slot type pulldown options for the local player
local g_localSlotTypeOptions = { "TXT_KEY_SLOTTYPE_OPEN", 
																	"TXT_KEY_SLOTTYPE_OBSERVER" }

-- slot type pulldown options for non-local players
local g_slotTypeOptions = { "TXT_KEY_SLOTTYPE_OPEN", 
														"TXT_KEY_SLOTTYPE_HUMANREQ", 
														"TXT_KEY_SLOTTYPE_AI",
														"TXT_KEY_SLOTTYPE_OBSERVER",
														"TXT_KEY_SLOTTYPE_CLOSED" }
														
-- Associates an int value with our slotTypes so that we can index them in different pulldowns  											
local g_slotTypeData = {};
g_slotTypeData["TXT_KEY_SLOTTYPE_OPEN"]			= { tooltip = "TXT_KEY_SLOTTYPE_OPEN_TT",			index=0 };
g_slotTypeData["TXT_KEY_SLOTTYPE_HUMANREQ"]	= { tooltip = "TXT_KEY_SLOTTYPE_HUMANREQ_TT", index=1 };
g_slotTypeData["TXT_KEY_PLAYER_TYPE_HUMAN"]	= { tooltip = "TXT_KEY_SLOTTYPE_HUMAN_TT",		index=2 };
g_slotTypeData["TXT_KEY_SLOTTYPE_AI"]				= { tooltip = "TXT_KEY_SLOTTYPE_AI_TT",				index=3 };
g_slotTypeData["TXT_KEY_SLOTTYPE_OBSERVER"]	= { tooltip = "TXT_KEY_SLOTTYPE_OBSERVER_TT", index=4 };
g_slotTypeData["TXT_KEY_SLOTTYPE_CLOSED"]		= { tooltip = "TXT_KEY_SLOTTYPE_CLOSED_TT",		index=5 };		

local hoursStr = Locale.ConvertTextKey( "TXT_KEY_HOURS" );
local secondsStr = Locale.ConvertTextKey( "TXT_KEY_SECONDS" );	
local PlayerConnectedStr = Locale.ConvertTextKey( "TXT_KEY_MP_PLAYER_CONNECTED" );
local PlayerConnectingStr = Locale.ConvertTextKey( "TXT_KEY_MP_PLAYER_CONNECTING" );
local PlayerNotConnectedStr = Locale.ConvertTextKey( "TXT_KEY_MP_PLAYER_NOTCONNECTED" );							
														
-------------------------------------------------
-- Determine if the screen is for the dedicated server ingame screen										
-------------------------------------------------
function IsInGameScreen()
	if(	PreGame.GameStarted() 
			and Matchmaking.IsHost() 
			and PreGame.GetSlotStatus(Matchmaking.GetLocalID()) == SlotStatus.SS_OBSERVER ) then
			return true;
	end
	
	return false;
end

-- CURSORSTART
-------------------------------------------------
-- Skirmish staging room: list slots by player #, not local-on-top.
-------------------------------------------------
function ShouldUseFixedLocalSlot()
	return PreGame.IsHotSeatGame();
end

-- Slots 1, 3, 5... start in Team 1, slots 2, 4, 6... in Team 2, so the drafter pairs (1 & 2, 3 & 4...)
-- play against each other. A player or AI gets this team when they take the slot; a team picked by
-- hand afterwards (Team 3, 4...) stays.
function GetDefaultSkirmishTeam( playerID )
	return playerID % 2;
end

-- Returns true when the team changed; the caller broadcasts it.
function SetDefaultSkirmishTeam( playerID )
	if( PreGame.GameStarted() or PreGame.GetLoadFileName() ~= "" ) then
		return false;
	end

	if( PreGame.GetTeam( playerID ) == GetDefaultSkirmishTeam( playerID ) ) then
		return false;
	end

	PreGame.SetTeam( playerID, GetDefaultSkirmishTeam( playerID ) );
	return true;
end

-- Each player sets their own team when they take a slot (join or swap), so no host update can
-- overwrite it. Reset when the lobby opens or is left.
local g_iLocalDefaultTeamSlot = nil;

function ApplyLocalDefaultTeam()
	local playerID = Matchmaking.GetLocalID();
	if( playerID == g_iLocalDefaultTeamSlot or PreGame.GetSlotStatus( playerID ) ~= SlotStatus.SS_TAKEN ) then
		return;
	end

	g_iLocalDefaultTeamSlot = playerID;
	if( SetDefaultSkirmishTeam( playerID ) ) then
		Network.BroadcastPlayerInfo();
	end
end

function ShouldShowPlayerSlotInList( playerID )
	local maxMapPlayers = GetMaxPlayersForCurrentMap();

	if( playerID < maxMapPlayers ) then
		return true;
	end

	-- Engine fills slots beyond map capacity as empty observers; hide unless occupied.
	local slotStatus = PreGame.GetSlotStatus( playerID );
	if( slotStatus == SlotStatus.SS_OBSERVER and not Network.IsPlayerConnected( playerID ) ) then
		return false;
	end

	if( slotStatus == SlotStatus.SS_CLOSED and not m_bIsHost ) then
		return false;
	end

	return true;
end

function FindSlotInstanceForPlayerID( iPlayerID )
	for iSlot, slotInstance in pairs( m_SlotInstances ) do
		if( slotInstance.playerID == iPlayerID and not slotInstance.Root:IsHidden() ) then
			return slotInstance;
		end
	end

	return nil;
end

function GetLocalSlotCompensation()
	if( ShouldUseFixedLocalSlot() ) then
		return 113;
	end

	return 0;
end

local LISTING_PANEL_OFFSET_X = 18;
local LISTING_PANEL_OFFSET_Y_WITH_HOST = 185;
local LISTING_PANEL_OFFSET_Y_NO_HOST = 76;
local LISTING_PANEL_ABOVE_CHAT_GAP = 20;
local TIER_DRAFT_PANEL_WIDTH = 300;
local TIER_DRAFT_PANEL_GAP = 52;
local LOBBY_TIER_PANEL_HEIGHT = 124;
local LOBBY_TIER_PANEL_GAP = -52;
local CHAT_BOX_BOTTOM_OFFSET = 110;
local CHAT_BOX_HEIGHT = 164;

function GetListingPanelOffsetY()
	if( ShouldUseFixedLocalSlot() ) then
		return LISTING_PANEL_OFFSET_Y_WITH_HOST;
	end

	return LISTING_PANEL_OFFSET_Y_NO_HOST;
end

function GetListingPanelBottomY( mainGridHeight )
	if( Controls.ChatBox:IsHidden() ) then
		return mainGridHeight - 80;
	end

	local chatTop = mainGridHeight - CHAT_BOX_BOTTOM_OFFSET - CHAT_BOX_HEIGHT;
	return chatTop - LISTING_PANEL_ABOVE_CHAT_GAP;
end

function SyncPullDownButtonFromLabel( pullDown, label )
	if( pullDown ~= nil and label ~= nil and not pullDown:IsHidden() ) then
		local button = pullDown:GetButton();
		if( button ~= nil ) then
			button:SetText( label:GetText() );
		end
	end
end

function ApplyStagingRoomListLayout()
	if( Controls.ListingScrollPanel == nil or Controls.MainGrid == nil ) then
		return;
	end

	local listTop = GetListingPanelOffsetY();
	local _, mainGridHeight = Controls.MainGrid:GetSizeVal();

	-- MainGrid may not have a valid height until after the first SetSizeY in AdjustScreenSize.
	if( mainGridHeight == nil or mainGridHeight < ( listTop + 140 ) ) then
		local _, screenY = UIManager:GetScreenSizeVal();
		local topCompensation = 52 + ( ( screenY - 768 ) * 0.3 );
		mainGridHeight = screenY - topCompensation;
	end

	local listBottom = GetListingPanelBottomY( mainGridHeight );
	local panelHeight = listBottom - listTop;

	if( panelHeight < 120 ) then
		panelHeight = 120;
	end

	Controls.ListingScrollPanel:SetOffsetVal( LISTING_PANEL_OFFSET_X, listTop );
	Controls.ListingScrollPanel:SetSizeY( panelHeight );
	Controls.ListingScrollPanel:CalculateInternalSize();
end
-- CURSOREND

-------------------------------------------------
-- retrieve player names
-------------------------------------------------
function BuildPlayerNames()
    local playerList = Matchmaking.GetPlayerList();
    
    if( playerList ~= nil ) then
        m_PlayerNames = {};
        
        for i = 1, #playerList do
            m_PlayerNames[ playerList[i].playerID ] = playerList[i].playerName;
        end
    end
end


-------------------------------------------------
-------------------------------------------------
function OnEditHost()
    UIManager:PushModal( Controls.SetCivNames );
	LuaEvents.SetCivNameEditSlot(0);
end
Controls.LocalEditButton:RegisterCallback( Mouse.eLClick, OnEditHost );

-------------------------------------------------
-------------------------------------------------
function ShowHideExitButton()
	local bShow = IsInGameScreen();
	Controls.ExitButton:SetHide( not bShow );
end

-------------------------------------------------
-------------------------------------------------
function OnExitGame()
	Events.UserRequestClose();
end
Controls.ExitButton:RegisterCallback( Mouse.eLClick, OnExitGame );

-------------------------------------------------
-------------------------------------------------
function ShowHideBackButton()
	local bShow = not IsInGameScreen();
	Controls.BackButton:SetHide( not bShow );
end

-------------------------------------------------
-------------------------------------------------
function ShowHideInviteButton()
	local bShow = PreGame.IsInternetGame() and not Network.IsDedicatedServer();
	Controls.InviteButton:SetHide( not bShow );
end
-------------------------------------------------
-------------------------------------------------
function OnInviteButton()
    Steam.ActivateInviteOverlay();
end
Controls.InviteButton:RegisterCallback( Mouse.eLClick, OnInviteButton );

-------------------------------------------------
-------------------------------------------------
function ShowHideSaveButton()
	local bDisable = g_fCountdownTimer ~= -1; -- Disable the save game button while the countdown is active.
	local bShow = Matchmaking.IsHost();
	Controls.SaveButton:SetHide(not bShow);
  if( bDisable ) then
		Controls.SaveButton:SetDisabled( true );
		Controls.SaveButton:SetAlpha( 0.5 );
	else
		Controls.SaveButton:SetDisabled( false );
		Controls.SaveButton:SetAlpha( 1.0 );
  end
  
  -- Only show the game configuration tooltip if we'd be saving the game configuration vs. an actual game save.
  if(PreGame.GameStarted()) then 
		Controls.SaveButton:LocalizeAndSetToolTip( "" );
  else
		Controls.SaveButton:LocalizeAndSetToolTip( "TXT_KEY_SAVE_GAME_CONFIGURATION_TT" );
	end
end
-------------------------------------------------
-------------------------------------------------
function OnSaveButton()
    UIManager:QueuePopup( Controls.SaveMenu, PopupPriority.SaveMenu );
end
Controls.SaveButton:RegisterCallback( Mouse.eLClick, OnSaveButton );

-------------------------------------------------
-------------------------------------------------
function ShowHideStrategicViewButton()
	local bShow = IsInGameScreen();
	Controls.StrategicViewButton:SetHide( not bShow );
end
-------------------------------------------------
-------------------------------------------------      
function OnStrategicView()
	local bIsObserver = PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER;
	if (bIsObserver) then
		-- Observer gets to toggle the world view completely off.
		local eViewType = GetGameViewRenderType();
		if (eViewType == GameViewTypes.GAMEVIEW_NONE) then
			SetGameViewRenderType(GameViewTypes.GAMEVIEW_STANDARD);			
		else
			if (eViewType == GameViewTypes.GAMEVIEW_STANDARD) then
				SetGameViewRenderType(GameViewTypes.GAMEVIEW_STRATEGIC);
			else
				SetGameViewRenderType(GameViewTypes.GAMEVIEW_NONE);
			end
		end
	else
		ToggleStrategicView();
	end		
end
Controls.StrategicViewButton:RegisterCallback( Mouse.eLClick, OnStrategicView );

-------------------------------------------------
-------------------------------------------------
function OnCancel()
	Controls.RemoveButton:SetHide(true);

	PreGame.SetLeaderName( Matchmaking.GetLocalID(), "" );
	PreGame.SetCivilizationDescription( Matchmaking.GetLocalID(), "" );
	PreGame.SetCivilizationShortDescription( Matchmaking.GetLocalID(), "" );
	PreGame.SetCivilizationAdjective( Matchmaking.GetLocalID(), "" );
	
	local civIndex = PreGame.GetCivilization( Matchmaking.GetLocalID() );
    if( civIndex ~= -1 ) then
        civ = GameInfo.Civilizations[ civIndex ];

        -- Use the Civilization_Leaders table to cross reference from this civ to the Leaders table
        local leader = GameInfo.Leaders[GameInfo.Civilization_Leaders( "CivilizationType = '" .. civ.Type .. "'" )().LeaderheadType];
		local leaderDescription = leader.Description;
		
		PlayerLeader = Locale.ConvertTextKey( leaderDescription );
		PlayerCiv = Locale.ConvertTextKey( civ.ShortDescription );
		Controls.Title:SetText( Locale.ConvertTextKey( "TXT_KEY_RANDOM_LEADER_CIV", Locale.ConvertTextKey( leaderDescription ), Locale.ConvertTextKey( civ.ShortDescription ) ) );
	else
		PlayerLeader = Locale.ConvertTextKey( "TXT_KEY_RANDOM_LEADER" );
        PlayerCiv = Locale.ConvertTextKey( "TXT_KEY_RANDOM_CIV" );
        Controls.Title:SetText( Locale.ConvertTextKey( "TXT_KEY_RANDOM_LEADER_CIV", PlayerLeader, PlayerCiv ) );

	end
end
Controls.RemoveButton:RegisterCallback( Mouse.eLClick, OnCancel );


-------------------------------------------------
-- Context OnUpdate
-------------------------------------------------
function OnUpdate( fDTime )
	-- Runs while the screen is shown (set in ShowHideHandler), for the patch check;
	-- the countdown part only while it is ticking down.
	SkirmPatch_Update();
	SkirmReady_Update( fDTime );	-- ready up once everyone is connected, if Ready was clicked (SkirmReadyGuard.lua)
	if( g_fCountdownTimer == -1 ) then
		return;
	end
	g_fCountdownTimer = g_fCountdownTimer - fDTime;
	if( not Network.IsEveryoneConnected() ) then
		-- not all players are connected anymore.  This is probably due to a player join in progress.
		StopCountdown();
	elseif( g_fCountdownTimer <= 0 ) then
			-- Timer elapsed, launch the game if we're the host.
	    if(m_bIsHost) then
				LaunchGame();
			end
			
			StopCountdown();
	else
		local intTime = math.floor(g_fCountdownTimer);
		local countdownString = Locale.ConvertTextKey("TXT_KEY_GAMESTART_COUNTDOWN_FORMAT", intTime );
		Controls.CountdownButton:SetHide(false);
		Controls.CountdownButton:SetText( countdownString );
	end
end

-------------------------------------------------
-- Start Game Launch Countdown
-------------------------------------------------
function StartCountdown()
	g_fCountdownTimer = 10;
end

-------------------------------------------------
-- Stop Game Launch Countdown
-------------------------------------------------
function StopCountdown()
	Controls.CountdownButton:SetHide(true);
	g_fCountdownTimer = -1;
end


-------------------------------------------------
-- Launch Game
-------------------------------------------------
function LaunchGame()

	if (PreGame.IsHotSeatGame()) then
		-- In case they changed the DLC.  This won't do anything if it is already setup properly.
		local prevCursor = UIManager:SetUICursor( 1 );
		Modding.ActivateAllowedDLC();
		UIManager:SetUICursor( prevCursor );
	end
	Matchmaking.LaunchMultiplayerGame();

end
Controls.LaunchButton:RegisterCallback( Mouse.eLClick, LaunchGame );

-------------------------------------------------
-- Event Handler:  Hot Join Events
-------------------------------------------------
function OnHotJoinStarted()
	-- Display hot joining popup if we're a hot joiner.
	if(Network.IsPlayerHotJoining(Matchmaking.GetLocalID())) then
		Controls.HotJoinPopup:SetHide(false);
	end
end
Events.MultiplayerHotJoinStarted.Add(OnHotJoinStarted);

function OnHotJoinCompleted()
	-- Remove hot join popup on completion.
	Controls.HotJoinPopup:SetHide(true);
	
	-- The hot joiner's network connection status needs to be updated.
	RefreshPlayerList();
end
Events.MultiplayerHotJoinCompleted.Add(OnHotJoinCompleted);

-------------------------------------------------
-- Event Handler: MultiplayerGameLaunched
-------------------------------------------------
function OnGameLaunched()

	g_bPediaOpen = false;
	UIManager:DequeuePopup( ContextPtr );

end
Events.MultiplayerGameLaunched.Add( OnGameLaunched );


-------------------------------------------------
-------------------------------------------------
function GetPlayerIDBySelectionIndex(selectionIndex)
	-- CURSORSTART
	if( m_SlotPlayerIDs[selectionIndex] ~= nil ) then
		return m_SlotPlayerIDs[selectionIndex];
	end
	-- CURSOREND

	if(selectionIndex == 0) then
		return Matchmaking.GetLocalID();
	end

	return m_SlotInstances[selectionIndex].playerID;
end


-------------------------------------------------
-------------------------------------------------
function CivSelected( selectionIndex, civID )
	if( civID == CIV_PULLDOWN_SEARCH_VOID ) then
		return;
	end

	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	if( playerID >= 0 and SkirmDraft.IsAllowed( playerID, civID ) ) then
		PreGame.SetCivilization( playerID, civID );
		Network.BroadcastPlayerInfo();
		UpdateDisplay();
	end
end


-------------------------------------------------
-------------------------------------------------
function InviteSelected( selectionIndex, playerChoiceID )

	local slotInstance = m_SlotInstances[ selectionIndex ];

	if slotInstance then

		if ( playerChoiceID == -1 ) then -- AI

    		slotInstance.InvitePulldown:GetButton():LocalizeAndSetText( "TXT_KEY_AI_NICKNAME" );

		else -- TODO: Send Invite and Lock Slot

			slotInstance.InvitePulldown:GetButton():SetText( Locale.ConvertTextKey("TXT_KEY_WAITING_FOR_INVITE_RESPONSE", "TEMP" ) );
--			slotInstance.InvitePulldown:GetButton():SetText( "Waiting for Player..." );

		end

	end
end


-------------------------------------------------
-------------------------------------------------
function OnKickPlayer( selectionIndex )
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	UIManager:PushModal(Controls.ConfirmKick, true);	
	local playerName = m_SlotInstances[selectionIndex].PlayerNameLabel:GetText();
	LuaEvents.SetKickPlayer(playerID, playerName);
end

-------------------------------------------------
-------------------------------------------------
function OnEditPlayer( selectionIndex )
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	UIManager:PushModal(Controls.SetCivNames);
	LuaEvents.SetCivNameEditSlot(playerID);
	UpdateDisplay();
end

-------------------------------------------------
-------------------------------------------------
function OnSwapPlayer( selectionIndex )
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	Network.SetPlayerDesiredSlot(playerID);
end

-------------------------------------------------
-------------------------------------------------
function OnReadyCheck( bChecked )
	-- Draft picks (SkirmDraftPicks.lua): ready only with a drafted civ or the mirror.
	if( bChecked and not SkirmDraft.IsPickValid( Matchmaking.GetLocalID() ) ) then
		bChecked = false;
		AddLobbyNote( SkirmDraft.GetNotReadyText( Matchmaking.GetLocalID(), false ) );
	end
	-- Ready stays off until every slot is filled, connected and pinged (joining a started game: until there is a
	-- ping to every player in it); a click before that waits for it and readies up then (SkirmReadyGuard.lua)
	if( bChecked and not SkirmReady_CanReady() ) then
		return;
	end
	if( not bChecked ) then
		SkirmReady_CancelWait();
	end
	PreGame.SetReady( Matchmaking.GetLocalID(), bChecked );
	Network.BroadcastPlayerInfo();
	UpdateDisplay();
	CheckGameAutoStart();	
	ShowHideSaveButton();	
end
Controls.LocalReadyCheck:RegisterCheckHandler( OnReadyCheck );

-- CURSORSTART
function OnSlotReadyCheck( bChecked, selectionIndex )
	local playerID = GetPlayerIDBySelectionIndex( selectionIndex );
	if( playerID == Matchmaking.GetLocalID() ) then
		OnReadyCheck( bChecked );
	end
end
-- CURSOREND


-------------------------------------------------
-------------------------------------------------
function OnSelectTeam( selectionIndex, playerChoiceID )
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	PreGame.SetTeam(playerID, playerChoiceID);
	local slotInstance = m_SlotInstances[selectionIndex];
	local teamID = playerChoiceID + 1; -- Real programmers count from zero.
	if( slotInstance ~= nil ) then
		slotInstance.TeamLabel:LocalizeAndSetText( "TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", teamID );
	else
		Controls.TeamLabel:LocalizeAndSetText( "TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", teamID );
	end
	Network.BroadcastPlayerInfo();
	
	DoCheckTeams();
	UpdateDisplay(); -- the drafter pairs and draft picks follow the teams (SkirmDraftPicks.lua)
end


--------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------
function DoCheckTeams()

    m_bTeamsValid = false;
    local teamTest = -1;
    
    -- Find the team of the first valid player.  We can't simply use the host's team because they could be an observer.
    for i = 0, GameDefines.MAX_MAJOR_CIVS do
			if( PreGame.GetSlotStatus( i ) == SlotStatus.SS_COMPUTER or PreGame.GetSlotStatus( i ) == SlotStatus.SS_TAKEN ) then
				teamTest = PreGame.GetTeam( i );
        break;
    	end
    end
    
    for i = 0, GameDefines.MAX_MAJOR_CIVS do
        if( PreGame.GetSlotStatus( i ) == SlotStatus.SS_COMPUTER or PreGame.GetSlotStatus( i ) == SlotStatus.SS_TAKEN ) then
        	if( PreGame.GetTeam( i ) ~= teamTest ) then
        	    m_bTeamsValid = true;
        	    break;
        	end
    	end
    end
    
end


-------------------------------------------------
-------------------------------------------------
function OnHandicapTeam( selectionIndex, handicap )
	local listingEntry = m_SlotInstances[selectionIndex];

	if(listingEntry ~= nil) then
		listingEntry.HandicapLabel:LocalizeAndSetText( GameInfo.HandicapInfos[handicap].Description );
	else
		Controls.HandicapLabel:LocalizeAndSetText( GameInfo.HandicapInfos[handicap].Description );
	end
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	PreGame.SetHandicap(playerID, handicap);
	Network.BroadcastPlayerInfo();
end

-------------------------------------------------
-------------------------------------------------
function OnPlayerName( selectionIndex, id )
	local playerID = GetPlayerIDBySelectionIndex(selectionIndex);
	if (id == 0) then 
		PreGame.SetSlotStatus( playerID, SlotStatus.SS_COMPUTER );
		PreGame.SetHandicap( playerID, 1 );
		PreGame.SetNickName( playerID, "" );
	else
		PreGame.SetSlotStatus( playerID, SlotStatus.SS_TAKEN );
		if (PreGame.GetNickName(playerID) == "") then
			PreGame.SetNickName( playerID, Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1 ) );
		end
	end
	Network.BroadcastPlayerInfo();

end

-------------------------------------------------
-------------------------------------------------
function SetSlotToHuman(playerID)
	-- Sets the given playerID slot to be human. Assumes that slot hasn't already been done so.
	PreGame.SetSlotStatus( playerID, SlotStatus.SS_TAKEN );
	PreGame.SetHandicap( playerID, 3 );
	if (PreGame.GetNickName(playerID) == "") then
		PreGame.SetNickName( playerID, Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1 ) );
	end
end

function OnSlotType( playerID, id )
	-- NOTE: Slot type pulldowns store the slot's playerID rather than the selection Index in their voids.
	--print("OnSlotType ID:" .. id);
	--print("	Player ID:" .. playerID);
	local resetReadyStatus = false; -- In most cases, changing a slottype resets the player's ready status.

	if(id == g_slotTypeData["TXT_KEY_SLOTTYPE_OPEN"].index) then
		-- TXT_KEY_SLOTTYPE_OPEN - Open human player slot.
		if(not Network.IsPlayerConnected(playerID)) then
			-- Can't open a slot occupied by a human.
			PreGame.SetSlotStatus( playerID, SlotStatus.SS_OPEN );
			PreGame.SetSlotClaim( playerID, SlotClaim.SLOTCLAIM_ASSIGNED );		
			resetReadyStatus = true;
		end
	elseif(id == g_slotTypeData["TXT_KEY_PLAYER_TYPE_HUMAN"].index) then
		-- TXT_KEY_PLAYER_TYPE_HUMAN
		if(PreGame.GetSlotStatus( playerID ) ~= SlotStatus.SS_TAKEN) then
			SetSlotToHuman(playerID);
			resetReadyStatus = true;
		end
	elseif(id == g_slotTypeData["TXT_KEY_SLOTTYPE_HUMANREQ"].index) then
		-- TXT_KEY_SLOTTYPE_HUMANREQ 
		if(not Network.IsPlayerConnected(playerID)) then
			-- Don't open the slot if someone is already occupying it.
			PreGame.SetSlotStatus( playerID, SlotStatus.SS_OPEN );	
			resetReadyStatus = true;
		elseif(Network.IsPlayerConnected(playerID) and PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OBSERVER) then
			-- Setting human required on an human occupied observer slot switches them to normal player mode.
			SetSlotToHuman(playerID);
			resetReadyStatus = true;
		end
		PreGame.SetSlotClaim( playerID, SlotClaim.SLOTCLAIM_RESERVED );
	elseif(id == g_slotTypeData["TXT_KEY_SLOTTYPE_AI"].index) then
		-- TXT_KEY_SLOTTYPE_AI
		local bCanEnableAISlots = PreGame.GetMultiplayerAIEnabled();
		if(bCanEnableAISlots and not Network.IsPlayerConnected(playerID)) then
			-- only switch to AI if AI are enabled in multiplayer.
			PreGame.SetSlotStatus( playerID, SlotStatus.SS_COMPUTER );
    	PreGame.SetHandicap( playerID, 1 );
    	resetReadyStatus = true;
			if ( PreGame.IsHotSeatGame() ) then
				-- Reset so the player can force a rebuild
				PreGame.SetNickName( playerID, "" );
				PreGame.SetLeaderName( playerID, "" );
				PreGame.SetCivilizationDescription( playerID, "" );
				PreGame.SetCivilizationShortDescription( playerID, "" );
				PreGame.SetCivilizationAdjective( playerID, "" );
			end
		end
	elseif(id == g_slotTypeData["TXT_KEY_SLOTTYPE_OBSERVER"].index) then
		-- TXT_KEY_SLOTTYPE_OBSERVER
		PreGame.SetSlotStatus( playerID, SlotStatus.SS_OBSERVER );
		resetReadyStatus = true;
	elseif(id == g_slotTypeData["TXT_KEY_SLOTTYPE_CLOSED"].index) then
		-- TXT_KEY_SLOTTYPE_CLOSED
		if(not Network.IsPlayerConnected(playerID)) then
			PreGame.SetSlotStatus( playerID, SlotStatus.SS_CLOSED );
			PreGame.SetSlotClaim( playerID, SlotClaim.SLOTCLAIM_ASSIGNED );
			resetReadyStatus = true;
		end
	end
	
	if(resetReadyStatus) then
		PreGame.SetReady(playerID, false);
	end	

	-- CURSORSTART
	-- A player or AI who takes the slot starts in its default team.
	local newSlotStatus = PreGame.GetSlotStatus( playerID );
	if( resetReadyStatus and ( newSlotStatus == SlotStatus.SS_TAKEN or newSlotStatus == SlotStatus.SS_COMPUTER ) ) then
		SetDefaultSkirmishTeam( playerID );
	end
	-- CURSOREND

	UpdateDisplay();
	Network.BroadcastPlayerInfo();
end


-------------------------------------------------
-- Refresh Player List
-------------------------------------------------
function RefreshPlayerList()
    m_HostID  = Matchmaking.GetHostID();
    m_bIsHost = Matchmaking.IsHost();
	m_bLaunchReady = true;
	
	-- Get the Current Player List
	local playerTable = Matchmaking.GetPlayerList();
	m_SlotPlayerIDs = {};

	-- CURSORSTART
	ApplyLocalDefaultTeam();

	if( playerTable ) then
		table.sort( playerTable, function( a, b )
			return a.playerID < b.playerID;
		end );
	end

	local bUseFixedLocalSlot = ShouldUseFixedLocalSlot();
	Controls.Host:SetHide( m_bEditOptions or not bUseFixedLocalSlot );
	Controls.LocalReadyCheck:SetHide( m_bEditOptions or not bUseFixedLocalSlot );
	-- CURSOREND
	
	for i = 1, #m_SlotInstances do
		m_SlotInstances[i].Root:SetHide( true );
		if( m_SlotInstances[i].ReadyCheck ~= nil ) then
			m_SlotInstances[i].ReadyCheck:SetHide( true );
		end
	end

	-- Display Each Player (slot row index == player #)
	local shownPlayerIDs = {};

	local function ShowPlayerSlot( playerInfo )
		local playerID = playerInfo.playerID;

		if( not ShouldShowPlayerSlotInList( playerID ) ) then
			return;
		end

		local displayIndex = playerID + 1;

		if( displayIndex <= #m_SlotInstances ) then
			m_SlotInstances[ displayIndex ].playerID = playerID;
			m_SlotPlayerIDs[ displayIndex ] = playerID;
			shownPlayerIDs[ playerID ] = true;

			if( bUseFixedLocalSlot and playerID == Matchmaking.GetLocalID() ) then
				UpdateLocalPlayer( playerInfo );
			else
				UpdatePlayer( m_SlotInstances[ displayIndex ], playerInfo );
			end
		end
	end

	if( playerTable ) then
		for i, playerInfo in ipairs( playerTable ) do
			ShowPlayerSlot( playerInfo );
		end
	end

	-- CURSORSTART
	-- Host must see every map slot to set AI / open / closed before anyone else joins.
	if( m_bIsHost and not bUseFixedLocalSlot and not PreGame.GameStarted() ) then
		local maxMapPlayers = GetMaxPlayersForCurrentMap();
		for playerID = 0, maxMapPlayers - 1 do
			if( shownPlayerIDs[ playerID ] == nil ) then
				ShowPlayerSlot( { playerID = playerID, playerName = nil } );
			end
		end
	end
	-- CURSOREND

	Controls.SlotStack:CalculateSize();
	Controls.SlotStack:ReprocessAnchoring();
	ApplyStagingRoomListLayout();
	ApplyTierDraftPanelLayout();
end


-------------------------------------------------
-------------------------------------------------
function UpdatePlayer( slotInstance, playerInfo )

	local bIsPitboss = PreGame.GetGameOption("GAMEOPTION_PITBOSS");
	
	-- Player Listing Entry
	if(slotInstance ~= nil) then
		local playerID   = playerInfo.playerID;

		-- CURSORSTART
		if( not ShouldShowPlayerSlotInList( playerID ) ) then
			slotInstance.Root:SetHide( true );
			return;
		end
		-- CURSOREND

		slotInstance.Root:SetHide( false );

		local playerName = playerInfo.playerName or Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", playerID + 1);

		--------------------------------------------------------------
		-- Handle Civ Info
		
        --slotInstance.Portrait
        
		local civIndex = PreGame.GetCivilization( playerID );
		local activeCivSlot = (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_COMPUTER 
													or PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN);
		if( civIndex ~= -1 and activeCivSlot ) then
			civ = GameInfo.Civilizations[ civIndex ];

			-- Use the Civilization_Leaders table to cross reference from this civ to the Leaders table
			local leader = GameInfo.Leaders[GameInfo.Civilization_Leaders( "CivilizationType = '" .. civ.Type .. "'" )().LeaderheadType];
			local leaderDescription = leader.Description;
			
			slotInstance.CivLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_LEADER_CIV", Locale.ConvertTextKey( leaderDescription ), Locale.ConvertTextKey( civ.ShortDescription ) );
			slotInstance.CivLabel:LocalizeAndSetToolTip( "" );
        
			IconHookup( leader.PortraitIndex, 64, leader.IconAtlas, slotInstance.Portrait );
			SimpleCivIconHookup( playerID, 64, slotInstance.Icon);
		else   
			if ( not activeCivSlot or PreGame.IsCivilizationKeyAvailable( playerID ) ) then
				--------------------------------------------------------------
				-- Random Civ             
				slotInstance.CivLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_LEADER" );
				slotInstance.CivLabel:LocalizeAndSetToolTip( "" );

				IconHookup( 22, 64, "LEADER_ATLAS", slotInstance.Portrait );
				SimpleCivIconHookup(-1, 64, slotInstance.Icon);
			else
				--------------------------------------------------------------
				-- A player has chosen a civilization we don't have access to
				slotInstance.CivLabel:LocalizeAndSetText( "TXT_KEY_UNAVAILABLE_LEADER" );
				slotInstance.CivLabel:LocalizeAndSetToolTip( "TXT_KEY_UNAVAILABLE_LEADER_HELP", Locale.ConvertTextKey( PreGame.GetCivilizationPackageTextKey( playerID ) ) );

				IconHookup( 22, 64, "LEADER_ATLAS", slotInstance.Portrait );
				SimpleCivIconHookup(-1, 64, slotInstance.Icon);
			end				
		end

		if (PreGame.CanReadyLocalPlayer()) then
			Controls.LocalReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_MP_READY_CHECK" );				
		else
			Controls.LocalReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_MP_READY_CHECK_UNAVAILABLE_DATA_HELP" );				
		end

		--------------------------------------------------------------
		-- Set Team
		local teamID = PreGame.GetTeam(playerID) + 1; -- Real programmers count from zero.
		slotInstance.TeamLabel:LocalizeAndSetText( "TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", teamID );
		--------------------------------------------------------------
		
		--------------------------------------------------------------
		-- Set Handicap
		local tHandicap = GameInfo.HandicapInfos( "ID = '" .. PreGame.GetHandicap( playerID ) .. "'" )();
		if (tHandicap ~= nil) then
			slotInstance.HandicapLabel:LocalizeAndSetText( tHandicap.Description );
		end
		--------------------------------------------------------------
		
		--------------------------------------------------------------
		-- Update Turn Status
		UpdateTurnStatusForPlayerID(playerID);
		--------------------------------------------------------------

		--------------------------------------------------------------
		-- Set Slot Type
		local slotTypeStr = GetSlotTypeString(playerID);
		slotInstance.SlotTypeLabel:LocalizeAndSetText( slotTypeStr );
		slotInstance.SlotTypeLabel:LocalizeAndSetToolTip( g_slotTypeData[slotTypeStr].tooltip );		
		--------------------------------------------------------------
		
		-------------------------------------------------------------
		-- Refresh slottype pulldown
		local bIsLocalPlayer = ( playerID == Matchmaking.GetLocalID() );
		if( bIsLocalPlayer and not ShouldUseFixedLocalSlot() ) then
			PopulateSlotTypePulldown( slotInstance.SlotTypePulldown, playerID, g_localSlotTypeOptions );
		else
			PopulateSlotTypePulldown( slotInstance.SlotTypePulldown, playerID, g_slotTypeOptions );
		end
		-------------------------------------------------------------
	
        local bIsHuman  = (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN);
        local bIsLocked = (PreGame.GetSlotClaim( playerID ) == SlotClaim.SLOTCLAIM_RESERVED) or
                          (PreGame.GetSlotClaim( playerID ) == SlotClaim.SLOTCLAIM_ASSIGNED);
        local bIsClosed = (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_CLOSED);
        local bIsObserver = PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OBSERVER;

				-- You can't change this slot's options.
        local bIsDisabled = ( (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_CLOSED) or 
															(PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OBSERVER) or
															((PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OPEN)
																and not (PreGame.GetSlotClaim( playerID ) == SlotClaim.SLOTCLAIM_RESERVED)) );
														
				local bIsEmptyHumanRequiredSlot = (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OPEN 
																			 and PreGame.GetSlotClaim( playerID ) == SlotClaim.SLOTCLAIM_RESERVED);
        local bIsHotSeat = PreGame.IsHotSeatGame();
        local bIsReady;
        local bCantChangeCiv;		-- Can't change civilization
        local bCantChangeTeam;	-- can't change teams
        
				local bSlotTypeDisabled;

        if( bIsHuman ) then	
					TruncateString(slotInstance.PlayerNameLabel, slotInstance.PlayerNameBox:GetSizeX() - 
												 slotInstance.PlayerNameLabel:GetOffsetX(), playerName); 
					slotInstance.InvitePulldown:GetButton():SetText( playerName );
					
					-- You can only change the slot's civ/team if you're in hotseat mode.
					if( bIsHotSeat ) then 
						bIsReady = PreGame.IsReady( m_HostID ); -- same ready status as host (local player)
						bCantChangeCiv = PreGame.IsReady( m_HostID );
						bCantChangeTeam = PreGame.IsReady( m_HostID );
					-- CURSORSTART
					elseif( bIsLocalPlayer and not ShouldUseFixedLocalSlot() ) then
						-- Local player row in ordered list: same controls as the old fixed Host slot.
						bIsReady = PreGame.IsReady( playerID );
						bCantChangeCiv = bIsReady or (PreGame.GetLoadFileName() ~= "") or bIsObserver or PreGame.GameStarted();
						bCantChangeTeam = bIsReady or (PreGame.GetLoadFileName() ~= "") or bIsObserver or PreGame.GameStarted();
						bSlotTypeDisabled = (PreGame.GetLoadFileName() ~= "") or bIsHotSeat or Network.IsDedicatedServer() or PreGame.GameStarted();
					-- CURSOREND
					else
						bIsReady = PreGame.IsReady( playerID );
						bCantChangeCiv = true;
						bCantChangeTeam = not m_bIsHost or PreGame.IsReady( m_HostID ); -- The host can override human's team selection
					end
					
					if( not ( bIsLocalPlayer and not ShouldUseFixedLocalSlot() ) ) then
						bSlotTypeDisabled = not m_bIsHost or PreGame.IsReady( m_HostID ); -- The host can override slot types
					end
        else
					bIsReady = not bIsEmptyHumanRequiredSlot and -- Empty human required slots block game readiness.
											(bIsObserver and (PreGame.IsReady( playerID ) or (not Network.IsPlayerConnected( playerID ) and PreGame.IsReady( m_HostID ))) or -- human observers manually ready up if occupied or ready up with the host if empty.
											(not bIsObserver and PreGame.IsReady( m_HostID )) or -- non-observers share ready status with the host.
											(PreGame.GetLoadFileName() ~= "" and PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_CLOSED)); -- prevent closed player slots from blocking game startup when loading save games -tsmith
            
					if( m_bIsHost ) then
						bSlotTypeDisabled = PreGame.IsReady( m_HostID );
						
						-- Host can't change the team/civ of open/closed slots.
						bCantChangeCiv = bIsDisabled or PreGame.IsReady( m_HostID ) or bIsEmptyHumanRequiredSlot;
						bCantChangeTeam = bIsDisabled or PreGame.IsReady( m_HostID );
					else
						bSlotTypeDisabled = true;
						bCantChangeCiv = true;
						bCantChangeTeam = true;
          end
          
          if(Network.IsPlayerConnected(playerID)) then 
						-- Use the player name if a player is network connected to the game (observers only)
          	TruncateString(slotInstance.PlayerNameLabel, slotInstance.PlayerNameBox:GetSizeX() - 
							slotInstance.PlayerNameLabel:GetOffsetX(), playerName); 
						slotInstance.InvitePulldown:GetButton():SetText( playerName );
          else
						-- The default for non-humans is to display the slot type as the player name.
						local playerNameTextKey = GetSlotTypeString(playerID);
						TruncateString(slotInstance.PlayerNameLabel, slotInstance.PlayerNameBox:GetSizeX() - 
												 slotInstance.PlayerNameLabel:GetOffsetX(), Locale.ConvertTextKey(playerNameTextKey)); 
						slotInstance.InvitePulldown:GetButton():LocalizeAndSetText(playerNameTextKey);
					end      
        end
        
        if(PreGame.GameStarted()) then 
					-- Can't change anything after the game has been started.
					bCantChangeCiv = true;
					bCantChangeTeam = true;
					bSlotTypeDisabled = true;
				end

				-- CURSORSTART
				-- Host configures slot types in the lobby before launch (including while ready).
				if( m_bIsHost and not PreGame.GameStarted() and PreGame.GetLoadFileName() == "" and not bIsHotSeat and not Network.IsDedicatedServer() ) then
					bSlotTypeDisabled = false;
				end
				-- CURSOREND
        
				-- You can't auto launch the game if someone isn't ready.
        if( not bIsReady ) then
					m_bLaunchReady = false;
        end
        
        if( bIsDisabled ) then
        	slotInstance.EnableCheck:SetCheck( false );
        	slotInstance.EnableCheck:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_MP_ENABLE_SLOT" ) );	
    	else
        	slotInstance.EnableCheck:SetCheck( true );
        	slotInstance.EnableCheck:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_MP_DISABLE_SLOT" ) );
    	end

    	if( bIsLocked ) then
        	slotInstance.LockCheck:SetCheck( true );
        	slotInstance.LockCheck:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_MP_UNLOCK_SLOT" ) );
    	else
        	slotInstance.LockCheck:SetCheck( false );
            slotInstance.LockCheck:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_MP_LOCK_SLOT" ) );
        end

        slotInstance.ReadyHighlight:SetHide( not (bIsReady and (bIsObserver or not bIsDisabled)) );
        -- waiting to ready up once everyone is connected (SkirmReadyGuard.lua)
        slotInstance.AutoReadyHighlight:SetHide( bIsReady or not (bIsHuman or bIsObserver) or not SkirmReady_IsWaitingShown( playerID ) );


		slotInstance.PlayerNameLabel:SetHide( false );
	  slotInstance.InvitePulldown:SetHide( true );
		   
		-- Note: You can't change slot types, civs, or teams after the game has started.
		local bHideCivPulldown = bCantChangeCiv or (PreGame.GetLoadFileName() ~= "") or PreGame.GameStarted();
		local bHideTeamPulldown = bCantChangeTeam or (PreGame.GetLoadFileName() ~= "") or PreGame.GameStarted();
		local bHideSlotTypePulldown = bSlotTypeDisabled or (PreGame.GetLoadFileName() ~= "") or PreGame.GameStarted();
		local bHideHandicapPulldown = true;

		if ( bIsHuman ) then
			bHideHandicapPulldown = bCantChangeCiv or (PreGame.GetLoadFileName() ~= "") or PreGame.GameStarted();
			slotInstance.PingTimeLabel:SetHide( false );
		else
			slotInstance.PingTimeLabel:SetHide( true );
		end

		slotInstance.CivPulldown:SetHide( bHideCivPulldown );
		slotInstance.TeamPulldown:SetHide( bHideTeamPulldown );
		slotInstance.SlotTypePulldown:SetHide( bHideSlotTypePulldown );
		slotInstance.HandicapPulldown:SetHide( bHideHandicapPulldown );

		-- CURSORSTART
		-- Label OR pulldown shows the value, never both (avoids double text before ready).
		if( not bHideCivPulldown ) then
			SyncPullDownButtonFromLabel( slotInstance.CivPulldown, slotInstance.CivLabel );
		end
		if( not bHideTeamPulldown ) then
			SyncPullDownButtonFromLabel( slotInstance.TeamPulldown, slotInstance.TeamLabel );
		end
		if( not bHideSlotTypePulldown ) then
			SyncPullDownButtonFromLabel( slotInstance.SlotTypePulldown, slotInstance.SlotTypeLabel );
		end
		if( not bHideHandicapPulldown ) then
			SyncPullDownButtonFromLabel( slotInstance.HandicapPulldown, slotInstance.HandicapLabel );
		end

		slotInstance.CivLabel:SetHide( bIsDisabled or not bHideCivPulldown );
		slotInstance.TeamLabel:SetHide( bIsDisabled or not bHideTeamPulldown );
		slotInstance.SlotTypeLabel:SetHide( bIsDisabled or not bHideSlotTypePulldown );
		slotInstance.HandicapLabel:SetHide( bIsDisabled or not bIsHuman or not bHideHandicapPulldown );
		-- CURSOREND

		-- Draft picks (SkirmDraftPicks.lua): the pulldown offers only the drafted civs and the mirror.
		if( not bHideCivPulldown ) then
			local picks = UpdateCivPulldownPicks( slotInstance.CivPulldown, playerID + 1, playerID );
			local civButton = slotInstance.CivPulldown:GetButton();
			if( picks == nil ) then
				civButton:SetToolTipString();
			else
				civButton:SetToolTipString( SkirmDraft.Describe( picks ) );
				if( not SkirmDraft.IsPickValid( playerID ) ) then
					civButton:SetText( "[COLOR_WARNING_TEXT]Choose a draft civ[ENDCOLOR]" );
				end
			end
		end

        --slotInstance.DisableBlock:SetHide( not bIsDisabled );
        
		if( m_bIsHost ) then
			if( bIsHotSeat ) then
				slotInstance.KickButton:SetHide( true );
				slotInstance.EditButton:SetHide( bIsDisabled or not bIsHuman );				
				--slotInstance.EnableCheck:SetHide( false );
				slotInstance.PingTimeLabel:SetHide( true );
				slotInstance.LockCheck:SetHide( true );				
			else
				--slotInstance.EnableCheck:SetHide( bIsHuman or bCantChangeCiv );
				slotInstance.LockCheck:SetHide( bIsHuman or bCantChangeCiv );
				slotInstance.KickButton:SetHide( (playerID == m_HostID) or (not bIsHuman and not Network.IsPlayerConnected(playerID)) );
				slotInstance.EditButton:SetHide( true );
			end
		else
			--slotInstance.EnableCheck:SetHide( true );
			slotInstance.LockCheck:SetHide( true );
      slotInstance.KickButton:SetHide( true );
			slotInstance.EditButton:SetHide( true );
		end
		
		-- Handle swap button highlight (cannot swap with your own slot)
		local highlightSwap = ( not bIsLocalPlayer )
			and ( (Network.GetPlayerDesiredSlot(Matchmaking.GetLocalID()) == playerID)
				or (Network.GetPlayerDesiredSlot(playerID) == Matchmaking.GetLocalID()) );
		slotInstance.SwapButtonHighAlpha:SetHide( not highlightSwap );
		slotInstance.SwapButton:SetHide( bIsHotSeat or PreGame.IsReady(Matchmaking.GetLocalID())
			or (PreGame.GetSlotStatus(playerID) == SlotStatus.SS_CLOSED) or bIsLocalPlayer );  
        
        --TEMP: S.S, hiding lock since it doesn't do anything and too many people believe it's the cause of MP probs.
        slotInstance.LockCheck:SetHide( true );
        
        slotInstance.HostIcon:SetHide( playerID ~= m_HostID );		
        
     -- Player connected indicator
    if(bIsHuman or bIsObserver) then
			slotInstance.ConnectionStatus:SetHide(false);
			if(Network.IsPlayerHotJoining(playerID)) then
				-- Player is hot joining.
				slotInstance.ConnectionStatus:SetTextureOffsetVal(0,32);
				slotInstance.ConnectionStatus:SetToolTipString( PlayerConnectingStr );
			elseif(Network.IsPlayerConnected(playerID)) then
				-- fully connected
				slotInstance.ConnectionStatus:SetTextureOffsetVal(0,0);
				slotInstance.ConnectionStatus:SetToolTipString( PlayerConnectedStr );
			else
				-- Not connected
				slotInstance.ConnectionStatus:SetTextureOffsetVal(0,96);
				slotInstance.ConnectionStatus:SetToolTipString( PlayerNotConnectedStr );		
			end		
    else
				slotInstance.ConnectionStatus:SetHide(true);
    end
        
        if ( not bIsHotSeat and bIsHuman ) then
			UpdatePingTimeLabel( slotInstance.PingTimeLabel, playerID );
        end

		-- CURSORSTART
		if( not ShouldUseFixedLocalSlot() and playerID == Matchmaking.GetLocalID() ) then
			local bIsReady = PreGame.IsReady( playerID );
			if( slotInstance.ReadyCheck ~= nil ) then
				slotInstance.ReadyCheck:SetHide( false );
				slotInstance.ReadyCheck:SetCheck( bIsReady );
			end
			if( PreGame.CanReadyLocalPlayer() ) then
				slotInstance.ReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_MP_READY_CHECK" );
			else
				slotInstance.ReadyCheck:LocalizeAndSetToolTip( "TXT_KEY_MP_READY_CHECK_UNAVAILABLE_DATA_HELP" );
			end
		elseif( slotInstance.ReadyCheck ~= nil ) then
			slotInstance.ReadyCheck:SetHide( true );
		end
		-- CURSOREND
	end
end

----------------------------------------------
function UpdateTurnStatusForPlayerID( iPlayerID )
	if(Players ~= nil) then
		local pPlayer = Players[iPlayerID];
		-- CURSORSTART
		local slotInstance = FindSlotInstanceForPlayerID( iPlayerID );
		if( slotInstance ~= nil ) then
			UpdateTurnStatus( pPlayer, slotInstance.Icon, slotInstance.ActiveTurnAnim, m_SlotInstances );
		elseif( iPlayerID == Matchmaking.GetLocalID() and ShouldUseFixedLocalSlot() ) then
			UpdateTurnStatus( pPlayer, Controls.Icon, Controls.ActiveTurnAnim, m_SlotInstances );
		end
		-- CURSOREND
	end
end

-- Here are all the events for which we need to update a given player's turn status.
Events.AIProcessingStartedForPlayer.Add( UpdateTurnStatusForPlayerID );
Events.AIProcessingEndedForPlayer.Add( UpdateTurnStatusForPlayerID );

----------------------------------------------
function UpdateTurnStatusForAll()
	UpdateTurnStatusForPlayerID(Matchmaking.GetLocalID());
	for iSlot, slotInstance in pairs( m_SlotInstances ) do
		UpdateTurnStatusForPlayerID(slotInstance.playerID);
	end
end
Events.NewGameTurn.Add( UpdateTurnStatusForAll );
Events.RemotePlayerTurnEnd.Add( UpdateTurnStatusForAll );

----------------------------------------------



-------------------------------------------------
-------------------------------------------------
function UpdateLocalPlayer( playerInfo )
	--------------------------------------------------------------
	-- Fill In Slot Info
	local playerName = playerInfo.playerName or Locale.ConvertTextKey( "TXT_KEY_MULTIPLAYER_DEFAULT_PLAYER_NAME", Matchmaking.GetLocalID() + 1);
	
	Controls.RemoveButton:SetHide( true );
    --------------------------------------------------------------
    -- Get player civ
	local civIndex = PreGame.GetCivilization( Matchmaking.GetLocalID() );
	local activeCivSlot = (PreGame.GetSlotStatus( Matchmaking.GetLocalID() ) == SlotStatus.SS_COMPUTER 
													or PreGame.GetSlotStatus( Matchmaking.GetLocalID() ) == SlotStatus.SS_TAKEN);
	if( civIndex ~= -1 and activeCivSlot ) then
		--------------------------------------------------------------
		-- Selected a Civ
		civ = GameInfo.Civilizations[ civIndex ];

		-- Use the Civilization_Leaders table to cross reference from this civ to the Leaders table
		local leader = GameInfo.Leaders( "Type = '" .. GameInfo.Civilization_Leaders( "CivilizationType = '" .. civ.Type .. "'" )().LeaderheadType .. "'" )();
		local leaderDescription = leader.Description;
		
		Controls.CivLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_LEADER_CIV", Locale.ConvertTextKey( leaderDescription ), Locale.ConvertTextKey( civ.ShortDescription ) );
		
		IconHookup( leader.PortraitIndex, 64, leader.IconAtlas, Controls.Portrait );
		SimpleCivIconHookup( Matchmaking.GetLocalID(), 64, Controls.Icon);
	else   
		--------------------------------------------------------------
		-- Random Civ             
        
		Controls.CivLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_LEADER" );
		IconHookup( 22, 64, "LEADER_ATLAS", Controls.Portrait );
		SimpleCivIconHookup(-1, 64, Controls.Icon);
	end
	--------------------------------------------------------------
	
	--------------------------------------------------------------
	-- Determine turn completed status.
	UpdateTurnStatusForPlayerID(Matchmaking.GetLocalID());
  --------------------------------------------------------------
	
	--------------------------------------------------------------
	-- Set Team
	local teamID = PreGame.GetTeam(Matchmaking.GetLocalID()) + 1; -- Real programmers count from zero.
	Controls.TeamLabel:LocalizeAndSetText( "TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", teamID );
	--------------------------------------------------------------
	
	--------------------------------------------------------------
	-- Set Handicap
	Controls.HandicapLabel:LocalizeAndSetText( GameInfo.HandicapInfos( "ID = '" .. PreGame.GetHandicap( Matchmaking.GetLocalID() ) .. "'" )().Description );
	--------------------------------------------------------------
	
	-------------------------------------------------------------
	-- Set Slot Type
	local slotTypeStr = GetSlotTypeString(Matchmaking.GetLocalID());
	Controls.SlotTypeLabel:LocalizeAndSetText( slotTypeStr );
	Controls.SlotTypeLabel:LocalizeAndSetToolTip( g_slotTypeData[slotTypeStr].tooltip );		
	--------------------------------------------------------------
	
	-------------------------------------------------------------
	-- Refresh slottype pulldown
	PopulateSlotTypePulldown( Controls.SlotTypePulldown, Matchmaking.GetLocalID(), g_localSlotTypeOptions );
	-------------------------------------------------------------
	
	local bIsHotSeat = PreGame.IsHotSeatGame();
	local bIsObserver = ( (PreGame.GetSlotStatus( Matchmaking.GetLocalID() ) == SlotStatus.SS_OBSERVER) );
	-----------------------------------------------------------
	-- Ready Status
	local bIsReady = PreGame.IsReady( Matchmaking.GetLocalID() );
	Controls.LocalReadyCheck:SetHide(false);
	if( not bIsReady ) then
		m_bLaunchReady = false;
	end
	
	local bCantChangeCiv = bIsReady or (PreGame.GetLoadFileName() ~= "") or bIsObserver or PreGame.GameStarted();
	local bCantChangeTeam = bIsReady or (PreGame.GetLoadFileName() ~= "") or bIsObserver or PreGame.GameStarted();
	local bSlotTypeDisabled = bIsReady or (PreGame.GetLoadFileName() ~= "") or bIsHotSeat or Network.IsDedicatedServer() or PreGame.GameStarted();
	
	-- Hide Civ/Team/Handicap labels for observers
  Controls.TeamLabel:SetHide(bIsObserver);
	Controls.CivLabel:SetHide(bIsObserver); 
	Controls.HandicapLabel:SetHide(bIsObserver);

	Controls.LocalEditButton:SetHide( not bIsHotSeat );
  Controls.LocalReadyCheck:SetCheck( bIsReady );
  Controls.ReadyHighlight:SetHide( not bIsReady );

	TruncateString(Controls.PlayerNameLabel, Controls.PlayerNameBox:GetSizeX() - 
				   Controls.PlayerNameLabel:GetOffsetX(), playerName); 
	Controls.CivPulldown:SetHide( bCantChangeCiv );
	Controls.TeamPulldown:SetHide( bCantChangeTeam );
	Controls.SlotTypePulldown:SetHide( bSlotTypeDisabled );
	Controls.HandicapPulldown:SetHide( bCantChangeCiv );
  Controls.HostIcon:SetHide( Matchmaking.GetLocalID() ~= m_HostID );
	---------------------------------------------------------
	
end



-------------------------------------------------
-- Back Button Handler
-------------------------------------------------
function BackButtonClick()
	if (Matchmaking.IsLaunchingGame()) then
		return;	-- Can't exit while launching.
	end
	HandleExitRequest();
end
Controls.BackButton:RegisterCallback( Mouse.eLClick, BackButtonClick );
Controls.HotJoinCancelButton:RegisterCallback( Mouse.eLClick, BackButtonClick );


-------------------------------------------------
-- Leave the Game
-------------------------------------------------
function HandleExitRequest()
	
	StopCountdown(); -- Make sure there is no countdown going.

	-- CURSORSTART
	if( Matchmaking.IsHost() and not PreGame.GameStarted() ) then
		ClearLobbyTierDraft();
	end
	g_HostLobbyDraftInitialized = false;
	g_iLocalDefaultTeamSlot = nil;
	g_bPediaOpen = false;
	-- CURSOREND
	
	local isHost = Matchmaking.IsHost();
	Matchmaking.LeaveMultiplayerGame();
	if ( not PreGame.IsHotSeatGame() ) then
		-- Refresh the lobby as we enter it
		if ( PreGame.IsInternetGame() and not isHost ) then
			Matchmaking.RefreshInternetGameList();
		elseif ( not PreGame.IsInternetGame() and not isHost ) then
			Matchmaking.RefreshLANGameList();
		end
	end
	if PreGame.GetLoadFileName() ~= "" then
		-- If there is a load file name, then we may have went in to the staging room with a loaded game
		-- This can set a lot of things we don't want on at this time.
		
		local bIsInternet = PreGame.IsInternetGame();
		local eGameType = PreGame.GetGameType();
		
		PreGame.Reset();
			
		PreGame.SetInternetGame( bIsInternet );
		PreGame.SetGameType(eGameType);
		PreGame.ResetSlots();		
	end
	
	UIManager:DequeuePopup( ContextPtr );
end


----------------------------------------------------------------
-- Connection Established
----------------------------------------------------------------
function OnConnect( playerID )
    if( ContextPtr:IsHidden() == false ) then

    	UpdateDisplay();
      BuildPlayerNames();
    	OnChat( playerID, -1, Locale.ConvertTextKey( "TXT_KEY_CONNECTED" ) );

    end
	SkirmPatch_OnConnect( playerID );
end
Events.ConnectedToNetworkHost.Add( OnConnect );


----------------------------------------------------------------
----------------------------------------------------------------
function OnDisconnectOrPossiblyUpdate()
	if( ContextPtr:IsHidden() == false ) then
		BuildPlayerNames(); -- Player names need to be rebuilt because this event could have been for a player ID swap.
		UpdateDisplay();
		UpdatePageTabView(true);
		ShowHideInviteButton();
		ShowHideSaveButton();
		CheckGameAutoStart(); -- Player disconnects can affect the game start countdown.
	end
end
Events.MultiplayerGamePlayerUpdated.Add( OnDisconnectOrPossiblyUpdate );


----------------------------------------------------------------
----------------------------------------------------------------
function OnDisconnect( playerID )
    if( ContextPtr:IsHidden() == false ) then
			if(Network.IsPlayerKicked(playerID)) then
				OnChat( playerID, -1, Locale.ConvertTextKey( "TXT_KEY_KICKED" ) );
			else
    		OnChat( playerID, -1, Locale.ConvertTextKey( "TXT_KEY_DISCONNECTED" ) );
			end
    	ShowHideInviteButton();
		SkirmReady_OnDisconnect( playerID );	-- not ready until everyone is back (SkirmReadyGuard.lua)
	end
end
Events.MultiplayerGamePlayerDisconnected.Add( OnDisconnect );

----------------------------------------------------------------
----------------------------------------------------------------
function OnHostMigration( playerID )
    if( ContextPtr:IsHidden() == false ) then
    	OnChat( playerID, -1, Locale.ConvertTextKey( "TXT_KEY_HOST_MIGRATION" ) );
		-- CURSORSTART
		SafeTryAutoUpdateTierDraftDisplay();
		-- CURSOREND
	end
end
Events.MultiplayerGameHostMigration.Add( OnHostMigration );


----------------------------------------------------------------
-- UPDATE CURRENT SETTINGS
----------------------------------------------------------------
function UpdateDisplay()
	if( ContextPtr:IsHidden() == false ) then
		CheckLocalDraftPick();
		UpdateOptions();
		SkirmScienceCost_Refresh();	-- the host's change reaches the other players' box (SkirmScienceCost.lua)
		RefreshPlayerList();
		DoCheckTeams();
		SkirmReady_UpdateCheckbox();	-- a faded check while waiting to ready up (SkirmReadyGuard.lua)

		-- Allow the host to manually start the game when loading a game.
		if(m_bIsHost and PreGame.GetLoadFileName() ~= "" and not IsInGameScreen()) then
			Controls.LaunchButton:SetHide( false );	
			Controls.LaunchButton:SetDisabled( not Network.IsEveryoneConnected() );
			
			-- Set launch button tool tip.
			if ( not Network.IsEveryoneConnected() ) then
				-- Launch button is blocked by a player joining the game.
				Controls.LaunchButton:LocalizeAndSetToolTip( "TXT_KEY_LAUNCH_GAME_BLOCKED_PLAYER_JOINING" );
			else
				-- Launch button is functional.  No tooltip needed.
				Controls.LaunchButton:SetToolTipString();
			end	        
		else
			Controls.LaunchButton:SetHide( true );
		end

		-- CURSORSTART
		SafeTryAutoUpdateTierDraftDisplay();
		-- CURSOREND
	end
end


-------------------------------------------------
-- CHECK FOR GAME AUTO START
-------------------------------------------------
function CheckGameAutoStart()
-- Check to see if we should start/stop the multiplayer game.

	-- Check to make sure we don't have too many players for this map.
	local totalPlayers = 0;
	for i = 0, GameDefines.MAX_MAJOR_CIVS do
		if( PreGame.GetSlotStatus( i ) == SlotStatus.SS_COMPUTER or PreGame.GetSlotStatus( i ) == SlotStatus.SS_TAKEN ) then
			if( PreGame.GetSlotClaim( i ) == SlotClaim.SLOTCLAIM_ASSIGNED ) then
				totalPlayers = totalPlayers + 1;
			end
		end
	end
	local maxPlayers = GetMaxPlayersForCurrentMap();
	local bPlayerCountValid = (totalPlayers <= maxPlayers);
		
	-- Draft picks (SkirmDraftPicks.lua): no countdown while a player's civ is not allowed.
	if(m_bLaunchReady and m_bTeamsValid and bPlayerCountValid and SkirmDraft.AllPicksValid() and not PreGame.GameStarted() and Network.IsEveryoneConnected()) then
		-- Everyone has readied up and we can start.
		if(PreGame.IsHotSeatGame()) then
			-- Hotseat skips the countdown.
			LaunchGame();
		else
			StartCountdown();
		end
	else
		-- We can't autostart now, stop the countdown incase we started it earlier.
		StopCountdown();
	end
end


-------------------------------------------------
-------------------------------------------------
function OnPreGameDirty()
    if( ContextPtr:IsHidden() == false ) then
	    UpdateDisplay();
		UpdatePageTabView(true);
		CheckGameAutoStart();  -- Check for autostart because this event could to due to a ready status changing.
	end
end
Events.PreGameDirty.Add( OnPreGameDirty );

-------------------------------------------------
-------------------------------------------------
function UpdatePingTimeLabel( kLabel, playerID )
	local iPingTime = Network.GetPingTime( playerID );
	if (iPingTime >= 0) then
		iPingTime = math.clamp(iPingTime, 0, 99999); --limit value to something that can be displayed in 5 chars.
		kLabel:SetHide( false );
		if (iPingTime == 0) then
			kLabel:LocalizeAndSetText("TXT_KEY_STAGING_ROOM_UNDER_1_MS");
		else
			if (iPingTime < 1000) then
				local ms = Locale.Lookup("TXT_KEY_STAGING_ROOM_TIME_MS");
				kLabel:SetText( tostring(iPingTime) .. ms );
			else
				local s = Locale.Lookup("TXT_KEY_STAGING_ROOM_TIME_S");
				kLabel:SetText( string.format("%.2fs" , (iPingTime / 1000)) );
			end
		end
	else
		kLabel:SetHide( true );
	end			
end
-------------------------------------------------
-------------------------------------------------
function OnPingTimesChanged()
    if( ContextPtr:IsHidden() == false and not PreGame.IsHotSeatGame()) then

		-- Get the Current Player List
		local playerTable = Matchmaking.GetPlayerList();
		
		-- Display Each Player
		if( playerTable ) then
			-- CURSORSTART
			table.sort( playerTable, function( a, b )
				return a.playerID < b.playerID;
			end );
			-- CURSOREND
			for i, playerInfo in ipairs( playerTable ) do
				local playerID = playerInfo.playerID;

				-- CURSORSTART
				local slotInstance = FindSlotInstanceForPlayerID( playerID );
				if( slotInstance == nil ) then
					slotInstance = m_SlotInstances[ i ];
				end
				-- CURSOREND
					if (slotInstance ~= nil and not slotInstance.Root:IsHidden()) then

						local bIsHuman  = (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN ) or
										  (PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OPEN );
				        
						if ( bIsHuman ) then
							UpdatePingTimeLabel( slotInstance.PingTimeLabel, playerID );
						end
					end
			end	
		end
    end
end
Events.MultiplayerPingTimesChanged.Add( OnPingTimesChanged );

----------------------------------------------------------------        
-- Input Handler
----------------------------------------------------------------        
function InputHandler( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_ESCAPE then
			if (not Matchmaking.IsLaunchingGame()) then
				HandleExitRequest();
			end
			return true;
		end
	end
	
    if( uiMsg == KeyEvents.KeyUp
        and (wParam == Keys.VK_TAB or wParam == Keys.VK_RETURN)) then
        Controls.ChatEntry:TakeFocus();
        return true;
    end
end
ContextPtr:SetInputHandler( InputHandler );

-------------------------------------------------
-------------------------------------------------
function UpdatePageTitle()
	local bIsModding = (ContextPtr:LookUpControl("../.."):GetID() == "ModMultiplayerSelectScreen");
	if(IsInGameScreen()) then
		Controls.TitleLabel:LocalizeAndSetText( "{TXT_KEY_MULTIPLAYER_DEDICATED_SERVER_ROOM:upper}" );	
	elseif(m_bEditOptions) then
		if(bIsModding) then
			Controls.TitleLabel:LocalizeAndSetText( "TXT_KEY_MOD_MP_GAME_SETUP_HEADER" );
		else
			Controls.TitleLabel:LocalizeAndSetText( "TXT_KEY_MULTIPLAYER_GAME_SETUP_HEADER" );	
		end
	else
		Controls.TitleLabel:LocalizeAndSetText( "{TXT_KEY_MULTIPLAYER_STAGING_ROOM:upper}" );
	end
end
-------------------------------------------------
-------------------------------------------------
function UpdatePageTabView(bUpdateOnly)
	-- CURSORSTART
	Controls.Host:SetHide( m_bEditOptions or not ShouldUseFixedLocalSlot() );
	Controls.LocalReadyCheck:SetHide( m_bEditOptions or not ShouldUseFixedLocalSlot() );
	-- CURSOREND
	Controls.ListingScrollPanel:SetHide( m_bEditOptions );
	Controls.OptionsScrollPanel:SetHide( not m_bEditOptions );
	Controls.OptionsPageTabHighlight:SetHide( not m_bEditOptions );
	Controls.PlayersPageTabHighlight:SetHide( m_bEditOptions );
	Controls.GameOptionsSummary:SetHide( m_bEditOptions );
	Controls.GameOptionsSummaryTitle:SetHide( m_bEditOptions );
	Controls.VerticalTrim:SetHide( m_bEditOptions );
	
	UpdatePageTitle();
	if (m_bEditOptions) then
		Controls.OptionsScrollPanel:SetSizeY( Controls.VerticalTrim:GetSizeY() - 2);
		Controls.OptionsScrollPanel:CalculateInternalSize();
	elseif( not ShouldUseFixedLocalSlot() ) then
		ApplyStagingRoomListLayout();
		ApplyTierDraftPanelLayout();
		-- CURSORSTART
		SafeTryAutoUpdateTierDraftDisplay();
		-- CURSOREND
		
		bIsModding = (ContextPtr:LookUpControl("../.."):GetID() == "ModMultiplayerSelectScreen");
		if(bIsModding) then
			Controls.ModsButton:SetHide( false );
		else
			Controls.ModsButton:SetHide( true );
		end
		
		PopulateMapSizePulldown();

		RefreshMapScripts();	
		PreGame.SetRandomMapScript(false);	-- Random map scripts is not supported in multiplayer
		UpdateGameOptionsDisplay(bUpdateOnly);	
	else
		if (PreGame.IsHotSeatGame()) then
			-- In case they changed the DLC
			local prevCursor = UIManager:SetUICursor( 1 );
			local bChanged = Modding.ActivateAllowedDLC();																		
			UIManager:SetUICursor( prevCursor );
			
			Events.SystemUpdateUI( SystemUpdateUIType.RestoreUI, "StagingRoom" );
		end
	end
end
-------------------------------------------------
-------------------------------------------------
function OnPlayersPageTab()
	if (m_bEditOptions) then
		m_bEditOptions = false;
		UpdatePageTabView(true);
	end
end
Controls.PlayersPageTab:RegisterCallback( Mouse.eLClick, OnPlayersPageTab );

-------------------------------------------------
-------------------------------------------------
function OnOptionsPageTab()
	if (not m_bEditOptions) then
		m_bEditOptions = true;
		UpdatePageTabView(true);
	end
end
Controls.OptionsPageTab:RegisterCallback( Mouse.eLClick, OnOptionsPageTab );

-------------------------------------------------
-------------------------------------------------
function ShowHideHandler( bIsHide, bIsInit )

		--print("ShowHideHandler Hide: " .. tostring(bIsHide) .. " Init: " .. tostring(bIsInit));
    if( bIsHide and not g_bPediaOpen ) then
			Controls.ChatStack:DestroyAllChildren();
			g_ChatInstances = {};
			ContextPtr:ClearUpdate();
			SkirmPatch_OnHide();
			SkirmReady_OnHide();	-- leaving the lobby ends a wait to ready up; the Civilopedia doesn't
    end
    
    -- Create slot instances.
    if ( bIsInit ) then
			CreateSlots();
		end
    
    -- Show background image if this is the ingame dedicated server screen.
    if( not bIsHide 
			and IsInGameScreen() ) then
			Controls.AtlasLogo:SetHide(false);
    else
			Controls.AtlasLogo:SetHide(true);
    end
    
    if( not bIsHide ) then
		local bBackFromPedia = g_bPediaOpen; -- the Civilopedia closed: same lobby as before
		g_bPediaOpen = false;
		if( not bBackFromPedia ) then
			g_iLocalDefaultTeamSlot = nil; -- new lobby: take the default team of the slot again
			-- No new draft here: the screen can also show again within the same lobby. Leaving the
			-- lobby (HandleExitRequest) and the reload of the front end after a game reset the draft.
		end

		if( not bBackFromPedia and
			Matchmaking.IsHost() and
			not IsInGameScreen() and
			PreGame.GetGameOption("GAMEOPTION_PITBOSS") == 1 and
			OptionsManager.GetTurnNotifySmtpHost_Cached() ~= "" and
			OptionsManager.GetTurnNotifySmtpPassword_Cached() == "" ) then
			-- Display email smtp password prompt if we're hosting a pitboss game and the password is blank.
			UIManager:PushModal(Controls.ChangeSmtpPassword, true);		
		end
    
		-- Activate only the DLC allowed for this MP game.  Mods will also deactivated/activate too.
		if (not ContextPtr:IsHotLoad() and not bBackFromPedia) then
			local prevCursor = UIManager:SetUICursor( 1 );
			local bChanged = Modding.ActivateAllowedDLC();		
			UIManager:SetUICursor( prevCursor );
		
			-- Send out an event to continue on, as the ActivateDLC may have swapped out the UI	
			Events.SystemUpdateUI( SystemUpdateUIType.RestoreUI, "StagingRoom" );
		end
				
		if ( PreGame.IsHotSeatGame() ) then		
			-- If Hot Seat, just 'ready' the host
			Controls.LocalReadyCheck:SetHide(true);
			PreGame.SetReady( Matchmaking.GetLocalID() );
			-- Hide the chat panel		
			Controls.ChatBox:SetHide( true );
		else
			Controls.ChatBox:SetHide( false );
		end
		
		SetInLobby( true );
		m_bEditOptions = false;
		ShowHideExitButton();
		ShowHideBackButton();
		ShowHideInviteButton();		
		ShowHideStrategicViewButton();
		UpdatePageTabView(true);
		StopCountdown(); -- Make sure the countdown is stopped if we're toggling the hide status of the screen.
			
		AdjustScreenSize();
	
		ValidateCivSelections();
		if( bBackFromPedia ) then
			-- Back from the Civilopedia (as in Snowve): nothing the civ, invite and handicap pulldowns are built from
			-- changed while it was open, and rebuilding them all (24 civ pulldowns of every civ) made closing it
			-- lag. Only the team pulldowns follow the player count, which can change meanwhile; a player's civ list
			-- follows a new draft through UpdateDisplay (UpdateCivPulldownPicks).
			for i = 1, GameDefines.MAX_MAJOR_CIVS, 1 do
				PopulateTeamPulldown( m_SlotInstances[i].TeamPulldown, i );
			end
			PopulateTeamPulldown( Controls.TeamPulldown, 0 );
		else
   			BuildSlots();		-- Populate the civs for the slots.  This can change so it must be done every time.
		end
        BuildPlayerNames();
		UpdateDisplay();
		ShowHideSaveButton();
		-- CURSORSTART
		InitializeTierDraftPanel();
		SafeTryAutoUpdateTierDraftDisplay();
		-- CURSOREND
		UIManager:SetUICursor( 0 );

		if( not bBackFromPedia ) then
			SkirmPatch_OnShow();	-- a new lobby: exchange patch stamps (SkirmPatchCheck.lua)
			SkirmReady_OnShow();	-- ask who is waiting to ready up (SkirmReadyGuard.lua)
		end
		ContextPtr:SetUpdate( OnUpdate );
	end

end
ContextPtr:SetShowHideHandler( ShowHideHandler );


-------------------------------------------------
-------------------------------------------------
function UpdateOptions()

	-- Set Game Name
	local strGameName = Matchmaking.GetCurrentGameName();
	Controls.NameLabel:SetText( strGameName );
	
	-- Game State Indicator
	if( PreGame.GameStarted() ) then
		Controls.HotJoinBox:SetHide( false );
		Controls.LoadingBox:SetHide( true );	
	elseif( PreGame.GetLoadFileName() ~= "" ) then
		Controls.HotJoinBox:SetHide( true );
	  Controls.LoadingBox:SetHide( false );
  else
		Controls.HotJoinBox:SetHide( true );
	  Controls.LoadingBox:SetHide( true );
	end
	
	-- Set Max Turns if set
	local maxTurns = PreGame.GetMaxTurns();
	if(maxTurns == 0) then
		Controls.MaxTurns:SetHide(true);
	else
		Controls.MaxTurns:SetHide(false);
		Controls.MaxTurns:SetText(Locale.ConvertTextKey("TXT_KEY_MAX_TURNS", maxTurns));
	end
	
	-- Show turn timer value if set.
	if(PreGame.GetGameOption("GAMEOPTION_END_TURN_TIMER_ENABLED") == 1) then
		Controls.TurnTimer:SetHide(false);
		local turnTimerStr = Locale.ConvertTextKey("TXT_KEY_MP_OPTION_TURN_TIMER");
		local pitBossTurnTime = PreGame.GetPitbossTurnTime();
		if(pitBossTurnTime > 0) then
			turnTimerStr = turnTimerStr .. ": " .. pitBossTurnTime;
			if(PreGame.GetGameOption("GAMEOPTION_PITBOSS") == 1) then
				turnTimerStr = turnTimerStr .. " " .. hoursStr;
			else
				turnTimerStr = turnTimerStr .. " " .. secondsStr;
			end
		end
		Controls.TurnTimer:SetText(turnTimerStr);	
	else
		Controls.TurnTimer:SetHide(true);
	end
			
	-- Set Start Era
--	Controls.StartEraLabel:SetText( Locale.ConvertTextKey("TXT_KEY_START_ERA", Locale.ConvertTextKey(GameInfo.Eras[ PreGame.GetEra() ].Description)));
	local eraInfo = GameInfo.Eras[PreGame.GetEra()];
	if(eraInfo == nil) then
		Controls.StartEraLabel:SetText( Locale.ConvertTextKey("TXT_KEY_MISC_UNKNOWN") );
	else
		Controls.StartEraLabel:SetText( Locale.ConvertTextKey( GameInfo.Eras[ PreGame.GetEra() ].Description ) );		
	end
	
	-- Set Turn Mode
	local turnModeStr = GetTurnModeStr();
	Controls.TurnModeLabel:LocalizeAndSetText(turnModeStr);
	Controls.TurnModeLabel:LocalizeAndSetToolTip(GetTurnModeToolTipStr(turnModeStr));

	-- Set Game Map Type
	if( not PreGame.IsRandomMapScript() ) then   
		local mapScriptFileName = Locale.ToLower(PreGame.GetMapScript());
		local mapScript = nil;
        
		for row in GameInfo.MapScripts{FileName = mapScriptFileName} do
			mapScript = row;
			break;
		end
		
		if(mapScript ~= nil) then
			Controls.MapTypeLabel:LocalizeAndSetText( mapScript.Name );
			Controls.MapTypeLabel:LocalizeAndSetToolTip( mapScript.Description );
		else
			local mapInfo = UI.GetMapPreview(mapScriptFileName);
			if(mapInfo ~= nil) then
				Controls.MapTypeLabel:LocalizeAndSetText(mapInfo.Name);
				Controls.MapTypeLabel:LocalizeAndSetToolTip(mapInfo.Description);
			else
				-- print("Cannot get info for map or map script - " .. tostring(mapScriptFileName));
				local fileTitle = Path.GetFileName(PreGame.GetMapScript());
				if (fileTitle ~= nil) then
					Controls.MapTypeLabel:SetText("[COLOR_RED]" .. fileTitle .. "[ENDCOLOR]");
					Controls.MapTypeLabel:LocalizeAndSetToolTip("TXT_KEY_FILE_INFO_NOT_FOUND");
				end
			end	
		end
	end
    
	if(PreGame.IsRandomMapScript()) then
		Controls.MapTypeLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_MAP_SCRIPT" );
		Controls.MapTypeLabel:LocalizeAndSetToolTip( "TXT_KEY_RANDOM_MAP_SCRIPT_HELP" );
	end
	
	-- Set Map Size
	if(not PreGame.IsRandomWorldSize() ) then
		info = GameInfo.Worlds[ PreGame.GetWorldSize() ];
		Controls.MapSizeLabel:LocalizeAndSetText( info.Description );
		Controls.MapSizeLabel:LocalizeAndSetToolTip( info.Help );
	else
		Controls.MapSizeLabel:LocalizeAndSetText( "TXT_KEY_RANDOM_MAP_SIZE" );
		Controls.MapSizeLabel:LocalizeAndSetToolTip( "TXT_KEY_RANDOM_MAP_SIZE_HELP" );
	end
	
    -- Set Game Pace Slot
    info = GameInfo.GameSpeeds[ PreGame.GetGameSpeed() ];
	Controls.GameSpeedLabel:LocalizeAndSetText( info.Description );
	Controls.GameSpeedLabel:LocalizeAndSetToolTip( info.Help );
	
	-- Game Options
	g_AdvancedOptionIM:ResetInstances();
	g_AdvancedOptionsList = {};
	
    local count = 1;
    -- When there's 8 or more players connected to us (9 player game), warn that it's an unsupported game.
    
    local totalPlayers = 0;
    for i = 0, GameDefines.MAX_MAJOR_CIVS do
        if( PreGame.GetSlotStatus( i ) == SlotStatus.SS_COMPUTER or PreGame.GetSlotStatus( i ) == SlotStatus.SS_TAKEN ) then
			if( PreGame.GetSlotClaim( i ) == SlotClaim.SLOTCLAIM_ASSIGNED ) then
				totalPlayers = totalPlayers + 1;
			end
		end
	end

	-- Is it a private game?
    if(PreGame.IsPrivateGame()) then
		local controlTable = g_AdvancedOptionIM:GetInstance();
		g_AdvancedOptionsList[count] = controlTable;
		controlTable.Text:LocalizeAndSetText("TXT_KEY_MULTIPLAYER_PRIVATE_GAME");
		count = count + 1;
    end
	
    if(totalPlayers > 8) then
		local controlTable = g_AdvancedOptionIM:GetInstance();
		g_AdvancedOptionsList[count] = controlTable;
		controlTable.Text:LocalizeAndSetText("TXT_KEY_MULTIPLAYER_UNSUPPORTED_NUMBER_OF_PLAYERS");
		count = count + 1;
    end
    
    for option in GameInfo.GameOptions{Visible = 1} do	
			if( option.Type ~= "GAMEOPTION_END_TURN_TIMER_ENABLED" 
					and option.Type ~= "GAMEOPTION_SIMULTANEOUS_TURNS"
					and option.Type ~= "GAMEOPTION_DYNAMIC_TURNS") then 
				local savedValue = PreGame.GetGameOption(option.Type);
				if(savedValue ~= nil and savedValue == 1) then
					local controlTable = g_AdvancedOptionIM:GetInstance();
					g_AdvancedOptionsList[count] = controlTable;
					controlTable.Text:LocalizeAndSetText(option.Description);
					count = count + 1;
				end
			end
		end

		-- Tech cost free cities is a number, always listed (SkirmScienceCost.lua)
		local controlTable = g_AdvancedOptionIM:GetInstance();
		g_AdvancedOptionsList[count] = controlTable;
		controlTable.Text:LocalizeAndSetText("TXT_KEY_SKIRM_SCIENCE_COST_CITIES_SUMMARY", GetScienceCostCitiesOption());
		count = count + 1;
		
		-- Update scrollable panel
		Controls.AdvancedOptions:CalculateSize();
		Controls.GameOptionsSummary:CalculateInternalSize();
end


-- CURSORSTART: civ picker search inside GenericPullDown popup (InstanceOne buttons unchanged)
local g_AllCivEntries = nil;
local g_CivPulldownSearchText = {};
local g_CivPulldownCivButtons = {};
local g_CivPulldownCallbackRegistered = {};
local g_CivPulldownPicksKey = {}; -- SkirmDraft.GetKey of the entries each civ pulldown shows

local function BuildAllCivEntries()
	if( g_AllCivEntries ~= nil ) then
		return g_AllCivEntries;
	end

	local civEntries = {};
	for row in DB.Query([[SELECT 
							Civilizations.ID as CivID, 
							Civilizations.Description as CivDescription, 
							Civilizations.ShortDescription as CivShortDescription,
							Leaders.Description as LeaderDescription
							FROM Civilizations, Leaders, Civilization_Leaders
							WHERE
								Civilizations.Playable = 1 AND
								Civilizations.Type = Civilization_Leaders.CivilizationType AND
								Leaders.Type = Civilization_Leaders.LeaderheadType
						]]) do

		local title = Locale.Lookup( "TXT_KEY_RANDOM_LEADER_CIV", Locale.Lookup( row.LeaderDescription ), Locale.Lookup( row.CivShortDescription ) );
		local description = Locale.Lookup( row.CivDescription );
		local searchText = Locale.ToLower( title .. " " .. description );

		table.insert( civEntries, { ID = row.CivID, Title = title, Description = description, SearchText = searchText } );
	end

	table.sort( civEntries, function( a, b ) return Locale.Compare( a.Title, b.Title ) == -1; end );
	g_AllCivEntries = civEntries;
	return civEntries;
end

local function FindCivEntry( civID )
	for _, entry in ipairs( BuildAllCivEntries() ) do
		if( entry.ID == civID ) then
			return entry;
		end
	end

	return nil;
end

local function CivEntryMatchesFilter( entry, filterText )
	if( filterText == nil or filterText == "" ) then
		return true;
	end

	local lowerFilter = Locale.ToLower( filterText );
	if( string.find( entry.SearchText, lowerFilter, 1, true ) ~= nil ) then
		return true;
	end

	return false;
end

local function AddCivPulldownButtonEntry( pullDown, playerID, civID, title, description )
	local controlTable = {};
	pullDown:BuildEntry( "InstanceOne", controlTable );

	controlTable.Button:SetVoids( playerID, civID );
	controlTable.Button:SetText( title );

	local bw, bh = ( controlTable.Button:GetSizeVal() - 20 );
	local textControl = controlTable.Button:GetTextControl();
	textControl:SetTruncateWidth( bw );

	controlTable.Button:SetToolTipString( description );
	-- Right click: the Civilopedia page of this civ (OpenPediaForCiv), without picking it.
	if( civID >= 0 ) then
		controlTable.Button:RegisterCallback( Mouse.eRClick, function()
			OpenPediaForCiv( civID );
		end );
	end
	return controlTable.Button;
end

local function ApplyCivPulldownFilter( pullDown )
	local filterText = g_CivPulldownSearchText[ pullDown ] or "";
	local civButtons = g_CivPulldownCivButtons[ pullDown ];

	if( civButtons == nil ) then
		return;
	end

	for i, item in ipairs( civButtons ) do
		item.Button:SetHide( not CivEntryMatchesFilter( item.Entry, filterText ) );
	end
end

local function BuildCivPulldownEntries( pullDown, playerID, picks )
	local filterText = g_CivPulldownSearchText[ pullDown ] or "";

	pullDown:ClearEntries();
	g_CivPulldownCivButtons[ pullDown ] = {};

	-- Draft picks (SkirmDraftPicks.lua): only the drafted civs and the mirror, without search and random.
	if( picks ~= nil ) then
		for _, pick in ipairs( SkirmDraft.GetEntries( picks ) ) do
			local entry = FindCivEntry( pick.CivID );
			if( entry ~= nil ) then
				local title = pick.bMirror and ( "Mirror: " .. entry.Title ) or entry.Title;
				AddCivPulldownButtonEntry( pullDown, playerID, entry.ID, title, entry.Description );
			end
		end
		pullDown:CalculateInternals();
		return;
	end

	local searchTable = {};
	pullDown:BuildEntry( "CivSearchEntry", searchTable );
	if( searchTable.Button ~= nil ) then
		searchTable.Button:SetVoids( playerID, CIV_PULLDOWN_SEARCH_VOID );
		searchTable.Button:SetText( "" );
	end
	if( searchTable.SearchEdit ~= nil ) then
		searchTable.SearchEdit:SetText( filterText );
		searchTable.SearchEdit:RegisterCallback(
			function( text )
				if( ValidateText ~= nil and text ~= nil and text ~= "" and not ValidateText( text ) ) then
					return;
				end
				if( g_CivPulldownSearchText[ pullDown ] == text ) then
					return;
				end
				g_CivPulldownSearchText[ pullDown ] = text;
				ApplyCivPulldownFilter( pullDown );
			end
		);
	end

	AddCivPulldownButtonEntry( pullDown, playerID, -1, Locale.Lookup( "TXT_KEY_RANDOM_LEADER" ), Locale.Lookup( "TXT_KEY_RANDOM_LEADER_HELP" ) );

	for i, entry in ipairs( BuildAllCivEntries() ) do
		local button = AddCivPulldownButtonEntry( pullDown, playerID, entry.ID, entry.Title, entry.Description );
		table.insert( g_CivPulldownCivButtons[ pullDown ], { Button = button, Entry = entry } );
	end

	ApplyCivPulldownFilter( pullDown );
	pullDown:CalculateInternals();
end
-- CURSOREND

-------------------------------------------------
-------------------------------------------------
function PopulateCivPulldown( pullDown, playerID )
	g_CivPulldownSearchText[ pullDown ] = "";
	g_CivPulldownPicksKey[ pullDown ] = SkirmDraft.GetKey( nil );
	BuildCivPulldownEntries( pullDown, playerID );

	if( not g_CivPulldownCallbackRegistered[ pullDown ] ) then
		pullDown:RegisterSelectionCallback( CivSelected );
		g_CivPulldownCallbackRegistered[ pullDown ] = true;
	end
end

-------------------------------------------------
-- Draft picks (SkirmDraftPicks.lua): rebuilds a civ pulldown when the civs the player may pick
-- change, and back to all civs when the limit ends. Returns the picks, nil for a free pick.
-------------------------------------------------
function UpdateCivPulldownPicks( pullDown, selectionIndex, playerID )
	local picks = SkirmDraft.GetPicks( playerID );
	local key = SkirmDraft.GetKey( picks );
	if( g_CivPulldownPicksKey[ pullDown ] ~= key ) then
		g_CivPulldownPicksKey[ pullDown ] = key;
		g_CivPulldownSearchText[ pullDown ] = "";
		BuildCivPulldownEntries( pullDown, selectionIndex, picks );
	end

	return picks;
end


-------------------------------------------------
-- TODO: This only gets called once.  We need something more dynamic.
-------------------------------------------------
function PopulateInvitePulldown( pullDown, playerID )

	local controlTable = {};
	
	pullDown:ClearEntries();
	
	pullDown:BuildEntry( "InstanceOne", controlTable );

	controlTable.Button:SetText( Locale.ConvertTextKey("TXT_KEY_AI_NICKNAME") );
	controlTable.Button:SetVoids( playerID, -1 );

	local friendList = Matchmaking.GetFriendList();

	if friendList then

		-- Populate with Steam friends.
		for i = 1, #friendList do

			local controlTable = {};
			pullDown:BuildEntry( "InstanceOne", controlTable );

			controlTable.Button:SetText( "Invite " .. friendList[i].playerName );
			controlTable.Button:SetVoids( playerID, friendList[i].steamID );

		end

	end

	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( InviteSelected );

end


-------------------------------------------------
-------------------------------------------------
function PopulateTeamPulldown( pullDown, playerID )

	local playerTable = Matchmaking.GetPlayerList();
	local count = 0;

	pullDown:ClearEntries();

	-- Display Each Player
	if playerTable then
    	count = #playerTable;
		
		for i = 1, count, 1 do

			local controlTable = {};
			pullDown:BuildEntry( "InstanceOne", controlTable );
			
			controlTable.Button:SetText( Locale.ConvertTextKey("TXT_KEY_MULTIPLAYER_DEFAULT_TEAM_NAME", i) );
			controlTable.Button:SetVoids( playerID, i-1 ); -- TODO: playerID is really more like the slot position.

		end

		pullDown:CalculateInternals();
		pullDown:RegisterSelectionCallback( OnSelectTeam );
	end

end


-------------------------------------------------
-------------------------------------------------
function PopulateHandicapPulldown( pullDown, playerID )

	pullDown:ClearEntries();

	for info in GameInfo.HandicapInfos() do
		if ( info.Type ~= "HANDICAP_AI_DEFAULT" ) then
			local controlTable = {};
			pullDown:BuildEntry( "InstanceOne", controlTable );

			controlTable.Button:SetText( Locale.ConvertTextKey(info.Description) );
			controlTable.Button:LocalizeAndSetToolTip(info.Help);
			controlTable.Button:SetVoids( playerID, info.ID );
		end
	end    

	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnHandicapTeam );

end

-------------------------------------------------
-------------------------------------------------
function PopulateSlotTypePulldown( pullDown, playerID, slotTypeOptions )

	pullDown:ClearEntries();
	
	local controlTable = {};
	local createEntry;
	for i, typeName in ipairs(slotTypeOptions) do
		controlTable = {};
		createEntry = true;
		
		if(PreGame.IsHotSeatGame()) then
			if(typeName == "TXT_KEY_SLOTTYPE_HUMANREQ") then
				-- "Human Required" slot type is the "Human" slot type in hotseat mode.
				typeName = "TXT_KEY_PLAYER_TYPE_HUMAN";
			elseif(typeName == "TXT_KEY_SLOTTYPE_OBSERVER") then
				-- observer mode not allowed in hotseat mode.
				createEntry = false;
			elseif(typeName == "TXT_KEY_SLOTTYPE_OPEN") then
				-- open mode is redundent in hotseat mode.
				createEntry = false;
			end
		elseif(Network.IsPlayerConnected(playerID)) then
			-- player is actively occupying this slot
			if(typeName == "TXT_KEY_SLOTTYPE_OPEN") then
				-- transform open slottype position to human (for changing from an observer to normal human player)
				typeName = "TXT_KEY_PLAYER_TYPE_HUMAN";
			elseif(typeName == "TXT_KEY_SLOTTYPE_CLOSED" or typeName == "TXT_KEY_SLOTTYPE_AI") then
				-- Don't allow those types on human occupied slots.
				createEntry = false;
			end
		end
				
		if(createEntry == true) then
			pullDown:BuildEntry( "InstanceOne", controlTable );
					
			controlTable.Button:SetText( Locale.ConvertTextKey(typeName) );
			controlTable.Button:LocalizeAndSetToolTip( g_slotTypeData[typeName].tooltip );
			controlTable.Button:SetVoids( playerID, g_slotTypeData[typeName].index );	
		end
	end

	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnSlotType);

end


--------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------
-- Slot Type 
--------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------
-------------------------------------------------
function GetSlotTypeString( playerID )
	-- print("GetSlotTypeString playerID: " .. playerID .. " GetSlotStatus: " .. PreGame.GetSlotStatus(playerID) .. " GetSlotClaim: " .. PreGame.GetSlotClaim(playerID));
	if(PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_COMPUTER) then
		return "TXT_KEY_SLOTTYPE_AI";
	elseif(PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_OBSERVER) then
		return "TXT_KEY_SLOTTYPE_OBSERVER";
	elseif(PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_CLOSED) then
		return "TXT_KEY_SLOTTYPE_CLOSED";
	elseif(PreGame.GetSlotStatus( playerID ) == SlotStatus.SS_TAKEN) then
		return "TXT_KEY_PLAYER_TYPE_HUMAN";	
	elseif(PreGame.GetSlotClaim( playerID ) == SlotClaim.SLOTCLAIM_RESERVED) then
		if ( PreGame.IsHotSeatGame() ) then
			-- reserved slots are human players in hotseat mode.
			return "TXT_KEY_PLAYER_TYPE_HUMAN";
		else
			-- In normal multiplayer, reserved slots in the staging room indicate that this slot must be occupied by a human player for the game to start.                   
			return "TXT_KEY_SLOTTYPE_HUMANREQ";
    end
	end
		
	return "TXT_KEY_SLOTTYPE_OPEN";
end


--------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------
-- Chat
--------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------

-------------------------------------------------
-------------------------------------------------
local bFlipper = false;
function AddChatLine( text )
	local controlTable = {};
	ContextPtr:BuildInstanceForControl( "ChatEntry", controlTable, Controls.ChatStack );

	table.insert( g_ChatInstances, controlTable );
	if( #g_ChatInstances > 100 ) then

		Controls.ChatStack:ReleaseChild( g_ChatInstances[ 1 ].Box );
		table.remove( g_ChatInstances, 1 );
	end

	controlTable.String:SetText( text );
	controlTable.Box:SetSizeY( controlTable.String:GetSizeY() + 15 );
	controlTable.Box:ReprocessAnchoring();

	if( bFlipper ) then
		controlTable.Box:SetColorChannel( 3, 0.4 );
	end
	bFlipper = not bFlipper;

	Events.AudioPlay2DSound( "AS2D_IF_MP_CHAT_DING" );

	Controls.ChatStack:CalculateSize();
	Controls.ChatScroll:CalculateInternalSize();
	Controls.ChatScroll:SetScrollValue( 1 );
end

-- Lines that arrive while the Civilopedia is open are added too and show when it closes.
function OnChat( fromPlayer, toPlayer, text, eTargetType )
	if( SkirmPatch_OnChat( fromPlayer, text ) ) then
		return;	-- a patch check line (SkirmPatchCheck.lua), not for the chat panel
	end
	if( SkirmReady_OnChat( fromPlayer, text ) ) then
		return;	-- a waiting-to-ready line (SkirmReadyGuard.lua)
	end
	if( ( ContextPtr:IsHidden() == false or g_bPediaOpen ) and m_PlayerNames[ fromPlayer ] ~= nil ) then
		AddChatLine( m_PlayerNames[ fromPlayer ] .. ": " .. text );
	end
end
Events.GameMessageChat.Add( OnChat );

-- Chat line only the local player sees, in the colors the text sets (the patch check's notes).
function AddChatNote( text )
	if( ContextPtr:IsHidden() == false or g_bPediaOpen ) then
		AddChatLine( text );
	end
end

-- Chat line only the local player sees.
function AddLobbyNote( text )
	if( ContextPtr:IsHidden() == false or g_bPediaOpen ) then
		AddChatLine( "[COLOR_WARNING_TEXT]" .. text .. "[ENDCOLOR]" );
	end
end

-- Draft picks (SkirmDraftPicks.lua): a ready player whose civ is no longer allowed (reroll, or the
-- mirrored opponent picked another civ) is set back to not ready.
function CheckLocalDraftPick()
	local playerID = Matchmaking.GetLocalID();
	if( PreGame.IsReady( playerID ) and not SkirmDraft.IsPickValid( playerID ) ) then
		PreGame.SetReady( playerID, false );
		Network.BroadcastPlayerInfo();
		AddLobbyNote( SkirmDraft.GetNotReadyText( playerID, true ) );
	end
end


-------------------------------------------------
-------------------------------------------------
function SendChat( text )
    if( string.len( text ) > 0 ) then
        Network.SendChat( text );
    end
    Controls.ChatEntry:ClearString();
end
Controls.ChatEntry:RegisterCallback( SendChat );


----------------------------------------------------------------
----------------------------------------------------------------
function OnEnable( bIsCheck, slotNumber )
	local playerID = GetPlayerIDBySelectionIndex( slotNumber );

	local bCanEnableAISlots = PreGame.GetMultiplayerAIEnabled();
	
	if(bCanEnableAISlots) then
		if( bIsCheck ) then
    		PreGame.SetSlotStatus( playerID, SlotStatus.SS_COMPUTER );
    		PreGame.SetHandicap( playerID, 1 );
			if ( PreGame.IsHotSeatGame() ) then
				-- Reset so the player can force a rebuild
				PreGame.SetNickName( playerID, "" );
				PreGame.SetLeaderName( playerID, "" );
				PreGame.SetCivilizationDescription( playerID, "" );
				PreGame.SetCivilizationShortDescription( playerID, "" );
				PreGame.SetCivilizationAdjective( playerID, "" );
			end
		else
    		PreGame.SetSlotStatus( playerID, SlotStatus.SS_CLOSED );
		end
	end

	-- CURSORSTART
	if( bCanEnableAISlots and bIsCheck ) then
		SetDefaultSkirmishTeam( playerID );
	end
	-- CURSOREND

    UpdateDisplay();
    Network.BroadcastPlayerInfo();
end


----------------------------------------------------------------
----------------------------------------------------------------
function OnLock( bIsCheck, slotNumber )

	local playerID = GetPlayerIDBySelectionIndex( slotNumber );
	
    if( bIsCheck ) then
    	PreGame.SetSlotClaim( playerID, SlotClaim.SLOTCLAIM_RESERVED );
	else
    	PreGame.SetSlotClaim( playerID, SlotClaim.SLOTCLAIM_UNASSIGNED );
	end

    UpdateDisplay();
end

----------------------------------------------------------------
-- create the slots
----------------------------------------------------------------
function CreateSlots()
	for i = 1, GameDefines.MAX_MAJOR_CIVS, 1 do

		local instance = {};
		ContextPtr:BuildInstanceForControl( "PlayerSlot", instance, Controls.SlotStack );
		instance.Root:SetHide( true );
	    
		instance.LockCheck:RegisterCheckHandler( OnLock );
		instance.EnableCheck:RegisterCheckHandler( OnEnable );
		instance.EnableCheck:SetVoid1( i );
		instance.KickButton:RegisterCallback( Mouse.eLClick, OnKickPlayer );
		instance.KickButton:SetVoid1( i );
		instance.EditButton:RegisterCallback( Mouse.eLClick, OnEditPlayer );
		instance.EditButton:SetVoid1( i );
		instance.SwapButton:RegisterCallback( Mouse.eLClick, OnSwapPlayer );
		instance.SwapButton:SetVoid1( i );
		instance.CivPediaButton:RegisterCallback( Mouse.eLClick, OnCivPediaClicked );
		instance.CivPediaButton:SetVoid1( i );
		instance.CivPediaButton:SetToolTipString( CIV_PEDIA_BUTTON_TOOLTIP );

		-- CURSORSTART
		if( instance.ReadyCheck ~= nil ) then
			instance.ReadyCheck:RegisterCheckHandler( OnSlotReadyCheck );
			instance.ReadyCheck:SetVoid1( i );
			instance.ReadyCheck:SetHide( true );
		end
		-- CURSOREND
	    
		m_SlotInstances[i] = instance;
	end
end

----------------------------------------------------------------
-- build the slots
----------------------------------------------------------------
function BuildSlots()
	for i = 1, GameDefines.MAX_MAJOR_CIVS, 1 do

		local instance = m_SlotInstances[i];
		instance.Root:SetHide( true );
	    
		PopulateCivPulldown( instance.CivPulldown, i );
		PopulateInvitePulldown( instance.InvitePulldown, i );
		PopulateTeamPulldown( instance.TeamPulldown, i );
		PopulateHandicapPulldown( instance.HandicapPulldown, i );

		instance.EnableCheck:SetVoid1( i );
		instance.KickButton:SetVoid1( i );
		instance.EditButton:SetVoid1( i );
	    
	end

	-- Setup Local Slot
	PopulateCivPulldown( Controls.CivPulldown, 0 );
	PopulateTeamPulldown( Controls.TeamPulldown, 0 );
	PopulateHandicapPulldown( Controls.HandicapPulldown, 0 );
end

-------------------------------------------------
-------------------------------------------------
function OnDLCChanged()
	g_AllCivEntries = nil;
	g_CivPulldownCivButtons = {};
    if( ContextPtr:IsHidden() == false ) then
        ValidateCivSelections();
	   	BuildSlots();		-- Populate the civs for the slots.  This can change so it must be done every time.
		UpdateDisplay();
	end
end
Events.AfterModsDeactivate.Add( OnDLCChanged );

-------------------------------------------------
-------------------------------------------------
function OnVersionMismatch( iPlayerID, playerName, bIsHost )
    if( bIsHost ) then
        Events.FrontEndPopup.CallImmediate( Locale.ConvertTextKey( "TXT_KEY_MP_VERSION_MISMATCH_FOR_HOST", playerName ) );
    	Matchmaking.KickPlayer( iPlayerID );
    else
        Events.FrontEndPopup.CallImmediate( Locale.ConvertTextKey( "TXT_KEY_MP_VERSION_MISMATCH_FOR_PLAYER" ) );
        HandleExitRequest();
    end
end
Events.PlayerVersionMismatchEvent.Add( OnVersionMismatch );


-----------------------------------------------------------------
-- Adjust for resolution
-----------------------------------------------------------------
function AdjustScreenSize()
    local _, screenY = UIManager:GetScreenSizeVal();
    
    local TOP_COMPENSATION = 52 + ((screenY - 768) * 0.3 );
    local TOP_FRAME = 108;
    local BOTTOM_COMPENSATION = 240;

	if ( Controls.ChatBox:IsHidden() ) then
		BOTTOM_COMPENSATION = 80;
	end
	
    Controls.MainGrid:SetSizeY( screenY - TOP_COMPENSATION );
    
    -- CURSORSTART
    ApplyStagingRoomListLayout();
    ApplyTierDraftPanelLayout();
    -- CURSOREND

    Controls.GameOptionsSummary:SetSizeY( screenY - TOP_COMPENSATION - BOTTOM_COMPENSATION - TOP_FRAME - 8 );
    Controls.GameOptionsSummary:CalculateInternalSize();
    
    Controls.VerticalTrim:SetSizeY( screenY - TOP_COMPENSATION - BOTTOM_COMPENSATION - TOP_FRAME );
end


-------------------------------------------------
-------------------------------------------------
function OnUpdateUI( type, tag, iData1, iData2, strData1 )
    if( type == SystemUpdateUIType.ScreenResize ) then
        AdjustScreenSize();
    end
end
Events.SystemUpdateUI.Add( OnUpdateUI );

-------------------------------------------------
function OnAbandoned(eReason)
	if( UI.GetCurrentGameState() == GameStateTypes.CIV5_GS_MAIN_MENU ) then
		-- Still in the front end
		if (eReason == NetKicked.BY_HOST) then
			Events.FrontEndPopup.CallImmediate( "TXT_KEY_MP_KICKED" );
		elseif (eReason == NetKicked.NO_HOST) then
			Events.FrontEndPopup.CallImmediate( "TXT_KEY_MP_HOST_LOST" );
		else
			Events.FrontEndPopup.CallImmediate( "TXT_KEY_MP_NETWORK_CONNECTION_LOST");
		end
		HandleExitRequest();
	end
end
Events.MultiplayerGameAbandoned.Add( OnAbandoned );

-------------------------------------------------
-- Civ to show when the Civilopedia opens: nil = where it was, -1 = Civilizations home page.
local g_PendingPediaCivID = nil;

Controls.CivilopediaButton:RegisterCallback( Mouse.eLClick, function()
	g_PendingPediaCivID = nil;
	g_bPediaOpen = true;
	UIManager:QueuePopup(Controls.Civilopedia, PopupPriority.HallOfFame);
end);

-------------------------------------------------
-- Click on a slot's leader portrait or civ icon, or right click on a civ in a civ list: the Civilopedia
-- opens on that civ. The Civilopedia context is only loaded when it first shows (DeferLoad), so the civ
-- waits here until it says it is shown (SkirmPediaShown) and is then sent with SkirmPediaSelectCiv.
-------------------------------------------------
function OpenPediaForCiv( civID )
	if( civID == nil or civID < 0 or GameInfo.Civilizations[ civID ] == nil ) then
		civID = -1;
	end
	g_PendingPediaCivID = civID;
	g_bPediaOpen = true;
	UIManager:QueuePopup(Controls.Civilopedia, PopupPriority.HallOfFame);
end

function OnCivPediaClicked( selectionIndex )
	local playerID = GetPlayerIDBySelectionIndex( selectionIndex );
	local civID = -1;
	if( playerID ~= nil and playerID >= 0 ) then
		local slotStatus = PreGame.GetSlotStatus( playerID );
		if( slotStatus == SlotStatus.SS_COMPUTER or slotStatus == SlotStatus.SS_TAKEN ) then
			civID = PreGame.GetCivilization( playerID );
		end
	end
	OpenPediaForCiv( civID );
end
Controls.CivPediaButton:SetVoid1( 0 );
Controls.CivPediaButton:RegisterCallback( Mouse.eLClick, OnCivPediaClicked );
Controls.CivPediaButton:SetToolTipString( CIV_PEDIA_BUTTON_TOOLTIP );

LuaEvents.SkirmPediaShown.Add( function()
	if( g_PendingPediaCivID ~= nil ) then
		local civID = g_PendingPediaCivID;
		g_PendingPediaCivID = nil;
		LuaEvents.SkirmPediaSelectCiv( civID );
	end
end );

-- ====== Tier lists ======
-- The lists are in SkirmCivTiers.lua (shared with the Civilopedia).

local scivs = SkirmCivTiers.S;
local acivs = SkirmCivTiers.A;
local bcivs = SkirmCivTiers.B;
local ccivs = SkirmCivTiers.C;
local dcivs = SkirmCivTiers.D;
local fcivs = SkirmCivTiers.F;

-- Tier pool map used by tiered drafter button callback.
local g_TierPools = {
    S = scivs,
    A = acivs,
    B = bcivs,
    C = ccivs,
    D = dcivs,
    F = fcivs
}

-- ====== Helpers ======

-- Get N unique random civs from a given list
local function GetRandomCivsFromList(list, count)
    local pool = {}
    for i, v in ipairs(list) do
        pool[i] = v
    end

    local chosen = {}
    local maxCount = math.min(count, #pool)

    for i = 1, maxCount do
        local idx = math.random(#pool)
        table.insert(chosen, pool[idx])
        table.remove(pool, idx)
    end

    return chosen
end

-- CURSORSTART
local function NormalizeGameOptionInt( value )
	if( value == nil ) then
		return nil;
	end

	return tonumber( value );
end

-- Combined generator of L'Ecuyer (1988). Civ V's Lua 5.1 computes with doubles, which are exact only up
-- to 2^53; every product here stays below 2^47, so the numbers are exact and evenly spread on every
-- machine. (The former generator multiplied up to 2.4e18, lost its low bits and drafted some civs four
-- times as often as others.) Returns numbers from 1 to 2147483562, after skipping the first ones.
local DRAFT_RNG_M1, DRAFT_RNG_A1 = 2147483563, 40014;
local DRAFT_RNG_M2, DRAFT_RNG_A2 = 2147483399, 40692;
local DRAFT_RNG_WARMUP = 10;

local function CreateTierDraftRNG( seed, skip )
	local state = NormalizeGameOptionInt( seed ) or 0;
	local s1 = 1 + state % ( DRAFT_RNG_M1 - 1 );
	local s2 = 1 + state % ( DRAFT_RNG_M2 - 1 );

	local function nextRand()
		s1 = ( s1 * DRAFT_RNG_A1 ) % DRAFT_RNG_M1;
		s2 = ( s2 * DRAFT_RNG_A2 ) % DRAFT_RNG_M2;
		local value = s1 - s2;
		if( value < 1 ) then
			value = value + DRAFT_RNG_M1 - 1;
		end
		return value;
	end

	for i = 1, DRAFT_RNG_WARMUP + ( skip or 0 ) do
		nextRand();
	end
	return nextRand;
end

-- Random numbers for the host's drafts. Only the host draws: it stores the draft in game options, and
-- the other players read it from there.
local g_DraftRand = nil;

local function DraftRand()
	if( g_DraftRand == nil ) then
		local seed = math.random( 1, 2147483646 );
		local ok, now = pcall( function() return os.time(); end );
		if( ok and tonumber( now ) ~= nil ) then
			seed = ( seed + tonumber( now ) ) % 2147483646 + 1;
		end
		g_DraftRand = CreateTierDraftRNG( seed );
	end

	return g_DraftRand();
end

local function GameRankValueFromTierKey( tierKey )
	for rankIndex, rankKey in ipairs( g_GameRankTierOrder ) do
		if( rankKey == tierKey ) then
			return rankIndex;
		end
	end

	return nil;
end

local function GameRankTierKeyFromValue( rankValue )
	rankValue = NormalizeGameOptionInt( rankValue );
	if( rankValue == nil or rankValue < 1 or rankValue > #g_GameRankTierOrder ) then
		return nil;
	end

	return g_GameRankTierOrder[ rankValue ];
end

local function RollGameRankTierKeyFromSeed( seed )
	seed = NormalizeGameOptionInt( seed );
	if( seed == nil or seed <= 0 ) then
		return nil;
	end

	local nextRand = CreateTierDraftRNG( seed + MALROS_GAME_RANK_ROLL_SALT );
	local totalWeight = 0;
	local middleIndexLow = math.floor( ( #g_GameRankTierOrder + 1 ) / 2 );
	local middleIndexHigh = math.ceil( ( #g_GameRankTierOrder + 1 ) / 2 );
	local weights = {};

	for rankIndex = 1, #g_GameRankTierOrder do
		local weight = 1;
		if( rankIndex == middleIndexLow or rankIndex == middleIndexHigh ) then
			weight = 2;
		end
		weights[ rankIndex ] = weight;
		totalWeight = totalWeight + weight;
	end

	local rawRand = nextRand();
	local roll = math.floor( ( rawRand / 2147483647 ) * totalWeight ) + 1;
	if( roll < 1 ) then
		roll = 1;
	elseif( roll > totalWeight ) then
		roll = totalWeight;
	end
	local running = 0;
	local rankIndex = 1;
	for i = 1, #weights do
		running = running + weights[ i ];
		if( roll <= running ) then
			rankIndex = i;
			break;
		end
	end

	return g_GameRankTierOrder[ rankIndex ];
end

local function GetGameRankTierKeyForSeed( seed )
	seed = NormalizeGameOptionInt( seed );
	if( seed == nil or seed <= 0 ) then
		return nil;
	end

	return RollGameRankTierKeyFromSeed( seed );
end

local function GetSyncedGameRankTierKey( seed )
	seed = NormalizeGameOptionInt( seed );
	if( seed == nil or seed <= 0 ) then
		seed = NormalizeGameOptionInt( PreGame.GetGameOption( MALROS_TIER_DRAFT_SEED_OPTION ) );
	end

	if( seed == nil or seed <= 0 ) then
		return nil;
	end

	local rankValue = NormalizeGameOptionInt( PreGame.GetGameOption( MALROS_GAME_RANK_OPTION ) );
	local rankKeyFromOption = GameRankTierKeyFromValue( rankValue );
	local rankKeyFromSeed = GetGameRankTierKeyForSeed( seed );

	if( rankKeyFromOption ~= nil ) then
		return rankKeyFromOption;
	end

	return rankKeyFromSeed;
end

local function IsTierAllowedForGameRank( tierKey, gameRankKey )
	local tierIndex = g_TierDraftTierIndex[ tierKey ];
	local gameRankIndex = g_TierDraftTierIndex[ gameRankKey ];

	if( tierIndex == nil or gameRankIndex == nil ) then
		return false;
	end

	return math.abs( tierIndex - gameRankIndex ) <= MALROS_TIER_DISTANCE_LIMIT;
end

local function BuildFilteredTierPoolsForGameRank( gameRankKey )
	local filteredPools = {};

	if( g_TierPools == nil or gameRankKey == nil ) then
		return filteredPools;
	end

	for _, tierKey in ipairs( g_TierDraftTierOrder ) do
		if( IsTierAllowedForGameRank( tierKey, gameRankKey ) ) then
			filteredPools[ tierKey ] = g_TierPools[ tierKey ];
		else
			filteredPools[ tierKey ] = {};
		end
	end

	return filteredPools;
end

local function BuildAllowedCivPoolForGameRank( gameRankKey )
	local pooledCivs = {};
	local seenCivs = {};

	if( g_TierPools == nil or gameRankKey == nil ) then
		return pooledCivs;
	end

	for _, tierKey in ipairs( g_TierDraftTierOrder ) do
		if( IsTierAllowedForGameRank( tierKey, gameRankKey ) ) then
			local tierList = g_TierPools[ tierKey ];
			if( tierList ~= nil ) then
				for _, civName in ipairs( tierList ) do
					if( seenCivs[ civName ] == nil ) then
						seenCivs[ civName ] = true;
						table.insert( pooledCivs, civName );
					end
				end
			end
		end
	end

	return pooledCivs;
end

local function GetWeightedRandomTierKeyOrdered( tierPools, nextRand )
	local totalWeight = 0;

	for _, tierKey in ipairs( g_TierDraftTierOrder ) do
		local list = tierPools[ tierKey ];
		local w = ( list and #list ) or 0;
		if( w > 0 ) then
			totalWeight = totalWeight + w;
		end
	end

	if( totalWeight <= 0 ) then
		return nil;
	end

	local roll = ( nextRand() % totalWeight ) + 1;
	local running = 0;

	for _, tierKey in ipairs( g_TierDraftTierOrder ) do
		local list = tierPools[ tierKey ];
		local w = ( list and #list ) or 0;
		if( w > 0 ) then
			running = running + w;
			if( roll <= running ) then
				return tierKey;
			end
		end
	end

	return nil;
end

local function GetRandomCivsFromListSeeded( list, count, nextRand )
	local pool = {};
	for i, v in ipairs( list ) do
		pool[ i ] = v;
	end

	local chosen = {};
	local maxCount = math.min( count, #pool );

	for i = 1, maxCount do
		local idx = ( nextRand() % #pool ) + 1;
		table.insert( chosen, pool[ idx ] );
		table.remove( pool, idx );
	end

	return chosen;
end

-- Value of a draft game option, or 0 when it is not set. A client can read one before the host's
-- update arrives, so a failed read counts as not set.
local function GetDraftOption( key )
	local ok, value = pcall( PreGame.GetGameOption, key );
	value = ok and tonumber( value ) or nil;
	if( value == nil or value <= 0 ) then
		return 0;
	end

	return value;
end

-- Writes only changed values, so the refresh that the broadcast causes writes nothing. Returns true
-- when the value changed.
local function SetDraftOption( key, value )
	if( GetDraftOption( key ) == value ) then
		return false;
	end

	PreGame.SetGameOption( key, value );
	return true;
end

local function GetDraftTierOptionName( pairIndex )
	return string.format( "SKIRMDRAFT_P%02dTR", pairIndex + 1 );
end

local function GetDraftCivOptionName( pairIndex, civSlot )
	return string.format( "SKIRMDRAFT_P%02dC%d", pairIndex + 1, civSlot );
end

-- Civs each player of a pair gets: 2 or 3, chosen by the host.
local function GetDraftCivsPerPlayer()
	return ( GetDraftOption( DRAFT_CIVS_OPTION ) == 3 ) and 3 or 2;
end

-- Tier values in the game options: 1 to 6 for S to F, 7 for mixed tiers.
local DRAFT_MIXED_TIER = #g_TierDraftTierOrder + 1;

-- Every drafter civ name, in the order of the tier lists; the stored draft holds positions in this
-- list. (No sort: Lua sorts strings by the system locale, which can differ between players.)
local g_DraftCivNames = nil;
local g_DraftCivIndex = nil;

local function GetDraftCivNames()
	if( g_DraftCivNames == nil ) then
		g_DraftCivNames, g_DraftCivIndex = {}, {};
		for _, tierKey in ipairs( g_TierDraftTierOrder ) do
			for _, civName in ipairs( g_TierPools[ tierKey ] or {} ) do
				if( g_DraftCivIndex[ civName ] == nil ) then
					table.insert( g_DraftCivNames, civName );
					g_DraftCivIndex[ civName ] = #g_DraftCivNames;
				end
			end
		end
	end

	return g_DraftCivNames, g_DraftCivIndex;
end

-- Stored draft of a pair: { pairIndex, tierKey, player1Civs, player2Civs }, or nil when the host has
-- not drafted the pair for the current number of civs per player.
local function ReadStoredDraft( pairIndex, civsPerPlayer )
	local tierValue = GetDraftOption( GetDraftTierOptionName( pairIndex ) );
	local tierKey = ( tierValue == DRAFT_MIXED_TIER ) and "Mixed" or g_TierDraftTierOrder[ tierValue ];
	if( tierKey == nil ) then
		return nil;
	end

	local civNames = GetDraftCivNames();
	local draft = { pairIndex = pairIndex, tierKey = tierKey, player1Civs = {}, player2Civs = {} };
	for civSlot = 1, 2 * DRAFT_MAX_CIVS_PER_PLAYER do
		local value = GetDraftOption( GetDraftCivOptionName( pairIndex, civSlot ) );
		if( civSlot <= 2 * civsPerPlayer ) then
			local civName = civNames[ value ];
			if( civName == nil ) then
				return nil;
			end
			table.insert( ( civSlot <= civsPerPlayer ) and draft.player1Civs or draft.player2Civs, civName );
		elseif( value ~= 0 ) then
			return nil; -- drafted for more civs per player
		end
	end

	return draft;
end

-- Host: stores a pair's draft (nil clears it). Returns true when a game option changed.
local function WriteStoredDraft( pairIndex, draft, civsPerPlayer )
	local _, civIndex = GetDraftCivNames();
	local bChanged = false;

	for civSlot = 1, 2 * DRAFT_MAX_CIVS_PER_PLAYER do
		local civName = nil;
		if( draft ~= nil ) then
			if( civSlot <= civsPerPlayer ) then
				civName = draft.player1Civs[ civSlot ];
			else
				civName = draft.player2Civs[ civSlot - civsPerPlayer ];
			end
		end
		bChanged = SetDraftOption( GetDraftCivOptionName( pairIndex, civSlot ), civName and civIndex[ civName ] or 0 ) or bChanged;
	end

	local tierValue = 0;
	if( draft ~= nil ) then
		tierValue = ( draft.tierKey == "Mixed" ) and DRAFT_MIXED_TIER or g_TierDraftTierIndex[ draft.tierKey ];
	end
	bChanged = SetDraftOption( GetDraftTierOptionName( pairIndex ), tierValue ) or bChanged;

	return bChanged;
end

local function ClearStoredDrafts()
	for pairIndex = 0, DRAFT_MAX_PAIRS - 1 do
		WriteStoredDraft( pairIndex, nil, DRAFT_MAX_CIVS_PER_PLAYER );
	end
end

local function GetSyncedLobbyTierRankValue()
	local rankValue = NormalizeGameOptionInt( PreGame.GetGameOption( MALROS_GAME_RANK_OPTION ) );
	if( rankValue == nil or rankValue < 0 ) then
		return MALROS_GAME_RANK_RANDOM_VALUE;
	end

	return rankValue;
end

local function GetLobbyTierPulldownDisplayText( rankValue )
	rankValue = rankValue or GetSyncedLobbyTierRankValue();
	if( rankValue == MALROS_GAME_RANK_RANDOM_VALUE ) then
		return "Random";
	end

	local rankKey = GameRankTierKeyFromValue( rankValue );
	if( rankKey ~= nil ) then
		return rankKey .. " Rank";
	end

	return "Random";
end

local function PopulateLobbyTierPulldown()
	if( Controls.LobbyTierPulldown == nil ) then
		return;
	end

	local pullDown = Controls.LobbyTierPulldown;
	pullDown:ClearEntries();

	local function AddLobbyTierEntry( rankValue, labelText )
		local controlTable = {};
		pullDown:BuildEntry( "InstanceOne", controlTable );
		controlTable.Button:SetText( labelText );
		controlTable.Button:SetVoids( rankValue, 0 );
	end

	AddLobbyTierEntry( MALROS_GAME_RANK_RANDOM_VALUE, "Random" );
	for _, rankKey in ipairs( g_GameRankTierOrder ) do
		local rankValue = GameRankValueFromTierKey( rankKey );
		if( rankValue ~= nil ) then
			AddLobbyTierEntry( rankValue, rankKey .. " Rank" );
		end
	end

	pullDown:CalculateInternals();

	if( not g_LobbyTierPulldownInitialized ) then
		pullDown:RegisterSelectionCallback( OnLobbyTierSelected );
		g_LobbyTierPulldownInitialized = true;
	end
end

local g_DraftCivsPulldownInitialized = false;

local function PopulateDraftCivsPulldown()
	if( Controls.DraftCivsPulldown == nil or g_DraftCivsPulldownInitialized ) then
		return;
	end

	local pullDown = Controls.DraftCivsPulldown;
	pullDown:ClearEntries();
	for civsPerPlayer = 2, DRAFT_MAX_CIVS_PER_PLAYER do
		local controlTable = {};
		pullDown:BuildEntry( "InstanceOne", controlTable );
		controlTable.Button:SetText( civsPerPlayer .. " Civs" );
		controlTable.Button:SetToolTipString( "Each player gets " .. civsPerPlayer .. " civs from the drafter." );
		controlTable.Button:SetVoids( civsPerPlayer, 0 );
	end
	pullDown:CalculateInternals();
	pullDown:RegisterSelectionCallback( OnDraftCivsSelected );
	g_DraftCivsPulldownInitialized = true;
end

local function UpdateLobbyTierPulldownDisplay()
	if( Controls.LobbyTierPulldown == nil and Controls.LobbyTierDisplay == nil ) then
		return;
	end

	local rankValue = GetSyncedLobbyTierRankValue();
	local displayText = GetLobbyTierPulldownDisplayText( rankValue );
	local civsText = GetDraftCivsPerPlayer() .. " Civs";
	local bHostControls = Matchmaking.IsHost() and not PreGame.GameStarted();

	if( Controls.LobbyTierPulldown ~= nil ) then
		Controls.LobbyTierPulldown:SetHide( not bHostControls );
		if( bHostControls ) then
			if( not g_LobbyTierPulldownInitialized ) then
				PopulateLobbyTierPulldown();
			end

			g_LobbyTierPulldownSyncing = true;
			local button = Controls.LobbyTierPulldown:GetButton();
			if( button ~= nil ) then
				button:SetText( displayText );
			end
			g_LobbyTierPulldownSyncing = false;
		end
	end

	if( Controls.DraftCivsPulldown ~= nil ) then
		Controls.DraftCivsPulldown:SetHide( not bHostControls );
		if( bHostControls ) then
			PopulateDraftCivsPulldown();
			Controls.DraftCivsPulldown:GetButton():SetText( civsText );
		end
	end

	if( Controls.LobbyTierDisplay ~= nil ) then
		Controls.LobbyTierDisplay:SetHide( bHostControls );
		Controls.LobbyTierDisplay:SetText( displayText .. ", " .. civsText );
	end
end

local function ApplyHostLobbyTierSelection( rankValue )
	if( not Matchmaking.IsHost() or PreGame.GameStarted() ) then
		return false;
	end

	rankValue = NormalizeGameOptionInt( rankValue );
	if( rankValue == nil or rankValue < 0 ) then
		rankValue = MALROS_GAME_RANK_RANDOM_VALUE;
	end

	if( rankValue > #g_GameRankTierOrder ) then
		return false;
	end

	if( GetSyncedLobbyTierRankValue() == rankValue ) then
		return false;
	end

	-- A new draft for the new rank; TryAutoUpdateTierDraftDisplay drafts the pairs and sends it.
	PreGame.SetGameOption( MALROS_TIER_DRAFT_SEED_OPTION, DraftRand() % 2147483646 + 1 );
	PreGame.SetGameOption( MALROS_GAME_RANK_OPTION, rankValue );
	ClearStoredDrafts();
	return true;
end

-- After a host change of the draft: draft and send, then update the civ pulldowns and the ready checks.
local function RefreshAfterHostDraftChange()
	g_LastDisplayedTierDraftKey = nil;
	SafeTryAutoUpdateTierDraftDisplay();
	UpdateDisplay();
	CheckGameAutoStart();
end

function OnLobbyTierSelected( rankValue )
	if( g_LobbyTierPulldownSyncing ) then
		return;
	end

	if( ApplyHostLobbyTierSelection( rankValue ) ) then
		UpdateLobbyTierPulldownDisplay();
		RefreshAfterHostDraftChange();
	end
end

function OnDraftCivsSelected( civsPerPlayer )
	if( not Matchmaking.IsHost() or PreGame.GameStarted() or civsPerPlayer == GetDraftCivsPerPlayer() ) then
		return;
	end

	-- Every pair gets a new draft with the new number of civs.
	PreGame.SetGameOption( DRAFT_CIVS_OPTION, civsPerPlayer );
	ClearStoredDrafts();
	UpdateLobbyTierPulldownDisplay();
	RefreshAfterHostDraftChange();
end

function ClearLobbyTierDraft()
	PreGame.SetGameOption( MALROS_TIER_DRAFT_SEED_OPTION, 0 );
	PreGame.SetGameOption( MALROS_GAME_RANK_OPTION, 0 );
	SetDraftOption( DRAFT_CIVS_OPTION, 0 );
	ClearStoredDrafts();
	g_LastDisplayedTierDraftKey = nil;
end

-- Changes whenever the drafter panel has to show something else.
local function BuildTierDraftDisplayKey( draftResults, gameRankKey )
	local parts = { tostring( gameRankKey ), tostring( GetMalrosTierDraftPairCount() ), tostring( Matchmaking.IsHost() ) };

	for _, draft in ipairs( draftResults or {} ) do
		table.insert( parts, draft.pairIndex .. draft.tierKey .. table.concat( draft.player1Civs, "," ) .. "/" .. table.concat( draft.player2Civs, "," ) );
	end

	return table.concat( parts, ":" );
end

local function FilterUsedCivs( list, usedCivs )
	if( usedCivs == nil ) then
		return list;
	end
	local filtered = {};
	for _, civ in ipairs( list ) do
		if( not usedCivs[ civ ] ) then
			table.insert( filtered, civ );
		end
	end
	return filtered;
end

local function DraftHasCiv( draft, civs )
	for _, list in ipairs( { draft.player1Civs, draft.player2Civs } ) do
		for _, civ in ipairs( list ) do
			if( civs[ civ ] ) then
				return true;
			end
		end
	end
	return false;
end

local function MarkDraftCivs( draft, civs )
	for _, list in ipairs( { draft.player1Civs, draft.player2Civs } ) do
		for _, civ in ipairs( list ) do
			civs[ civ ] = true;
		end
	end
end

-- ====== Era spikes (SkirmCivSpikes.lua) ======
-- The drafter evens out the era spikes of the two teams without drafting a spike civ less often:
-- it splits each pair's civs between the two players so that the spikes fit best, and when one team
-- still has a spike of 3 in a window and the other team at most 1, it gives the other team, with
-- ERA_ANSWER_CHANCE, a civ of the same tier with a spike of 2 or more in that window in place of one of
-- its civs. Spikes count per player: the highest spike among the civs they may pick. The first player
-- of every pair is in the first team (GetPairOf in SkirmDraftPicks.lua).
local ERA_SPIKE_WEIGHTS = { K = 1, M = 1, R = 1, I = 0.5 }; -- fewer games reach the Cavalry window
local ERA_SPIKE_SUM_WEIGHT = 0.25; -- the teams' sums of spikes count less than their highest spikes
local ERA_ANSWER_CHANCE = 75; -- percent; an unanswered spike only gets rarer

local function MaxEraSpike( civs, window )
	local best = 0;
	for _, civ in ipairs( civs ) do
		best = math.max( best, SkirmCivSpikes.Get( civ, window ) );
	end
	return best;
end

-- Highest spike and sum of the players' spikes of each team in a window.
local function GetTeamEraSpikes( drafts, window )
	local max1, max2, sum1, sum2 = 0, 0, 0, 0;
	for _, draft in pairs( drafts ) do
		local spike1, spike2 = MaxEraSpike( draft.player1Civs, window ), MaxEraSpike( draft.player2Civs, window );
		max1, max2 = math.max( max1, spike1 ), math.max( max2, spike2 );
		sum1, sum2 = sum1 + spike1, sum2 + spike2;
	end
	return max1, max2, sum1, sum2;
end

local function GetEraSpikePenalty( drafts )
	local penalty = 0;
	for _, window in ipairs( SkirmCivSpikes.Windows ) do
		local max1, max2, sum1, sum2 = GetTeamEraSpikes( drafts, window );
		penalty = penalty + ERA_SPIKE_WEIGHTS[ window ] * ( ( max1 - max2 ) ^ 2 + ERA_SPIKE_SUM_WEIGHT * ( sum1 - sum2 ) ^ 2 );
	end
	return penalty;
end

-- Calls fn( player1Civs, player2Civs ) for every split of civs into two groups of civsPerPlayer.
local function ForEachPairSplit( civs, civsPerPlayer, fn )
	local function Extend( nextIndex, group )
		if( #group == civsPerPlayer ) then
			local inGroup, rest = {}, {};
			for _, civ in ipairs( group ) do
				inGroup[ civ ] = true;
			end
			for _, civ in ipairs( civs ) do
				if( not inGroup[ civ ] ) then
					table.insert( rest, civ );
				end
			end
			fn( group, rest );
			fn( rest, group );
			return;
		end

		for index = nextIndex, #civs do
			local nextGroup = { unpack( group ) };
			table.insert( nextGroup, civs[ index ] );
			Extend( index + 1, nextGroup );
		end
	end

	Extend( 2, { civs[1] } ); -- the first civ in the first group; fn sees each split both ways round
end

-- Host: fills draft.player1Civs and draft.player2Civs from civs with the split that evens out the era
-- spikes best together with otherDrafts; a random one of the best splits.
local function SplitPairByEraSpikes( draft, civs, civsPerPlayer, otherDrafts )
	local drafts = {};
	for _, other in ipairs( otherDrafts ) do
		table.insert( drafts, other );
	end
	local candidate = { player1Civs = {}, player2Civs = {} };
	table.insert( drafts, candidate );

	local bestPenalty, bestSplits = nil, {};
	ForEachPairSplit( civs, civsPerPlayer, function( player1Civs, player2Civs )
		candidate.player1Civs, candidate.player2Civs = player1Civs, player2Civs;
		local penalty = GetEraSpikePenalty( drafts );
		if( bestPenalty == nil or penalty < bestPenalty - 0.001 ) then
			bestPenalty, bestSplits = penalty, {};
		end
		if( penalty < bestPenalty + 0.001 ) then
			table.insert( bestSplits, { player1Civs, player2Civs } );
		end
	end );

	local split = bestSplits[ DraftRand() % #bestSplits + 1 ];
	draft.player1Civs, draft.player2Civs = split[1], split[2];
end

-- Host: gives a team an answer to an unanswered spike (see above), only in the pairs of changeablePairs
-- (pairIndex -> true), which must have a draft in drafts (pairIndex -> draft). Changes those drafts and
-- marks the new civs in usedCivs.
local function AddEraSpikeAnswers( drafts, changeablePairs, usedCivs )
	for _, window in ipairs( SkirmCivSpikes.Windows ) do
		local max1, max2 = GetTeamEraSpikes( drafts, window );
		local answeringPlayer = nil;
		if( max1 == 3 and max2 <= 1 ) then
			answeringPlayer = "player2Civs";
		elseif( max2 == 3 and max1 <= 1 ) then
			answeringPlayer = "player1Civs";
		end

		if( answeringPlayer ~= nil and DraftRand() % 100 < ERA_ANSWER_CHANCE ) then
			local options = {};
			for pairIndex = 0, DRAFT_MAX_PAIRS - 1 do
				local draft = drafts[ pairIndex ];
				if( changeablePairs[ pairIndex ] and draft ~= nil and g_TierPools[ draft.tierKey ] ~= nil ) then
					for _, civ in ipairs( FilterUsedCivs( g_TierPools[ draft.tierKey ], usedCivs ) ) do
						if( SkirmCivSpikes.Get( civ, window ) >= 2 ) then
							table.insert( options, { Draft = draft, Civ = civ } );
						end
					end
				end
			end

			if( #options > 0 ) then
				local option = options[ DraftRand() % #options + 1 ];
				local civs = option.Draft[ answeringPlayer ];
				-- In place of the civ with the fewest spikes.
				local replaceIndex, fewest = 1, nil;
				for index, civ in ipairs( civs ) do
					local total = 0;
					for _, otherWindow in ipairs( SkirmCivSpikes.Windows ) do
						total = total + SkirmCivSpikes.Get( civ, otherWindow );
					end
					if( fewest == nil or total < fewest ) then
						replaceIndex, fewest = index, total;
					end
				end
				civs[ replaceIndex ] = option.Civ;
				usedCivs[ option.Civ ] = true;
			end
		end
	end
end

-- Host: a new draft for a pair, civsPerPlayer civs for each player and none of usedCivs. Only tiers the
-- lobby rank allows with enough unused civs, weighted by those civs, so all civs come from the tier the
-- drafter names. bAllowMixed: when no tier has enough civs left, any allowed civs, shown as mixed.
-- otherDrafts: the drafts of the other pairs, for the split of the civs between the players.
local function GeneratePairTierDraft( pairIndex, gameRankKey, civsPerPlayer, usedCivs, bAllowMixed, otherDrafts )
	if( gameRankKey == nil ) then
		return nil;
	end

	local civCount = 2 * civsPerPlayer;
	local tierPools = BuildFilteredTierPoolsForGameRank( gameRankKey );
	for poolTierKey, civList in pairs( tierPools ) do
		local unusedCivs = FilterUsedCivs( civList, usedCivs );
		tierPools[ poolTierKey ] = ( #unusedCivs >= civCount ) and unusedCivs or {};
	end

	local tierKey = GetWeightedRandomTierKeyOrdered( tierPools, DraftRand );
	local civs = {};
	if( tierKey ~= nil ) then
		civs = GetRandomCivsFromListSeeded( tierPools[ tierKey ], civCount, DraftRand );
	elseif( bAllowMixed ) then
		tierKey = "Mixed";
		civs = GetRandomCivsFromListSeeded( FilterUsedCivs( BuildAllowedCivPoolForGameRank( gameRankKey ), usedCivs ), civCount, DraftRand );
	end

	if( #civs < civCount ) then
		return nil;
	end

	local draft = { pairIndex = pairIndex, tierKey = tierKey };
	SplitPairByEraSpikes( draft, civs, civsPerPlayer, otherDrafts or {} );
	return draft;
end

-- Drafts of the pairs in drafts (pairIndex -> draft), as a list in pair order.
local function ListDrafts( drafts )
	local list = {};
	for pairIndex = 0, DRAFT_MAX_PAIRS - 1 do
		if( drafts[ pairIndex ] ~= nil ) then
			table.insert( list, drafts[ pairIndex ] );
		end
	end
	return list;
end

local function GetSyncedTierDraftSeed()
	local seed = GetDraftOption( MALROS_TIER_DRAFT_SEED_OPTION );
	if( seed <= 0 ) then
		return nil;
	end

	return seed;
end

-- Host: drafts every pair of the map size that has no draft yet (new lobby, more slots, another rank or
-- number of civs) and keeps all other pairs, so joining players and more slots change no drafted pair.
-- A pair that shares a civ with a pair above it (possible after fewer slots hid it) is drafted again.
-- Returns true when a game option changed.
local function EnsureHostDraft( gameRankKey )
	local civsPerPlayer = GetDraftCivsPerPlayer();
	local pairCount = GetMalrosTierDraftPairCount();
	local drafts, usedCivs = {}, {};

	for pairIndex = 0, pairCount - 1 do
		local draft = ReadStoredDraft( pairIndex, civsPerPlayer );
		if( draft ~= nil and not DraftHasCiv( draft, usedCivs ) ) then
			drafts[ pairIndex ] = draft;
			MarkDraftCivs( draft, usedCivs );
		end
	end

	-- New drafts only for the pairs without one; era spike answers only change those.
	local newPairs = {};
	for pairIndex = 0, pairCount - 1 do
		if( drafts[ pairIndex ] == nil ) then
			newPairs[ pairIndex ] = true;
			local draft = GeneratePairTierDraft( pairIndex, gameRankKey, civsPerPlayer, usedCivs, true, ListDrafts( drafts ) );
			if( draft ~= nil ) then
				drafts[ pairIndex ] = draft;
				MarkDraftCivs( draft, usedCivs );
			end
		end
	end
	AddEraSpikeAnswers( drafts, newPairs, usedCivs );

	local bChanged = false;
	for pairIndex = 0, pairCount - 1 do
		if( newPairs[ pairIndex ] ) then
			bChanged = WriteStoredDraft( pairIndex, drafts[ pairIndex ], civsPerPlayer ) or bChanged;
		end
	end

	return bChanged;
end

-- Host: a new draft for one pair, without the civs of the other pairs and, when a tier still has
-- enough civs, without its own. The other pairs keep theirs.
local function RerollHostDraftPair( pairIndex, gameRankKey )
	local civsPerPlayer = GetDraftCivsPerPlayer();
	local drafts, otherCivs, usedCivs = {}, {}, {};
	for otherIndex = 0, GetMalrosTierDraftPairCount() - 1 do
		local draft = ReadStoredDraft( otherIndex, civsPerPlayer );
		if( draft ~= nil ) then
			MarkDraftCivs( draft, usedCivs );
			if( otherIndex ~= pairIndex ) then
				drafts[ otherIndex ] = draft;
				MarkDraftCivs( draft, otherCivs );
			end
		end
	end

	local otherDrafts = ListDrafts( drafts );
	local draft = GeneratePairTierDraft( pairIndex, gameRankKey, civsPerPlayer, usedCivs, false, otherDrafts );
	if( draft ~= nil ) then
		MarkDraftCivs( draft, usedCivs );
	else
		draft = GeneratePairTierDraft( pairIndex, gameRankKey, civsPerPlayer, otherCivs, true, otherDrafts );
		if( draft == nil ) then
			return false;
		end
		MarkDraftCivs( draft, usedCivs );
	end

	-- Era spike answers change only the new draft; the other pairs keep theirs.
	drafts[ pairIndex ] = draft;
	AddEraSpikeAnswers( drafts, { [ pairIndex ] = true }, usedCivs );

	return WriteStoredDraft( pairIndex, draft, civsPerPlayer );
end

-- Draft of the lobby, as the host stored it: the drafted pairs of the map size. Nil until the host has
-- rolled the lobby. Every player's drafter and SkirmDraftPicks.lua read it.
function GetSyncedTierDraftResults()
	if( GetSyncedTierDraftSeed() == nil ) then
		return nil;
	end

	local civsPerPlayer = GetDraftCivsPerPlayer();
	local results = {};
	for pairIndex = 0, GetMalrosTierDraftPairCount() - 1 do
		local draft = ReadStoredDraft( pairIndex, civsPerPlayer );
		if( draft ~= nil ) then
			table.insert( results, draft );
		end
	end

	return results;
end

function InitializeTierDraftPanel()
	if( Controls.TierDraftPanel == nil or Controls.TierDraftStack == nil ) then
		return;
	end

	if( g_TierDraftPairIM == nil ) then
		g_TierDraftPairIM = InstanceManager:new( "TierDraftPair", "Root", Controls.TierDraftStack );
	end

	if( Controls.LobbyTierPanel ~= nil ) then
		Controls.LobbyTierPanel:SetHide( false );
	end

	Controls.TierDraftPanel:SetHide( false );
	PopulateLobbyTierPulldown();
	UpdateLobbyTierPulldownDisplay();
end

function ApplyTierDraftPanelLayout()
	if( Controls.TierDraftPanel == nil or Controls.TierDraftGrid == nil or Controls.MainGrid == nil ) then
		return;
	end

	local listTop = GetListingPanelOffsetY();
	local mainGridWidth, mainGridHeight = Controls.MainGrid:GetSizeVal();

	if( mainGridHeight == nil or mainGridHeight < ( listTop + 140 ) ) then
		local _, screenY = UIManager:GetScreenSizeVal();
		local topCompensation = 52 + ( ( screenY - 768 ) * 0.3 );
		mainGridHeight = screenY - topCompensation;
	end

	local listBottom = GetListingPanelBottomY( mainGridHeight );
	local pairCount = GetMalrosTierDraftPairCount();
	local pairHeight = ( GetDraftCivsPerPlayer() == 3 ) and 112 or 76; -- 3 civs often wrap a line
	local panelHeight = 72 + ( pairHeight * pairCount );
	
	local maxPanelHeight = listBottom - listTop;
	if panelHeight > maxPanelHeight and maxPanelHeight > 120 then
		panelHeight = maxPanelHeight;
	end

	if( panelHeight < 120 ) then
		panelHeight = 120;
	end

	local tierDraftX = LISTING_PANEL_OFFSET_X - TIER_DRAFT_PANEL_WIDTH - TIER_DRAFT_PANEL_GAP;

	Controls.TierDraftPanel:SetOffsetVal( tierDraftX, listTop );
	Controls.TierDraftPanel:SetSizeVal( TIER_DRAFT_PANEL_WIDTH, panelHeight );
	Controls.TierDraftGrid:SetSizeVal( TIER_DRAFT_PANEL_WIDTH, panelHeight );

	if( Controls.LobbyTierPanel ~= nil ) then
		local lobbyTierY = listTop - LOBBY_TIER_PANEL_HEIGHT - LOBBY_TIER_PANEL_GAP;
		if( lobbyTierY < 0 ) then
			lobbyTierY = 0;
		end

		Controls.LobbyTierPanel:SetOffsetVal( tierDraftX, lobbyTierY );
		Controls.LobbyTierPanel:SetSizeVal( TIER_DRAFT_PANEL_WIDTH, LOBBY_TIER_PANEL_HEIGHT );

		if( Controls.LobbyTierGrid ~= nil ) then
			Controls.LobbyTierGrid:SetSizeVal( TIER_DRAFT_PANEL_WIDTH, LOBBY_TIER_PANEL_HEIGHT );
		end
	end

	if( Controls.TierDraftScroll ~= nil ) then
		Controls.TierDraftScroll:SetSizeY( panelHeight - 62 );
		Controls.TierDraftScroll:CalculateInternalSize();
	end
end

-- Tier of a drafter civ name ("S" to "F"), or nil when it is in no tier list
local function GetDraftCivTier( civName )
	for _, tierKey in ipairs( g_TierDraftTierOrder ) do
		for _, name in ipairs( g_TierPools[ tierKey ] or {} ) do
			if( name == civName ) then
				return tierKey;
			end
		end
	end
	return nil;
end

-- A player's line of a drafted pair: the "P1:" label, then each civ name as a button that opens the civ in the
-- Civilopedia (OpenPediaForCiv, as the slot icons do), with its tier on hover. Names that would make Row1 wider than
-- DRAFT_LINE_WIDTH go on in Row2. A pair instance is reused with the names it had, so each row keeps its own manager.
local DRAFT_LINE_WIDTH = 196;
local function RenderTierDraftCivLine( instance, rowPrefix, label, civNames )
	local rows = {};
	for r = 1, 2 do
		local row = instance[ rowPrefix .. "Row" .. r ];
		local managerName = rowPrefix .. "Row" .. r .. "IM";
		instance[ managerName ] = instance[ managerName ] or InstanceManager:new( "TierDraftCivName", "Button", row );
		instance[ managerName ]:ResetInstances();
		rows[ r ] = { Row = row, Manager = instance[ managerName ] };
	end
	instance[ rowPrefix .. "Line" ]:SetText( label );

	local r = 1;
	for i, civName in ipairs( civNames ) do
		local civType = SkirmCivTiers.CivTypes[ civName ];
		local civ = civType and GameInfo.Civilizations[ civType ];
		local text = civName .. ( ( i < #civNames ) and "," or "" );
		local tierKey = GetDraftCivTier( civName );
		local toolTip = tierKey and ( civName .. ": " .. tierKey .. " Tier" ) or civName;

		local nameInstance = rows[ r ].Manager:GetInstance();
		nameInstance.Button:SetText( text );
		rows[ r ].Row:CalculateSize();
		if( r == 1 and i > 1 and rows[ 1 ].Row:GetSizeX() > DRAFT_LINE_WIDTH ) then
			-- Too wide: this name and the rest go on the second line
			rows[ 1 ].Manager:ReleaseInstance( nameInstance );
			rows[ 1 ].Row:CalculateSize();
			r = 2;
			nameInstance = rows[ 2 ].Manager:GetInstance();
			nameInstance.Button:SetText( text );
		end

		if( civ ~= nil ) then
			local civID = civ.ID;
			nameInstance.Button:SetToolTipString( toolTip .. "[NEWLINE]Click to open it in the Civilopedia." );
			nameInstance.Button:RegisterCallback( Mouse.eLClick, function() OpenPediaForCiv( civID ); end );
		else
			nameInstance.Button:SetToolTipString( toolTip );
			nameInstance.Button:ClearCallback( Mouse.eLClick );
		end
	end

	for _, row in ipairs( rows ) do
		row.Row:CalculateSize();
	end
	rows[ 2 ].Row:SetHide( r == 1 );
end

function RenderTierDraftPanel( draftResults, gameRankKey )
	if( Controls.TierDraftPanel == nil or Controls.TierDraftStack == nil ) then
		return;
	end

	InitializeTierDraftPanel();

	if( g_TierDraftPairIM ~= nil ) then
		g_TierDraftPairIM:ResetInstances();
	end

	if( draftResults == nil or #draftResults == 0 ) then
		if( Controls.TierDraftTitle ~= nil ) then
			if( gameRankKey ~= nil ) then
				Controls.TierDraftTitle:SetText( string.format( "Drafter [%s Rank]", gameRankKey ) );
			else
				Controls.TierDraftTitle:SetText( "Drafter" );
			end
		end
		if( Controls.TierDraftStatus ~= nil ) then
			Controls.TierDraftStatus:SetHide( false );
			if( gameRankKey ~= nil ) then
				Controls.TierDraftStatus:SetText( "Draft failed to generate pairs." );
			else
				Controls.TierDraftStatus:SetText( "Waiting for lobby draft..." );
			end
		end
		if( Controls.TierDraftScroll ~= nil ) then
			Controls.TierDraftScroll:CalculateInternalSize();
		end
		return;
	end

	if( Controls.TierDraftTitle ~= nil and gameRankKey ~= nil ) then
		Controls.TierDraftTitle:SetText( string.format( "Drafter [%s Rank]", gameRankKey ) );
	end

	if( Controls.TierDraftStatus ~= nil ) then
		Controls.TierDraftStatus:SetHide( true );
	end

	for _, draft in ipairs( draftResults ) do
		local instance = g_TierDraftPairIM:GetInstance();
		-- Pairs follow the teams (SkirmDraftPicks.lua); "-" when the smaller team has no player left.
		local player1, player2 = SkirmDraft.GetPairPlayers( draft.pairIndex );
		local slot1 = player1 and tostring( player1 + 1 ) or "-";
		local slot2 = player2 and tostring( player2 + 1 ) or "-";
		local tierLabel = ( draft.tierKey == "Mixed" ) and "Mixed Tiers" or ( string.upper( draft.tierKey ) .. " Tier" );

		instance.Header:SetText( string.format(
			"Pair %d (%s & %s): %s",
			draft.pairIndex + 1,
			slot1,
			slot2,
			tierLabel
		) );
		RenderTierDraftCivLine( instance, "Player1", "P" .. slot1 .. ":", draft.player1Civs );
		RenderTierDraftCivLine( instance, "Player2", "P" .. slot2 .. ":", draft.player2Civs );

		-- With 3 civs a line can wrap: the pair grows with its lines.
		if( instance.Lines ~= nil ) then
			instance.Lines:CalculateSize();
			instance.Root:SetSizeY( math.max( 72, instance.Lines:GetSizeY() + 4 ) );
		end

		if( instance.RerollButton ~= nil ) then
			local bCanReroll = Matchmaking.IsHost() and not PreGame.GameStarted();
			instance.RerollButton:SetHide( not bCanReroll );
			instance.RerollButton:RegisterCallback( Mouse.eLClick, OnTierDraftPairRerollClicked );
			instance.RerollButton:SetVoid1( draft.pairIndex + 1 );
		end
	end


	Controls.TierDraftStack:CalculateSize();
	if( Controls.TierDraftScroll ~= nil ) then
		Controls.TierDraftScroll:CalculateInternalSize();
	end
end

function OnTierDraftPairRerollClicked( voidPairIndex )
	local pairIndex = voidPairIndex - 1;

	if( not Matchmaking.IsHost() or PreGame.GameStarted() ) then
		return;
	end

	if( pairIndex < 0 or pairIndex >= GetMalrosTierDraftPairCount() ) then
		return;
	end

	local seed = GetSyncedTierDraftSeed();
	if( seed == nil ) then
		return;
	end

	if( RerollHostDraftPair( pairIndex, GetSyncedGameRankTierKey( seed ) ) ) then
		SendGameOptionChanged();
		RefreshAfterHostDraftChange();
	end
end

function TryAutoUpdateTierDraftDisplay()
	if( Controls.TierDraftPanel == nil ) then
		return;
	end

	InitializeTierDraftPanel();

	if( Matchmaking.IsHost() and not PreGame.GameStarted() ) then
		local bChanged = false;

		if( not g_HostLobbyDraftInitialized ) then
			-- Ensure fresh rank/seed for each newly created pregame lobby.
			ClearLobbyTierDraft();
			g_HostLobbyDraftInitialized = true;
			bChanged = true;
		end

		if( GetSyncedTierDraftSeed() == nil ) then
			PreGame.SetGameOption( MALROS_TIER_DRAFT_SEED_OPTION, DraftRand() % 2147483646 + 1 );
			PreGame.SetGameOption( MALROS_GAME_RANK_OPTION, MALROS_GAME_RANK_RANDOM_VALUE );
			bChanged = true;
		end

		-- Pairs without a draft get one; drafted pairs stay as they are.
		local hostGameRankKey = GetSyncedGameRankTierKey( GetSyncedTierDraftSeed() );
		if( hostGameRankKey ~= nil and EnsureHostDraft( hostGameRankKey ) ) then
			bChanged = true;
		end

		if( bChanged ) then
			SendGameOptionChanged();
		end
	else
		-- The draft belongs to this lobby: a player who becomes host when the host leaves keeps it.
		-- Reset when the lobby is left.
		g_HostLobbyDraftInitialized = true;
	end

	UpdateLobbyTierPulldownDisplay();

	local seed = GetSyncedTierDraftSeed();
	local gameRankKey = GetSyncedGameRankTierKey( seed );
	local draftResults = GetSyncedTierDraftResults();
	-- The pairs follow the teams, so team changes redraw the panel too.
	local displayKey = BuildTierDraftDisplayKey( draftResults, gameRankKey ) .. "|" .. SkirmDraft.GetPairingKey();

	if( displayKey == g_LastDisplayedTierDraftKey ) then
		return;
	end

	g_LastDisplayedTierDraftKey = displayKey;

	if( seed == nil or gameRankKey == nil ) then
		RenderTierDraftPanel( nil );
		return;
	end

	RenderTierDraftPanel( draftResults, gameRankKey );
	ApplyTierDraftPanelLayout(); -- the panel height follows the number of civs per player
end

function SafeTryAutoUpdateTierDraftDisplay()
	local ok, err = pcall( TryAutoUpdateTierDraftDisplay );
	if( not ok ) then
		print( "TryAutoUpdateTierDraftDisplay error: " .. tostring( err ) );
	end
end
-- CURSOREND
-------------------------------------------------
if( Controls.MainGrid ~= nil and Controls.ListingScrollPanel ~= nil ) then
	AdjustScreenSize();
end
