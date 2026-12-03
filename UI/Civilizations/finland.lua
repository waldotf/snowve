include("snowveutilities.lua")

local FINLAND_CIV = GameInfoTypes["CIVILIZATION_FINNS"]
local FINLAND_ALLIED_NEIGHBOUR = GameInfoTypes["BUILDING_FINLAND_ALLIED_NEIGHBOUR"]
local FINLAND_DIRECTIONS = {
  DirectionTypes.DIRECTION_NORTHEAST,
  DirectionTypes.DIRECTION_NORTHWEST,
  DirectionTypes.DIRECTION_EAST,
  DirectionTypes.DIRECTION_SOUTHEAST,
  DirectionTypes.DIRECTION_SOUTHWEST,
  DirectionTypes.DIRECTION_WEST,
}

local function CountNeighboringAlliesForCity(player, city)
  local playerID = player:GetID()
  local neighboringAllies = {}

  for cityPlotIndex = 0, city:GetNumCityPlots() - 1 do
    local cityPlot = city:GetCityIndexPlot(cityPlotIndex)
    if cityPlot and cityPlot:GetOwner() == playerID then
      for _, direction in ipairs(FINLAND_DIRECTIONS) do
        local adjacentPlot = Map.PlotDirection(cityPlot:GetX(), cityPlot:GetY(), direction)
        if adjacentPlot then
          local adjacentOwnerID = adjacentPlot:GetOwner()
          if adjacentOwnerID ~= -1 and adjacentOwnerID ~= playerID and adjacentOwnerID < GameDefines.MAX_MAJOR_CIVS then
            local adjacentOwner = Players[adjacentOwnerID]
            if adjacentOwner and adjacentOwner:IsAlive() then
              if player:GetTeam() == adjacentOwner:GetTeam() or player:IsDoF(adjacentOwnerID) then
                neighboringAllies[adjacentOwnerID] = true
              end
            end
          end
        end
      end
    end
  end

  local totalAllies = 0
  for _ in pairs(neighboringAllies) do
    totalAllies = totalAllies + 1
  end

  return totalAllies
end

local function UpdateFinlandCityBonus(playerID, cityID)
  local player = Players[playerID]
  if not player or not player:IsAlive() or not SnowvePlayerHasTraitOf(player, FINLAND_CIV) then
    return
  end

  if not FINLAND_ALLIED_NEIGHBOUR then
    return
  end

  local city = player:GetCityByID(cityID)
  if not city then
    return
  end

  local neighboringAllies = CountNeighboringAlliesForCity(player, city)

  city:SetNumRealBuilding(FINLAND_ALLIED_NEIGHBOUR, neighboringAllies)
end

local function CheckAllFinlandCities(playerID)
  local player = Players[playerID]
  if not player or not player:IsAlive() or not SnowvePlayerHasTraitOf(player, FINLAND_CIV) then
    return
  end

  for city in player:Cities() do
    UpdateFinlandCityBonus(playerID, city:GetID())
  end
end

local function OnFinlandCityFounded(playerID, cityX, cityY)
  local player = Players[playerID]
  if not player or not player:IsAlive() or not SnowvePlayerHasTraitOf(player, FINLAND_CIV) then
    return
  end

  local cityPlot = Map.GetPlot(cityX, cityY)
  if cityPlot then
    local city = cityPlot:GetPlotCity()
    if city then
      UpdateFinlandCityBonus(playerID, city:GetID())
    end
  end
end

local function OnFinlandCityBoughtPlot(playerId, cityId)
  local player = Players[playerId]
  if not player or not player:IsAlive() or not SnowvePlayerHasTraitOf(player, FINLAND_CIV) then
    return
  end

  UpdateFinlandCityBonus(playerId, cityId)
end

-- No recount on SequenceGameInitComplete: it runs only on the machine that loads (a rejoin or
-- resync), so it changed the building count there alone. The count is saved with the city and
-- PlayerDoTurn keeps it current.

local bIsActive = SnowveIsTraitActive(FINLAND_CIV)
if bIsActive then
  print("Finland Lua Loaded")

  GameEvents.PlayerDoTurn.Add(CheckAllFinlandCities)
  GameEvents.PlayerCityFounded.Add(OnFinlandCityFounded)
  GameEvents.CityBoughtPlot.Add(OnFinlandCityBoughtPlot)
end
