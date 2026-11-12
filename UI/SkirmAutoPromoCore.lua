-- Shared auto-promotion wishlist logic (CityView + SkirmAutoPromoPopup overlay).
-- Snowve: copied from the skirm branch (UI/Utilities/SkirmAutoPromoCore.lua). The DLL side (TASK_SKIRM_* tasks,
-- City:IsSkirmAutoTrainPromotionAllowed*, applying the lists in CvCity::CreateUnit) is snowve's own, written to this
-- file's calls. One change, marked "Snowve": a city's wishlists are read from the game (City:GetSkirmAutoPromotionWishlists)
-- the first time they are needed, so they show again after a save is loaded.
SkirmAutoPromo = SkirmAutoPromo or {};

local M = SkirmAutoPromo;

M.g_nativeRegistered = M.g_nativeRegistered or false;
M.g_nativeButton = M.g_nativeButton;
M.g_nativeSummaryLabel = M.g_nativeSummaryLabel;
M.g_popupInited = M.g_popupInited or false;
M.g_ctrl = M.g_ctrl;

M.g_AutoPromoSelectedUnitType = M.g_AutoPromoSelectedUnitType or -1;
M.g_AutoPromoSelectedUnitCombat = M.g_AutoPromoSelectedUnitCombat or -1;
M.g_AutoPromoListMode = M.g_AutoPromoListMode or "unit";
M.AUTO_PROMO_MODE_UNIT = "unit";
M.AUTO_PROMO_MODE_UNIT_COMBAT = "unitCombat";
M.g_AutoPromoCurrentSelection = M.g_AutoPromoCurrentSelection or {};
M.g_AutoPromoCityCache = M.g_AutoPromoCityCache or {};
M.g_AutoPromoTaskAvailable = (
	TaskTypes ~= nil
	and TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT ~= nil
	and TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION ~= nil
	and TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT ~= nil
	and TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION_FOR_UNIT_COMBAT ~= nil
);
M.g_AutoPromoPanelPlayerID = M.g_AutoPromoPanelPlayerID or -1;
M.g_AutoPromoPanelCityID = M.g_AutoPromoPanelCityID or -1;
M.g_AutoPromoPanelPlotX = M.g_AutoPromoPanelPlotX or -1;
M.g_AutoPromoPanelPlotY = M.g_AutoPromoPanelPlotY or -1;

M.g_AutoPromoExcludedUnitTypeNames = M.g_AutoPromoExcludedUnitTypeNames or {
	UNIT_HELOT = true,
	UNIT_CARGO_SHIP = true,
	UNIT_CARAVAN = true,
	UNIT_CALIFORNIA = true,
	UNIT_ARTHUR = true,
	UNIT_LANCELOT = true,
	UNIT_GAWAIN = true,
	UNIT_GERAINT = true,
	UNIT_PERCIVAL = true,
	UNIT_BORS = true,
};

local function Controls()
	return M.g_ctrl;
end

local function ClonePromotionList(source)
	local list = {};
	for i = 1, #source do
		list[i] = source[i];
	end
	return list;
end

local function ClearAutoPromoPanelCityContext()
	M.g_AutoPromoPanelPlayerID = -1;
	M.g_AutoPromoPanelCityID = -1;
	M.g_AutoPromoPanelPlotX = -1;
	M.g_AutoPromoPanelPlotY = -1;
end

function M.GetAutoPromoPanelCity()
	if (M.g_AutoPromoPanelPlayerID >= 0 and M.g_AutoPromoPanelCityID >= 0) then
		local pPlayer = Players[M.g_AutoPromoPanelPlayerID];
		if (pPlayer ~= nil and pPlayer.Cities ~= nil) then
			for city in pPlayer:Cities() do
				if (city ~= nil and city:GetID() == M.g_AutoPromoPanelCityID) then
					return city;
				end
			end
		end
	end
	if (M.g_AutoPromoPanelPlotX >= 0 and M.g_AutoPromoPanelPlotY >= 0 and Map ~= nil and Map.GetPlot ~= nil) then
		local plot = Map.GetPlot(M.g_AutoPromoPanelPlotX, M.g_AutoPromoPanelPlotY);
		if (plot ~= nil and plot.GetPlotCity ~= nil) then
			local c = plot:GetPlotCity();
			if (c ~= nil) then
				return c;
			end
		end
	end
	if (M.g_AutoPromoPanelPlayerID >= 0 and M.g_AutoPromoPanelCityID >= 0) then
		local pPlayer = Players[M.g_AutoPromoPanelPlayerID];
		if (pPlayer ~= nil and pPlayer.GetCityByID ~= nil) then
			local c = pPlayer:GetCityByID(M.g_AutoPromoPanelCityID);
			if (c ~= nil) then
				return c;
			end
		end
	end
	return UI.GetHeadSelectedCity();
end

function M.IsAutoPromoEditableCity(pCity)
	if (pCity == nil) then
		return false;
	end
	if (pCity:GetOwner() ~= Game.GetActivePlayer()) then
		return false;
	end
	if (UI.IsCityScreenViewingMode()) then
		return false;
	end
	if (pCity:IsPuppet()) then
		return false;
	end
	return true;
end

local function NormalizeCityAutoPromoStore(cityStore)
	if (cityStore.byUnit == nil and cityStore.byUnitCombat == nil) then
		local byUnit = {};
		for k, v in pairs(cityStore) do
			if (type(k) == "number") then
				byUnit[k] = v;
				cityStore[k] = nil;
			end
		end
		cityStore.byUnit = byUnit;
		cityStore.byUnitCombat = {};
	end
	cityStore.byUnit = cityStore.byUnit or {};
	cityStore.byUnitCombat = cityStore.byUnitCombat or {};
	return cityStore;
end

