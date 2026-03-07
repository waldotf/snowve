include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MC_MAORI"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local unitPromotionStaticID = GameInfoTypes["PROMOTION_MAORI_DULL"]
local unitPromotionActiveID = GameInfoTypes["PROMOTION_MAORI"]
local unitPromotionActiveCivilID = GameInfoTypes["PROMOTION_MAORI_CIVILIAN"]

function EAP_Maori_Turn(playerID)
    local player = Players[playerID]
    local Gameturn = Game.GetGameTurn()
    if (not player:IsAlive()) then return end
    if player:IsBarbarian() then return end
    if (not player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_MAORI"]) then return end
    for unit in player:Units() do
        local isPromotionValid = false
        if Gameturn >= 5 then
            isPromotionValid = true
        end
        if isPromotionValid then
            if unit:IsHasPromotion(unitPromotionActiveID) then
                unit:SetHasPromotion(unitPromotionActiveID, false)
            elseif unit:IsHasPromotion(unitPromotionActiveCivilID) then
                unit:SetHasPromotion(unitPromotionActiveCivilID, false)
            end
        end
    end
end

function MaoriDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MC_MAORI"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_MAORI"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_MAORI"], true)
            end
        end
    end
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(EAP_Maori_Turn)
    Events.SequenceGameInitComplete.Add(MaoriDummyPolicy)
end
