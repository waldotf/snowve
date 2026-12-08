-------------------------------------------------
-- Claude terminal (Anthropic, UI/SkirmClaude.lua): view-only lock over the policy screen.
--
-- The policy screen isn't snowve's file and adopts a policy on a click (its confirmation can be switched off), so
-- it can't be made view-only itself. When a prompt opens it to look at, SkirmClaude.lua sends
-- LuaEvents.SkirmClaudeViewLock once the screen is visible, and this context goes over it as a modal
-- (UIManager:PushModal, like SnowveTurnResetLock): every click and key stops here. A click, Esc or Enter closes the
-- policy screen and the lock; if the screen closes some other way, the lock goes too. Then
-- LuaEvents.SkirmClaudeViewLockEnded. Tooltips don't show under the lock; "list policies" has the details.
-- Loaded from UI/InGame.lua after SkirmClaude.
-------------------------------------------------

local SCREEN = "/InGame/SocialPolicyPopup";
local g_bLocked = false;

local function Screen()
	local bOk, pCtrl = pcall( function() return ContextPtr:LookUpControl( SCREEN ); end );
	return bOk and pCtrl or nil;
end

local function Unlock( bCloseScreen )
	if not g_bLocked then
		return;
	end
	g_bLocked = false;
	UIManager:PopModal( ContextPtr );
	ContextPtr:SetHide( true );
	if bCloseScreen then
		local pCtrl = Screen();
		if pCtrl and not pCtrl:IsHidden() then
			pcall( function() UIManager:DequeuePopup( pCtrl ); end );
			pcall( function() pCtrl:SetHide( true ); end );
		end
	end
	LuaEvents.SkirmClaudeViewLockEnded();
end

LuaEvents.SkirmClaudeViewLock.Add( function()
	if g_bLocked then
		return;
	end
	g_bLocked = true;
	UIManager:PushModal( ContextPtr, true );
end );

-- The screen closed by itself (turn end, another popup): let go
ContextPtr:SetUpdate( function()
	if g_bLocked then
		local pCtrl = Screen();
		if pCtrl == nil or pCtrl:IsHidden() then
			Unlock( false );
		end
	end
end );

Controls.Blocker:RegisterCallback( Mouse.eLClick, function() Unlock( true ); end );
Controls.Blocker:RegisterCallback( Mouse.eRClick, function() Unlock( true ); end );

-- Keys stop here; Esc and Enter close. Mouse messages go on to the Blocker.
ContextPtr:SetInputHandler( function( uiMsg, wParam )
	if not g_bLocked then
		return false;
	end
	if uiMsg == KeyEvents.KeyDown or uiMsg == KeyEvents.KeyUp then
		if uiMsg == KeyEvents.KeyDown and ( wParam == Keys.VK_ESCAPE or wParam == Keys.VK_RETURN ) then
			Unlock( true );
		end
		return true;
	end
	return false;
end );

ContextPtr:SetHide( true );
