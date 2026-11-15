include("SkirmAutoPromoCore");

local function OnCityScreenUpdate()
	-- Do not call OnCityScreenClosed here: SerialEventExitCityScreen already closes the panel.
	-- After saving wishlists, dirty events can fire with UI.IsCityScreenUp() briefly false and would spuriously close the overlay.
	if (not UI.IsCityScreenUp()) then
		return;
	end
	if (SkirmAutoPromo.HasNativeCityView()) then
		SkirmAutoPromo.SetOverlayRootVisible(false);
	else
		SkirmAutoPromo.SyncOverlayForCityScreen();
	end
end

local function OnNativeCityViewReady()
	SkirmAutoPromo.SetOverlayRootVisible(false);
end

local function InputHandler(uiMsg, wParam)
	-- Only Escape closes the panel: Enter/Return would fire when activating "Save Wishlist" (BaseButton) and would close the popup.
	if (uiMsg == KeyEvents.KeyDown and SkirmAutoPromo.IsPanelOpen()) then
		if (wParam == Keys.VK_ESCAPE) then
			SkirmAutoPromo.ClosePanel();
			return true;
		end
	end
	return false;
end

ContextPtr:SetInputHandler(InputHandler);

SkirmAutoPromo.InitPopup(Controls, Controls.OverlayRoot);

Events.SerialEventEnterCityScreen.Add(OnCityScreenUpdate);
Events.SerialEventExitCityScreen.Add(function()
	SkirmAutoPromo.OnCityScreenClosed();
end);
Events.SerialEventCityScreenDirty.Add(OnCityScreenUpdate);
Events.SerialEventCityInfoDirty.Add(OnCityScreenUpdate);
LuaEvents.SkirmAutoPromo_NativeCityViewReady.Add(OnNativeCityViewReady);
-- Snowve: the cached wishlists belong to the previous player's cities (hot seat)
Events.GameplaySetActivePlayer.Add(function()
	SkirmAutoPromo.ClosePanel();
	SkirmAutoPromo.ClearCityCache();
end);

if (SkirmAutoPromo.HasNativeCityView()) then
	OnNativeCityViewReady();
elseif (UI.IsCityScreenUp()) then
	OnCityScreenUpdate();
end

ContextPtr:SetHide(false);
