-- modified by Temudjin from 1.0.3.142 code
-------------------------------------------------
-- FrontEnd
-------------------------------------------------

local tValidBGs = {
    "civilzationvatlas_Rowboat.dds",
    "civilzationvatlas_Draft.dds",
    "civilzationvatlas_ChristianEmpire.dds",
    "civilzationvatlas_Vegas.dds",
    "civilzationvatlas_Frontline.dds",
    "civilzationvatlas_StarrySky.dds",
}

local iCurrentBG = math.random(#tValidBGs)
local bRandomWallpaperOnLoad = Modding.GetSystemProperty("bRandomWallpaperOnLoad") == "1"
if bRandomWallpaperOnLoad then

    local sBG = Modding.GetSystemProperty("CurrentBG")
    if not sBG or sBG == "" then sBG = "1" end
    iCurrentBG = tonumber(sBG)

    if not tValidBGs[iCurrentBG] then iCurrentBG = 1; sBG = "1" end

    Modding.SetSystemProperty("CurrentBG", sBG)

else
    Modding.SetSystemProperty("CurrentBG", tostring(iCurrentBG))
end

-------------------------------------------------
-- Suk_ChangeBackground
-------------------------------------------------
LuaEvents.Suk_ChangeBackground.Add(function(iDelta)

    Controls.AtlasLogo:SetTexture(tValidBGs[iCurrentBG])

    iCurrentBG = iCurrentBG + iDelta
    if iCurrentBG > #tValidBGs then iCurrentBG = 1 end
    if iCurrentBG < 1 then iCurrentBG = #tValidBGs end

    Modding.SetSystemProperty("CurrentBG", tostring(iCurrentBG))

    Controls.AtlasAnim:SetToBeginning()
    Controls.AtlasLogo2:SetTexture(tValidBGs[iCurrentBG])
    Controls.AtlasAnim:Play()
end)

include( "SkirmMapSync" );	-- Malros: MalrosRescanMapsIfStale

function ShowHideHandler( bIsHide, bIsInit )

		-- Malros: the background goes on before the reload below. Back from a game
		-- ActivateDLC reloads all DLC (about 10 s), and the screen showed a checkered
		-- placeholder for the whole reload while the images had no texture yet.
		if( not bIsHide ) then
			Controls.AtlasLogo:SetTexture(tValidBGs[iCurrentBG])
			Controls.AtlasLogo2:SetTexture(tValidBGs[iCurrentBG])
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
        UIManager:QueuePopup( Controls.MainMenu, PopupPriority.MainMenu );
        UIManager:SetUICursor( 0 );
    else
        Controls.AtlasLogo:UnloadTexture();
    end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );