----------------------------------------------------------------        
----------------------------------------------------------------        
include( "InstanceManager" );
include( "SnowveReloadUtils" );	-- SnowveReload_IsAvailable, for the Reload from Autosave and Save and Reload buttons

local g_LegendIM = InstanceManager:new( "LegendKey", "Item", Controls.LegendStack );
local g_Overlays = GetStrategicViewOverlays();
local g_IconModes = GetStrategicViewIconSettings();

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

----------------------------------------------------------------        
----------------------------------------------------------------        
-- Left-click pauses, right-click resets. The handler names used to say the opposite, which is what
-- made this look like a wiring bug; the buttons are long-standing and players have muscle memory for
-- them, so the names and the tooltip were matched to the buttons rather than the other way round.
-- CONTROL_SCORES is the pause path in CvGame::doControl (gift unit -7) and CONTROL_UNIT_ICONS is the
-- reset path (gift unit -1) -- both control names are vanilla and unrelated to what they do here.
--
-- Neither handler touches the counters. ResponseGiftUnit already calls ChangeTurnPauseCount /
-- ChangeTurnResetCount when the message arrives, and that runs on every client. Incrementing here as
-- well gave the player who pressed the button +2 against everyone else's +1, and since the counters
-- are written into REPLAYDATASET_TURNPAUSES/TURNRESETS every turn and those datasets are serialized
-- by CvPlayer::Write, the presser's saved player state drifted from everyone else's with each press.
function OnPauseTurnTimer()
	local bIsObserver = PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER;
	if (not bIsObserver) then
		Game.DoControl(GameInfoTypes.CONTROL_SCORES);
	end		
end
Controls.ResetTurnTimerButton:RegisterCallback( Mouse.eLClick, OnPauseTurnTimer );

function OnResetTurnTimer()
	local bIsObserver = PreGame.GetSlotStatus( Game.GetActivePlayer() ) == SlotStatus.SS_OBSERVER;
	if (not bIsObserver) then
		Game.DoControl(GameInfoTypes.CONTROL_UNIT_ICONS);
	end		
end
Controls.ResetTurnTimerButton:RegisterCallback( Mouse.eRClick, OnResetTurnTimer );

-- A network game loaded from a save starts with the turn timer paused (Network.SendGiftUnit( -1, -11 ),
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
		Network.SendGiftUnit( -1, -11 );
	end
end );

-- A civ's player disconnecting pauses the turn timer, and their return unpauses it if that pause still stands
-- (Network.SendGiftUnit( -1, -200 - p ) and ( -1, -300 - p ), CvDllNetMessageHandler::ResponseGiftUnit, which also
-- leaves a pause made by hand alone). Every client notes who left and is waited for; only the lowest-ID player still
-- connected sends, so the host leaving needs no host migration. A repeat sent while views disagree is ignored by the
-- DLL. "Back" means connected and done hot joining (loading back in), so the clock doesn't run during their load.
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
----------------------------------------------------------------        
function OnStrategicViewStateChanged(bStrategicView)
	if bStrategicView then
		Controls.ShowResources:SetDisabled( true );
		Controls.ShowResources:SetAlpha( 0.5 );
		Controls.StrategicViewButton:SetTexture( "assets/UI/Art/Icons/MainWorldButton.dds" );
		Controls.StrategicMO:SetTexture( "assets/UI/Art/Icons/MainWorldButton.dds" );
		Controls.StrategicHL:SetTexture( "assets/UI/Art/Icons/MainWorldButtonHL.dds" );
	else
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
	
	-- Snowve: Movement Outlines (see its checkbox below)
	Controls.ShowUnitFlagRims:SetCheck( Modding.OpenUserData( "Enhanced User Interface Options", 1 ).GetValue( "UnitFlagRims" ) == 1 );
	local eui = MapModData and MapModData.UI_bc1;
	Controls.ShowUnitFlagRims:SetHide( eui ~= nil and eui.MovementOutlines == true );

	-- Snowve: Reload from Autosave and Save and Reload, for the host of a network game (checked each time: the host can change)
	local bNoReload = SnowveReload_IsAvailable == nil or not SnowveReload_IsAvailable();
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


----------------------------------------------------------------
-- Streamer Panel toggle
--
-- The panel itself is drawn by MPTurnPanel (it sits where the turn queue used
-- to be). The checkbox in the map options panel only flips the saved setting and
-- tells that context about it through LuaEvents.StreamerPanelToggled. The setting
-- is per-machine user data, read by both contexts, and is on unless it was
-- switched off.
----------------------------------------------------------------
local g_StreamerUserData = Modding.OpenUserData( "SnowveData", 1 );

