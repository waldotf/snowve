-- modified by Temudjin from 1.0.3.142 code
-------------------------------------------------
-- FrontEnd
-------------------------------------------------

include( "SkirmMapSync" );	-- Malros: MalrosRescanMapsIfStale

function ShowHideHandler( bIsHide, bIsInit )

		-- Malros: the background goes on before the reload below. Back from a game
		-- ActivateDLC reloads all DLC (about 10 s), and the screen showed a checkered
		-- placeholder for the whole reload while the image had no texture yet.
		if( not bIsHide ) then
			Controls.AtlasLogo:SetTexture( "CivilzationVAtlas.dds" );
		end

		-- Malros: the reload that lists the mod's maps when they changed
		-- (MalrosRescanMapsIfStale, SkirmMapSync.lua) runs here, before the license
		-- screen, rather than when the main menu opens after it (as in Snowve). The
		-- game's own startup activation already ran before the front end showed, so
		-- ActivateDLC normally has nothing to do; it is there in case it hasn't.
		-- MainMenu.lua's runs again later.
		if( not bIsHide and not ContextPtr:IsHotLoad() ) then
			UIManager:SetUICursor( 1 );
			Modding.ActivateDLC();
			MalrosRescanMapsIfStale();
			UIManager:SetUICursor( 0 );
		end

		-- Check for game invites first.  If we have a game invite, we will have flipped 
		-- the Civ5App::eHasShownLegal and not show the legal/touch screens.
		UI:CheckForCommandLineInvitation();

---------- Temudjin START
--    if not UI:HasShownLegal() then
--        UIManager:QueuePopup( Controls.LegalScreen, PopupPriority.LegalScreen );
--    end
---------- Temudjin END

    if not bIsHide then
    	UIManager:SetUICursor( 0 );
        UIManager:QueuePopup( Controls.MainMenu, PopupPriority.MainMenu );
    else
        Controls.AtlasLogo:UnloadTexture();
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );
