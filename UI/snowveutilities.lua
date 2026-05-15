--=================================================================================================================
--=================================================================================================================
						-- GLOBALS (from JFD)
--=================================================================================================================
--=================================================================================================================

local g_ConvertTextKey  		= Locale.ConvertTextKey
local g_MapGetPlot				= Map.GetPlot
local g_MathCeil				= math.ceil
local g_MathFloor				= math.floor
local g_MathMax					= math.max
local g_MathMin					= math.min

--=================================================================================================================
--=================================================================================================================
						--PRACTICAL FUNCTIONS (Eg: Calculations, random, optimizations, utils)
--=================================================================================================================
--=================================================================================================================

-- GetRandom number
function GetRandom(lower, upper)
    return Game.Rand((upper + 1) - lower, "") + lower
end

--Game_GetRound (from JFD)
function Game_GetRound(num, idp)
    local mult = 10^(idp or 0)
    return g_MathFloor(num * mult + 0.5) / mult
end
local g_GetRound = Game_GetRound


function JFD_GetNumDomesticRoutesFromThisCity(player, city) -- for both Sea and Land
    local tradeRoutes = player:GetTradeRoutes()
    local numDomesticRoutes = 0
    for tradeRouteID, tradeRoute in ipairs(tradeRoutes) do
        local domain = tradeRoute.Domain
        local originatingCity = tradeRoute.FromCity
        local targetCity = tradeRoute.ToCity
        if targetCity and originatingCity == city then
            numDomesticRoutes = numDomesticRoutes + 1
        end
    end
return numDomesticRoutes
end

local iPracticalNumCivs = (GameDefines.MAX_MAJOR_CIVS - 1)

function JFD_IsCivilisationActive(civilizationID)
	for iSlot = 0, iPracticalNumCivs, 1 do
		local slotStatus = PreGame.GetSlotStatus(iSlot)
		if (slotStatus == SlotStatus["SS_TAKEN"] or slotStatus == SlotStatus["SS_COMPUTER"]) then
			if PreGame.GetCivilization(iSlot) == civilizationID then
				return true
			end
		end
	end
	return false
end

function array_has_value(tab, val)
	for index, value in ipairs(tab) do
			if value == val then
					return true
			end
	end
	return false
end

function IsLuxuryResource(resource)
  return resource and ((resource.ResourceUsage and resource.ResourceUsage == 2) or ((resource.Happiness or 0) > 0))
end

local NATIONAL_WONDER_CLASSES = {
	'BUILDINGCLASS_HEROIC_EPIC',
	'BUILDINGCLASS_NATIONAL_EPIC',
	'BUILDINGCLASS_CIRCUS_MAXIMUS',
	'BUILDINGCLASS_NATIONAL_TREASURY',
	'BUILDINGCLASS_NATIONAL_COLLEGE',
	'BUILDINGCLASS_GRAND_TEMPLE',
	'BUILDINGCLASS_IRONWORKS',
	'BUILDINGCLASS_OXFORD_UNIVERSITY',
	'BUILDINGCLASS_HERMITAGE',
	'BUILDINGCLASS_INTELLIGENCE_AGENCY',
	'BUILDINGCLASS_TOURIST_CENTER'
}

function isNationalWonder(buildingID)
	local buildingClass = GameInfo.Buildings[buildingID].BuildingClass
	local isNational = array_has_value(NATIONAL_WONDER_CLASSES, buildingClass)
	return isNational
end

function countNationalWondersInCity(city)
	local numNationalWonders = 0
	-- This bugs currently on hermitage
	-- for _, wonderClass in ipairs(NATIONAL_WONDER_CLASSES) do
	-- 	if city:IsHasBuilding(GameInfoTypes[wonderClass]) then
	-- 		print("Found National Wonder: " .. wonderClass)
	-- 		numNationalWonders = numNationalWonders + 1
	-- 	end
	-- end
	for building in GameInfo.Buildings() do
		if (city:IsHasBuilding(building.ID) and isNationalWonder(building.ID)) then
			print("Found National Wonder: " .. building.ID)
			numNationalWonders = numNationalWonders + 1
		end
	end
	return numNationalWonders
end

local function ResolvePolicyID(policyTypeOrID)
  local policyID = policyTypeOrID
  if type(policyTypeOrID) == "string" then
    policyID = GameInfoTypes[policyTypeOrID]
  end
  return policyID
