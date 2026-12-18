----------------------------------------------------------------
-- edit: Victory Screen button for EUI & vanilla UI
----------------------------------------------------------------       
----------------------------------------------------------------        
include( "InstanceManager" );
include( "SkirmReloadUtils" );	-- SkirmReload_IsAvailable, for the Reload from Autosave and Save and Reload buttons

local g_LegendIM = InstanceManager:new( "LegendKey", "Item", Controls.LegendStack );
local g_Overlays = GetStrategicViewOverlays();
local g_IconModes = GetStrategicViewIconSettings();

----------------------------------------------------------------
----------------------------------------------------------------

--add lekmoddata for remembering stratview and streamer panel

g_EUIOptions = Modding.OpenUserData( "Enhanced User Interface Options", 1 );	-- Movement Outlines (UnitFlagRims)
if LekmodData == nil then
	LekmodData = Modding.OpenUserData("LekmodData", 1);
end

----------------------------------------------------------------        
----------------------------------------------------------------

function OnMinimapInfo( uiHandle, width, height, paddingX )
    Controls.Minimap:SetTextureHandle( uiHandle );
    Controls.Minimap:SetSizeVal( width, height );
end
Events.MinimapTextureBroadcastEvent.Add( OnMinimapInfo );
UI:RequestMinimapBroadcast();

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnMinimapClick( _, _, _, x, y )
    Events.MinimapClickedEvent( x, y );
end
Controls.Minimap:RegisterCallback( Mouse.eLClick, OnMinimapClick );

----------------------------------------------------------------        
----------------------------------------------------------------
-- save strat view defaults
local bEnabledStratView = LekmodData.GetValue("bEnabledStratView") or 0;  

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
function EnableStratViewOnLoad()
	if (bEnabledStratView == 1) then
		OnStrategicView();
	end
end
Events.SequenceGameInitComplete.Add(EnableStratViewOnLoad);
Controls.StrategicViewButton:RegisterCallback( Mouse.eLClick, OnStrategicView );

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnResetTurnTimer()
	local bIsObserver = PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER;
	if (not bIsObserver) then
			Game.DoControl(GameInfoTypes.CONTROL_UNIT_ICONS);
	end		
end
Controls.ResetTurnTimerButton:RegisterCallback( Mouse.eRClick, OnResetTurnTimer );

function OnPauseTurnTimer()
	local bIsObserver = PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER;
	if (not bIsObserver) then
			Game.DoControl(GameInfoTypes.CONTROL_SCORES);
	end		
end
Controls.ResetTurnTimerButton:RegisterCallback( Mouse.eLClick, OnPauseTurnTimer );

-- A network game loaded from a save starts with the turn timer paused (Network.SendGiftUnit( -1, -14 ),
-- CvDllNetMessageHandler::ResponseGiftUnit), so reloading a game to look at the graphs, or after a crash,
-- doesn't run the clock out. Only the host sends it, once, when the load screen closes; a player rejoining
-- later sends nothing. Anyone unpauses with the button above.
local g_bLoadPauseSent = false;
Events.LoadScreenClose.Add( function()
	if g_bLoadPauseSent then
		return;
	end
	g_bLoadPauseSent = true;
	if PreGame.IsMultiplayerGame() and not PreGame.IsHotSeatGame() and Matchmaking.IsHost() and UI:IsLoadedGame()
		and Game.IsOption( GameOptionTypes.GAMEOPTION_END_TURN_TIMER_ENABLED ) and not Game.IsTurnTimerPaused() then
		Network.SendGiftUnit( -1, -14 );
	end
end );

-- A civ's player disconnecting pauses the turn timer, and their return unpauses it if that pause still stands
-- (Network.SendGiftUnit( -1, -200 - p ) and ( -1, -300 - p ), CvDllNetMessageHandler::ResponseGiftUnit, which also
-- leaves a pause made by hand alone). Every client notes who left and is waited for; only the lowest-ID player still
-- connected sends, so the host leaving needs no host migration. A repeat sent while views disagree is ignored by the
-- DLL. "Back" means connected and done hot joining (loading back in), so the clock doesn't run during their load.
-- From megawac1/snowve 5a178c73.
local g_tAwaitingReconnect = {};

local function IsDisconnectPauseSender( iSkipPlayer )
	local iLocal = Game.GetActivePlayer();
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if iPlayer == iLocal then
			return true;
		end
		if iPlayer ~= iSkipPlayer and Network.IsPlayerConnected( iPlayer ) then
			return false;
		end
	end
	-- An observer beyond the major civ slots sends only when no civ's player is connected
	return true;
end

local function IsDisconnectPauseGame()
	return PreGame.IsMultiplayerGame() and not PreGame.IsHotSeatGame()
		and Game.IsOption( GameOptionTypes.GAMEOPTION_END_TURN_TIMER_ENABLED );
end

Events.MultiplayerGamePlayerDisconnected.Add( function( iPlayer )
	if not IsDisconnectPauseGame() or iPlayer == nil or iPlayer < 0 or iPlayer >= GameDefines.MAX_MAJOR_CIVS
		or PreGame.GetSlotStatus( iPlayer ) == SlotStatus.SS_OBSERVER or not Players[iPlayer]:IsAlive()
		or Network.IsPlayerKicked( iPlayer ) then
		return;
	end
	g_tAwaitingReconnect[iPlayer] = true;
	if IsDisconnectPauseSender( iPlayer ) then
		Network.SendGiftUnit( -1, -200 - iPlayer );
	end
end );

local function CheckReconnects()
	for iPlayer in pairs( g_tAwaitingReconnect ) do
		if Network.IsPlayerConnected( iPlayer ) and not Network.IsPlayerHotJoining( iPlayer ) then
			g_tAwaitingReconnect[iPlayer] = nil;
			if IsDisconnectPauseSender( iPlayer ) then
				Network.SendGiftUnit( -1, -300 - iPlayer );
			end
		end
	end
