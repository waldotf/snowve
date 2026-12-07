-------------------------------------------------
-- Main Menu
-------------------------------------------------
include( "MPGameDefaults" );
include( "InstanceManager" );
include( "SkirmPatchNotes" );
include( "SkirmMapSync" );
include( "SkirmReloadUtils" );	-- Reload from Autosave / Save and Reload carrying on here (SkirmReload_Continue)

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
Controls.ModVersion:SetText(g_PatchNotes.ModVersion);


function ShowHideHandler( bIsHide, bIsInit )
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
			-- Malros: reload once per launch if the mod's maps changed or aren't listed (SkirmMapSync.lua);
			-- FrontEnd.lua normally did this already, before the license screen
			MalrosRescanMapsIfStale();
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
-- Random Wallpaper Button
-------------------------------------------------
local bRandomWallpaperOnLoad = Modding.GetSystemProperty("bRandomWallpaperOnLoad")
Controls.BG_Checkbox:SetCheck(bRandomWallpaperOnLoad == "1")

Controls.BG_Checkbox:RegisterCheckHandler( function(bCheck)
    if(bCheck) then
        Modding.SetSystemProperty("bRandomWallpaperOnLoad", "1");
    else
        Modding.SetSystemProperty("bRandomWallpaperOnLoad", "0");
    end
    
    bRandomWallpaperOnLoad = Modding.GetSystemProperty("bRandomWallpaperOnLoad")
    Controls.BG_Checkbox:SetCheck(bRandomWallpaperOnLoad == "1")
end);

Controls.PreviousBG:RegisterCallback( Mouse.eLClick, function()
	LuaEvents.Suk_ChangeBackground(-1)
end)
Controls.NextBG:RegisterCallback( Mouse.eLClick, function()
	LuaEvents.Suk_ChangeBackground(1)
end)

-------------------------------------------------
-- Patch Notes
-------------------------------------------------
-- Two lists in the same panel: this version's patch notes and the changes from the
-- original Malros Mod. Each has its own stack, so both are built once.
function BuildNotesList( tNotes, stack, scroll )
	local headerIM = InstanceManager:new( "PatchNotesHeader", "Root", stack );
	local entryIM = InstanceManager:new( "PatchNotesEntry", "Text", stack );

	for _, tSection in ipairs( tNotes.Sections ) do
		headerIM:GetInstance().Text:SetText( tSection.Header );
		for _, sEntry in ipairs( tSection.Entries ) do
			entryIM:GetInstance().Text:SetText( "[ICON_BULLET]" .. sEntry );
		end
	end

	stack:CalculateSize();
	stack:ReprocessAnchoring();
	scroll:CalculateInternalSize();
end
BuildNotesList( g_PatchNotes, Controls.PatchNotesStack, Controls.PatchNotesScroll );
BuildNotesList( g_MalrosChanges, Controls.MalrosChangesStack, Controls.MalrosChangesScroll );

function ShowMalrosChanges( bShow )
	Controls.PatchNotesScroll:SetHide( bShow );
	Controls.MalrosChangesScroll:SetHide( not bShow );
	if bShow then
		Controls.PatchNotesTitle:SetText( g_MalrosChanges.Title );
		Controls.PatchNotesSubtitle:SetText( g_MalrosChanges.Subtitle );
		Controls.PatchNotesModeLabel:SetText( "Latest patch notes" );
	else
		Controls.PatchNotesTitle:SetText( g_PatchNotes.ModVersion );
		Controls.PatchNotesSubtitle:SetText( g_PatchNotes.Subtitle );
		Controls.PatchNotesModeLabel:SetText( "Changes from Malros Mod" );
	end
end
ShowMalrosChanges( false );

Controls.PatchNotesMode:RegisterCallback( Mouse.eLClick, function()
	ShowMalrosChanges( Controls.MalrosChangesScroll:IsHidden() );
end)