end

local function ResolveCivForDummyPolicy(policyID)
  local policyInfo = GameInfo.Policies[policyID]
  if not policyInfo then
    return nil
  end

  local policyType = policyInfo.Type
  local suffix = string.match(policyType, "^POLICY_DUMMY_(.+)$")
  if suffix then
    return GameInfoTypes["CIVILIZATION_" .. suffix]
  end

  return nil
end

local function GrantPolicyToPlayer(player, policyID)
  if not player or not policyID then
    return false
  end

  if not player:HasPolicy(policyID) then
    print("Granting policy " .. policyID .. " to player " .. player:GetID())
    player:SetNumFreePolicies(1)
    player:SetNumFreePolicies(0)
    player:SetHasPolicy(policyID, true)
    return true
  end

  return false
end

-- Usage:
-- GiveDummyPolicy(player, policyID or "POLICY_TYPE")
-- GiveDummyPolicy(civilizationID, policyID or "POLICY_TYPE") -- auto-hooks SequenceGameInitComplete
-- GiveDummyPolicy(policyID or "POLICY_TYPE") -- resolves civ and grants to matching players
function GiveDummyPolicy(playerOrPolicy, policyTypeOrID)
  if policyTypeOrID ~= nil then
    local policyID = ResolvePolicyID(policyTypeOrID)

    if type(playerOrPolicy) == "number" then
      local civID = playerOrPolicy
      if not civID or not policyID then
        return false
      end
      if not JFD_IsCivilisationActive(civID) then
        return false
      end

      local function ApplyDummyPolicyForCiv()
        local didGrant = false
        for playerID, player in pairs(Players) do
          local loopPlayer = Players[playerID]
          if loopPlayer and loopPlayer:IsEverAlive() and loopPlayer:GetCivilizationType() == civID then
            if GrantPolicyToPlayer(loopPlayer, policyID) then
              didGrant = true
            end
          end
        end
        return didGrant
      end

      Events.SequenceGameInitComplete.Add(ApplyDummyPolicyForCiv)
      -- Also try immediately in case this is called after init.
      ApplyDummyPolicyForCiv()
      return true
    end

    return GrantPolicyToPlayer(playerOrPolicy, policyID)
  end

  local policyID = ResolvePolicyID(playerOrPolicy)
  if not policyID then
    return false
  end

  local civID = ResolveCivForDummyPolicy(policyID)
  if not civID then
    return false
  end

  local didGrant = false
  for playerID, player in pairs(Players) do
    local loopPlayer = Players[playerID]
    if loopPlayer and loopPlayer:IsEverAlive() and loopPlayer:GetCivilizationType() == civID then
      if GrantPolicyToPlayer(loopPlayer, policyID) then
        didGrant = true
      end
    end
  end

  return didGrant
end

function replaceUnitType(originalUnitId, newUnitId, civType, civId)
  local bIsActive = JFD_IsCivilisationActive(civType)

  function replaceOldUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if (pPlayer:IsEverAlive()) then
      if (pPlayer:GetCivilizationType() == civId) then
        if pPlayer:GetUnitByID(iUnit) ~= nil then
          local pUnit = pPlayer:GetUnitByID(iUnit)
          if (pUnit:GetUnitType() == originalUnitId) then
            local newUnit = pPlayer:InitUnit(newUnitId, pUnit:GetX(), pUnit:GetY())
            newUnit:Convert(pUnit)
          end
        end
      end
    end
  end

  -- Same thing as above but for if it's a worker getting captured
  function replaceNewUnit(iPlayer, iUnit)
    local pPlayer = Players[iPlayer]
    if (pPlayer:IsEverAlive()) then
      if (not (pPlayer:GetCivilizationType() == civId)) then
        if pPlayer:GetUnitByID(iUnit) ~= nil then
          local pUnit = pPlayer:GetUnitByID(iUnit)
          if (pUnit:GetUnitType() == newUnitId) then
            local newUnit = pPlayer:InitUnit(originalUnitId, pUnit:GetX(), pUnit:GetY())
            newUnit:Convert(pUnit)
          end
        end
      end
    end
  end

  if bIsActive then
    print("Unit replacement active for civ " .. civId)
    Events.SerialEventUnitCreated.Add(replaceOldUnit)
    Events.SerialEventUnitCreated.Add(replaceNewUnit)
  end
end