end
Events.MultiplayerGamePlayerUpdated.Add( CheckReconnects );
Events.MultiplayerHotJoinCompleted.Add( CheckReconnects );

if(not Game.IsOption("GAMEOPTION_END_TURN_TIMER_ENABLED")) then
	Controls.ResetTurnTimerButton:SetHide(true);
end

----------------------------------------------------------------  
-- NEW: show victory screen button when game is over      
----------------------------------------------------------------    	

function OnVictoryScreenOpen()
	local victory = Game.GetVictory();
	local endgametype = -1;
	if victory == GameInfoTypes.VICTORY_TIME then
		endgametype = EndGameTypes.Time;
	elseif victory == GameInfoTypes.VICTORY_SPACE_RACE then
		endgametype = EndGameTypes.Technology;
	elseif victory == GameInfoTypes.VICTORY_DOMINATION then
		endgametype = EndGameTypes.Domination;
	elseif victory == GameInfoTypes.VICTORY_CULTURAL then
		endgametype = EndGameTypes.Culture;
	elseif victory == GameInfoTypes.VICTORY_DIPLOMATIC then
		endgametype = EndGameTypes.Diplomatic;
	elseif victory == GameInfoTypes.VICTORY_SCRAP then
		endgametype = 11;
	end
	Events.EndGameShow( endgametype, -2 );
end
Controls.VictoryScreenButton:RegisterCallback( Mouse.eLClick, OnVictoryScreenOpen );

if (Game.GetGameState() == GameplayGameStateTypes.GAMESTATE_ON) then
	Controls.VictoryScreenButton:SetHide(true);
else
	Controls.VictoryScreenButton:SetHide(false);
end
Events.EndGameShow.Add( function() Controls.VictoryScreenButton:SetHide(false) end);

----------------------------------------------------------------
-- Concede button (requires SKIRM_CONCEDE DLL)
----------------------------------------------------------------

local function IsConcedeFeatureAvailable()
	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	return pActivePlayer ~= nil and pActivePlayer.RequestSkirmConcede ~= nil;
end

local function GetConcedeVotesRequired( iAliveHumanCount )
	if iAliveHumanCount <= 0 then
		return 0;
	end
	return math.floor( (iAliveHumanCount + 1) / 2 );
end

local function ForEachAliveHumanTeammate( fnCallback )
	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	if pActivePlayer == nil then
		return;
	end

	local iTeam = pActivePlayer:GetTeam();
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:IsEverAlive() and pPlayer:GetTeam() == iTeam and pPlayer:IsHuman() and pPlayer:IsAlive() then
			fnCallback( iPlayer, pPlayer );
		end
	end
end

local function CanShowConcedeButton()
	if not IsConcedeFeatureAvailable() then
		return false;
	end

	if PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER then
		return false;
	end

	if Game.GetGameState() ~= GameplayGameStateTypes.GAMESTATE_ON then
		return false;
	end

	if Game.CountCivTeamsAlive() ~= 2 then
		return false;
	end

	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	if pActivePlayer == nil or not pActivePlayer:IsAlive() or not pActivePlayer:IsHuman() then
		return false;
	end

	return true;
end

local function HasTeammateReadyToConcede()
	local iActivePlayer = Game.GetActivePlayer();
	local bFound = false;

	ForEachAliveHumanTeammate( function( iPlayer, pPlayer )
		if iPlayer ~= iActivePlayer and pPlayer:IsReadyToConcede() then
			bFound = true;
		end
	end );

	return bFound;
end

local function GetTeammateConcedeStatusText()
	local strLines = "";

	ForEachAliveHumanTeammate( function( iPlayer, pPlayer )
		local strName = pPlayer:GetName();
		if pPlayer:IsReadyToConcede() then
			strLines = strLines .. "[COLOR_GREEN]" .. strName .. " - " .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_CONCEDE_READY" ) .. "[ENDCOLOR][NEWLINE]";
		else
			strLines = strLines .. "[COLOR_GREY]" .. strName .. " - " .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_CONCEDE_NOT_READY" ) .. "[ENDCOLOR][NEWLINE]";
		end
	end );

	return strLines;
end

function UpdateConcedeButton()
	if Controls.ConcedeButton == nil then
		return;
	end

	local bShow = CanShowConcedeButton();
	Controls.ConcedeButton:SetHide( not bShow );
	if not bShow then
		return;
	end

	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	local bSelfReady = pActivePlayer ~= nil and pActivePlayer:IsReadyToConcede();
	if Controls.ConcedeReadyCheck ~= nil then
		Controls.ConcedeReadyCheck:SetHide( not bSelfReady );
	end

	if Controls.ConcedeGlow ~= nil then
		Controls.ConcedeGlow:SetHide( not HasTeammateReadyToConcede() );
	end

	local strTooltip = Locale.ConvertTextKey( "TXT_KEY_SKIRM_CONCEDE_TT" );
	local iAliveHumans = 0;
	local iReady = 0;

	ForEachAliveHumanTeammate( function( iPlayer, pPlayer )
		iAliveHumans = iAliveHumans + 1;
		if pPlayer:IsReadyToConcede() then
			iReady = iReady + 1;
		end
	end );

	if iAliveHumans > 1 then
		local iRequired = GetConcedeVotesRequired( iAliveHumans );
		strTooltip = strTooltip .. "[NEWLINE][NEWLINE]" .. Locale.Lookup( "TXT_KEY_SKIRM_CONCEDE_TEAM_STATUS", iReady, iRequired );
		strTooltip = strTooltip .. "[NEWLINE]" .. GetTeammateConcedeStatusText();
	end

	Controls.ConcedeButton:SetToolTipString( strTooltip );
end

local function ShowConcedeConfirm()
	if LuaEvents.SKIRM_OpenConcedeConfirmPopup ~= nil then
		pcall(function() LuaEvents.SKIRM_OpenConcedeConfirmPopup(); end);
	end
end

