-------------------------------------------------
-- Snowve: lobotomite insurance
-- On turn 0, before your first city, moving a settler asks first, so a misclick
-- does not walk the starting settler away instead of founding.
-- CvGame::selectionListGameNetMessage (DLL) calls GameEvents.SettlerMoveNeedsConfirm instead of
-- sending the move; this listener opens the popup and returns true, and Yes resends the same
-- message with bSettlerMoveConfirmed (8th argument). Purely local UI: nothing is sent to the
-- network until Yes, so it cannot desync. No WorldView.lua override, so players' own UI mods keep working.
-------------------------------------------------

local g_Move = nil;	-- { unitID, eMessage, iData2, iData3, iData4, iFlags, bAlt, bShift }

local function Close()
	g_Move = nil;
	UIManager:DequeuePopup( ContextPtr );
end

local function OnYes()
	local move = g_Move;
	Close();
	if move == nil then
		return;
	end
	-- Only send it if the same unit is still selected (the popup is modal, so it should be).
	local unit = UI.GetHeadSelectedUnit();
	if unit == nil or unit:GetID() ~= move[1] then
		return;
	end
	Game.SelectionListGameNetMessage( move[2], move[3], move[4], move[5], move[6], move[7], move[8], true );
end
Controls.YesButton:RegisterCallback( Mouse.eLClick, OnYes );
Controls.NoButton:RegisterCallback( Mouse.eLClick, Close );

GameEvents.SettlerMoveNeedsConfirm.Add( function( eMessage, iData2, iData3, iData4, iFlags, bAlt, bShift )
	local unit = UI.GetHeadSelectedUnit();
	if unit == nil then
		return false;
	end
	g_Move = { unit:GetID(), eMessage, iData2, iData3, iData4, iFlags, bAlt, bShift };
	UIManager:QueuePopup( ContextPtr, PopupPriority.GenericPopup );
	return true;
end );

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_ESCAPE then
			Close();
		elseif wParam == Keys.VK_RETURN then
			OnYes();
		end
	end
	-- Modal while open
	return true;
end );

ContextPtr:SetHide( true );