local function IsStreamerPanelEnabled()
	return g_StreamerUserData.GetValue( "bEnabledStreamerPanel" ) ~= 0;
end

Controls.ShowStreamerPanel:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledStreamerPanel", bIsChecked and 1 or 0 );
	LuaEvents.StreamerPanelToggled( bIsChecked );
end );

-- Timer Speed Button checkbox: the speed text in the turn timer circle is drawn by
-- MPTurnPanel, which hears about it through LuaEvents.TimerSpeedButtonToggled.
-- Same per-machine user data; on unless it was switched off.
local function IsTimerSpeedButtonEnabled()
	return g_StreamerUserData.GetValue( "bEnabledTimerSpeedButton" ) ~= 0;
end

Controls.ShowTimerSpeedButton:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledTimerSpeedButton", bIsChecked and 1 or 0 );
	LuaEvents.TimerSpeedButtonToggled( bIsChecked );
end );

-- Movement Outlines checkbox: unit flag rims, drawn by UnitFlagManager. The setting is EUI's UnitFlagRims, shared
-- with EUI's Options > Interface; hidden when that EUI has the option (EUI.MovementOutlines).
local g_EUIOptions = Modding.OpenUserData( "Enhanced User Interface Options", 1 );

Controls.ShowUnitFlagRims:RegisterCheckHandler( function( bIsChecked )
	g_EUIOptions.SetValue( "UnitFlagRims", bIsChecked and 1 or 0 );
	LuaEvents.EUI_MovementOutlinesChanged( bIsChecked );
end );

-- High Contrast Civ Colors checkbox: applied by UI/SnowveCivColors.lua, which also reads the setting when the
-- game's UI loads. Only this player's screen changes. Same per-machine user data; off unless it was switched on.
local function IsHighContrastCivColorsEnabled()
	return g_StreamerUserData.GetValue( "bEnabledHighContrastCivColors" ) == 1;
end

Controls.HighContrastCivColors:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledHighContrastCivColors", bIsChecked and 1 or 0 );
	LuaEvents.SnowveHighContrastCivColorsToggled( bIsChecked );
end );

-- Respond to Deal(s) checkbox: the end turn button (UI/ActionInfoPanel.lua) says Respond to Deal(s) and opens
-- another human's proposed deal before ending the turn. Same per-machine user data; off unless it was switched on.
local function IsRespondToDealsEnabled()
	return g_StreamerUserData.GetValue( "bEnabledRespondToDeals" ) == 1;
end

Controls.RespondToDeals:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledRespondToDeals", bIsChecked and 1 or 0 );
	LuaEvents.SnowveRespondToDealsToggled( bIsChecked );
end );

-- Notification Click Guard checkbox: shows RightCurtainBlock, an invisible 100px
-- strip down the right edge of the screen that consumes clicks, so a click that
-- misses a notification icon does not land on the map. Same per-machine user
-- data; unlike the others it is off unless it was switched on.
local function IsNotificationClickGuardEnabled()
	return g_StreamerUserData.GetValue( "bEnabledNotificationClickGuard" ) == 1;
end

Controls.NotificationClickGuard:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledNotificationClickGuard", bIsChecked and 1 or 0 );
	Controls.RightCurtainBlock:SetHide( not bIsChecked );
end );

-- The hotkey manager button sits in the map options panel; close the panel when it opens the screen.
Controls.HotkeysButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SnowveHotkeysOpen();
end );
Controls.MapInfoButton:RegisterCallback( Mouse.eLClick, function() LuaEvents.SnowveMapInfoOpen(); end );
-- Reload from Autosave (host only): UI/SnowveReload.lua asks to confirm. Close the panel first, as for the hotkeys.
Controls.ReloadButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SnowveReloadOpen( SNOWVE_RELOAD_MODE_AUTOSAVE );
end );
-- Save and Reload (host only): the same screen, saving the game as it is first
Controls.SaveReloadButton:RegisterCallback( Mouse.eLClick, function()
	if not Controls.OptionsPanel:IsHidden() then
		OnMapOptions();
	end
	LuaEvents.SnowveReloadOpen( SNOWVE_RELOAD_MODE_SAVE );
end );