function OnConcedeButton()
	if not CanShowConcedeButton() then
		return;
	end

	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	if pActivePlayer ~= nil and pActivePlayer:IsReadyToConcede() then
		return;
	end

	ShowConcedeConfirm();
end

function SkirmConcedeStateChanged()
	UpdateConcedeButton();
end

if Controls.ConcedeButton ~= nil then
	if IsConcedeFeatureAvailable() then
		Controls.ConcedeButton:RegisterCallback( Mouse.eLClick, OnConcedeButton );
		Controls.ConcedeButton:RegisterCallback( Mouse.eMouseEnter, UpdateConcedeButton );
		UpdateConcedeButton();
		Events.SequenceGameInitComplete.Add( UpdateConcedeButton );
		Events.EndGameShow.Add( UpdateConcedeButton );
		Events.GameplaySetActivePlayer.Add( UpdateConcedeButton );
		Events.SerialEventGameDataDirty.Add( UpdateConcedeButton );
	else
		Controls.ConcedeButton:SetHide( true );
	end
end

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnStrategicViewStateChanged(bStrategicView)
	
	if bStrategicView then
		LekmodData.SetValue("bEnabledStratView", 1);
		Controls.ShowResources:SetDisabled( true );
		Controls.ShowResources:SetAlpha( 0.5 );
		Controls.StrategicViewButton:SetTexture( "assets/UI/Art/Icons/MainWorldButton.dds" );
		Controls.StrategicMO:SetTexture( "assets/UI/Art/Icons/MainWorldButton.dds" );
		Controls.StrategicHL:SetTexture( "assets/UI/Art/Icons/MainWorldButtonHL.dds" );
	else
		LekmodData.SetValue("bEnabledStratView", 0);
		Controls.ShowGrid:SetCheck(OptionsManager.GetGridOn());
		Controls.ShowResources:SetDisabled( false );
		Controls.ShowResources:SetAlpha( 1.0 );
		Controls.StrategicViewButton:SetTexture( "assets/UI/Art/Icons/MainStrategicButton.dds" );
		Controls.StrategicMO:SetTexture( "assets/UI/Art/Icons/MainStrategicButton.dds" );
		Controls.StrategicHL:SetTexture( "assets/UI/Art/Icons/MainStrategicButtonHL.dds" );
	end

	SetLegend();
    UpdateOptionsPanel();
end
Events.StrategicViewStateChanged.Add( OnStrategicViewStateChanged );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnMapOptions()	
	Controls.OptionsPanel:SetHide( not Controls.OptionsPanel:IsHidden() );
	Controls.SideStack:CalculateSize();
	Controls.SideStack:ReprocessAnchoring();
	
	SetLegend();
    UpdateOptionsPanel();
end
Controls.MapOptionsButton:RegisterCallback( Mouse.eLClick, OnMapOptions );

-- The hotkey manager button (UI/InGame/SkirmHotkeys) sits in the map options panel; close the panel when it opens the screen.
Controls.HotkeysButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SkirmHotkeysOpen();
end );

-- Reload from Autosave (host only): UI/InGame/SkirmReload.lua asks to confirm. Close the panel first, as for the hotkeys.
Controls.ReloadButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SkirmReloadOpen( SKIRM_RELOAD_MODE_AUTOSAVE );
end );
-- Save and Reload (host only): the same screen, saving the game as it is first
Controls.SaveReloadButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SkirmReloadOpen( SKIRM_RELOAD_MODE_SAVE );
end );

-- Movement Outlines (from Snowve): the rim of the active team's military unit flags shows what they can still do this
-- turn (UI/InGame/UnitFlagManager.lua). One setting, UnitFlagRims in EUI's "Enhanced User Interface Options" user data,
-- shared with an EUI that has its own checkbox in Options > Interface (EUI.MovementOutlines); this one is hidden then.
-- The checkbox handler is further down, with the other map option checkboxes; g_EUIOptions is opened at the top.


----------------------------------------------------------------        
----------------------------------------------------------------        
g_MapOptionDefaults = nil;
local g_PerPlayerMapOptions = {};
----------------------------------------------------------------    
-- Get the map option defaults from the options manager    
----------------------------------------------------------------        
function GetMapOptionDefaults()
	if (g_MapOptionDefaults == nil) then
		-- Pull in the current setting the first time through
		g_MapOptionDefaults = {};
		g_MapOptionDefaults.ShowTrade = OptionsManager.GetShowTradeOn();
		g_MapOptionDefaults.ShowGrid = OptionsManager.GetGridOn();
		g_MapOptionDefaults.ShowYield = OptionsManager.GetYieldOn();
		g_MapOptionDefaults.ShowResources = OptionsManager.GetResourceOn();
		g_MapOptionDefaults.HideTileRecommendations = OptionsManager.IsNoTileRecommendations();

		g_MapOptionDefaults.SVIconMode = 1;
		g_MapOptionDefaults.SVOverlayMode = 1;
		g_MapOptionDefaults.SVShowFeatures = true;
		g_MapOptionDefaults.SVShowFOW = true;
	end
	
	local mapOptions = {};
	for k, v in pairs(g_MapOptionDefaults) do mapOptions[k] = v; end 
	
	return mapOptions;
end

