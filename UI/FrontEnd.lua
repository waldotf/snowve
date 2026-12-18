-------------------------------------------------
-- FrontEnd
-------------------------------------------------

-- Background: a slideshow of ww1_tank.dds and the Snowve splash paintings
-- (UI/Backgrounds/Snowve_Lobby_*.dds, 1920x1200 like the AtlasLogo image that
-- shows them). It starts on a random one and moves to the next every
-- BACKGROUND_SECONDS while the front end (main menu, lobbies) is shown, fading
-- the next one in over FADE_SECONDS on AtlasLogoNext (FrontEnd.xml), which sits
-- on top of AtlasLogo; once it is fully shown AtlasLogo takes the texture.
-- Left/Right arrows on the main menu (MainMenu.lua) step back/forward through
-- LuaEvents.SnowveFrontEndBackgroundStep.
local BACKGROUNDS = {
	"ww1_tank.dds",
	"Snowve_Lobby_Artillery.dds",
	"Snowve_Lobby_Astronomy.dds",
	"Snowve_Lobby_Barber.dds",
	"Snowve_Lobby_Biplane.dds",
	"Snowve_Lobby_Castle.dds",
	"Snowve_Lobby_Dawn.dds",
	"Snowve_Lobby_Landships.dds",
	-- "Snowve_Lobby_Nuked.dds", -- left out on request; the file stays in UI/Backgrounds
	"Snowve_Lobby_Port.dds",
	"Snowve_Lobby_Railroad.dds",
	"Snowve_Lobby_Tanks.dds",
	"Snowve_Lobby_Taj.dds",
};
local BACKGROUND_SECONDS = 30;
local FADE_SECONDS = 1.4;
local g_iBackground = nil;
local g_fBackgroundTime = 0;
local g_fFadeTime = nil; -- seconds into the fade, nil when not fading

-- While the "Configuring Game Data" popup is up (UI/ContentSwitch.lua sends
-- LuaEvents.SnowveContentSwitchShown), the game unmounts every DLC folder, Snowve's
-- included, so none of the backgrounds above can load: the engine drew its red and
-- grey missing-texture checkerboard in their place. Meanwhile the background is the
-- base game's own front end art, which stays loadable, and the slideshow is paused;
-- once the popup closes it shows the same painting again.
local BASE_GAME_BACKGROUND = "CivilzationVAtlas.dds"; -- sic, as the base game's FrontEnd.lua spells it
local g_bContentSwitch = false;

local function ShowBackground( i )
	g_iBackground = i;
	g_fBackgroundTime = 0;
	g_fFadeTime = nil;
	Controls.AtlasLogoNext:SetHide( true );
	Controls.AtlasLogoNext:UnloadTexture();
	Controls.AtlasLogo:SetTexture( g_bContentSwitch and BASE_GAME_BACKGROUND or BACKGROUNDS[i] );
end

local function FadeToBackground( i )
	g_iBackground = i;
	g_fBackgroundTime = 0;
	g_fFadeTime = 0;
	Controls.AtlasLogoNext:SetTexture( BACKGROUNDS[i] );
	Controls.AtlasLogoNext:SetAlpha( 0 );
	Controls.AtlasLogoNext:SetHide( false );
end