-- View Game Summary (right of the Streamer Panel): opens UI/EndGameMenu. Shown while that screen is closed, once
-- it has been closed with its Close Menu button (the game is over) or once the
-- active player is the last human connected to a multiplayer game.
local g_bEndGameMenuOpen = false;
local g_bEndGameMenuClosed = false;

local function IsLastHumanInGame()
	if not Game.IsNetworkMultiPlayer() then
		return false;
	end
	local iActivePlayer = Game.GetActivePlayer();
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if iPlayer ~= iActivePlayer and pPlayer:IsHuman() and Network.IsPlayerConnected( iPlayer ) then
			return false;
		end
	end
	return true;
end

local function UpdateViewSummaryButton()
	local bShow = not g_bEndGameMenuOpen and (g_bEndGameMenuClosed or IsLastHumanInGame());
	Controls.ViewSummaryButton:SetHide( not bShow );
end

Controls.ViewSummaryButton:RegisterCallback( Mouse.eLClick, function() LuaEvents.SnowveEndGameMenuReopen(); end );
LuaEvents.SnowveEndGameMenuClosed.Add( function()
	g_bEndGameMenuOpen = false;
	g_bEndGameMenuClosed = true;
	UpdateViewSummaryButton();
end );
LuaEvents.SnowveEndGameMenuOpened.Add( function()
	g_bEndGameMenuOpen = true;
	UpdateViewSummaryButton();
end );
Events.MultiplayerGamePlayerDisconnected.Add( UpdateViewSummaryButton );
Events.MultiplayerGamePlayerUpdated.Add( UpdateViewSummaryButton );
Events.ActivePlayerTurnStart.Add( UpdateViewSummaryButton );
UpdateViewSummaryButton();

----------------------------------------------------------------
-- Player Indicators panel checkbox (map options panel)
--
-- The panel itself is drawn by SnowveSettlePlans (top left of the screen). The
-- checkbox flips the saved setting and tells that context through
-- LuaEvents.SnowveSettlePlanPanelToggled. Same per-machine user data as the
-- streamer panel; on unless it was switched off.
----------------------------------------------------------------
local function IsSettlePlanPanelEnabled()
	return g_StreamerUserData.GetValue( "bEnabledSettlePlanPanel" ) ~= 0;
end

Controls.ShowSettlePlanPanel:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledSettlePlanPanel", bIsChecked and 1 or 0 );
	LuaEvents.SnowveSettlePlanPanelToggled( bIsChecked );
end );
-- The Player Indicators Panel key (Shift+G, UI/SnowveSettlePlans.lua) flips it too: the checkbox follows
LuaEvents.SnowveSettlePlanPanelToggled.Add( function( bEnabled )
	Controls.ShowSettlePlanPanel:SetCheck( bEnabled );
end );

-- Chump Check checkbox: UI/SnowveChumpCheck asks before founding a city on a tile with none of the team's city spot
-- marks. Same per-machine user data; off unless ticked.
local function IsChumpCheckEnabled()
	return g_StreamerUserData.GetValue( "bEnabledChumpCheck" ) == 1;
end

Controls.ChumpCheck:RegisterCheckHandler( function( bIsChecked )
	g_StreamerUserData.SetValue( "bEnabledChumpCheck", bIsChecked and 1 or 0 );
	LuaEvents.SnowveChumpCheckToggled( bIsChecked );
end );

----------------------------------------------------------------
-- Button column beside the minimap, bottom to top: strategic view and map
-- options (both in the XML stack), then turn timer (only when the turn timer is
-- on), map info, reset turn. Every slot above the stack is placed here from
-- one running offset so a new button can't land on top of another one. The
-- hotkey manager button and the Player Indicators and Streamer Panel checkboxes
-- live in the map options panel. With the turn timer shown the column reaches
-- 181, under the top of the minimap frame (237: its 276 height less the 39 it
-- hangs below the screen), which left room for one more button: reset turn,
-- which ends at 226. The column is full now.
----------------------------------------------------------------
local BUTTON_COLUMN_X = 346;
local BUTTON_COLUMN_FIRST_Y = 91;	-- directly above the map options button
local BUTTON_SLOT_HEIGHT = 45;

function LayoutButtonColumn()
	local y = BUTTON_COLUMN_FIRST_Y;
	if not Controls.ResetTurnTimerButton:IsHidden() then
		Controls.ResetTurnTimerButton:SetOffsetVal( BUTTON_COLUMN_X, y );
		y = y + BUTTON_SLOT_HEIGHT;
	end
	Controls.MapInfoButton:SetOffsetVal( BUTTON_COLUMN_X, y );
	y = y + BUTTON_SLOT_HEIGHT;
	Controls.TurnResetButton:SetOffsetVal( BUTTON_COLUMN_X, y );