----------------------------------------------------------------    
-- Take the current options and apply them to the game
----------------------------------------------------------------        
function ApplyMapOptions(mapOptions)

	UI.SetGridVisibleMode( mapOptions.ShowGrid );
	UI.SetYieldVisibleMode( mapOptions.ShowYield );
	UI.SetResourceVisibleMode( mapOptions.ShowResources );
	Events.Event_ToggleTradeRouteDisplay(mapOptions.ShowTrade);
	
	LuaEvents.OnRecommendationCheckChanged(mapOptions.HideTileRecommendations);
	
	-- Because outside contexted will also want to access the settings, we have to push them back to the OptionsManager	
	if (PreGame.IsHotSeatGame()) then
		local bChanged = false;
		
		if (OptionsManager.GetGridOn() ~= mapOptions.ShowGrid) then
			OptionsManager.SetGridOn_Cached( mapOptions.ShowGrid );
			bChanged = true;
		end
		if (OptionsManager.GetShowTradeOn() ~= mapOptions.ShowTrade) then 
			OptionsManager.SetShowTradeOn_Cached( mapOptions.ShowTrade );
			bChanged = true;
		end
		if (OptionsManager.GetYieldOn() ~= mapOptions.ShowYield) then
			OptionsManager.SetYieldOn_Cached( mapOptions.ShowYield );
			bChanged = true;
		end
		if (OptionsManager.GetResourceOn() ~= mapOptions.ShowResources) then
			OptionsManager.SetResourceOn_Cached( mapOptions.ShowResources );
			bChanged = true;
		end
		if (OptionsManager.IsNoTileRecommendations() ~= mapOptions.HideTileRecommendations) then
			OptionsManager.SetNoTileRecommendations_Cached(mapOptions.HideTileRecommendations );
			bChanged = true;
		end
		-- We will tell the manager to not write them out
		if (bChanged) then 
			OptionsManager.CommitGameOptions(true);
		end
	end
	
	StrategicViewShowFeatures( mapOptions.SVShowFeatures );
	StrategicViewShowFogOfWar( mapOptions.SVShowFOW );
	SetStrategicViewIconSetting( mapOptions.SVIconMode ); 
	SetStrategicViewOverlay( mapOptions.SVOverlayMode ); 
end

----------------------------------------------------------------    
-- Store the current options to the specified player's slot
----------------------------------------------------------------        
function StoreMapOptions(iPlayer, mapOptions)
	g_PerPlayerMapOptions[iPlayer] = mapOptions;
end

----------------------------------------------------------------        
----------------------------------------------------------------        
function GetMapOptions(iPlayer)

	local mapOptions;
	
	-- Get the options from the local player cache
	if (g_PerPlayerMapOptions[iPlayer] == nil) then
		-- Initialize with the defaults
		mapOptions = GetMapOptionDefaults();			
		StoreMapOptions(iPlayer, mapOptions);
	else
		mapOptions = g_PerPlayerMapOptions[iPlayer];
	end
	
	return mapOptions;
end		

----------------------------------------------------------------        
----------------------------------------------------------------        
function UpdateOptionsPanel()
	
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	
	Controls.ShowTrade:SetCheck( mapOptions.ShowTrade );
	Controls.ShowGrid:SetCheck( mapOptions.ShowGrid );
	Controls.ShowYield:SetCheck( mapOptions.ShowYield );
	Controls.ShowResources:SetCheck( mapOptions.ShowResources );
	Controls.HideRecommendation:SetCheck( mapOptions.HideTileRecommendations );
	Controls.StrategicStack:SetHide( not InStrategicView() );
	
	Controls.ShowFeatures:SetCheck( mapOptions.SVShowFeatures );
	Controls.ShowFogOfWar:SetCheck( mapOptions.SVShowFOW );	

   	Controls.OverlayDropDown:GetButton():SetText(Locale.ConvertTextKey( g_Overlays[mapOptions.SVOverlayMode] ));
	SetLegend(mapOptions.SVOverlayMode);
	
	Controls.IconDropDown:GetButton():SetText( Locale.ConvertTextKey( g_IconModes[mapOptions.SVIconMode] ));

	-- Movement Outlines (see its checkbox below)
	Controls.ShowUnitFlagRims:SetCheck( g_EUIOptions.GetValue( "UnitFlagRims" ) == 1 );
	local eui = MapModData and MapModData.UI_bc1;
	Controls.ShowUnitFlagRims:SetHide( eui ~= nil and eui.MovementOutlines == true );

	-- Reload from Autosave and Save and Reload, for the host of a network game (checked each time: the host can change)
	local bNoReload = SkirmReload_IsAvailable == nil or not SkirmReload_IsAvailable();
	Controls.ReloadButton:SetHide( bNoReload );
	Controls.SaveReloadButton:SetHide( bNoReload );
	
	Controls.StrategicStack:CalculateSize();
	Controls.MainStack:CalculateSize();
	Controls.OptionsPanel:DoAutoSize();
	
	Controls.SideStack:CalculateSize();
	Controls.SideStack:ReprocessAnchoring();
end
Events.GameOptionsChanged.Add(UpdateOptionsPanel);
	
----------------------------------------------------------------        
----------------------------------------------------------------        
function PopulateOverlayPulldown( pullDown )

	for i, text in pairs( g_Overlays ) do
	    controlTable = {};
        pullDown:BuildEntry( "InstanceOne", controlTable );

        controlTable.Button:SetVoid1( i );
        controlTable.Button:SetText( Locale.ConvertTextKey( text ) );
   	end
   	
   	Controls.OverlayDropDown:GetButton():SetText(Locale.ConvertTextKey( g_Overlays[1] ));
	
	pullDown:CalculateInternals();
    pullDown:RegisterSelectionCallback( OnOverlaySelected );
end


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnOverlaySelected( index )
	SetStrategicViewOverlay(index); 
	
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.SVOverlayMode = index;
	
	Controls.OverlayDropDown:GetButton():SetText( Locale.ConvertTextKey( g_Overlays[index] ));
	SetLegend(index);
end

----------------------------------------------------------------        
----------------------------------------------------------------        
function SetLegend(index)
	g_LegendIM:ResetInstances();
	
	local info = GetOverlayLegend();
	if(index ~= nil) then
		Controls.OverlayTitle:SetText(Locale.ConvertTextKey( g_Overlays[index] ));
	end
	
	if(info ~= nil and InStrategicView()) then
		for i, v in pairs(info) do
			local controlTable = g_LegendIM:GetInstance();
			
			local keyColor = { x = v.Color.R, y = v.Color.G, z = v.Color.B, w = 1 };
			controlTable.KeyColor:SetColor(keyColor);
			controlTable.KeyName:LocalizeAndSetText(v.Name);
		end

		Controls.LegendStack:CalculateSize();
		Controls.LegendStack:ReprocessAnchoring();
		
		Controls.LegendFrame:SetHide(false);
		Controls.LegendFrame:DoAutoSize();
		
    	Controls.SideStack:CalculateSize();
    	Controls.SideStack:ReprocessAnchoring();
	else
		Controls.LegendFrame:SetHide(true);
    	Controls.SideStack:CalculateSize();
    	Controls.SideStack:ReprocessAnchoring();
	end
	
