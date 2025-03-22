local GREECE_CIVILIZATION = GameInfoTypes["CIVILIZATION_GREECE"]
local GARRISION_BUILDING = GameInfoTypes["BUILDING_GREECE_GARRISON_BONUS"]

function CheckRequirementsForGarrision(playerID)
  -- Verify the player is on Greece and the Team has Bronze Working
  local player = Players[playerID]
  if player:GetCivilizationType() == GREECE_CIVILIZATION then
    local team = Teams[player:GetTeam()]
    if team:IsHasTech(GameInfoTypes["TECH_BRONZE_WORKING"]) then
      return true
    end
  end
  return false
end 

-- Function to add a building if the city has a garrison and the player is Greece
function CheckAddBuildingIfGarrisoned(playerID, cityId)
    local player = Players[playerID]
    print("CheckAddBuildingIfGarrisoned")
    -- Check if the player is Greece
    if CheckRequirementsForGarrision(playerID) then
      local city = player:GetCityByID(cityId)
      if city:GetGarrisonedUnit() then
        print('city is garrisioned')
        city:SetNumRealBuilding(GARRISION_BUILDING, 1)
      else
        city:SetNumRealBuilding(GARRISION_BUILDING, 0)  
      end
    end
end

function CheckGarrisionInAllCities()
  for playerID, player in pairs(Players) do
    if CheckRequirementsForGarrision(playerID) then
      for city in player:Cities() do
        CheckAddBuildingIfGarrisoned(playerID, city:GetID())
      end
    end
  end
end

function OnCityFound(playerID, iX, iY)
  local pPlayer = Players[playerID]
  if CheckRequirementsForGarrision(playerID) then
    local pPlot = Map.GetPlot(iX, iY)
    local pCity = pPlot:GetPlotCity()
    print('checking greece city')
    CheckAddBuildingIfGarrisoned(playerID, pCity:GetID())
  end
end

GameEvents.CityTrained.Add(CheckAddBuildingIfGarrisoned)
GameEvents.PlayerCityFounded.Add(OnCityFound)

GameEvents.PlayerDoTurn.Add(CheckGarrisionInAllCities)
GameEvents.TeamTechResearched.Add(CheckGarrisionInAllCities)
