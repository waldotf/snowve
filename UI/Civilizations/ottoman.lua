include("snowveutilities.lua")

local ottoID = GameInfoTypes.CIVILIZATION_OTTOMAN

function OttoCityBuiltBuilding(playerID, cityID)
    local player = Players[playerID]
    if player:GetCivilizationType() == ottoID then
        local city = player:GetCityByID(cityID)
        city:ChangeFood(5)
    end
end

GameEvents.CityConstructed.Add(OttoCityBuiltBuilding)
GameEvents.UnitPromoted.Add(OttoPromotion)