end

----------------------------------------------------------------        
----------------------------------------------------------------        
function PopulateIconPulldown( pullDown )
	
	for i, text in pairs(g_IconModes) do
	    controlTable = {};
        pullDown:BuildEntry( "InstanceOne", controlTable );

        controlTable.Button:SetVoid1( i );
        controlTable.Button:SetText( Locale.ConvertTextKey( text ) );
   	end
   	
   	Controls.IconDropDown:GetButton():SetText(Locale.ConvertTextKey( g_IconModes[1] ));
	
	pullDown:CalculateInternals();
    pullDown:RegisterSelectionCallback( OnIconModeSelected );
end


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnIconModeSelected( index )
	SetStrategicViewIconSetting(index); 
	
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.SVIconMode = index;
	
	Controls.IconDropDown:GetButton():SetText( Locale.ConvertTextKey( g_IconModes[index] ));
end


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnShowFeaturesChecked( bIsChecked )
	StrategicViewShowFeatures( bIsChecked );
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.SVShowFeatures = bIsChecked;
end
Controls.ShowFeatures:RegisterCheckHandler( OnShowFeaturesChecked );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnShowFOWChecked( bIsChecked )
	StrategicViewShowFogOfWar( bIsChecked );
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.SVShowFOW = bIsChecked;
end
Controls.ShowFogOfWar:RegisterCheckHandler( OnShowFOWChecked );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnShowGridChecked( bIsChecked )
	
	UI.SetGridVisibleMode(bIsChecked);
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowGrid = bIsChecked;
	
	OptionsManager.SetGridOn_Cached( bIsChecked );
	OptionsManager.CommitGameOptions( PreGame.IsHotSeatGame() );
		
end
Controls.ShowGrid:RegisterCheckHandler( OnShowGridChecked );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnGridOn()
    Controls.ShowGrid:SetCheck( true );
    
    local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowGrid = true;
	
end
Events.SerialEventHexGridOn.Add( OnGridOn )


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnGridOff()
    Controls.ShowGrid:SetCheck( false );
    
    local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowGrid = false;
	
end
Events.SerialEventHexGridOff.Add( OnGridOff )

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnShowTradeToggled( bIsChecked )
	Controls.ShowTrade:SetCheck(bIsChecked);
	
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowTrade = bIsChecked;
end
Events.Event_ToggleTradeRouteDisplay.Add( OnShowTradeToggled )

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnShowTradeChecked( bIsChecked )
	Events.Event_ToggleTradeRouteDisplay(bIsChecked);
	
	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowTrade = bIsChecked;
    
	OptionsManager.SetShowTradeOn_Cached( bIsChecked );
	OptionsManager.CommitGameOptions( PreGame.IsHotSeatGame() );
end
Controls.ShowTrade:RegisterCheckHandler( OnShowTradeChecked );

----------------------------------------------------------------        
----------------------------------------------------------------        
function OnYieldChecked( bIsChecked )
    UI.SetYieldVisibleMode(bIsChecked);
    local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowYield = bIsChecked;
    
	OptionsManager.SetYieldOn_Cached( bIsChecked );
	OptionsManager.CommitGameOptions( PreGame.IsHotSeatGame() );
end
Controls.ShowYield:RegisterCheckHandler( OnYieldChecked );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnResourcesChecked( bIsChecked )
    UI.SetResourceVisibleMode(bIsChecked);
    local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.ShowResources = bIsChecked;
    
	OptionsManager.SetResourceOn_Cached( bIsChecked );
	OptionsManager.CommitGameOptions(PreGame.IsHotSeatGame());
    
end
Controls.ShowResources:RegisterCheckHandler( OnResourcesChecked );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnYieldDisplay( type )

	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	
    if( type == YieldDisplayTypes.USER_ALL_ON ) then
        Controls.ShowYield:SetCheck( true );
        mapOptions.ShowYield = true;
        
    elseif( type == YieldDisplayTypes.USER_ALL_OFF ) then
        Controls.ShowYield:SetCheck( false );
         mapOptions.ShowYield = false;
        
    elseif( type == YieldDisplayTypes.USER_ALL_RESOURCE_ON ) then
        Controls.ShowResources:SetCheck( true );
        mapOptions.ShowResources = true;
        
    elseif( type == YieldDisplayTypes.USER_ALL_RESOURCE_OFF ) then
        Controls.ShowResources:SetCheck( false );
        mapOptions.ShowResources = false;
    end
    
end
Events.RequestYieldDisplay.Add( OnYieldDisplay );


----------------------------------------------------------------        
----------------------------------------------------------------        
function OnRecommendationChecked( bIsChecked )

	local mapOptions = GetMapOptions(Game.GetActivePlayer());
	mapOptions.HideTileRecommendations = bIsChecked;
	
	OptionsManager.SetNoTileRecommendations_Cached( bIsChecked );
	OptionsManager.CommitGameOptions(PreGame.IsHotSeatGame());
	LuaEvents.OnRecommendationCheckChanged( bIsChecked );
end
Controls.HideRecommendation:RegisterCheckHandler( OnRecommendationChecked );

----------------------------------------------------------------
-- Player Indicators panel checkbox. The panel itself is drawn by
-- SkirmSettlePlans (top left of the screen); the setting is saved per machine
-- in LekmodData and is on unless it was switched off.
----------------------------------------------------------------
Controls.ShowSettlePlanPanel:SetCheck( LekmodData.GetValue( "bEnabledSettlePlanPanel" ) ~= 0 );
Controls.ShowSettlePlanPanel:RegisterCheckHandler( function( bIsChecked )
	LekmodData.SetValue( "bEnabledSettlePlanPanel", bIsChecked and 1 or 0 );
	LuaEvents.SkirmSettlePlanPanelToggled( bIsChecked );
end );

