-- Growth-burst building list (CityView overlay + optional native hook).
SkirmProdBurst = SkirmProdBurst or {};

local M = SkirmProdBurst;

M.g_nativeRegistered = M.g_nativeRegistered or false;
M.g_nativePanel = M.g_nativePanel;
M.g_popupInited = M.g_popupInited or false;
M.g_ctrl = M.g_ctrl;
M.g_overlayRoot = M.g_overlayRoot;
M.g_overlayPanel = M.g_overlayPanel;
M.g_rowIM = M.g_rowIM;

local function Controls()
	return M.g_ctrl;
end

function M.IsFeatureAvailable()
	local pPlayer = Players[Game.GetActivePlayer()];
	return (
		pPlayer ~= nil
		and pPlayer.GetCityFoundBuildingProductionBurst ~= nil
		and pPlayer:GetCityFoundBuildingProductionBurst() > 0
	);
end

function M.ShouldShowForCity(pCity)
	if (not M.IsFeatureAvailable() or pCity == nil) then
		return false;
	end
	if (pCity:GetOwner() ~= Game.GetActivePlayer()) then
		return false;
	end
	if (UI.IsCityScreenViewingMode()) then
		return false;
	end
	return true;
end

local function CollectBurstBuildings(pCity)
	local rows = {};
	if (pCity == nil or pCity.HasCityFoundBuildingProductionBurst == nil) then
		return rows;
	end
	for building in GameInfo.Buildings() do
		if (pCity:HasCityFoundBuildingProductionBurst(building.ID)) then
			table.insert(rows, Locale.ConvertTextKey(building.Description));
		end
	end
	table.sort(rows);
	return rows;
end

function M.RefreshPanel(panelCtrl)
	if (panelCtrl == nil or M.g_rowIM == nil) then
		return;
	end
	M.g_rowIM:ResetInstances();
	local pCity = UI.GetHeadSelectedCity();
	if (not M.ShouldShowForCity(pCity)) then
		panelCtrl:SetHide(true);
		return;
	end
	local rows = CollectBurstBuildings(pCity);
	if (#rows == 0) then
		panelCtrl:SetHide(true);
		return;
	end
	panelCtrl:SetHide(false);
	for i = 1, #rows do
		local instance = M.g_rowIM:GetInstance();
		instance.ProdBurstRowLabel:SetText(rows[i]);
	end
end

function M.HasNativeCityView()
	return M.g_nativeRegistered;
end

function M.RegisterNativeCityView(panelCtrl)
	M.g_nativeRegistered = true;
	M.g_nativePanel = panelCtrl;
	if (LuaEvents.SkirmProdBurst_NativeCityViewReady ~= nil) then
		LuaEvents.SkirmProdBurst_NativeCityViewReady();
	end
end

function M.UpdateNativePanel(panelCtrl)
	if (panelCtrl ~= nil) then
		M.g_nativePanel = panelCtrl;
	end
	M.RefreshPanel(M.g_nativePanel);
end

function M.SetOverlayRootVisible(bVisible)
	if (M.g_overlayRoot ~= nil) then
		M.g_overlayRoot:SetHide(not bVisible);
	end
end

function M.UpdateOverlayPanel()
	local panel = M.g_overlayPanel;
	if (panel == nil) then
		return;
	end
	if (not UI.IsCityScreenUp() or M.HasNativeCityView()) then
		panel:SetHide(true);
		return;
	end
	M.RefreshPanel(panel);
end

function M.SyncOverlayForCityScreen()
	if (not UI.IsCityScreenUp() or M.HasNativeCityView()) then
		M.SetOverlayRootVisible(false);
		M.UpdateOverlayPanel();
		return;
	end
	M.SetOverlayRootVisible(true);
	M.UpdateOverlayPanel();
end

function M.InitPopup(ctrl, overlayRoot)
	if (M.g_popupInited) then
		return;
	end
	M.g_popupInited = true;
	M.g_ctrl = ctrl;
	M.g_overlayRoot = overlayRoot;
	M.g_overlayPanel = ctrl.ProdBurstPanel;

	include("InstanceManager");
	M.g_rowIM = InstanceManager:new("ProdBurstRowInstance", "ProdBurstRowLabel", ctrl.ProdBurstStack);

	M.SetOverlayRootVisible(false);
end

function M.OnCityScreenClosed()
	M.SetOverlayRootVisible(false);
	if (M.g_nativePanel ~= nil) then
		M.g_nativePanel:SetHide(true);
	end
end
