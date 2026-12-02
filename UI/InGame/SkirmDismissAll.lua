-------------------------------------------------
-- Dismiss all notifications (ported from Snowve's SnowveDismissAll)
--
-- A "Dismiss all" button between the big prompts and the small notifications, and Shift+D, dismiss every
-- notification except the research and production prompts (like right-clicking each one).
--
-- Lekmod edits NotificationPanel.lua/.xml. This mod has no copy of it: the notification panel stays EUI's or the base game's: this context
-- tracks the notifications itself (Events.NotificationAdded / NotificationRemoved) and dismisses them with
-- UI.RemoveNotification. Its button is moved into the panel's BigStack (ChangeParent), so it sits on top of the big
-- prompts and the panel's own layout counts its height. With EUI the BigStack grows to the left, so the button sits
-- left of the big prompts there.
-- The key is Shift+D by default; players can rebind it as "Dismiss All Notifications" in the hotkey manager
-- (UI/InGame/SkirmHotkeys.lua), which sends it with LuaEvents.SkirmCustomHotkeyChanged. This context asks for it on
-- load (LuaEvents.SkirmHotkeysRequestCustom) and keeps Shift+D until it hears back.
-- Loaded from UI/InGame/InGame.lua. Nothing goes over the network beyond what a right click on each notification sends.
-------------------------------------------------
include( "EUI_utilities" );

local PANEL_PATH = "/InGame/WorldView/ActionInfoPanel/NotificationPanel/";

local g_Active = {}; -- notification ID -> type
local g_BigStack = nil;
local g_SmallScrollPanel = nil;
local g_bMoved = false;

-- the Dismiss all key (virtual key code, nil = unbound) and its modifiers, and its text for the tooltip
local g_iKey = Keys.D;
local g_bCtrl, g_bAlt, g_bShift = false, false, true;
local g_sKeyText = "Shift + D";

local function IsDismissable( type )
	return type ~= NotificationTypes.NOTIFICATION_TECH and type ~= NotificationTypes.NOTIFICATION_PRODUCTION;
end

-- move the button into the panel's BigStack on first use (the panel loads after this context)
local function MoveButton()
	if g_bMoved then
		return true;
	end
	g_BigStack = ContextPtr:LookUpControl( PANEL_PATH .. "BigStack" );
	g_SmallScrollPanel = ContextPtr:LookUpControl( PANEL_PATH .. "SmallScrollPanel" );
	if g_BigStack == nil then
		return false;
	end
	Controls.DismissAll:ChangeParent( g_BigStack );
	g_bMoved = true;
	return true;
end

local function Refresh()
	if not MoveButton() then
		return;
	end
	local bAny = false;
	for id, type in pairs( g_Active ) do
		if IsDismissable( type ) then
			bAny = true;
			break;
		end
	end
	if Controls.DismissAll:IsHidden() ~= bAny then
		return;
	end
	Controls.DismissAll:SetHide( not bAny );
	g_BigStack:CalculateSize();
	g_BigStack:ReprocessAnchoring();
	-- Base game: the small notifications take the height the big stack leaves (ProcessStackSizes). The panel redoes
	-- that on its next notification event; until then, give or take the button's height here. EUI sizes it itself.
	if not EUI and g_SmallScrollPanel ~= nil then
		local dy = Controls.DismissAll:GetSizeY();
		g_SmallScrollPanel:SetSizeY( g_SmallScrollPanel:GetSizeY() + (bAny and -dy or dy) );
		g_SmallScrollPanel:CalculateInternalSize();
		g_SmallScrollPanel:ReprocessAnchoring();
	end
end

local function DismissAll()
	local ids = {};
	for id, type in pairs( g_Active ) do
		if IsDismissable( type ) then
			table.insert( ids, id );
		end
	end
	for _, id in ipairs( ids ) do
		UI.RemoveNotification( id );
	end
end
Controls.DismissAll:RegisterCallback( Mouse.eLClick, DismissAll );

local function RefreshKeyText()
	Controls.DismissAll:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SKIRM_DISMISS_ALL_TT", g_sKeyText ) );
end

Events.NotificationAdded.Add( function( id, type )
	g_Active[ id ] = type;
	Refresh();
end );
Events.NotificationRemoved.Add( function( id )
	g_Active[ id ] = nil;
	Refresh();
end );
Events.GameplaySetActivePlayer.Add( function()
	g_Active = {};
	Refresh();
end );
Events.SequenceGameInitComplete.Add( Refresh );

-- The key from the hotkey manager: sent when that context loads, when the player rebinds it, and in answer to
-- LuaEvents.SkirmHotkeysRequestCustom (sent at the end of this file, for when this context loads last)
LuaEvents.SkirmCustomHotkeyChanged.Add( function( sType, iKey, bCtrl, bAlt, bShift, sText )
	if sType ~= "SKIRM_DISMISS_ALL" then
		return;
	end
	g_iKey = iKey;
	g_bCtrl, g_bAlt, g_bShift = bCtrl == true, bAlt == true, bShift == true;
	g_sKeyText = sText or "--";
	RefreshKeyText();
end );

-- the Dismiss all key, with exactly its modifiers
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and g_iKey ~= nil and wParam == g_iKey and UIManager:GetShift() == g_bShift
		and UIManager:GetControl() == g_bCtrl and UIManager:GetAlt() == g_bAlt then
		DismissAll();
		return true;
	end
	return false;
end );

RefreshKeyText();
LuaEvents.SkirmHotkeysRequestCustom();