----------------------------------------------------------------
-- High Contrast Civ Colors checkbox: applied by UI/InGame/SkirmCivColors.lua,
-- which also reads the setting when the game's UI loads. Only this player's
-- screen changes. Saved per machine in LekmodData; off unless switched on.
----------------------------------------------------------------
Controls.HighContrastCivColors:SetCheck( LekmodData.GetValue( "bEnabledHighContrastCivColors" ) == 1 );
Controls.HighContrastCivColors:RegisterCheckHandler( function( bIsChecked )
	LekmodData.SetValue( "bEnabledHighContrastCivColors", bIsChecked and 1 or 0 );
	LuaEvents.SkirmHighContrastCivColorsToggled( bIsChecked );
end );

Controls.ShowUnitFlagRims:RegisterCheckHandler( function( bIsChecked )
	g_EUIOptions.SetValue( "UnitFlagRims", bIsChecked and 1 or 0 );
	LuaEvents.EUI_MovementOutlinesChanged( bIsChecked );
end );

----------------------------------------------------------------        
----------------------------------------------------------------   
function UpdateStrategicViewToggleTT()
	local controlInfo = GameInfo.Controls.CONTROL_TOGGLE_STRATEGIC_VIEW;
	if( controlInfo ~= nil and type(controlInfo) == "table" ) then
		local hotKey = controlInfo.HotKey;
		if( hotKey ~= nil and type(hotKey) == "string" ) then
			local keyDesc = Locale.GetHotKeyDescription(hotKey, controlInfo.CtrlDown, controlInfo.AltDown, controlInfo.ShiftDown);
			if( keyDesc ~= nil and type(keyDesc) == "string" ) then
				local sToolTip = Locale.ConvertTextKey("TXT_KEY_POP_STRATEGIC_VIEW_TT");
				Controls.StrategicViewButton:SetToolTipString(sToolTip .. " (" .. keyDesc .. ")");
			end
		end
	end
end

----------------------------------------------------------------
-- 'Active' (local human) player has changed
----------------------------------------------------------------
function OnActivePlayerChanged(iActivePlayer, iPrevActivePlayer)

	local mapOptions = GetMapOptions(iActivePlayer);
	ApplyMapOptions(mapOptions);
	UpdateOptionsPanel();
	
	if (not Controls.OptionsPanel:IsHidden()) then
		OnMapOptions();
	end
end
Events.GameplaySetActivePlayer.Add(OnActivePlayerChanged);

PopulateOverlayPulldown( Controls.OverlayDropDown );
PopulateIconPulldown( Controls.IconDropDown );
UpdateOptionsPanel();
UpdateStrategicViewToggleTT();

-------------------------
--- STREAMER PANEL UI ---
-------------------------

local STREAMER_POLICIES_Y = 8;
local STREAMER_BELIEFS1_Y = 30;
local STREAMER_BELIEFS2_Y = 52;
local STREAMER_RANDOM_UA_Y = 8;
local STREAMER_RANDOM_UA_LINE_HEIGHT = 22;
local STREAMER_PANEL_WIDTH = 540;
local STREAMER_PANEL_HEIGHT = 78;
local STREAMER_PANEL_HEIGHT_WITH_RANDOM_UA = 100;

local g_randomUATraitSourceQuery = nil;

local function InitializeStreamerRandomUAQueries()
	if g_randomUATraitSourceQuery == nil then
		g_randomUATraitSourceQuery = DB.CreateQuery([[
			SELECT Civilizations.ShortDescription
			FROM Leader_Traits
			INNER JOIN Leaders ON Leader_Traits.LeaderType = Leaders.Type
			INNER JOIN Civilization_Leaders ON Leaders.Type = Civilization_Leaders.LeaderheadType
			INNER JOIN Civilizations ON Civilization_Leaders.CivilizationType = Civilizations.Type
			WHERE Leader_Traits.TraitType = ?
			LIMIT 1
		]]);
	end
end

local function PlayerHasRandomUAMarker(pPlayer)
	if pPlayer == nil then
		return false;
	end

	local civInfo = GameInfo.Civilizations[pPlayer:GetCivilizationType()];
	if civInfo == nil then
		return false;
	end

	for leaderRow in GameInfo.Civilization_Leaders{ CivilizationType = civInfo.Type } do
		for traitRow in GameInfo.Leader_Traits{ LeaderType = leaderRow.LeaderheadType } do
			local traitInfo = GameInfo.Traits[traitRow.TraitType];
			if traitInfo ~= nil and traitInfo.RandomUA then
				return true;
			end
		end
	end

	return false;
end

local function GetRandomGrantedTraitSourceCivName(traitType)
	InitializeStreamerRandomUAQueries();

	for row in g_randomUATraitSourceQuery(traitType) do
		return Locale.ConvertTextKey(row.ShortDescription);
	end

	return nil;
end

