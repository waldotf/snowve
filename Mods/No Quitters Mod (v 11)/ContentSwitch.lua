-------------------------------------------------
-- ContentSwitch
--
-- Snowve: a copy of the base game's Assets/UI/FrontEnd/ContentSwitch.lua, paired
-- with the base game's ContentSwitch.xml. The game shows this popup ("Configuring
-- Game Data... Please Wait.", TXT_KEY_UPDATING_GAME_DATA) during every DLC
-- activation. While the main menu reloads the DLC to list the mod's maps
-- (SnowveRescanMapsIfStale, UI/MPGameDefaults.lua), it shows the text key sent in
-- LuaEvents.SnowveContentSwitchMessage instead; nil puts the game's text back.
-- Re-copy it if the base file changes.
-------------------------------------------------
local g_SnowveMessage = nil;

local function ShowSnowveMessage()
	Controls.Message:LocalizeAndSetText( g_SnowveMessage or "TXT_KEY_UPDATING_GAME_DATA" );
end

LuaEvents.SnowveContentSwitchMessage.Add( function( textKey )
	g_SnowveMessage = textKey;
	ShowSnowveMessage();
end );

----------------------------------------------------------------  
----------------------------------------------------------------        
function OnShowHide( isHide, isInit )
	
	if(not isHide) then
		ShowSnowveMessage();
	end	
end
ContextPtr:SetShowHideHandler( OnShowHide );