-- Hiding stores the notes' ID, so the panel stays hidden until the notes change.
function ShowPatchNotes( bShow )
	Controls.PatchNotesPanel:SetHide( not bShow );
	Controls.PatchNotesShow:SetHide( bShow );
end
ShowPatchNotes( Modding.GetSystemProperty("SkirmPatchNotesHidden") ~= g_PatchNotes.ID );

Controls.PatchNotesHide:RegisterCallback( Mouse.eLClick, function()
	Modding.SetSystemProperty("SkirmPatchNotesHidden", g_PatchNotes.ID);
	ShowPatchNotes( false );
end)
Controls.PatchNotesShow:RegisterCallback( Mouse.eLClick, function()
	Modding.SetSystemProperty("SkirmPatchNotesHidden", "0");
	ShowPatchNotes( true );
end)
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
-- Reload from Autosave and Save and Reload (UI/Core/SkirmReloadUtils.lua, UI/InGame/SkirmReload.lua, from Snowve).
-- Back at the main menu after a reload, this machine carries on: the host hosts a lobby with the previous turn's
-- AutoSave_Post_ save, or Save and Reload's save, as LoadMenu.lua's multiplayer path does, which brings up the staging
-- room; everyone else gets a popup to join the host's lobby. Hosting a save reads its pregame back (the game's name and
-- private flag included), so the lobby is as public or private as the game was. Does nothing unless a reload is
-- pending on this machine.
-------------------------------------------------------------------------------
local function SkirmReload_Continue()
	local tPending = SkirmReload_GetPending();
	if tPending == nil then
		return;
	end
	SkirmReload_Log( "main menu, role " .. tostring( tPending.Role ) .. ", token " .. tostring( tPending.Token ) .. ", internet " .. tostring( tPending.Internet ) );
	SkirmReload_ClearPending();

	if tPending.Role ~= SKIRM_RELOAD_ROLE_HOST then
		Events.FrontEndPopup.CallImmediate( Locale.ConvertTextKey( "TXT_KEY_SKIRM_RELOAD_JOIN" ) );
		return;
	end

	SkirmReload_ApplyLobbyMode( tPending );
	local sFile, tHeader = SkirmReload_FindPendingSave( tPending );
	if tHeader == nil then
		Events.FrontEndPopup.CallImmediate( Locale.ConvertTextKey( tPending.Mode == SKIRM_RELOAD_MODE_SAVE and "TXT_KEY_SKIRM_SAVE_RELOAD_NO_SAVE" or "TXT_KEY_SKIRM_RELOAD_NO_SAVE" ) );
		return;
	end
	if tPending.Internet then
		Matchmaking.InitInternetLobby();
	else
		Matchmaking.InitLanLobby();
	end
	PreGame.SetLoadFileName( sFile );
	PreGame.SetWorldSize( GameInfo.Worlds[ tHeader.WorldSize ].ID );
	local sName = SkirmReload_LobbyName( tPending.Token );
	local iSlots = PreGame.ReadActiveSlotCountFromSaveGame();
	SkirmReload_Log( "hosting with " .. SkirmReload_FileName( sFile ) .. ", " .. tostring( iSlots ) .. " slots" );
	if tPending.Internet then
		Matchmaking.HostInternetGame( sName, iSlots );
	else
		Matchmaking.HostLANGame( sName, iSlots );
	end
end

-------------------------------------------------------------------------------
function OnSystemUpdateUI( type, tag  )
    if( type == SystemUpdateUIType.RestoreUI) then
		if (tag == "MainMenu") then
			-- Look for any cached invite
			UI:CheckForCommandLineInvitation();    		

			-- Carry on with a reload; an error here must not stop the main menu
			local bOk, sError = pcall( SkirmReload_Continue );
			if not bOk then
				print( "Skirm reload: " .. tostring( sError ) );
				SkirmReload_ClearPending();
				Events.FrontEndPopup.CallImmediate( Locale.ConvertTextKey( "TXT_KEY_SKIRM_RELOAD_FAILED" ) );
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