local function BuildRandomUASummaryText(pPlayer)
	if pPlayer == nil or not PlayerHasRandomUAMarker(pPlayer) or pPlayer.GetRandomGrantedTrait == nil then
		return "";
	end

	local iGrantedTrait = pPlayer:GetRandomGrantedTrait();
	if iGrantedTrait == nil or iGrantedTrait < 0 then
		return "";
	end

	local traitInfo = GameInfo.Traits[iGrantedTrait];
	if traitInfo == nil then
		return "";
	end

	local summaryParts = {};
	local traitName = Locale.ConvertTextKey(traitInfo.ShortDescription);
	local sourceCivName = GetRandomGrantedTraitSourceCivName(traitInfo.Type);
	if sourceCivName ~= nil and sourceCivName ~= "" then
		table.insert(summaryParts, traitName .. " (" .. sourceCivName .. ")");
	else
		table.insert(summaryParts, traitName);
	end

	if pPlayer.GetRandomGrantedUUType ~= nil then
		local iGrantedUU = pPlayer:GetRandomGrantedUUType();
		if iGrantedUU ~= nil and iGrantedUU >= 0 then
			local unitInfo = GameInfo.Units[iGrantedUU];
			if unitInfo ~= nil then
				table.insert(summaryParts, Locale.ConvertTextKey(unitInfo.Description));
			end
		end
	end

	if pPlayer.GetRandomGrantedUBType ~= nil then
		local iGrantedUB = pPlayer:GetRandomGrantedUBType();
		if iGrantedUB ~= nil and iGrantedUB >= 0 then
			local buildingInfo = GameInfo.Buildings[iGrantedUB];
			if buildingInfo ~= nil then
				table.insert(summaryParts, Locale.ConvertTextKey(buildingInfo.Description));
			end
		end
	end

	if #summaryParts == 0 then
		return "";
	end

	return Locale.ConvertTextKey("TXT_KEY_SKIRM_RANDOM_UA_ACQUIRED_SUMMARY") .. ": " .. table.concat(summaryParts, ", ");
end

local function ApplyStreamerPanelLayout(bShowRandomUA)
	local yOffset = 0;
	if bShowRandomUA then
		yOffset = STREAMER_RANDOM_UA_LINE_HEIGHT;
	end

	Controls.StreamerPoliciesText:SetOffsetVal(0, STREAMER_POLICIES_Y + yOffset);
	Controls.StreamerBeliefs1Text:SetOffsetVal(0, STREAMER_BELIEFS1_Y + yOffset);
	Controls.StreamerBeliefs2Text:SetOffsetVal(0, STREAMER_BELIEFS2_Y + yOffset);

	local panelHeight = STREAMER_PANEL_HEIGHT;
	if bShowRandomUA then
		panelHeight = STREAMER_PANEL_HEIGHT_WITH_RANDOM_UA;
	end
	Controls.StreamerPanel:SetSizeVal(STREAMER_PANEL_WIDTH, panelHeight);
end

-- The religion (or pantheon) that is the majority in the most of the player's cities.
-- Returns the religion ID, ReligionTypes.RELIGION_PANTHEON for the pantheon, or nil when
-- none of the player's cities follows anything. Ties go to the player's own religion,
-- then any religion over the pantheon, then the lower religion ID, so it does not flicker.
local function GetStreamerMajorityReligion(pPlayer)
	local counts = {};
	for pCity in pPlayer:Cities() do
		local eReligion = pCity:GetReligiousMajority();
		if (eReligion ~= nil and eReligion >= ReligionTypes.RELIGION_PANTHEON) then
			counts[eReligion] = (counts[eReligion] or 0) + 1;
		end
	end

	local eOwn = pPlayer:HasCreatedReligion() and pPlayer:GetReligionCreatedByPlayer() or nil;
	local function Better(eA, eB)
		if (counts[eA] ~= counts[eB]) then
			return counts[eA] > counts[eB];
		end
		if ((eA == eOwn) ~= (eB == eOwn)) then
			return eA == eOwn;
		end
		local bPantheonA = (eA == ReligionTypes.RELIGION_PANTHEON);
		if (bPantheonA ~= (eB == ReligionTypes.RELIGION_PANTHEON)) then
			return not bPantheonA;
		end
		return eA < eB;
	end

	local eBest = nil;
	for eReligion in pairs(counts) do
		if (eBest == nil or Better(eReligion, eBest)) then
			eBest = eReligion;
		end
	end
	return eBest;
end

