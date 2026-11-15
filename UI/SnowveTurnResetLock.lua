-------------------------------------------------
-- Reset Turn lock screen
--
-- A Reset Turn is confirmed before it is applied (CvTurnReset.cpp): the request, every other connected human
-- player's client answering whether its view of the turn matches, then one COMMIT or CANCEL from the requester's
-- client. While a player's reset waits (Player:IsTurnResetPending), every client shows
-- "<Player> is resetting their turn" and takes all input (UIManager:PushModal), so nobody moves while it settles.
-- Screen only, on purpose: the DLL can't refuse moves during the wait, since a move can reach one client inside
-- the window and another outside it, which would itself desync.
--
-- On the requester's client it also calls the reset off when not everyone has answered after REQUESTER_TIMEOUT
-- seconds (Network.SendGiftUnit( -1, -22 ), CvPlayer::TURN_RESET_CANCEL_TIMEOUT_MESSAGE). Every client lets go of
-- the screen after LOCAL_TIMEOUT seconds whatever happens, in case the requester dropped out; that player's
-- reset then stays released here until it is no longer pending.
-- Loaded from UI/InGame.xml after BulkUI, so it draws over the panels. Needs Player:IsTurnResetPending from the
-- DLL; without it the context does nothing.
-------------------------------------------------

local REQUESTER_TIMEOUT = 15;
local LOCAL_TIMEOUT = 30;
local CANCEL_TIMEOUT_MESSAGE = -22;	-- CvPlayer::TURN_RESET_CANCEL_TIMEOUT_MESSAGE

local g_iLockedFor = -1;		-- the player whose reset the screen shows, -1 when unlocked
local g_fElapsed = 0;			-- seconds shown, from SetUpdate's frame times
local g_bCancelSent = false;
local g_abReleased = {};		-- player -> true: let go after LOCAL_TIMEOUT, until their reset is no longer pending

-- The first player whose reset is pending and not released here, or -1
local function PendingPlayer()
	local iFound = -1;
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[iPlayer];
		if pPlayer ~= nil and pPlayer.IsTurnResetPending ~= nil and pPlayer:IsTurnResetPending() then
			if iFound < 0 and not g_abReleased[iPlayer] then
				iFound = iPlayer;
			end
		else
			g_abReleased[iPlayer] = nil;
		end
	end
	return iFound;
end

local function Unlock()
	g_iLockedFor = -1;
	UIManager:PopModal( ContextPtr );
	ContextPtr:SetHide( true );
end

local function Lock( iPlayer )
	g_iLockedFor = iPlayer;
	g_fElapsed = 0;
	g_bCancelSent = false;
	Controls.Message:SetText( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_TURN_RESET_PENDING", Players[iPlayer]:GetName() ) );
	UIManager:PushModal( ContextPtr, true );
end

local function Refresh()
	local iPlayer = PendingPlayer();
	if iPlayer == g_iLockedFor then
		return;
	end
	if g_iLockedFor >= 0 then
		Unlock();
	end
	if iPlayer >= 0 then
		Lock( iPlayer );
	end
end

-- Runs while the screen is up
ContextPtr:SetUpdate( function( fDTime )
	if g_iLockedFor < 0 then
		return;
	end
	g_fElapsed = g_fElapsed + (fDTime or 0);
	if g_iLockedFor == Game.GetActivePlayer() and not g_bCancelSent and g_fElapsed >= REQUESTER_TIMEOUT then
		g_bCancelSent = true;
		Network.SendGiftUnit( -1, CANCEL_TIMEOUT_MESSAGE );
	end
	if g_fElapsed >= LOCAL_TIMEOUT then
		g_abReleased[g_iLockedFor] = true;
		Unlock();
	end
	Refresh();
end );

-- Nothing gets past the screen while it is up
ContextPtr:SetInputHandler( function()
	return g_iLockedFor >= 0;
end );

-- The DLL marks game data dirty when a reset is requested, confirmed or called off
Events.SerialEventGameDataDirty.Add( Refresh );
ContextPtr:SetHide( true );
