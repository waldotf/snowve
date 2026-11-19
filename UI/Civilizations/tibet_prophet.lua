include("snowveutilities.lua")

-- Tibet: Eightfold Path to Nirvana, ported from the ffa branch.
--
-- On ffa, Lekmod's DLL does this with Trait_CapitalEraYieldChange and Trait_CityEraYieldChange
-- (keyed by YieldSettleUnit = UNIT_DALAILAMA, PrereqTech = TECH_DRAMA on the trait), which this DLL
-- doesn't have. Same rule here: once the team knows Drama and Poetry, the Capital and the first city
-- founded by a Dalai Lama get +N Food, Production, Gold, Science, Culture and Faith, where N is 2 in the
-- Classical Era and 1 more for each era after it (8 in the Information Era). N copies of BUILDING_TIBET
-- (+1 of each, flat, Building_YieldChanges) give it.
--
-- "The first city founded by a Dalai Lama" is Lekmod's IsCityReceivingYieldSettleUnitEraBonus with
-- LEKMOD_YIELD_SETTLE_UNIT_NON_CAP_MAX = 1: of the non-capital cities the player owns that a Dalai Lama
-- founded, the one founded earliest (then the lowest city ID). A city founded by a Dalai Lama gets
-- BUILDING_TIBET_DALAI_LAMA_CITY (no effect) as the mark. Both buildings are NeverCapture, so a city
-- taken and retaken loses the mark (Lekmod keeps it; not worth the bookkeeping).
--
-- The Dalai Lama replacing the Great Prophet is the Civilization_UnitTypeSwaps table (Override/CIV5Civilizations.xml), done in the DLL.
local iCiv = GameInfoTypes["CIVILIZATION_TIBET"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
local iYieldBuilding = GameInfoTypes["BUILDING_TIBET"]
local iMarkBuilding = GameInfoTypes["BUILDING_TIBET_DALAI_LAMA_CITY"]
local iDalaiLama = GameInfoTypes["UNIT_DALAILAMA"]
local iDrama = GameInfoTypes["TECH_DRAMA"]
local iClassical = GameInfoTypes["ERA_CLASSICAL"]
local iPalaceClass = GameInfoTypes["BUILDINGCLASS_PALACE"]

-- The era CvTeam::setHasTech is about to give the team for gaining iTech. TeamSetHasTech is raised
-- (CvTeamTechs::SetHasTech) before setHasTech changes the era, and TeamSetEra is one of the hooks
-- SNOWVE_SKIP_UNLISTENED_LUA_HOOKS compiles out, so the same two rules are applied here: the tech's own
-- era if later, otherwise the next era once every tech up to the current era is known.
local function GetEraAfterTech(team, iTech)
    local iEra = team:GetCurrentEra()
    local pTech = GameInfo.Technologies[iTech]
    if pTech == nil or not team:IsHasTech(iTech) then
        return iEra
    end
    local iTechEra = GameInfoTypes[pTech.Era]
    if iTechEra > iEra then
        return iTechEra
    end
    for row in GameInfo.Technologies() do
        if GameInfoTypes[row.Era] <= iEra and not team:IsHasTech(row.ID) then
            return iEra
        end
    end
    if GameInfo.Eras[iEra + 1] ~= nil then
        return iEra + 1
    end
    return iEra
end

-- Copies of BUILDING_TIBET the player's Capital and Dalai Lama city should have.
local function GetTibetYieldCount(player, iEra)
    if not Teams[player:GetTeam()]:IsHasTech(iDrama) then
        return 0
    end
    if iEra < iClassical then
        iEra = iClassical
    end
    return iEra - iClassical + 2
end

local function GetDalaiLamaCityID(player)
    local pBest = nil
    for pCity in player:Cities() do
        if not pCity:IsCapital() and pCity:GetNumRealBuilding(iMarkBuilding) > 0 then
            if pBest == nil
                or pCity:GetGameTurnFounded() < pBest:GetGameTurnFounded()
                or (pCity:GetGameTurnFounded() == pBest:GetGameTurnFounded() and pCity:GetID() < pBest:GetID()) then
                pBest = pCity
            end
        end
    end
    if pBest == nil then
        return -1
    end
    return pBest:GetID()
end

local function UpdateTibetYields(playerID, iEra)
    local player = Players[playerID]
    if player == nil or not player:IsAlive() or player:GetCivilizationType() ~= iCiv then
        return
    end

    local iCount = GetTibetYieldCount(player, iEra or player:GetCurrentEra())
    local iDalaiLamaCityID = GetDalaiLamaCityID(player)
    for pCity in player:Cities() do
        local iWant = 0
        if pCity:IsCapital() or pCity:GetID() == iDalaiLamaCityID then
            iWant = iCount
        end
        if pCity:GetNumRealBuilding(iYieldBuilding) ~= iWant then
            pCity:SetNumRealBuilding(iYieldBuilding, iWant)
        end
    end
end

local function UpdateTibetYieldsForTeam(teamID, iEra)
    for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
        local player = Players[playerID]
        if player ~= nil and player:IsAlive() and player:GetTeam() == teamID then
            UpdateTibetYields(playerID, iEra)
        end
    end
end

-- PlayerCityFounded runs inside CvPlayer::found, before CvUnit::found removes the founding unit, so a
-- Dalai Lama that founded the city is still on its tile (one civilian per tile).
GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
    local player = Players[playerID]
    if player == nil or player:GetCivilizationType() ~= iCiv then
        return
    end

    local pPlot = Map.GetPlot(iX, iY)
    local pCity = pPlot and pPlot:GetPlotCity()
    if pCity ~= nil then
        for i = 0, pPlot:GetNumUnits() - 1 do
            local pUnit = pPlot:GetUnit(i)
            if pUnit ~= nil and pUnit:GetOwner() == playerID and pUnit:GetUnitType() == iDalaiLama then
                pCity:SetNumRealBuilding(iMarkBuilding, 1)
                break
            end
        end
    end
    UpdateTibetYields(playerID)
end)

GameEvents.TeamSetHasTech.Add(function(teamID, iTech, bAdopted)
    UpdateTibetYieldsForTeam(teamID, GetEraAfterTech(Teams[teamID], iTech))
end)

-- A lost capital moves the Palace, and a lost Dalai Lama city passes the bonus to the next one.
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bCapital, iX, iY, iNewOwner)
    UpdateTibetYields(iOldOwner)
    UpdateTibetYields(iNewOwner)
end)

GameEvents.CityConstructed.Add(function(playerID, cityID, buildingID)
    local pBuilding = GameInfo.Buildings[buildingID]
    if pBuilding ~= nil and GameInfoTypes[pBuilding.BuildingClass] == iPalaceClass then
        UpdateTibetYields(playerID)
    end
end)

-- Anything else that moves the Capital or loses a city (razing, gifting) is caught the next turn.
GameEvents.PlayerDoTurn.Add(function(playerID)
    UpdateTibetYields(playerID)
end)
end