-- Snowve: the wishlists the game holds for the active player's city cityID
local function LoadCityAutoPromoStore(cityID)
	local store = {};
	local pPlayer = Players[Game.GetActivePlayer()];
	local pCity = (pPlayer ~= nil and pPlayer.GetCityByID ~= nil) and pPlayer:GetCityByID(cityID) or nil;
	if (pCity ~= nil and pCity.GetSkirmAutoPromotionWishlists ~= nil) then
		local byUnit, byUnitCombat = pCity:GetSkirmAutoPromotionWishlists();
		store.byUnit = byUnit or {};
		store.byUnitCombat = byUnitCombat or {};
	end
	return store;
end

-- Snowve: another player's cities may share these IDs (hot seat)
function M.ClearCityCache()
	M.g_AutoPromoCityCache = {};
end

local function GetCityAutoPromoStore(cityID)
	if (M.g_AutoPromoCityCache[cityID] == nil) then
		M.g_AutoPromoCityCache[cityID] = LoadCityAutoPromoStore(cityID); -- Snowve: was {}
	end
	return NormalizeCityAutoPromoStore(M.g_AutoPromoCityCache[cityID]);
end

local function GetUnitCombatTypeId(unitInfo)
	if (unitInfo == nil) then
		return -1;
	end
	local combatKey = unitInfo.CombatClass or unitInfo.UnitCombatType;
	if (combatKey ~= nil) then
		if (GameInfo.UnitCombatInfos ~= nil and GameInfo.UnitCombatInfos[combatKey] ~= nil) then
			return GameInfo.UnitCombatInfos[combatKey].ID;
		end
		if (GameInfo.UnitCombatClasses ~= nil and GameInfo.UnitCombatClasses[combatKey] ~= nil) then
			return GameInfo.UnitCombatClasses[combatKey].ID;
		end
	end
	return -1;
end

local function GetUnitCombatInfoById(unitCombatId)
	if (unitCombatId == nil or unitCombatId < 0) then
		return nil;
	end
	if (GameInfo.UnitCombatInfos ~= nil) then
		for combatInfo in GameInfo.UnitCombatInfos() do
			if (combatInfo.ID == unitCombatId) then
				return combatInfo;
			end
		end
	end
	if (GameInfo.UnitCombatClasses ~= nil) then
		for combatInfo in GameInfo.UnitCombatClasses() do
			if (combatInfo.ID == unitCombatId) then
				return combatInfo;
			end
		end
	end
	return nil;
end

