include("IconSupport")
include("SupportFunctions")
local g_iPendingAmount = 0
local g_iMaxConvertible = 0
local function GetActivePlayer()
    local iPlayer = Game.GetActivePlayer()
    if iPlayer == nil or iPlayer < 0 then
        return nil
    end
    return Players[iPlayer]
end
local function AmountToSliderValue(iAmount)
    if g_iMaxConvertible <= 0 then
        return 0
    end
    return iAmount / g_iMaxConvertible
end
local function SliderValueToAmount(value)
    if g_iMaxConvertible <= 0 then
        return 0
    end
    local v = tonumber(value) or 0
    if v < 0 then v = 0 end
    if v > 1 then v = 1 end
    return math.floor(v * g_iMaxConvertible + 0.5)
end
local function SyncVisibility(bShow)
    ContextPtr:SetHide(not bShow)
    if Controls.Root then
        Controls.Root:SetHide(not bShow)
    end
end
local function RefreshPreview(iAmount, bSkipSliderSync)
    local pPlayer = GetActivePlayer()
    if not pPlayer then
        return
    end
    local iMax = g_iMaxConvertible
    iAmount = math.max(0, math.min(iAmount or 0, iMax))
    g_iPendingAmount = iAmount
    if not bSkipSliderSync then
        Controls.AmountSlider:SetValue(AmountToSliderValue(iAmount))
    end
    Controls.GoldValue:SetText(tostring(iAmount))
    Controls.ScienceValue:SetText(tostring(iAmount)) -- 1:1 ratio
    local bCanConfirm = (iAmount > 0) and pPlayer:CanConvertGoldToScience(iAmount)
    Controls.ConfirmButton:SetDisabled(not bCanConfirm)
end
local function ClosePopup()
    UIManager:DequeuePopup(ContextPtr)
    SyncVisibility(false)
end
local function OpenPopup()
    local pPlayer = GetActivePlayer()
    if not pPlayer then
        return
    end
    g_iMaxConvertible = math.max(0, pPlayer:GetMaxGoldToScienceConversionAmount())
    -- Reset slider first so callback doesn't use stale state
    Controls.AmountSlider:SetValue(0)
    -- Preselect 0 (safe default)
    RefreshPreview(0, true)
    SyncVisibility(true)
    UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
end
local function OnSliderChanged(value)
    RefreshPreview(SliderValueToAmount(value), true)
end
Controls.AmountSlider:RegisterSliderCallback(OnSliderChanged)
local function OnConfirm()
    local pPlayer = GetActivePlayer()
    if not pPlayer then
        return
    end
    local iAmount = g_iPendingAmount
    if iAmount <= 0 then
        return
    end
    if pPlayer:CanConvertGoldToScience(iAmount) then
        pPlayer:DoConvertGoldToScience(iAmount)
        Events.SerialEventGameDataDirty()
        ClosePopup()
    else
        -- Gold may have changed between open and confirm
        g_iMaxConvertible = math.max(0, pPlayer:GetMaxGoldToScienceConversionAmount())
        RefreshPreview(math.min(iAmount, g_iMaxConvertible), false)
    end
end
Controls.ConfirmButton:RegisterCallback(Mouse.eLClick, OnConfirm)
Controls.CloseButton:RegisterCallback(Mouse.eLClick, ClosePopup)
function InputHandler(uiMsg, wParam)
    if uiMsg == KeyEvents.KeyDown then
        if wParam == Keys.VK_ESCAPE then
            ClosePopup()
            return true
        elseif wParam == Keys.VK_RETURN then
            OnConfirm()
            return true
        end
    end
    return false
end
ContextPtr:SetInputHandler(InputHandler)
local function ShowHideHandler(bIsHide, bInitState)
    if bInitState then
        SyncVisibility(false)
        return
    end
    if Controls.Root then
        Controls.Root:SetHide(bIsHide)
    end
end
ContextPtr:SetShowHideHandler(ShowHideHandler)
LuaEvents.SKIRM_OpenGoldScienceConvertPopup.Add(OpenPopup)
-- initial hidden state
SyncVisibility(false)