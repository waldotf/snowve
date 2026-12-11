-------------------------------------------------
-- Snowve Chump Check: asks before founding a city on a tile with none of your team's city spot marks, or while you
-- have the Culture for a policy (founding first raises its cost)
--
-- A per-player setting, off unless ticked: "Chump Check" in the map options panel (UI/MiniMapPanel.lua), saved as
-- bEnabledChumpCheck in this machine's "SnowveData" user data, sent here as LuaEvents.SnowveChumpCheckToggled. This
-- context hands it to the DLL (Game.SetChumpCheck) when it loads and on every change.
--
-- While it is on, CvGame::handleAction holds a found-city order (B, the unit panel button, either UI, any rebinding)
-- whose tile has none of the team's marks (any setter, any target; marks hidden with the panel's eye count too), or
-- that comes while the player could adopt a policy, and calls GameEvents.SnowveChumpCheck( iAction, iX, iY, bNoMark,
-- bPolicy ). This shows the question, one paragraph per reason; Yes turns the check off for one
-- Game.HandleAction( iAction ), so the order goes through as if the check were off (an antiquity site still gets the
-- game's own question after it). No, Esc or the end of the turn drops the order.
-- Nothing here is game state: handleAction runs only for this player's own input, before anything is sent.
-- A DLL older than this has no Game.SetChumpCheck: then the checkbox does nothing.
-- Loaded from UI/InGame.xml after SnowveReload.
-------------------------------------------------
local g_UserData = Modding.OpenUserData( "SnowveData", 1 );
local g_iPendingAction = nil;
local g_bOpen = false;

local function IsEnabled()
	return g_UserData.GetValue( "bEnabledChumpCheck" ) == 1;
end

local function ApplySetting( bOn )
	if Game.SetChumpCheck then
		Game.SetChumpCheck( bOn );
	end
end

local function Close()
	g_iPendingAction = nil;
	if g_bOpen then
		g_bOpen = false;
		UIManager:PopModal( ContextPtr );
		ContextPtr:SetHide( true );
	end
end

local function Confirm()
	local iAction = g_iPendingAction;
	Close();
	if iAction == nil or not Game.SetChumpCheck then
		return;
	end
	Game.SetChumpCheck( false );
	local bOk, sError = pcall( Game.HandleAction, iAction );
	Game.SetChumpCheck( IsEnabled() );
	if not bOk then
		print( "SnowveChumpCheck: HandleAction failed: " .. tostring( sError ) );
	end
end

GameEvents.SnowveChumpCheck.Add( function( iAction, iX, iY, bNoMark, bPolicy )
	g_iPendingAction = iAction;
	-- A DLL from before the policy check passes neither flag: then it held the order for the mark
	if bNoMark == nil and bPolicy == nil then
		bNoMark = true;
	end
	local tParts = {};
	if bPolicy then
		table.insert( tParts, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_CHUMP_CHECK_POLICY" ) );
	end
	local iNearest = nil;
	if bNoMark and Game.GetSettlePlanMarks then
		for _, tMark in ipairs( Game.GetSettlePlanMarks() ) do
			local iDistance = Map.PlotDistance( iX, iY, tMark.X, tMark.Y );
			if iNearest == nil or iDistance < iNearest then
				iNearest = iDistance;
			end
		end
	end
	if bNoMark then
		table.insert( tParts, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_CHUMP_CHECK_TEXT" ) );
		if iNearest ~= nil then
			table.insert( tParts, Locale.ConvertTextKey( "TXT_KEY_SNOWVE_CHUMP_CHECK_NEAREST", iNearest ) );
		end
	end
	Controls.ConfirmText:SetText( table.concat( tParts, "[NEWLINE][NEWLINE]" ) );
	if not g_bOpen then
		g_bOpen = true;
		UIManager:PushModal( ContextPtr, true );
	end
end );

Controls.Yes:RegisterCallback( Mouse.eLClick, Confirm );
Controls.No:RegisterCallback( Mouse.eLClick, Close );

LuaEvents.SnowveChumpCheckToggled.Add( function( bOn )
	ApplySetting( bOn );
end );

-- The order can't go through once the turn is over
Events.ActivePlayerTurnEnd.Add( Close );

-- Nothing gets past the question while it is up; Esc cancels, Enter founds
ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if not g_bOpen then
		return false;
	end
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_ESCAPE then
			Close();
		elseif wParam == Keys.VK_RETURN then
			Confirm();
		end
	end
	return true;
end );

ApplySetting( IsEnabled() );
ContextPtr:SetHide( true );