local function NextBackground()
	if g_iBackground == nil then
		-- os.time so the first one differs between launches
		local iSeed = (os and os.time and os.time()) or math.random( #BACKGROUNDS );
		return iSeed % #BACKGROUNDS + 1;
	end
	return g_iBackground % #BACKGROUNDS + 1;
end

local function OnBackgroundUpdate( fDTime )
	if g_bContentSwitch then
		return;
	end
	if g_fFadeTime ~= nil then
		g_fFadeTime = g_fFadeTime + fDTime;
		if g_fFadeTime >= FADE_SECONDS then
			ShowBackground( g_iBackground );
		else
			local t = g_fFadeTime / FADE_SECONDS;
			Controls.AtlasLogoNext:SetAlpha( t * t * (3 - 2 * t) ); -- smoothstep: eases in and out
		end
		return;
	end
	g_fBackgroundTime = g_fBackgroundTime + fDTime;
	if g_fBackgroundTime >= BACKGROUND_SECONDS then
		FadeToBackground( NextBackground() );
	end
end

-- iStep: -1 for the previous background, 1 for the next. A fade in progress is
-- finished at once, and the 30 second timer restarts.
local function StepBackground( iStep )
	if g_iBackground == nil or ContextPtr:IsHidden() or g_bContentSwitch then
		return;
	end
	if g_fFadeTime ~= nil then
		ShowBackground( g_iBackground );
	end
	FadeToBackground( (g_iBackground - 1 + iStep) % #BACKGROUNDS + 1 );
end
LuaEvents.SnowveFrontEndBackgroundStep.Add( StepBackground );

LuaEvents.SnowveContentSwitchShown.Add( function( bShown )
	if bShown == g_bContentSwitch then
		return;
	end
	g_bContentSwitch = bShown;
	if ContextPtr:IsHidden() then
		return;
	end
	if g_iBackground ~= nil then
		ShowBackground( g_iBackground );	-- base game art during the switch, the painting after; ends any fade
	elseif bShown then
		Controls.AtlasLogo:SetTexture( BASE_GAME_BACKGROUND );
	end
end );

-- Snowve: GitLab project and releases (changelog) links above the main menu's version number (SnowveLinks,
-- FrontEnd.xml), shown while the main menu is (LuaEvents.SnowveMainMenuShown from MainMenu.lua). They open in the
-- Steam overlay browser, as the base game's DLC promo buttons do; with the overlay off nothing opens, so the
-- tooltip is the URL.
local SNOWVE_PROJECT_URL = "https://gitlab.com/megawac1/snowve";
local SNOWVE_LINKS = {
	{ Control = Controls.SnowveProjectLink, URL = SNOWVE_PROJECT_URL },
	{ Control = Controls.SnowveChangelogLink, URL = SNOWVE_PROJECT_URL .. "/-/releases" },
};
for _, tLink in ipairs( SNOWVE_LINKS ) do
	local sURL = tLink.URL;
	tLink.Control:SetToolTipString( sURL );
	tLink.Control:RegisterCallback( Mouse.eLClick, function()
		Steam.ActivateGameOverlayToWebPage( sURL );
	end );
end
Controls.SnowveLinks:CalculateSize();
Controls.SnowveLinks:ReprocessAnchoring();
LuaEvents.SnowveMainMenuShown.Add( function( bShown )
	Controls.SnowveLinks:SetHide( not bShown );
	Controls.SnowveMainMenuDarken:SetHide( not bShown );	-- the gradient behind the main menu's buttons
end );

include( "MPGameDefaults" );	-- Snowve: SnowveRescanMapsIfStale

function ShowHideHandler( bIsHide, bIsInit )

		-- Snowve: the reload that lists the mod's maps when they changed
		-- (SnowveRescanMapsIfStale, UI/MPGameDefaults.lua) runs here, before the license
		-- screen, rather than when the main menu opens after it. The game's own startup
		-- activation already ran before the front end showed, so ActivateDLC normally has
		-- nothing to do; it is there in case it hasn't. MainMenu.lua's runs again later.
		if( not bIsHide and not ContextPtr:IsHotLoad() ) then
			UIManager:SetUICursor( 1 );
			Modding.ActivateDLC();
			SnowveRescanMapsIfStale();
			UIManager:SetUICursor( 0 );
		end

		-- Check for game invites first.  If we have a game invite, we will have flipped 
		-- the Civ5App::eHasShownLegal and not show the legal/touch screens.
		UI:CheckForCommandLineInvitation();
		
    if( not UI:HasShownLegal() ) then
        UIManager:QueuePopup( Controls.LegalScreen, PopupPriority.LegalScreen );
    end

    if( not bIsHide ) then
        ShowBackground( NextBackground() );
        ContextPtr:SetUpdate( OnBackgroundUpdate );
    	UIManager:SetUICursor( 0 );
        UIManager:QueuePopup( Controls.MainMenu, PopupPriority.MainMenu );
    else
        ContextPtr:ClearUpdate();
        g_fFadeTime = nil;
        Controls.AtlasLogoNext:SetHide( true );
        Controls.AtlasLogoNext:UnloadTexture();
        Controls.AtlasLogo:UnloadTexture();
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );
