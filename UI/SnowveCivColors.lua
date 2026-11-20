-------------------------------------------------
-- Snowve: High Contrast Civ Colors (map options panel, UI/MiniMapPanel)
--
-- A display setting each player turns on for themselves: the first six civs are shown in England's, Russia's,
-- Greece's, Jerusalem's, Arabia's and Babylon's colors (CvGame::SetHighContrastCivColors picks who gets which, the
-- same for everyone who has it on). Nothing is sent or saved with the game: only this machine's screen changes, so
-- players with it off see the civs' own colors. It used to be the lobby game option
-- GAMEOPTION_HIGH_CONTRAST_CIV_COLORS, which recolored the game for everyone.
--
-- Saved as bEnabledHighContrastCivColors in the SnowveData user data (off unless switched on).
-- 1. When the game's UI loads: this context is the first in UI/InGame.xml, so the colors are set before the other
--    contexts load. EUI's contexts read every civ's colors once when they load (EUI.ResetCache).
-- 2. When the checkbox changes (LuaEvents.SnowveHighContrastCivColorsToggled): the DLL redraws the borders and the
--    minimap; AfterModsActivate makes every EUI context rebuild its color cache (in game nothing else listens to
--    it); SerialEventCityInfoDirty refreshes the city banners; LuaEvents.SnowveCivColorsChanged recolors the unit
--    flags (UI/UnitFlagManager.lua). Anything else drawn once picks the new colors up when it is next drawn, and
--    everything is right after a reload.
-------------------------------------------------

local g_UserData = Modding.OpenUserData( "SnowveData", 1 );

local function IsHighContrastEnabled()
	return g_UserData.GetValue( "bEnabledHighContrastCivColors" ) == 1;
end

-- A DLL older than this option has no Game.SetHighContrastCivColors: then the checkbox does nothing.
if Game.SetHighContrastCivColors then
	Game.SetHighContrastCivColors( IsHighContrastEnabled(), false );
end

LuaEvents.SnowveHighContrastCivColorsToggled.Add( function( bOn )
	if not Game.SetHighContrastCivColors then
		return;
	end
	Game.SetHighContrastCivColors( bOn, true );
	pcall( Events.AfterModsActivate );
	Events.SerialEventCityInfoDirty();
	LuaEvents.SnowveCivColorsChanged();
	Events.SerialEventGameDataDirty();
end );