function UpdateStreamerView()
	local pActivePlayer = Players[ Game.GetActivePlayer() ];
	if (pActivePlayer == nil) then
		return;
	end

	-- Policies
	local strPoliciesTextFull = "";
	local strPoliciesTextAbbreviated = "";
	for pPolicyBranch in GameInfo.PolicyBranchTypes() do
		local iPolicyBranch = pPolicyBranch.ID;
					
		local iCount = 0;
		local bBranchOpened = pActivePlayer:IsPolicyBranchUnlocked(iPolicyBranch);

		for pPolicy in GameInfo.Policies() do
			local iPolicy = pPolicy.ID;
						
			if (pPolicy.PolicyBranchType == pPolicyBranch.Type) then
				if (pActivePlayer:HasPolicy(iPolicy)) then
					iCount = iCount + 1;
				end
			end
		end

		if (iCount > 0 or bBranchOpened) then
			if (strPoliciesTextFull ~= "") then
				strPoliciesTextFull = strPoliciesTextFull .. ", ";
				strPoliciesTextAbbreviated = strPoliciesTextAbbreviated .. ", ";
			end

			local strBranchName = Locale.ConvertTextKey(pPolicyBranch.Description);
			--local strBranchNameAbbrev = string.upper(string.sub(strBranchName, 1, 2));
			local strBranchNameAbbrev = string.sub(strBranchName, 1, 3);

			strPoliciesTextFull = strPoliciesTextFull .. strBranchName .. " " .. iCount;
			strPoliciesTextAbbreviated = strPoliciesTextAbbreviated .. strBranchNameAbbrev .. " " .. iCount;
		end
	end

	-- if it's empty, make it look right and grey it out
	if (strPoliciesTextFull == "") then
		strPoliciesText = "[COLOR_GREY]" .. Locale.ConvertTextKey("TXT_KEY_VP_POLICIES") .. ": " .. Locale.ConvertTextKey("TXT_KEY_RO_BELIEFS_NONE") .. "[ENDCOLOR]";
	-- otherwise, if it's too long, use the abbrivated version
	elseif (string.len(strPoliciesTextFull) > 75) then
		strPoliciesText = strPoliciesTextAbbreviated;
	-- otherwise, use the full version
	else
		strPoliciesText = strPoliciesTextFull;
	end

	-- religion strings: the religion most of the player's cities follow
	local strReligion1Text = "";
	local strReligion2Text = "";
	local eMajority = GetStreamerMajorityReligion(pActivePlayer);
	if (eMajority == nil and pActivePlayer:HasCreatedReligion()) then
		-- no city follows anything yet: fall back to the player's own
		eMajority = pActivePlayer:GetReligionCreatedByPlayer();
	end
	if (eMajority ~= nil and eMajority > ReligionTypes.RELIGION_PANTHEON) then
		local beliefCount = 0;
		local eReligion = eMajority;
		for i,v in ipairs(Game.GetBeliefsInReligion(eReligion)) do
			local belief = GameInfo.Beliefs[v];
			if (belief ~= nil) then
				if (beliefCount < 3) then
					-- first religion line
					if (strReligion1Text ~= "") then
						strReligion1Text = strReligion1Text .. ", ";
					end
					strReligion1Text = strReligion1Text .. Locale.ConvertTextKey(belief.ShortDescription);
				else
					-- second religion line
					if (strReligion2Text == "") then
						strReligion1Text = strReligion1Text .. ", ";
					else
						strReligion2Text = strReligion2Text .. ", ";
					end
					strReligion2Text = strReligion2Text .. Locale.ConvertTextKey(belief.ShortDescription);
				end
				beliefCount = beliefCount + 1;
			end
		end
		local iFounder = Game.GetFounder(eReligion, -1);
		if (iFounder ~= nil and iFounder >= 0 and iFounder ~= pActivePlayer:GetID() and Players[iFounder] ~= nil) then
			-- someone else's religion, so say whose it is
			local strFounder = " (" .. Players[iFounder]:GetName() .. ")";
			if (strReligion2Text ~= "") then
				strReligion2Text = strReligion2Text .. strFounder;
			else
				strReligion1Text = strReligion1Text .. strFounder;
			end
		end
	elseif (pActivePlayer:HasCreatedPantheon()) then
		local belief = GameInfo.Beliefs[pActivePlayer:GetBeliefInPantheon()];
		if (belief ~= nil) then
			strReligion1Text = Locale.ConvertTextKey("TXT_KEY_RELIGION_PANTHEON") .. ": " .. Locale.ConvertTextKey(belief.ShortDescription);
			strReligion2Text = "[COLOR_GREY]" .. Locale.ConvertTextKey("TXT_KEY_RO_WR_RELIGION") .. ": " .. Locale.ConvertTextKey("TXT_KEY_RO_BELIEFS_NONE") .. "[ENDCOLOR]";
		end
	else
		strReligion1Text = "[COLOR_GREY]" .. Locale.ConvertTextKey("TXT_KEY_RELIGION_PANTHEON") .. ": " .. Locale.ConvertTextKey("TXT_KEY_RO_BELIEFS_NONE") .. "[ENDCOLOR]";
		strReligion2Text = "";
	end

	local strRandomUAText = BuildRandomUASummaryText(pActivePlayer);
	local bShowRandomUA = (strRandomUAText ~= "");
	if bShowRandomUA then
		Controls.StreamerRandomUAText:SetText(strRandomUAText);
		Controls.StreamerRandomUAText:SetHide(false);
	else
		Controls.StreamerRandomUAText:SetHide(true);
	end
	ApplyStreamerPanelLayout(bShowRandomUA);

	Controls.StreamerPoliciesText:SetText(strPoliciesText);
	Controls.StreamerBeliefs1Text:SetText(strReligion1Text);
	Controls.StreamerBeliefs2Text:SetText(strReligion2Text);
end



local bEnabledStreamerPanel = LekmodData.GetValue("bEnabledStreamerPanel") or 0;

function OnStreamerViewShow()
	--set the value in the database
	LekmodData.SetValue("bEnabledStreamerPanel", 1);

	
	print(bEnabledStreamerPanel);
	print("OnStreamerViewShow");
    UpdateStreamerView();
	Controls.StreamerPanel:SetHide(false);
	Controls.StreamerViewButtonOpen:SetHide(true);
	Controls.StreamerViewButtonClose:SetHide(false);
end
Controls.StreamerViewButtonOpen:RegisterCallback( Mouse.eLClick, OnStreamerViewShow );

function OnStreamerViewHide()
	LekmodData.SetValue("bEnabledStreamerPanel", 0);
	print(bEnabledStreamerPanel);
	Controls.StreamerPanel:SetHide(true);
	Controls.StreamerViewButtonOpen:SetHide(false);
	Controls.StreamerViewButtonClose:SetHide(true);
end
Controls.StreamerViewButtonClose:RegisterCallback( Mouse.eLClick, OnStreamerViewHide );

function onGameLoadStreamerPanel()
	print("onGameLoadStreamerPanel");
	if (bEnabledStreamerPanel == 1) then
		OnStreamerViewShow();
	else
		OnStreamerViewHide();
	end
end
Events.SequenceGameInitComplete.Add(onGameLoadStreamerPanel);

GameEvents.PlayerAdoptPolicyBranch.Add(UpdateStreamerView);
GameEvents.PlayerAdoptPolicy.Add(UpdateStreamerView);
GameEvents.PantheonFounded.Add(UpdateStreamerView);
GameEvents.ReligionFounded.Add(UpdateStreamerView);
GameEvents.ReligionEnhanced.Add(UpdateStreamerView);
GameEvents.ReformationAdded.Add(UpdateStreamerView);
-- the majority religion changes when the active player's cities convert, are taken or are founded
local function UpdateStreamerViewForPlayer(iPlayer)
	if (iPlayer == Game.GetActivePlayer()) then
		UpdateStreamerView();
	end
end
GameEvents.CityConvertsReligion.Add(function(iOwner) UpdateStreamerViewForPlayer(iOwner); end);
GameEvents.PlayerCityFounded.Add(function(iPlayer) UpdateStreamerViewForPlayer(iPlayer); end);
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bCapital, iX, iY, iNewOwner)
	if (iOldOwner == Game.GetActivePlayer() or iNewOwner == Game.GetActivePlayer()) then
		UpdateStreamerView();
	end
end);
UpdateStreamerView();