end
LayoutButtonColumn();

Controls.ShowStreamerPanel:SetCheck( IsStreamerPanelEnabled() );
Controls.ShowTimerSpeedButton:SetCheck( IsTimerSpeedButtonEnabled() );
Controls.HighContrastCivColors:SetCheck( IsHighContrastCivColorsEnabled() );
Controls.RespondToDeals:SetCheck( IsRespondToDealsEnabled() );
Controls.ShowSettlePlanPanel:SetCheck( IsSettlePlanPanelEnabled() );
Controls.ChumpCheck:SetCheck( IsChumpCheckEnabled() );
Controls.NotificationClickGuard:SetCheck( IsNotificationClickGuardEnabled() );
Controls.RightCurtainBlock:SetHide( not IsNotificationClickGuardEnabled() );

----------------------------------------------------------------
-- Reset Turn (top of the button column): sends Network.SendGiftUnit( -1, -1000 - fingerprint )
-- (Player:GetTurnResetFingerprint()), a request every other player's client confirms before the requester's client
-- sends the go-ahead (CvTurnReset.cpp; UI/SnowveTurnResetLock.lua locks every screen meanwhile). Then
-- CvPlayer::DoTurnReset on every client: units back where they started the turn,
-- units deleted this turn rebuilt, cities founded this turn back to settlers, tile work and chops undone, deals
-- made this turn broken. Player:GetTurnResetBlocker() says why it can't be used
-- now; the DLL checks it again when the message arrives. Hidden for observers,
-- in games where the lobby turned the Reset Turn option off, and for good once
-- the game is past the option's last turn (Game.GetTurnResetLastTurn, -1 = off).
----------------------------------------------------------------
local TURN_RESET_REASONS = {	-- CvPlayer::TurnResetBlocker
	[2] = "TXT_KEY_SNOWVE_TURN_RESET_AT_WAR",
	[3] = "TXT_KEY_SNOWVE_TURN_RESET_TURN_OVER",
	[4] = "TXT_KEY_SNOWVE_TURN_RESET_NOTHING_TO_RESET",
	[5] = "TXT_KEY_SNOWVE_TURN_RESET_TILE_TAKEN",
	[6] = "TXT_KEY_SNOWVE_TURN_RESET_CITY_PURCHASE",
	[7] = "TXT_KEY_SNOWVE_TURN_RESET_DEAL_LOCKED",
	[9] = "TXT_KEY_SNOWVE_TURN_RESET_GREAT_PERSON",
	[10] = "TXT_KEY_SNOWVE_TURN_RESET_RELIGION",
	[11] = "TXT_KEY_SNOWVE_TURN_RESET_BARBARIANS",
	[12] = "TXT_KEY_SNOWVE_TURN_RESET_TECH",
	[13] = "TXT_KEY_SNOWVE_TURN_RESET_GOLD_SPENT",
	[-2] = "TXT_KEY_SNOWVE_TURN_RESET_TIME_LOW",	-- not a DLL blocker: IsTurnResetTimeLow below
};
local g_iTurnResetBlocker = nil;

-- One request at a time: after a click the button stays off until our request has come back and is pending, then
-- settled (applied or called off), so further clicks don't queue up more requests in the network stream. If it
-- isn't seen pending within TURN_RESET_ECHO_SECONDS (it was dropped, or settled between two looks), the button
-- comes back. The DLL also drops a request that arrives while one is pending (CvPlayer::OnTurnResetRequest).
local TURN_RESET_ECHO_SECONDS = 10;
local g_bTurnResetSent = false;		-- clicked, and the request hasn't settled yet
local g_bTurnResetSeenPending = false;
local g_fTurnResetSentAge = 0;

-- Not with less than this many seconds left on the turn timer: the confirmation (UI/SnowveTurnResetLock.lua, up to
-- 15 s) has to finish before the turn ends. Only the button checks it, never the DLL: each machine's clock differs,
-- so a time rule there would apply the reset on some clients and not others. The first turn has no timer
-- (Game.GetTurnTimerSecondsLeft gives -1 then, and whenever no timer runs).
local TURN_RESET_MIN_SECONDS = 20;
local function IsTurnResetTimeLow()
	if Game.GetTurnTimerSecondsLeft == nil then
		return false;
	end
	local fLeft = Game.GetTurnTimerSecondsLeft();
	return fLeft >= 0 and fLeft < TURN_RESET_MIN_SECONDS;
