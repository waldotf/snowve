-- Brunei: Abode of Peace
-- Purchasing a building or unit with Gold begins a We Love the King Day in that city.

include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_BRUNE"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

-- Turns of We Love the King Day granted per Gold purchase. Tunable.
-- For reference, a luxury-demand King Day runs CITY_RESOURCE_WLTKD_TURNS (20)
-- scaled by game speed, so 10 on Online / 13 on Quick / 20 on Standard.
local iBruneiWLTKDTurns = 5

function BruneiGoldPurchaseWLTKD(playerID, cityID, iItemID, bGold, bFaithOrCulture)
    if not bGold then
        return
    end
    local player = Players[playerID]
    if player == nil or player:GetCivilizationType() ~= iCiv then
        return
    end
    local city = player:GetCityByID(cityID)
    if city then
        -- Set, not Change, so repeat purchases refresh the timer instead of stacking.
        city:SetWeLoveTheKingDayCounter(iBruneiWLTKDTurns)
    end
end

-- Discovering Sailing grows the capital by 1 Population, always after the capital's own growth
-- for the turn. A player's turn processing (CvPlayer::doTurn) grows its cities first and applies
-- research after, and setTurnActive marks the turn active before it runs doTurn. So if Brunei's turn
-- is already active, its cities have grown this turn and the pop is added at once. Otherwise
-- (a teammate processed earlier in the same pass completed Sailing for the team) the capital gets
-- BUILDING_BRUNE, an effectless dummy saved with the game, as a pending flag, and the pop is added in
-- Brunei's PlayerDoTurn, which fires at the end of its doTurn, after its cities have grown.
-- Adding the pop first would raise the growth threshold before doGrowth checks it and usually
-- cost the capital its own growth that turn.
local iSailing = GameInfoTypes["TECH_SAILING"]
local iPendingMarker = GameInfoTypes["BUILDING_BRUNE"]

function BruneiSailingCapitalGrowth(teamID, techID, iChange)
    if techID ~= iSailing or iChange <= 0 then
        return
    end
    for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
        local player = Players[playerID]
        if player:IsAlive() and player:GetTeam() == teamID and player:GetCivilizationType() == iCiv then
            local capital = player:GetCapitalCity()
            if capital then
                if player:IsTurnActive() then
                    capital:ChangePopulation(1, true)
                else
                    capital:SetNumRealBuilding(iPendingMarker, 1)
                end
            end
        end
    end
end

function BruneiPendingSailingGrowth(playerID)
    local player = Players[playerID]
    if player == nil or player:GetCivilizationType() ~= iCiv then
        return
    end
    local capital = player:GetCapitalCity()
    if capital and capital:IsHasBuilding(iPendingMarker) then
        capital:SetNumRealBuilding(iPendingMarker, 0)
        capital:ChangePopulation(1, true)
    end
end

if bIsActive then
    GameEvents.TeamTechResearched.Add(BruneiSailingCapitalGrowth)
    GameEvents.PlayerDoTurn.Add(BruneiPendingSailingGrowth)
    GameEvents.CityConstructed.Add(BruneiGoldPurchaseWLTKD)
    GameEvents.CityTrained.Add(BruneiGoldPurchaseWLTKD)
end
