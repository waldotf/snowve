-------------------------------------------------
-- Shift+F3 opens the unit list in the info corner, and closes it again. No action in the game's tables uses
-- Shift+F3 (plain F3 opens the Military Overview).
-- Loaded from UI/InGame.lua.
-------------------------------------------------
local g_InfoCorner = nil;
Events.OpenInfoCorner.Add( function( iInfoType ) g_InfoCorner = iInfoType; end );

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_F3 and UIManager:GetShift()
		and not UIManager:GetAlt() and not UIManager:GetControl() then
		if g_InfoCorner == InfoCornerID.Units then
			Events.OpenInfoCorner( InfoCornerID.None );
		else
			Events.OpenInfoCorner( InfoCornerID.Units );
		end
		return true;
	end
	return false;
end );
