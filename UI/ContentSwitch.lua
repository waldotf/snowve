-------------------------------------------------
-- ContentSwitch
--
-- Snowve: a copy of the base game's Assets/UI/FrontEnd/ContentSwitch.lua, paired
-- with the base game's ContentSwitch.xml. The game shows this popup ("Configuring
-- Game Data... Please Wait.", TXT_KEY_UPDATING_GAME_DATA) during every DLC
-- activation. While the main menu reloads the DLC to list the mod's maps
-- (SnowveRescanMapsIfStale, UI/MPGameDefaults.lua), it shows the text sent in
-- LuaEvents.SnowveContentSwitchMessage instead; nil puts the game's text back.
-- The text comes already looked up: a text key set here showed raw on the popup
-- (TXT_KEY_SNOWVE_UPDATING_MAPS), as the reload replaces the text database while
-- the popup is up. Showing and hiding the popup is sent as
-- LuaEvents.SnowveContentSwitchShown( bShown ): during the switch the DLC folders
-- are unmounted, so UI/FrontEnd.lua swaps its Snowve background for the base
-- game's art. Re-copy it if the base file changes.
-------------------------------------------------
local g_SnowveMessage = nil;

local function ShowSnowveMessage()
	if( g_SnowveMessage ~= nil ) then
		Controls.Message:SetText( g_SnowveMessage );
	else
		Controls.Message:LocalizeAndSetText( "TXT_KEY_UPDATING_GAME_DATA" );
	end
end

LuaEvents.SnowveContentSwitchMessage.Add( function( text )
	g_SnowveMessage = text;
	ShowSnowveMessage();
end );

----------------------------------------------------------------  
----------------------------------------------------------------        
function OnShowHide( isHide, isInit )
	
	if(not isHide) then
		ShowSnowveMessage();
	end	
	LuaEvents.SnowveContentSwitchShown( not isHide );
end
ContextPtr:SetShowHideHandler( OnShowHide );
