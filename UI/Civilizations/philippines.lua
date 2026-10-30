include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_CB_AGUINALDOPH"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local iBuilding = GameInfoTypes["BUILDING_PHILIPPINES_TRAIT"]
local iNumCities = 2

function PhilippineExpandsBonus(playerID, iX, iY)
    local pPlayer = Players[playerID]
    if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CB_AGUINALDOPH"] and pPlayer:IsAlive() and pPlayer:CountNumBuildings(iBuilding) < iNumCities then
        local pPlot = Map.GetPlot(iX, iY)
        local pCity = pPlot:GetPlotCity()
        if not pCity:IsCapital() then
            pCity:SetNumRealBuilding(iBuilding, 1)
        end
    end
end

if bIsActive then
GameEvents.PlayerCityFounded.Add(PhilippineExpandsBonus)
end
