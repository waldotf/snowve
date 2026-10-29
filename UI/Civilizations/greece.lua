local GREECE_CIVILIZATION = GameInfoTypes["CIVILIZATION_GREECE"]
local GARRISION_BUILDING = GameInfoTypes["BUILDING_GREECE_GARRISON_BONUS"]
local HOPLITE = GameInfoTypes["UNIT_GREEK_HOPLITE"]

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

-- Function to add a building if the city is garrisoned by a Hoplite and the player is Greece.
-- Only a Hoplite counts, so a Hoplite upgraded to a Pikeman stops paying for its city.
function CheckAddBuildingIfGarrisoned(playerID, cityId)
    local player = Players[playerID]
    -- Check if the player is Greece
    if CheckRequirementsForGarrision(playerID) then
      local city = player:GetCityByID(cityId)
      if city then
        local garrison = city:GetGarrisonedUnit()
        local count = 0
        if garrison and garrison:GetUnitType() == HOPLITE then
          count = 1
        end
        if city:GetNumRealBuilding(GARRISION_BUILDING) ~= count then
          city:SetNumRealBuilding(GARRISION_BUILDING, count)
        end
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
    CheckAddBuildingIfGarrisoned(playerID, pCity:GetID())
  end
end

GameEvents.CityTrained.Add(CheckAddBuildingIfGarrisoned)
GameEvents.PlayerCityFounded.Add(OnCityFound)

GameEvents.PlayerDoTurn.Add(CheckGarrisionInAllCities)
GameEvents.TeamTechResearched.Add(CheckGarrisionInAllCities)
