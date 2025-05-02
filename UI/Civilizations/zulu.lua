include("snowveutilities.lua")

local zuluCivID = GameInfoTypes["CIVILIZATION_ZULU"]
local wheelTechID = GameInfoTypes["TECH_THE_WHEEL"]
local buildingID = GameInfoTypes["BUILDING_ZULU_CITY_CONNECTION"]

function AddBuildingToZuluCity(playerID, cityID)
  local player = Players[playerID]
  
  if player:GetCivilizationType() == zuluCivID then
    local team = Teams[player:GetTeam()]
    
    if team:IsHasTech(wheelTechID) then
      local city = player:GetCityByID(cityID)
      if city:IsCapitalConnectedToCity() then
        city:SetNumRealBuilding(buildingID, 1)
      else
        city:SetNumRealBuilding(buildingID, 0)
      end
    end
  end
end

function CheckAllCitiesForConnection(playerId)
  local player = Players[playerID]
  
  if player:GetCivilizationType() == zuluCivID then
    for city in player:Cities() do
      AddBuildingToZuluCity(playerId, city:GetID())
    end
  end
end

function onTechResearched(iTeam, techID)
  local player = Players[playerID]
  
  if techID == wheelTechID then
    for playerID in pairs(Players) do
      CheckAllCitiesForConnection(playerID)
    end
  end
end

local bIsActive = JFD_IsCivilisationActive(iCiv)
if bIsActive then

  GameEvents.CityConstructed.Add(AddBuildingToZuluCity)
  GameEvents.CityCaptureComplete.Add(CheckAllCitiesForConnection)
  GameEvents.CityLost.Add(CheckAllCitiesForConnection)
  GameEvents

end