local function IsAutoPromoSelectionActive()
	if (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		return M.g_AutoPromoSelectedUnitCombat >= 0;
	end
	return M.g_AutoPromoSelectedUnitType >= 0;
end

local function ClearAutoPromoSelection()
	M.g_AutoPromoSelectedUnitType = -1;
	M.g_AutoPromoSelectedUnitCombat = -1;
	M.g_AutoPromoCurrentSelection = {};
end

local function CommitCityAutoPromoWishlist(mode, targetId, orderedPromotionIds)
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		Game.SelectedCitiesGameNetMessage(
			GameMessageTypes.GAMEMESSAGE_DO_TASK,
			TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT,
			targetId,
			-1,
			false, false, false, false
		);
		for _, promoId in ipairs(orderedPromotionIds) do
			Game.SelectedCitiesGameNetMessage(
				GameMessageTypes.GAMEMESSAGE_DO_TASK,
				TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION_FOR_UNIT_COMBAT,
				targetId,
				promoId,
				false, false, false, false
			);
		end
		return;
	end
	Game.SelectedCitiesGameNetMessage(
		GameMessageTypes.GAMEMESSAGE_DO_TASK,
		TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT,
		targetId,
		-1,
		false, false, false, false
	);
	for _, promoId in ipairs(orderedPromotionIds) do
		Game.SelectedCitiesGameNetMessage(
			GameMessageTypes.GAMEMESSAGE_DO_TASK,
			TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION,
			targetId,
			promoId,
			false, false, false, false
		);
	end
end

local function CommitAutoPromoWishlistToCity(city, mode, targetId, orderedPromotionIds)
	if (city == nil or not M.g_AutoPromoTaskAvailable) then
		return;
	end
	local cityID = city:GetID();
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		Network.SendDoTask(cityID, TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT, targetId, -1, false, false, false, false);
		for _, promoId in ipairs(orderedPromotionIds) do
			Network.SendDoTask(cityID, TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION_FOR_UNIT_COMBAT, targetId, promoId, false, false, false, false);
		end
	else
		Network.SendDoTask(cityID, TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT, targetId, -1, false, false, false, false);
		for _, promoId in ipairs(orderedPromotionIds) do
			Network.SendDoTask(cityID, TaskTypes.TASK_SKIRM_APPEND_AUTO_PROMOTION, targetId, promoId, false, false, false, false);
		end
	end
	local cityStore = GetCityAutoPromoStore(cityID);
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		cityStore.byUnitCombat[targetId] = ClonePromotionList(orderedPromotionIds);
	else
		cityStore.byUnit[targetId] = ClonePromotionList(orderedPromotionIds);
	end
end

local function FormatAutoPromoWishlistSummary(mode, targetId, promoIDs)
	local targetName;
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		local combatInfo = GetUnitCombatInfoById(targetId);
		targetName = combatInfo and Locale.ConvertTextKey(combatInfo.Description) or ("Combat " .. tostring(targetId));
		targetName = Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_COMBAT_PREFIX") .. " " .. targetName;
	else
		local unitInfo = GameInfo.Units[targetId];
		targetName = unitInfo and Locale.ConvertTextKey(unitInfo.Description) or ("Unit " .. tostring(targetId));
	end
	local parts = {};
	for i = 1, #promoIDs do
		local promoInfo = GameInfo.UnitPromotions[promoIDs[i]];
		if (promoInfo ~= nil) then
			parts[#parts + 1] = Locale.ConvertTextKey(promoInfo.Description);
		end
	end
	if (#parts == 0) then
		return targetName;
	end
	return targetName .. " -> " .. table.concat(parts, ", ");
end

local function OnAutoPromoCopyWishlistToAllCities(mode, targetId)
	if (not M.g_AutoPromoTaskAvailable) then
		return;
	end
	local pSourceCity = M.GetAutoPromoPanelCity();
	if (pSourceCity == nil) then
		return;
	end
	local cityStore = GetCityAutoPromoStore(pSourceCity:GetID());
	local promoIDs = (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) and cityStore.byUnitCombat[targetId] or cityStore.byUnit[targetId];
	if (promoIDs == nil or #promoIDs == 0) then
		return;
	end
	local pPlayer = Players[pSourceCity:GetOwner()];
	if (pPlayer == nil or pPlayer.Cities == nil) then
		return;
	end
	for city in pPlayer:Cities() do
		if (M.IsAutoPromoEditableCity(city)) then
			CommitAutoPromoWishlistToCity(city, mode, targetId, promoIDs);
		end
	end
	M.RefreshSummaryLabels();
end

local function IsCityCoastalForNavalUnits(city)
	if (city == nil) then
		return false;
	end
	if (city.IsCoastal ~= nil) then
		local ok, res = pcall(function() return city:IsCoastal(false) end);
		if (ok and res == true) then
			return true;
		end
		ok, res = pcall(function() return city:IsCoastal() end);
		if (ok and res == true) then
			return true;
		end
	end
	if (city.Plot ~= nil) then
		local plot = city:Plot();
		if (plot ~= nil and plot.IsCoastalLand ~= nil) then
			local ok, res = pcall(function() return plot:IsCoastalLand() end);
			if (ok and res == true) then
				return true;
			end
		end
	end
	return false;
end

local function IsNavalUnitInfo(unitInfo)
	if (unitInfo == nil) then
		return false;
	end
	local domain = unitInfo.Domain;
	if (domain == nil) then
		return false;
	end
	if (type(domain) == "string") then
		return domain == "DOMAIN_SEA";
	end
	if (DomainTypes ~= nil and DomainTypes.DOMAIN_SEA ~= nil) then
		return domain == DomainTypes.DOMAIN_SEA;
	end
	return false;
end

local function IsExcludedFromAutoPromoUnitList(unitInfo, city)
	if (unitInfo == nil or unitInfo.Type == nil) then
		return true;
	end
	if (M.g_AutoPromoExcludedUnitTypeNames[unitInfo.Type] == true) then
		return true;
	end
	if (IsNavalUnitInfo(unitInfo) and city ~= nil and not IsCityCoastalForNavalUnits(city)) then
		return true;
	end
	return false;
end

local function OnAutoPromoClearSavedWishlist(mode, targetId)
	if (not M.g_AutoPromoTaskAvailable) then
		return;
	end
	local pCity = M.GetAutoPromoPanelCity();
	if (pCity == nil) then
		return;
	end
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		Network.SendDoTask(pCity:GetID(), TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT_COMBAT, targetId, -1, false, false, false, false);
	else
		Network.SendDoTask(pCity:GetID(), TaskTypes.TASK_SKIRM_CLEAR_AUTO_PROMOTIONS_FOR_UNIT, targetId, -1, false, false, false, false);
	end
	local cityStore = GetCityAutoPromoStore(pCity:GetID());
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		cityStore.byUnitCombat[targetId] = nil;
		if (M.g_AutoPromoSelectedUnitCombat == targetId) then
			M.g_AutoPromoCurrentSelection = {};
			M.RefreshAutoPromoSelectedList();
		end
	else
		cityStore.byUnit[targetId] = nil;
		if (M.g_AutoPromoSelectedUnitType == targetId) then
			M.g_AutoPromoCurrentSelection = {};
			M.RefreshAutoPromoSelectedList();
		end
	end
	M.RefreshAutoPromoSavedWishlistsList();
	M.RefreshSummaryLabels();
end

local function RefreshAutoPromoSavedWishlistsList()
	local ctrl = Controls();
	if (ctrl == nil or M.g_AutoPromoSavedWishlistIM == nil) then
		return;
	end
	M.g_AutoPromoSavedWishlistIM:ResetInstances();
	local pCity = M.GetAutoPromoPanelCity();
	if (pCity == nil) then
		return;
	end
	local cityStore = GetCityAutoPromoStore(pCity:GetID());
	local nRows = 0;
	local function AddSavedWishlistRow(mode, targetId, promoIDs)
		if (promoIDs ~= nil and #promoIDs > 0) then
			nRows = nRows + 1;
			local controlTable = M.g_AutoPromoSavedWishlistIM:GetInstance();
			controlTable.AutoPromoSavedWishlistLabel:SetText(FormatAutoPromoWishlistSummary(mode, targetId, promoIDs));
			controlTable.AutoPromoSavedClearButton:SetHide(false);
			controlTable.AutoPromoSavedClearButton:SetDisabled(false);
			controlTable.AutoPromoSavedClearButton:ClearCallback(Mouse.eLClick);
			controlTable.AutoPromoSavedClearButton:RegisterCallback(Mouse.eLClick, function()
				OnAutoPromoClearSavedWishlist(mode, targetId);
			end);
			controlTable.AutoPromoSavedCopyAllButton:SetHide(false);
			controlTable.AutoPromoSavedCopyAllButton:SetDisabled(false);
			controlTable.AutoPromoSavedCopyAllButton:ClearCallback(Mouse.eLClick);
			controlTable.AutoPromoSavedCopyAllButton:RegisterCallback(Mouse.eLClick, function()
				OnAutoPromoCopyWishlistToAllCities(mode, targetId);
			end);
		end
	end
	for unitType, promoIDs in pairs(cityStore.byUnit) do
		AddSavedWishlistRow(M.AUTO_PROMO_MODE_UNIT, unitType, promoIDs);
	end
	for unitCombat, promoIDs in pairs(cityStore.byUnitCombat) do
		AddSavedWishlistRow(M.AUTO_PROMO_MODE_UNIT_COMBAT, unitCombat, promoIDs);
	end
	if (nRows == 0) then
		local controlTable = M.g_AutoPromoSavedWishlistIM:GetInstance();
		controlTable.AutoPromoSavedWishlistLabel:SetText(Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_SAVED_EMPTY"));
		controlTable.AutoPromoSavedClearButton:SetHide(true);
		controlTable.AutoPromoSavedCopyAllButton:SetHide(true);
	end
	M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoSavedWishlistScroll, ctrl.AutoPromoSavedWishlistStack);
end
M.RefreshAutoPromoSavedWishlistsList = RefreshAutoPromoSavedWishlistsList;

local function IsTrainableMilitaryUnitForLeveller(unitInfo)
	if (unitInfo == nil or unitInfo.ID == nil) then
		return false;
	end
	if (unitInfo.Found ~= nil and unitInfo.Found == true) then
		return false;
	end
	local ai = unitInfo.DefaultUnitAI;
	if (ai == "UNITAI_WORKER" or ai == "UNITAI_SETTLE") then
		return false;
	end
	local workRate = unitInfo.WorkRate or 0;
	local combat = unitInfo.Combat or 0;
	local rangedCombat = unitInfo.RangedCombat or 0;
	if (workRate > 0 and combat <= 0 and rangedCombat <= 0) then
		return false;
	end
	local milProd = unitInfo.MilitaryProduction;
	if (milProd == true) then
		return true;
	end
	if (combat > 0 or rangedCombat > 0) then
		return true;
	end
	return false;
end

local function IsExcludedFromAutoPromoPromotionList(promoInfo)
	return promoInfo ~= nil and promoInfo.Type == "PROMOTION_INSTA_HEAL";
end

local function FilterAutoPromoPromotionIDs(promoIDs, mode, targetId)
	local filtered = {};
	if (promoIDs == nil) then
		return filtered;
	end
	local pCity = M.GetAutoPromoPanelCity();
	for i = 1, #promoIDs do
		local promoInfo = GameInfo.UnitPromotions[promoIDs[i]];
		if (not IsExcludedFromAutoPromoPromotionList(promoInfo)) then
			local allowed = true;
			if (pCity ~= nil and targetId ~= nil and targetId >= 0) then
				if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT and pCity.IsSkirmAutoTrainPromotionAllowedForUnitCombat ~= nil) then
					allowed = pCity:IsSkirmAutoTrainPromotionAllowedForUnitCombat(targetId, promoIDs[i]);
				elseif (mode == M.AUTO_PROMO_MODE_UNIT and pCity.IsSkirmAutoTrainPromotionAllowed ~= nil) then
					allowed = pCity:IsSkirmAutoTrainPromotionAllowed(targetId, promoIDs[i]);
				end
			end
			if (allowed) then
				table.insert(filtered, promoIDs[i]);
			end
		end
	end
	return filtered;
end

local function IsAutoPromoPromotionAllowed(pCity, mode, targetId, promoId)
	if (pCity == nil or targetId == nil or targetId < 0) then
		return false;
	end
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT and pCity.IsSkirmAutoTrainPromotionAllowedForUnitCombat ~= nil) then
		return pCity:IsSkirmAutoTrainPromotionAllowedForUnitCombat(targetId, promoId);
	end
	if (mode == M.AUTO_PROMO_MODE_UNIT and pCity.IsSkirmAutoTrainPromotionAllowed ~= nil) then
		return pCity:IsSkirmAutoTrainPromotionAllowed(targetId, promoId);
	end
	return false;
end

local function SafeTrainBool(fn)
	local ok, res = pcall(fn);
	return ok and res == true;
end

local function GetCityQueuedAndProductionUnitIDs(city)
	local ids = {};
	if (city == nil) then
		return ids;
	end
	local pu = city:GetProductionUnit();
	if (pu ~= nil and pu ~= -1) then
		ids[pu] = true;
	end
	local qlen = city:GetOrderQueueLength();
	if (qlen ~= nil and qlen > 0 and OrderTypes ~= nil and OrderTypes.ORDER_TRAIN ~= nil) then
		for qi = 1, qlen do
			local ot, d1 = city:GetOrderFromQueue(qi - 1);
			if (ot == OrderTypes.ORDER_TRAIN and d1 ~= nil and d1 ~= -1) then
				ids[d1] = true;
			end
		end
	end
	return ids;
end

function M.AutoPromoRefreshScrollPanel(scrollControl, stackControl)
	stackControl:CalculateSize();
	scrollControl:CalculateInternalSize();
	if (scrollControl.ReprocessAnchoring ~= nil) then
		scrollControl:ReprocessAnchoring();
	end
end

function M.RefreshAutoPromoSelectedList()
	local ctrl = Controls();
	if (ctrl == nil or M.g_AutoPromoSelectedRowIM == nil) then
		return;
	end
	M.g_AutoPromoSelectedRowIM:ResetInstances();
	local rowTable = nil;
	for i = 1, #M.g_AutoPromoCurrentSelection do
		local idxInRow = ((i - 1) % 2) + 1;
		if (idxInRow == 1) then
			rowTable = M.g_AutoPromoSelectedRowIM:GetInstance();
			rowTable.AutoPromoSelectedCell1:SetHide(true);
			rowTable.AutoPromoSelectedCell2:SetHide(true);
		end
		local promoID = M.g_AutoPromoCurrentSelection[i];
		local promoInfo = GameInfo.UnitPromotions[promoID];
		if (promoInfo ~= nil and rowTable ~= nil) then
			local cell = rowTable["AutoPromoSelectedCell" .. idxInRow];
			local label = rowTable["AutoPromoSelectedLabel" .. idxInRow];
			label:SetText(i .. ". " .. Locale.ConvertTextKey(promoInfo.Description));
			cell:SetHide(false);
		end
	end
	M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoSelectedScroll, ctrl.AutoPromoSelectedStack);
end

local function AddPromotionToCurrentSelection(promoID)
	if (promoID == nil) then
		return;
	end
	promoID = tonumber(promoID);
	local promoInfo = GameInfo.UnitPromotions[promoID];
	if (IsExcludedFromAutoPromoPromotionList(promoInfo)) then
		return;
	end
	for i = 1, #M.g_AutoPromoCurrentSelection do
		if (M.g_AutoPromoCurrentSelection[i] == promoID) then
			return;
		end
	end
	table.insert(M.g_AutoPromoCurrentSelection, promoID);
	M.RefreshAutoPromoSelectedList();
end

local function RefreshAutoPromoPromotionsList()
	local ctrl = Controls();
	if (ctrl == nil or M.g_AutoPromoPromotionIM == nil) then
		return;
	end
	M.g_AutoPromoPromotionIM:ResetInstances();
	if (not IsAutoPromoSelectionActive()) then
		ctrl.AutoPromoPromotionHeader:SetText("Eligible Promotions");
		local hint = M.g_AutoPromoPromotionIM:GetInstance();
		if (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
			hint.AutoPromoPromotionLabel:SetText(Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_PICK_UNIT_COMBAT"));
		else
			hint.AutoPromoPromotionLabel:SetText(Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_PICK_UNIT"));
		end
		hint.AutoPromoPromotionButton:SetDisabled(true);
		M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoPromotionScroll, ctrl.AutoPromoPromotionStack);
		return;
	end

	local targetName = "";
	if (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		local combatInfo = GetUnitCombatInfoById(M.g_AutoPromoSelectedUnitCombat);
		if (combatInfo ~= nil) then
			targetName = Locale.ConvertTextKey(combatInfo.Description);
		end
	else
		local selectedUnit = GameInfo.Units[M.g_AutoPromoSelectedUnitType];
		if (selectedUnit ~= nil) then
			targetName = Locale.ConvertTextKey(selectedUnit.Description);
		end
	end
	if (targetName ~= "") then
		ctrl.AutoPromoPromotionHeader:SetText("Eligible Promotions - " .. targetName);
	end

	local pCity = M.GetAutoPromoPanelCity();
	local targetId = (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) and M.g_AutoPromoSelectedUnitCombat or M.g_AutoPromoSelectedUnitType;
	for promoInfo in GameInfo.UnitPromotions() do
		if (not IsExcludedFromAutoPromoPromotionList(promoInfo)
			and IsAutoPromoPromotionAllowed(pCity, M.g_AutoPromoListMode, targetId, promoInfo.ID)) then
			local controlTable = M.g_AutoPromoPromotionIM:GetInstance();
			local promoId = promoInfo.ID;
			controlTable.AutoPromoPromotionButton:SetDisabled(false);
			controlTable.AutoPromoPromotionLabel:SetText(Locale.ConvertTextKey(promoInfo.Description));
			controlTable.AutoPromoPromotionButton:ClearCallback(Mouse.eLClick);
			controlTable.AutoPromoPromotionButton:RegisterCallback(Mouse.eLClick, function()
				AddPromotionToCurrentSelection(promoId);
			end);
		end
	end
	M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoPromotionScroll, ctrl.AutoPromoPromotionStack);
end
M.RefreshAutoPromoPromotionsList = RefreshAutoPromoPromotionsList;

local function SetAutoPromoUnitSelection(unitType)
	M.g_AutoPromoListMode = M.AUTO_PROMO_MODE_UNIT;
	M.g_AutoPromoSelectedUnitType = unitType;
	M.g_AutoPromoSelectedUnitCombat = -1;

	local pCity = M.GetAutoPromoPanelCity();
	local cityStore = pCity and GetCityAutoPromoStore(pCity:GetID()) or nil;
	local existingList = cityStore and cityStore.byUnit[unitType] or nil;
	M.g_AutoPromoCurrentSelection = existingList and FilterAutoPromoPromotionIDs(ClonePromotionList(existingList), M.AUTO_PROMO_MODE_UNIT, unitType) or {};

	RefreshAutoPromoPromotionsList();
	M.RefreshAutoPromoSelectedList();
	M.RefreshAutoPromoTabButtons();
end

local function SetAutoPromoUnitCombatSelection(unitCombatType)
	M.g_AutoPromoListMode = M.AUTO_PROMO_MODE_UNIT_COMBAT;
	M.g_AutoPromoSelectedUnitCombat = unitCombatType;
	M.g_AutoPromoSelectedUnitType = -1;

	local pCity = M.GetAutoPromoPanelCity();
	local cityStore = pCity and GetCityAutoPromoStore(pCity:GetID()) or nil;
	local existingList = cityStore and cityStore.byUnitCombat[unitCombatType] or nil;
	M.g_AutoPromoCurrentSelection = existingList and FilterAutoPromoPromotionIDs(ClonePromotionList(existingList), M.AUTO_PROMO_MODE_UNIT_COMBAT, unitCombatType) or {};

	RefreshAutoPromoPromotionsList();
	M.RefreshAutoPromoSelectedList();
	M.RefreshAutoPromoTabButtons();
end

local function RefreshAutoPromoTabButtons()
	local ctrl = Controls();
	if (ctrl == nil) then
		return;
	end
	if (ctrl.AutoPromoUnitListHeader ~= nil) then
		if (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
			ctrl.AutoPromoUnitListHeader:SetText(Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_TAB_COMBAT"));
		else
			ctrl.AutoPromoUnitListHeader:SetText(Locale.Lookup("TXT_KEY_SKIRM_AUTO_PROMO_TAB_UNITS"));
		end
	end
end
M.RefreshAutoPromoTabButtons = RefreshAutoPromoTabButtons;

local function SetAutoPromoListMode(mode)
	if (mode ~= M.AUTO_PROMO_MODE_UNIT and mode ~= M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		return;
	end
	M.g_AutoPromoListMode = mode;
	ClearAutoPromoSelection();
	M.RefreshAutoPromoUnitList();
end
M.SetAutoPromoListMode = SetAutoPromoListMode;

local function RefreshAutoPromoUnitList()
	local ctrl = Controls();
	if (ctrl == nil or M.g_AutoPromoUnitIM == nil) then
		return;
	end
	M.g_AutoPromoUnitIM:ResetInstances();
	ClearAutoPromoSelection();
	M.RefreshAutoPromoSelectedList();
	RefreshAutoPromoPromotionsList();
	M.RefreshAutoPromoTabButtons();

	local pCity = M.GetAutoPromoPanelCity();
	if (pCity == nil) then
		local controlTable = M.g_AutoPromoUnitIM:GetInstance();
		controlTable.AutoPromoUnitLabel:SetText("Could not resolve city for this list (re-open from city screen).");
		controlTable.AutoPromoUnitButton:SetDisabled(true);
		M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoUnitScroll, ctrl.AutoPromoUnitStack);
		return;
	end

	local function CanCityTrainForAutoPromo(city, unitInfo)
		if (city == nil or unitInfo == nil or unitInfo.ID == nil or unitInfo.ID < 0) then
			return false;
		end
		if (not IsTrainableMilitaryUnitForLeveller(unitInfo)) then
			return false;
		end
		if (IsExcludedFromAutoPromoUnitList(unitInfo, city)) then
			return false;
		end
		local uid = unitInfo.ID;
		local activePlayer = Players[Game.GetActivePlayer()];
		local playerCanTrain = false;
		if (activePlayer ~= nil and activePlayer.CanTrain ~= nil) then
			playerCanTrain = SafeTrainBool(function() return activePlayer:CanTrain(uid, true, true, true, false) end);
		end
		return playerCanTrain
			or SafeTrainBool(function() return city:CanTrain(uid) end)
			or SafeTrainBool(function() return city:CanTrain(uid, false, true, false, false) end)
			or SafeTrainBool(function() return city:CanTrain(uid, false, false, false, false) end)
			or SafeTrainBool(function() return city:CanTrain(uid, false, true, true, true) end)
			or SafeTrainBool(function() return city:CanTrain(uid, false, false, true, true) end);
	end

	local trainInterestIDs = GetCityQueuedAndProductionUnitIDs(pCity);

	local iTrainableCount = 0;
	local scanErr = nil;
	if (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT and (GameInfo.UnitCombatInfos ~= nil or GameInfo.UnitCombatClasses ~= nil)) then
		local seenCombat = {};
		for unit in GameInfo.Units() do
			local rowOk, rowErr = pcall(function()
				if (IsExcludedFromAutoPromoUnitList(unit, pCity)) then
					return;
				end
				local unitCombatId = GetUnitCombatTypeId(unit);
				if (unitCombatId < 0 or seenCombat[unitCombatId]) then
					return;
				end
				local include = (trainInterestIDs[unit.ID] and IsTrainableMilitaryUnitForLeveller(unit))
					or CanCityTrainForAutoPromo(pCity, unit);
				if (not include) then
					return;
				end
				seenCombat[unitCombatId] = true;
				local combatInfo = GetUnitCombatInfoById(unitCombatId);
				if (combatInfo == nil) then
					return;
				end
				iTrainableCount = iTrainableCount + 1;
				local controlTable = M.g_AutoPromoUnitIM:GetInstance();
				controlTable.AutoPromoUnitLabel:SetText(Locale.ConvertTextKey(combatInfo.Description));
				local combatId = unitCombatId;
				controlTable.AutoPromoUnitButton:SetDisabled(false);
				controlTable.AutoPromoUnitButton:ClearCallback(Mouse.eLClick);
				controlTable.AutoPromoUnitButton:RegisterCallback(Mouse.eLClick, function()
					SetAutoPromoUnitCombatSelection(combatId);
				end);
				controlTable.AutoPromoUnitButton:SetToolTipString("Configure promotion path for all trainable units in this combat class.");
			end);
			if (not rowOk) then
				scanErr = tostring(rowErr);
			end
		end
	else
		for unit in GameInfo.Units() do
			local rowOk, rowErr = pcall(function()
				if (IsExcludedFromAutoPromoUnitList(unit, pCity)) then
					return;
				end
				local include = (trainInterestIDs[unit.ID] and IsTrainableMilitaryUnitForLeveller(unit))
					or CanCityTrainForAutoPromo(pCity, unit);
				if (include) then
					iTrainableCount = iTrainableCount + 1;
					local controlTable = M.g_AutoPromoUnitIM:GetInstance();
					controlTable.AutoPromoUnitLabel:SetText(Locale.ConvertTextKey(unit.Description));
					local unitId = unit.ID;
					controlTable.AutoPromoUnitButton:SetDisabled(false);
					controlTable.AutoPromoUnitButton:ClearCallback(Mouse.eLClick);
					controlTable.AutoPromoUnitButton:RegisterCallback(Mouse.eLClick, function()
						SetAutoPromoUnitSelection(unitId);
					end);
					if (trainInterestIDs[unit.ID]) then
						controlTable.AutoPromoUnitButton:SetToolTipString("Queued or current production — configure promotion path.");
					end
				end
			end);
			if (not rowOk) then
				scanErr = tostring(rowErr);
			end
		end
	end
	if (iTrainableCount == 0) then
		local controlTable = M.g_AutoPromoUnitIM:GetInstance();
		if (scanErr ~= nil) then
			controlTable.AutoPromoUnitLabel:SetText("Unit list error (check DLL CanTrain): " .. scanErr);
		elseif (M.g_AutoPromoListMode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
			controlTable.AutoPromoUnitLabel:SetText("No trainable combat classes for current city state.");
		else
			controlTable.AutoPromoUnitLabel:SetText("No trainable units for current city state.");
		end
		controlTable.AutoPromoUnitButton:SetDisabled(true);
	end
	M.AutoPromoRefreshScrollPanel(ctrl.AutoPromoUnitScroll, ctrl.AutoPromoUnitStack);
	RefreshAutoPromoSavedWishlistsList();
end
M.RefreshAutoPromoUnitList = RefreshAutoPromoUnitList;

function M.ComputeSummaryText()
	local pCity = UI.GetHeadSelectedCity();
	if (pCity == nil) then
		return "";
	end
	local cityStore = GetCityAutoPromoStore(pCity:GetID());
	local nSaved = 0;
	local firstSummary = "";
	for unitType, promoIDs in pairs(cityStore.byUnit) do
		if (promoIDs ~= nil and #promoIDs > 0) then
			nSaved = nSaved + 1;
			if (firstSummary == "") then
				firstSummary = FormatAutoPromoWishlistSummary(M.AUTO_PROMO_MODE_UNIT, unitType, promoIDs);
			end
		end
	end
	for unitCombat, promoIDs in pairs(cityStore.byUnitCombat) do
		if (promoIDs ~= nil and #promoIDs > 0) then
			nSaved = nSaved + 1;
			if (firstSummary == "") then
				firstSummary = FormatAutoPromoWishlistSummary(M.AUTO_PROMO_MODE_UNIT_COMBAT, unitCombat, promoIDs);
			end
		end
	end
	if (nSaved == 0) then
		return "";
	end
	if (nSaved == 1) then
		return "Auto-promo: " .. firstSummary;
	end
	return "Auto-promo: " .. tostring(nSaved) .. " saved wishlists";
end

function M.RefreshSummaryLabels()
	local text = M.ComputeSummaryText();
	if (M.g_nativeSummaryLabel ~= nil) then
		M.g_nativeSummaryLabel:SetText(text);
	end
	if (M.g_overlaySummaryLabel ~= nil) then
		M.g_overlaySummaryLabel:SetText(text);
	end
end

function M.IsPanelOpen()
	local ctrl = Controls();
	return ctrl ~= nil and ctrl.AutoPromotionPanelBlocker ~= nil and not ctrl.AutoPromotionPanelBlocker:IsHidden();
end

function M.ClosePanel()
	local ctrl = Controls();
	if (ctrl ~= nil and ctrl.AutoPromotionPanelBlocker ~= nil) then
		ctrl.AutoPromotionPanelBlocker:SetHide(true);
	end
	ClearAutoPromoPanelCityContext();
end

local function OnAutoPromoPanelClose()
	M.ClosePanel();
end

local function OnAutoPromoPanelBack()
	ClearAutoPromoSelection();
	RefreshAutoPromoPromotionsList();
	M.RefreshAutoPromoSelectedList();
end

local function OnAutoPromoPanelClearSelection()
	M.g_AutoPromoCurrentSelection = {};
	M.RefreshAutoPromoSelectedList();
end

local function OnAutoPromoPanelConfirm()
	local pCity = M.GetAutoPromoPanelCity();
	if (pCity == nil or not IsAutoPromoSelectionActive() or not M.g_AutoPromoTaskAvailable) then
		return;
	end
	local mode = M.g_AutoPromoListMode;
	local targetId = (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) and M.g_AutoPromoSelectedUnitCombat or M.g_AutoPromoSelectedUnitType;
	CommitAutoPromoWishlistToCity(pCity, mode, targetId, M.g_AutoPromoCurrentSelection);

	local cityStore = GetCityAutoPromoStore(pCity:GetID());
	if (mode == M.AUTO_PROMO_MODE_UNIT_COMBAT) then
		cityStore.byUnitCombat[targetId] = ClonePromotionList(M.g_AutoPromoCurrentSelection);
	else
		cityStore.byUnit[targetId] = ClonePromotionList(M.g_AutoPromoCurrentSelection);
	end
	RefreshAutoPromoSavedWishlistsList();
	M.RefreshSummaryLabels();
end

function M.OpenPanel(pCity)
	if (pCity == nil) then
		pCity = UI.GetHeadSelectedCity();
	end
	if (not M.g_AutoPromoTaskAvailable or not M.IsAutoPromoEditableCity(pCity)) then
		return;
	end
	local ctrl = Controls();
	if (ctrl == nil or ctrl.AutoPromotionPanelBlocker == nil) then
		return;
	end
	M.g_AutoPromoPanelPlayerID = pCity:GetOwner();
	M.g_AutoPromoPanelCityID = pCity:GetID();
	M.g_AutoPromoPanelPlotX = pCity:GetX();
	M.g_AutoPromoPanelPlotY = pCity:GetY();
	ctrl.AutoPromotionPanelBlocker:SetHide(false);
	RefreshAutoPromoUnitList();
end

function M.HasNativeCityView()
	return M.g_nativeRegistered;
end

function M.RegisterNativeCityView(buttonCtrl, summaryCtrl)
	M.g_nativeRegistered = true;
	M.g_nativeButton = buttonCtrl;
	M.g_nativeSummaryLabel = summaryCtrl;
	if (LuaEvents.SkirmAutoPromo_NativeCityViewReady ~= nil) then
		LuaEvents.SkirmAutoPromo_NativeCityViewReady();
	end
end

function M.UpdateNativeButton(buttonCtrl, summaryCtrl)
	if (buttonCtrl ~= nil) then
		M.g_nativeButton = buttonCtrl;
	end
	if (summaryCtrl ~= nil) then
		M.g_nativeSummaryLabel = summaryCtrl;
	end
	local btn = M.g_nativeButton;
	local lbl = M.g_nativeSummaryLabel;
	if (btn == nil) then
		return;
	end
	if (not M.g_AutoPromoTaskAvailable) then
		btn:SetHide(false);
		if (lbl ~= nil) then
			lbl:SetHide(false);
			lbl:SetText("");
		end
		btn:SetDisabled(true);
		btn:SetToolTipString("Auto-promotions unavailable: missing TASK_SKIRM_* TaskTypes in this context.");
		return;
	end
	local pCity = UI.GetHeadSelectedCity();
	local canUseAutoPromo = M.IsAutoPromoEditableCity(pCity);
	btn:SetHide(false);
	if (lbl ~= nil) then
		lbl:SetHide(false);
	end
	btn:SetDisabled(not canUseAutoPromo);
	btn:SetToolTipString("Configure city auto-promotion wishlists for unit types and combat classes.");
	if (canUseAutoPromo) then
		M.RefreshSummaryLabels();
	elseif (lbl ~= nil) then
		lbl:SetText("");
	end
end

function M.UpdateOverlayButton()
	local btn = M.g_overlayButton;
	local lbl = M.g_overlaySummaryLabel;
	if (btn == nil) then
		return;
	end
	if (not UI.IsCityScreenUp() or M.HasNativeCityView()) then
		btn:SetHide(true);
		if (lbl ~= nil) then
			lbl:SetHide(true);
		end
		return;
	end
	if (not M.g_AutoPromoTaskAvailable) then
		btn:SetHide(false);
		if (lbl ~= nil) then
			lbl:SetHide(false);
			lbl:SetText("");
		end
		btn:SetDisabled(true);
		btn:SetToolTipString("Auto-promotions unavailable: missing TASK_SKIRM_* TaskTypes in this context.");
		return;
	end
	local pCity = UI.GetHeadSelectedCity();
	local canUseAutoPromo = M.IsAutoPromoEditableCity(pCity);
	btn:SetHide(false);
	if (lbl ~= nil) then
		lbl:SetHide(false);
	end
	btn:SetDisabled(not canUseAutoPromo);
	btn:SetToolTipString("Configure city auto-promotion wishlists for unit types and combat classes.");
	if (canUseAutoPromo) then
		M.RefreshSummaryLabels();
	elseif (lbl ~= nil) then
		lbl:SetText("");
	end
end

function M.SetOverlayRootVisible(bVisible)
	if (M.g_overlayRoot ~= nil) then
		M.g_overlayRoot:SetHide(not bVisible);
	end
end

function M.SyncOverlayForCityScreen()
	if (not UI.IsCityScreenUp() or M.HasNativeCityView()) then
		M.SetOverlayRootVisible(false);
		M.UpdateOverlayButton();
		return;
	end
	M.SetOverlayRootVisible(true);
	M.UpdateOverlayButton();
end

function M.InitPopup(ctrl, overlayRoot)
	if (M.g_popupInited) then
		return;
	end
	M.g_popupInited = true;
	M.g_ctrl = ctrl;
	M.g_overlayRoot = overlayRoot;
	M.g_overlayButton = ctrl.OverlayAutoPromotionButton;
	M.g_overlaySummaryLabel = ctrl.OverlayAutoPromotionSummaryLabel;

	include("InstanceManager");
	M.g_AutoPromoUnitIM = InstanceManager:new("AutoPromoUnitInstance", "AutoPromoUnitButton", ctrl.AutoPromoUnitStack);
	M.g_AutoPromoPromotionIM = InstanceManager:new("AutoPromoPromotionInstance", "AutoPromoPromotionButton", ctrl.AutoPromoPromotionStack);
	M.g_AutoPromoSelectedRowIM = InstanceManager:new("AutoPromoSelectedRowInstance", "AutoPromoSelectedRowStack", ctrl.AutoPromoSelectedStack);
	M.g_AutoPromoSavedWishlistIM = InstanceManager:new("AutoPromoSavedWishlistInstance", "AutoPromoSavedWishlistRow", ctrl.AutoPromoSavedWishlistStack);

	ctrl.AutoPromoCloseButton:RegisterCallback(Mouse.eLClick, OnAutoPromoPanelClose);
	ctrl.AutoPromoBackButton:RegisterCallback(Mouse.eLClick, OnAutoPromoPanelBack);
	ctrl.AutoPromoConfirmButton:RegisterCallback(Mouse.eLClick, OnAutoPromoPanelConfirm);
	ctrl.AutoPromoClearSelectionButton:RegisterCallback(Mouse.eLClick, OnAutoPromoPanelClearSelection);
	if (ctrl.AutoPromoUnitTypeTabButton ~= nil) then
		ctrl.AutoPromoUnitTypeTabButton:RegisterCallback(Mouse.eLClick, function()
			SetAutoPromoListMode(M.AUTO_PROMO_MODE_UNIT);
		end);
	end
	if (ctrl.AutoPromoUnitCombatTabButton ~= nil) then
		ctrl.AutoPromoUnitCombatTabButton:RegisterCallback(Mouse.eLClick, function()
			SetAutoPromoListMode(M.AUTO_PROMO_MODE_UNIT_COMBAT);
		end);
	end
	ctrl.OverlayAutoPromotionButton:RegisterCallback(Mouse.eLClick, function()
		M.OpenPanel(UI.GetHeadSelectedCity());
	end);

	if (ctrl.AutoPromotionPanelBlocker ~= nil) then
		ctrl.AutoPromotionPanelBlocker:SetHide(true);
	end
	M.SetOverlayRootVisible(false);
end

function M.OnCityScreenClosed()
	M.ClosePanel();
	M.SetOverlayRootVisible(false);
end

function M.ClearSummaryOnNative()
	if (M.g_nativeSummaryLabel ~= nil) then
		M.g_nativeSummaryLabel:SetText("");
	end
end
