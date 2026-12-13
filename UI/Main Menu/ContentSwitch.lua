-------------------------------------------------
-- ContentSwitch
--
-- Malros: a copy of the base game's Assets/UI/FrontEnd/ContentSwitch.lua, paired
-- with the base game's ContentSwitch.xml (same as Snowve's). The game shows this
-- popup ("Configuring Game Data... Please Wait.", TXT_KEY_UPDATING_GAME_DATA)
-- during every DLC activation. While the front end reloads the DLC to list the
-- mod's maps (MalrosRescanMapsIfStale, SkirmMapSync.lua), it shows the text sent
-- in LuaEvents.MalrosContentSwitchMessage instead; nil puts the game's text back.
-- The text comes already looked up: a text key set here showed raw on the popup
-- in Snowve, as the reload replaces the text database while the popup is up.
-------------------------------------------------
local g_MalrosMessage = nil;

local function ShowMalrosMessage()
	if( g_MalrosMessage ~= nil ) then
		Controls.Message:SetText( g_MalrosMessage );
	else
		Controls.Message:LocalizeAndSetText( "TXT_KEY_UPDATING_GAME_DATA" );
	end
end

LuaEvents.MalrosContentSwitchMessage.Add( function( text )
	g_MalrosMessage = text;
	ShowMalrosMessage();
end );

----------------------------------------------------------------
----------------------------------------------------------------
function OnShowHide( isHide, isInit )

	if(not isHide) then
		ShowMalrosMessage();
	end
end
ContextPtr:SetShowHideHandler( OnShowHide );
