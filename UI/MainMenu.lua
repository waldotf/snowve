-------------------------------------------------
-- Main Menu
--
-- Snowve: a copy of the base game's Assets/UI/FrontEnd/MainMenu.lua (EUI ships
-- none) with these additions: LuaEvents.SnowveMainMenuShown from ShowHideHandler
-- (FrontEnd.lua shows the GitLab links only with the main menu),
-- Left/Right arrow keys step the front end background
-- (FrontEnd.lua) back/forward (at the end), SnowveRescanMapsIfStale after
-- Modding.ActivateDLC (MPGameDefaults.lua), and Reload from Autosave carrying on
-- in OnSystemUpdateUI (SnowveReload_Continue). Re-copy it if the base file changes.
-------------------------------------------------
include( "MPGameDefaults" );
include( "SnowveReloadUtils" );

-------------------------------------------------
-- Script Body
-------------------------------------------------
local bHideUITest = true;
local bHideGridExamples = true;
local bHideLoadGame = true;
local bHidePreGame = true;
local fTime = 0;
local i1, i2 = string.find( UI.GetVersionInfo(), " " );
versionNumber = string.sub(UI.GetVersionInfo(), 1, i2-1);
Controls.VersionNumber:SetText(versionNumber);


function ShowHideHandler( bIsHide, bIsInit )
    LuaEvents.SnowveMainMenuShown( not bIsHide );	-- Snowve: the GitLab links in FrontEnd.xml
    if( not bIsHide ) then
        Controls.Civ5Logo:SetTexture( "CivilzationV_Logo.dds" );
        
        -- This is a catch all to ensure that mods are not activated at this point in the UI.
        -- Also, since certain maps and settings will only be available in either the modding or multiplayer
        -- screen, we want to ensure that "safe" settings are loaded that can be used for either SP, MP or Mods.
        -- Activating the DLC (there doesn't have to be any) will make sure no mods are active and all the user's
        -- purchased content is available
        if (not ContextPtr:IsHotLoad()) then
			UIManager:SetUICursor( 1 );
			Modding.ActivateDLC();
			SnowveRescanMapsIfStale();	-- Snowve: rescans when the DLL's map copy changed files
			PreGame.LoadPreGameSettings();
			UIManager:SetUICursor( 0 );
			
			-- Send out an event to continue on, as the ActivateDLC may have swapped out the UI	
			Events.SystemUpdateUI( SystemUpdateUIType.RestoreUI, "MainMenu" );
		end
    else
        Controls.Civ5Logo:UnloadTexture();
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );

-------------------------------------------------
-- Event Handler: ConnectedToNetworkHost
-------------------------------------------------

-------------------------------------------------
-- StartGame Button Handler
-------------------------------------------------
function SinglePlayerClick()
	UIManager:QueuePopup( Controls.SinglePlayerScreen, PopupPriority.SinglePlayerScreen );
end
Controls.SinglePlayerButton:RegisterCallback( Mouse.eLClick, SinglePlayerClick );

-------------------------------------------------
-- Multiplayer Button Handler
-------------------------------------------------
function MultiplayerClick()
    UIManager:QueuePopup( Controls.MultiplayerSelectScreen, PopupPriority.MultiplayerSelectScreen );
end
Controls.MultiplayerButton:RegisterCallback( Mouse.eLClick, MultiplayerClick );


-------------------------------------------------
-- Mods button handler
-------------------------------------------------
function ModsButtonClick()
    UIManager:QueuePopup( Controls.ModsEULAScreen, PopupPriority.ModsEULAScreen );
end
Controls.ModsButton:RegisterCallback( Mouse.eLClick, ModsButtonClick );


-------------------------------------------------
-- UITest Button Handler
-------------------------------------------------
--[[
function UITestRClick()
    bHideUITest = not bHideUITest;
    Controls.UITestScreen:SetHide( bHideUITest );
end
Controls.OptionsButton:RegisterCallback( Mouse.eRClick, UITestRClick );
--]]


