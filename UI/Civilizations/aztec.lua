include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_AZTEC"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function AztecBorderExpandOnTrain(playerID, cityID)
    local player = Players[playerID]
    local city = player:GetCityByID(cityID)
    if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_AZTEC"] and city then
        local cultureNeeded = city:GetJONSCultureThreshold() - city:GetJONSCultureStored()
        if cultureNeeded > 0 then
            city:ChangeJONSCultureStored(cultureNeeded)
        end
    end
end

if bIsActive then
    GameEvents.CityTrained.Add(AztecBorderExpandOnTrain)
end