end

local function UpdateTurnResetButton()
	local iPlayer = Game.GetActivePlayer();
	local pPlayer = Players[iPlayer];
	local bIsObserver = PreGame.GetSlotStatus( iPlayer ) == SlotStatus.SS_OBSERVER;
	local iLastTurn = Game.GetTurnResetLastTurn();
	if bIsObserver or pPlayer == nil or not pPlayer:IsAlive() or iLastTurn < 0 or Game.GetElapsedGameTurns() > iLastTurn then
		Controls.TurnResetButton:SetHide( true );
		return;
	end
	Controls.TurnResetButton:SetHide( false );
	local iBlocker = pPlayer:GetTurnResetBlocker();
	local bPending = pPlayer.IsTurnResetPending ~= nil and pPlayer:IsTurnResetPending();
	if g_bTurnResetSent then
		if bPending then
			g_bTurnResetSeenPending = true;
		elseif g_bTurnResetSeenPending or g_fTurnResetSentAge >= TURN_RESET_ECHO_SECONDS then
			g_bTurnResetSent = false;
		end
	end
	if bPending or g_bTurnResetSent then
		iBlocker = -1;	-- our reset is on its way or waiting to be confirmed
	elseif iBlocker == 0 and IsTurnResetTimeLow() then
		iBlocker = -2;
	end
	if iBlocker == g_iTurnResetBlocker then
		return;
	end
	g_iTurnResetBlocker = iBlocker;
	Controls.TurnResetButton:SetDisabled( iBlocker ~= 0 );
	local sTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_TURN_RESET_TT", iLastTurn );
	if TURN_RESET_REASONS[iBlocker] then
		sTip = sTip .. "[NEWLINE][NEWLINE]" .. Locale.ConvertTextKey( TURN_RESET_REASONS[iBlocker] );
	end
	Controls.TurnResetButton:SetToolTipString( sTip );
end

Controls.TurnResetButton:RegisterCallback( Mouse.eLClick, function()
	local pPlayer = Players[Game.GetActivePlayer()];
	if pPlayer ~= nil and not g_bTurnResetSent and pPlayer:GetTurnResetBlocker() == 0
		and not (pPlayer.IsTurnResetPending ~= nil and pPlayer:IsTurnResetPending()) and not IsTurnResetTimeLow() then
		g_bTurnResetSent = true;
		g_bTurnResetSeenPending = false;
		g_fTurnResetSentAge = 0;
		-- CvPlayer::TURN_RESET_MESSAGE_BASE (-1000) minus a checksum of what the reset will undo, as this machine
		-- sees it: every other player's client checks it against its own before the reset goes ahead
		Network.SendGiftUnit( -1, -1000 - pPlayer:GetTurnResetFingerprint() );
		UpdateTurnResetButton();	-- off at once, not at the next refresh
	end
end );

-- SerialEventGameDataDirty fires constantly; UpdateTurnResetButton only touches the controls on a change.
Events.SerialEventGameDataDirty.Add( UpdateTurnResetButton );
Events.SerialEventUnitInfoDirty.Add( UpdateTurnResetButton );
Events.ActivePlayerTurnStart.Add( UpdateTurnResetButton );
Events.ActivePlayerTurnEnd.Add( UpdateTurnResetButton );
Events.RemotePlayerTurnEnd.Add( UpdateTurnResetButton );	-- any player's End Turn pressed or cancelled, ours too
Events.WarStateChanged.Add( UpdateTurnResetButton );
Events.GameplaySetActivePlayer.Add( function() g_iTurnResetBlocker = nil; g_bTurnResetSent = false; UpdateTurnResetButton(); end );
UpdateTurnResetButton();

-- The turn timer runs down without any game event, so look at the time left twice a second
local g_fTurnResetPoll = 0;
ContextPtr:SetUpdate( function( fDTime )
	g_fTurnResetPoll = g_fTurnResetPoll + (fDTime or 0);
	if g_bTurnResetSent then
		g_fTurnResetSentAge = g_fTurnResetSentAge + (fDTime or 0);
	end
	if g_fTurnResetPoll >= 0.5 then
		g_fTurnResetPoll = 0;
		UpdateTurnResetButton();
	end
end );