-------------------------------------------------
-- Options Button Handler
-------------------------------------------------
function OptionsClick()
    UIManager:QueuePopup( Controls.OptionsMenu_FrontEnd, PopupPriority.OptionsMenu );
end
Controls.OptionsButton:RegisterCallback( Mouse.eLClick, OptionsClick );


-------------------------------------------------
-- Hall Of Fame Button Handler
-------------------------------------------------
function OtherClick()
    UIManager:QueuePopup( Controls.Other, PopupPriority.OtherMenu );
end
Controls.OtherButton:RegisterCallback( Mouse.eLClick, OtherClick );


-------------------------------------------------
-- Exit Button Handler
-------------------------------------------------
function OnExitGame()
	Events.UserRequestClose();
end
Controls.ExitButton:RegisterCallback( Mouse.eLClick, OnExitGame );


----------------------------------------------------------------        
----------------------------------------------------------------
Steam.SetOverlayNotificationPosition( "bottom_left" );

-------------------------------------------------
-- Event Handler: MultiplayerGameLaunched
-------------------------------------------------
function OnGameLaunched()

	UIManager:DequeuePopup( ContextPtr );

end
Events.MultiplayerGameLaunched.Add( OnGameLaunched );


-- Returns -1 if time1 < time2, 0 if equal, 1 if time1 > time 2
function CompareTime(time1, time2)
	
	--First, convert the table into a single numerical value
	-- YYYYMMDDHH
	function convert(t)
		local r = 0;
		if(t.year ~= nil) then
			r = r + t.year * 1000000
		end
		
		if(t.month ~= nil) then
			r = r + t.month * 10000
		end
		
		if(t.day ~= nil) then
			r = r + t.day * 100
		end
		
		if(t.hour ~= nil) then
			r = r + t.hour;
		end
		
		return r;
	end
	
	local ct1 = convert(time1);
	local ct2 = convert(time2);
	
	if(ct1 < ct2) then
		return -1;
	elseif(ct1 > ct2) then
		return 1;
	else
		return 0;
	end
end

function DisplayDLCButtons()
	local ButtonsDisplayUntil = {};
	
	if (Controls.MapPack2PromoButton ~= nil) then
		ButtonsDisplayUntil[Controls.MapPack2PromoButton] = {
			start = {
				month = 10,
				day = 2,
				year = 2013,
				hour = 12,
			},
			
			stop = {
				year = 2013,
				month = 11, 
				day = 4,
				hour = 12,
			},		
			
			customurl = "http://store.steampowered.com/app/235584/",
		}
	end
	
	if (Controls.MapPack3PromoButton ~= nil) then
		ButtonsDisplayUntil[Controls.MapPack3PromoButton] = {
			start = {
				month = 11,
				day = 12,
				year = 2013,
				hour = 17,
			},
			
			stop = {
				year = 2013,
				month = 11, 
				day = 25,
				hour = 12,
			},
			
			customurl = "http://store.steampowered.com/app/235585/",
		}
	end
	
	if (Controls.AcePatrolPromoButton ~= nil) then
		ButtonsDisplayUntil[Controls.AcePatrolPromoButton] = {
			start = {
				month = 11,
				day = 5,
				year = 2013,
				hour = 12,
			},
			
			stop = {
				year = 2013,
				month = 11, 
				day = 11,
				hour = 12,
			},
			
			customurl = "http://store.steampowered.com/app/244090/",
		}
	end	
	
	local currentDate = os.date("!*t");

	for k,v in pairs(ButtonsDisplayUntil) do
		local bShow = false;
		
		if(CompareTime(currentDate, v.start) >= 0 and CompareTime(v.stop, currentDate) >= 0) then
			bShow = true;
		end
		
		
		k:SetHide(not bShow);
		
		k:RegisterCallback(Mouse.eLClick, function()
			if(v.customurl == nil) then
				Steam.ActivateGameOverlayToStore();
			else
				Steam.ActivateGameOverlayToWebPage(v.customurl);
			end
		end);
	end
end

DisplayDLCButtons();

----------------------------------------------------------------        
function OnExpansionRulesSwitch()
	UIManager:QueuePopup( Controls.PremiumContentScreen, PopupPriority.OtherMenu );
