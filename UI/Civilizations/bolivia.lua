include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_LEU_BOLIVIA_BELZU"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function IsPersonExpended(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    local pCity = pPlayer:GetCapitalCity()
    if (pPlayer:IsEverAlive()) then
        if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_LEU_BOLIVIA_BELZU"] then
            local ArtUnitID = GameInfoTypes["UNIT_ARTIST"]
            local iMusician = GameInfoTypes["UNIT_LEU_COMPARSA_FOLKLORICA"]
            if (iUnit == ArtUnitID or iUnit == iMusician) then
                pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_PRODUCTION"], 1)
                pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_FOOD"], 0)
                if pPlayer:IsHuman() and pPlayer:GetCivilizationType() == iCiv and Game.GetActivePlayer() == iPlayer then
                    Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_THP_BOLIVIA_BUTTON_TITLE_RIGHT"))
                end
            end
            local iWriter = GameInfoTypes["UNIT_WRITER"]
            if (iUnit == iWriter) then
                pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_FOOD"], 1)
                pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_PRODUCTION"], 0)
                if (pPlayer:IsHuman() and pPlayer:GetCivilizationType() == iCiv and Game.GetActivePlayer() == iPlayer) then
                    Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_THP_BOLIVIA_BUTTON_TITLE_LEFT"))
                end
            end
        end
    end
end

local function JFD_BoliviaBelzu_PlayerDoTurn(playerID)
    local player = Players[playerID]
    local unitColoradoID = GameInfoTypes["UNIT_COLORADO"]
    local unitColoradoStrengthBase = GameInfo.Units[unitColoradoID].Combat
    local numHappiness = player:GetExcessHappiness()
    local numBonusCombatStrength = math.min(Game_GetRound(numHappiness / 5))
    local unitColoradoStrength = 40
    if (numBonusCombatStrength > 0) then
        unitColoradoStrength = unitColoradoStrengthBase + (numBonusCombatStrength * 2)
    end
    for unit in player:Units() do
        if unit:GetUnitType() == unitColoradoID then
            unit:SetBaseCombatStrength(unitColoradoStrength)
        end
    end
end

if bIsActive then
    GameEvents.GreatPersonExpended.Add(IsPersonExpended)
    GameEvents.PlayerDoTurn.Add(JFD_BoliviaBelzu_PlayerDoTurn)
    -- Snowve: UnitSetXY fires on every tile step of every unit in the game, so only
    -- rescan a player's units when the unit that stepped is a Colorado.
    local unitColoradoID = GameInfoTypes["UNIT_COLORADO"]
    GameEvents.UnitSetXY.Add(function(playerID, unitID)
        local player = Players[playerID]
        local unit = player and player:GetUnitByID(unitID)
        if unit and unit:GetUnitType() == unitColoradoID then
            JFD_BoliviaBelzu_PlayerDoTurn(playerID)
        end
    end)
end
