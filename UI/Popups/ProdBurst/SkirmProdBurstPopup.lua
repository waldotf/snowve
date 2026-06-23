include("SkirmProdBurstCore");

local function OnCityScreenUpdate()
	if (not UI.IsCityScreenUp()) then
		return;
	end
	if (SkirmProdBurst.HasNativeCityView()) then
		SkirmProdBurst.SetOverlayRootVisible(false);
	else
		SkirmProdBurst.SyncOverlayForCityScreen();
	end
end

local function OnNativeCityViewReady()
	SkirmProdBurst.SetOverlayRootVisible(false);
end

SkirmProdBurst.InitPopup(Controls, Controls.OverlayRoot);

Events.SerialEventEnterCityScreen.Add(OnCityScreenUpdate);
Events.SerialEventExitCityScreen.Add(function()
	SkirmProdBurst.OnCityScreenClosed();
end);
Events.SerialEventCityScreenDirty.Add(OnCityScreenUpdate);
Events.SerialEventCityInfoDirty.Add(OnCityScreenUpdate);
LuaEvents.SkirmProdBurst_NativeCityViewReady.Add(OnNativeCityViewReady);

if (SkirmProdBurst.HasNativeCityView()) then
	OnNativeCityViewReady();
elseif (UI.IsCityScreenUp()) then
	OnCityScreenUpdate();
end

ContextPtr:SetHide(false);
