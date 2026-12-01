-------------------------------------------------
-- A key opens the unit list in the info corner, and closes it again: Shift+F3 by default (no action in the game's
-- tables uses it; plain F3 opens the Military Overview). Players can rebind it as "Unit List" in the hotkey manager
-- (UI/InGame/SkirmHotkeys.lua), which sends it with LuaEvents.SkirmCustomHotkeyChanged. This context asks for it
-- on load (LuaEvents.SkirmHotkeysRequestCustom) and keeps Shift+F3 until it hears back.
-- Loaded from UI/InGame/InGame.lua. Ported from Snowve's SnowveUnitListKey.
-------------------------------------------------
local g_InfoCorner = nil;
Events.OpenInfoCorner.Add( function( iInfoType ) g_InfoCorner = iInfoType; end );

-- the key (virtual key code, nil = unbound) and its modifiers
local g_iKey = Keys.VK_F3;
local g_bCtrl, g_bAlt, g_bShift = false, false, true;

LuaEvents.SkirmCustomHotkeyChanged.Add( function( sType, iKey, bCtrl, bAlt, bShift, sText )
	if sType ~= "SKIRM_UNIT_LIST" then
		return;
	end
	g_iKey = iKey;
	g_bCtrl, g_bAlt, g_bShift = bCtrl == true, bAlt == true, bShift == true;
end );

-- the key, with exactly its modifiers
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and g_iKey ~= nil and wParam == g_iKey and UIManager:GetShift() == g_bShift
		and UIManager:GetAlt() == g_bAlt and UIManager:GetControl() == g_bCtrl then
		if g_InfoCorner == InfoCornerID.Units then
			Events.OpenInfoCorner( InfoCornerID.None );
		else
			Events.OpenInfoCorner( InfoCornerID.Units );
		end
		return true;
	end
	return false;
end );

LuaEvents.SkirmHotkeysRequestCustom();
