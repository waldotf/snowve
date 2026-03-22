include("snowveutilities.lua")

local zuluCivID = GameInfoTypes["CIVILIZATION_ZULU"]
local wheelTechID = GameInfoTypes["TECH_THE_WHEEL"]
local buildingID = GameInfoTypes["BUILDING_ZULU_CITY_CONNECTION"]
local oldUnitID = GameInfo.Units.UNIT_WORKER.ID
local newUnitID = GameInfo.Units.UNIT_ZULU_WORKER.ID
local iCivId = GameInfo.Civilizations["CIVILIZATION_ZULU"].ID

function AddBuildingToZuluCity(playerID, cityID)
  local player = Players[playerID]
  
  if player:GetCivilizationType() == zuluCivID then
    local team = Teams[player:GetTeam()]
    
    if team:IsHasTech(wheelTechID) then
      local city = player:GetCityByID(cityID)
      print ("Checking if city is connected to capital: " .. city:GetName())
      if player:IsCapitalConnectedToCity(city) then
        city:SetNumRealBuilding(buildingID, 1)
      else
        city:SetNumRealBuilding(buildingID, 0)
      end
    end
  end
end

function onCitySettled(playerId, cityX, cityY)
  local player = Players[playerId]
  
  local pPlot = Map.GetPlot(cityX, cityY)
  local pCity = pPlot:GetPlotCity()
  AddBuildingToZuluCity(playerId, pCity:GetID())
end  

function CheckAllCitiesForConnection(playerId)
  local player = Players[playerId]
  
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

local bIsActive = JFD_IsCivilisationActive(zuluCivID)
if bIsActive then
  print("Zulu Lua Loaded")

  GameEvents.PlayerDoTurn.Add(CheckAllCitiesForConnection)
  GameEvents.PlayerCityFounded.Add(onCitySettled)
  GameEvents.TeamSetHasTech.Add(onTechResearched)

  replaceUnitType(oldUnitID, newUnitID, zuluCivID, iCivId)
end
