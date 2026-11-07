-------------------------------------------------
-- Dismiss all notifications
--
-- A "Dismiss all" button between the big prompts and the small notifications, and Shift+D, dismiss every
-- notification except the research and production prompts (like right-clicking each one).
--
-- Lekmod edits NotificationPanel.lua/.xml. Here the notification panel stays EUI's or the base game's: this context
-- tracks the notifications itself (Events.NotificationAdded / NotificationRemoved) and dismisses them with
-- UI.RemoveNotification. Its button is moved into the panel's BigStack (ChangeParent), so it sits on top of the big
-- prompts and the panel's own layout counts its height. With EUI the BigStack grows to the left, so the button sits
-- left of the big prompts there.
-- Loaded from UI/InGame.lua. Nothing goes over the network beyond what a right click on each notification sends.
-------------------------------------------------
include( "EUI_utilities" );

local PANEL_PATH = "/InGame/WorldView/ActionInfoPanel/NotificationPanel/";

local g_Active = {}; -- notification ID -> type
local g_BigStack = nil;
local g_SmallScrollPanel = nil;
local g_bMoved = false;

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

-- Shift+D
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.D and UIManager:GetShift() and not UIManager:GetControl() and not UIManager:GetAlt() then
		DismissAll();
		return true;
	end
	return false;
end );