end		
Controls.ExpansionRulesSwitch:RegisterCallback(Mouse.eLClick, OnExpansionRulesSwitch);

-------------------------------------------------------------------------------
-- Snowve: Reload from Autosave (UI/SnowveReloadUtils.lua, UI/SnowveReload.lua). Back at the main menu after the
-- host's Reload, this machine carries on: the host hosts a lobby named after the token with the AutoSave_Post_
-- save, or Save and Reload's save (LoadMenu.lua's multiplayer path), which brings up the staging room; everyone else gets the server browser,
-- where UI/Lobby.lua finds that lobby and joins it. Does nothing unless a reload is pending on this machine.
-- The server browser (LobbyScreen) is a child of the multiplayer screen (MultiplayerSelect.xml): shown on its own, with
-- that screen hidden, it is most likely neither drawn nor updated (players didn't join in 9.3.1). The multiplayer screen goes up first, as when
-- a player clicks Multiplayer, then Internet.
-------------------------------------------------------------------------------
local function SnowveReload_Continue()
	local tPending = SnowveReload_GetPending();
	if tPending == nil then
		return;
	end
	SnowveReload_Log( "main menu, role " .. tostring( tPending.Role ) .. ", token " .. tostring( tPending.Token ) .. ", internet " .. tostring( tPending.Internet ) );
	SnowveReload_ApplyLobbyMode( tPending );

	if tPending.Role == SNOWVE_RELOAD_ROLE_HOST then
		SnowveReload_ClearPending();
		local sFile, tHeader = SnowveReload_FindPendingSave( tPending );
		if tHeader == nil then
			Events.FrontEndPopup.CallImmediate( tPending.Mode == SNOWVE_RELOAD_MODE_SAVE and "TXT_KEY_SNOWVE_SAVE_RELOAD_NO_SAVE" or "TXT_KEY_SNOWVE_RELOAD_NO_SAVE" );
			return;
		end
		if tPending.Internet then
			Matchmaking.InitInternetLobby();
		else
			Matchmaking.InitLanLobby();
		end
		PreGame.SetLoadFileName( sFile );
		PreGame.SetWorldSize( GameInfo.Worlds[ tHeader.WorldSize ].ID );
		-- Public, whatever the game was: a private lobby isn't in the server list, and there is no Lua call to invite a
		-- player or join a lobby by ID, so the others' browsers could never find it. Anyone browsing can see it for the
		-- minute or so it takes everyone to join; the name has the token, and the host can kick.
		-- Hosting a save reads its pregame back over these, private flag and name included, so the DLL also takes the
		-- two options (CvPreGame::read) and makes the lobby public again after that read; the game itself goes back to
		-- the save's own setting once it loads (CvGame::Read). Without that DLL, PreGame.SetPrivateGame alone is undone.
		if PreGame.SetPrivateGame ~= nil then
			PreGame.SetPrivateGame( false );
		end
		PreGame.SetGameOption( "SNOWVERELOAD_PUBLIC", 1 );
		PreGame.SetGameOption( "SNOWVERELOAD_TOKEN", tPending.Token );
		local sName = SnowveReload_LobbyName( tPending.Token );
		local iSlots = PreGame.ReadActiveSlotCountFromSaveGame();
		SnowveReload_Log( "hosting " .. tostring( sName ) .. " with " .. SnowveReload_FileName( sFile ) .. ", " .. tostring( iSlots ) .. " slots, private " .. tostring( PreGame.IsPrivateGame ~= nil and PreGame.IsPrivateGame() ) );
		if tPending.Internet then
			Matchmaking.HostInternetGame( sName, iSlots );
		else
			Matchmaking.HostLANGame( sName, iSlots );
		end
		SnowveReload_Log( "hosted, private now " .. tostring( PreGame.IsPrivateGame ~= nil and PreGame.IsPrivateGame() ) );
	else
		-- The pending reload stays: the server browser (Lobby.lua) reads it, joins, then clears it. Its ShowHideHandler
		-- applies the lobby mode again after the multiplayer screen's PreGame.Reset.
		if Controls.MultiplayerSelectScreen:IsHidden() then
			UIManager:QueuePopup( Controls.MultiplayerSelectScreen, PopupPriority.MultiplayerSelectScreen );
		end
		SnowveReload_ApplyLobbyMode( tPending );
		local pLobby = ContextPtr:LookUpControl( "MultiplayerSelectScreen/LobbyScreen" );
		SnowveReload_Log( "opening the server browser (found " .. tostring( pLobby ~= nil ) .. ")" );
		if pLobby ~= nil and pLobby:IsHidden() then
			UIManager:QueuePopup( pLobby, PopupPriority.LobbyScreen );
		end
	end
end

-------------------------------------------------------------------------------
function OnSystemUpdateUI( type, tag  )
    if( type == SystemUpdateUIType.RestoreUI) then
		if (tag == "MainMenu") then
			-- Look for any cached invite
			UI:CheckForCommandLineInvitation();    		

			-- Snowve: carry on with a Reload from Autosave; an error here must not stop the main menu
			local bOk, sError = pcall( SnowveReload_Continue );
			if not bOk then
				print( "Snowve reload: " .. tostring( sError ) );
				SnowveReload_ClearPending();
				Events.FrontEndPopup.CallImmediate( "TXT_KEY_SNOWVE_RELOAD_FAILED" );
			end
			
			if (Network.IsDedicatedServer()) then
					ResetMultiplayerOptions(); 
			    UIManager:QueuePopup( ContextPtr:LookUpControl( "DedicatedServerScreen" ), PopupPriority.LobbyScreen );
			end
		elseif (tag == "StagingRoom") then
			if (UIManager:GetVisibleNamedContext("StagingRoom") == nil) then
				UIManager:QueuePopup( Controls.StagingRoomScreen, PopupPriority.StagingScreen );
			end
		elseif (tag == "ScenariosMenuReset") then			
			local pScenarioScreen = ContextPtr:LookUpControl( "SinglePlayerScreen/ScenariosScreen" );
			if (pScenarioScreen ~= nil) then
				if (pScenarioScreen:IsHidden()) then						
					UIManager:QueuePopup( pScenarioScreen, PopupPriority.GameSetupScreen );
				end
			end
		elseif (tag == "ModsBrowserReset") then
			local pModsMenu = ContextPtr:LookUpControl("ModsEULAScreen/ModsBrowser" );
			if(pModsMenu ~= nil) then
				if(pModsMenu:IsHidden()) then
					UIManager:QueuePopup(pModsMenu, PopupPriority.ModsBrowserScreen);
				end
			end 
		elseif (tag == "ModsMenu" ) then
			local pModsMenu = ContextPtr:LookUpControl("ModsEULAScreen/ModsBrowser/ModsMenu" );
			if(pModsMenu ~= nil) then
				if(pModsMenu:IsHidden()) then
					UIManager:QueuePopup(pModsMenu, PopupPriority.ModsMenuScreen);
				end
			end 
	    end
	end
end

Events.SystemUpdateUI.Add( OnSystemUpdateUI );

-------------------------------------------------------------------------------
if(UI.IsTouchScreenEnabled()) then
	function OnTouchHelpButton()
		Controls.TouchControlsMenu:SetHide( false );
	end		
	Controls.TouchHelpButton:RegisterCallback( Mouse.eLClick, OnTouchHelpButton );
	Controls.TouchHelpButton:SetHide(false);
	OnTouchHelpButton();
else
	Controls.TouchHelpButton:SetHide(true);
	
end


-------------------------------------------------------------------------------
-- Snowve: Left/Right arrows step the background slideshow in FrontEnd.lua.
-- The base MainMenu has no input handler, so every other key still returns false.
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_LEFT then
			LuaEvents.SnowveFrontEndBackgroundStep( -1 );
			return true;
		elseif wParam == Keys.VK_RIGHT then
			LuaEvents.SnowveFrontEndBackgroundStep( 1 );
			return true;
		end
	end
	return false;
end );
