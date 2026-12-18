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

-- Unique buildings and units with Las Vegas (Traits.RandomUA), which can roll another civ's UB and UU at
-- game start. A script for a UB or UU loads when one of these says it is in the game, and gives the
-- effect to the players for whom the next ones say yes, rather than checking the civ type.

-- Does this player build buildingID in place of its class's default building: its civ's UB, or the one
-- its Las Vegas roll gave it? A city it captured with someone else's UB does not count.
function SnowvePlayerHasUniqueBuilding(player, buildingID)
	local building = GameInfo.Buildings[buildingID]
	-- An empty slot (pairs(Players) visits all of them) has no civ table: the DLL crashed reading it (9.3.5)
	if player == nil or building == nil or not player:IsEverAlive() then
		return false
	end
	local classID = GameInfoTypes[building.BuildingClass]
	if player.GetEffectiveCivilizationBuilding then
		return player:GetEffectiveCivilizationBuilding(classID) == buildingID
	end
	local civ = GameInfo.Civilizations[player:GetCivilizationType()]
	return civ ~= nil and GameInfo.Civilization_BuildingClassOverrides{ CivilizationType = civ.Type, BuildingType = building.Type }() ~= nil
end

-- Same for a unique unit
function SnowvePlayerHasUniqueUnit(player, unitID)
	local unit = GameInfo.Units[unitID]
	-- An empty slot (pairs(Players) visits all of them) has no civ table: the DLL crashed reading it (9.3.5)
	if player == nil or unit == nil or not player:IsEverAlive() then
		return false
	end
	local classID = GameInfoTypes[unit.Class]
	if player.GetEffectiveCivilizationUnit then
		return player:GetEffectiveCivilizationUnit(classID) == unitID
	end
	local civ = GameInfo.Civilizations[player:GetCivilizationType()]
	return civ ~= nil and GameInfo.Civilization_UnitClassOverrides{ CivilizationType = civ.Type, UnitType = unit.Type }() ~= nil
end

-- Unique abilities with Las Vegas: the civs whose leader has traitID (cached)
local tSnowveTraitCivs = {}
local function SnowveIsTraitOfCiv(traitID, civilizationID)
	local civs = tSnowveTraitCivs[traitID]
	if civs == nil then
		civs = {}
		local trait = GameInfo.Traits[traitID]
		if trait then
			for leaderTrait in GameInfo.Leader_Traits{ TraitType = trait.Type } do
				for civLeader in GameInfo.Civilization_Leaders{ LeaderheadType = leaderTrait.LeaderType } do
					local civ = GameInfo.Civilizations[civLeader.CivilizationType]
					if civ then
						civs[civ.ID] = true
					end
				end
			end
		end
		tSnowveTraitCivs[traitID] = civs
	end
	return civs[civilizationID] == true
end

-- Does this player have civilizationID's UA: it is that civ, or Las Vegas rolled that civ's trait?
-- Use it in a UA script in place of player:GetCivilizationType() == iCiv.
function SnowvePlayerHasTraitOf(player, civilizationID)
	if player == nil then
		return false
	end
	if player:GetCivilizationType() == civilizationID then
		return true
	end
	if player.GetRandomGrantedTrait then
		local traitID = player:GetRandomGrantedTrait()
		return traitID ~= nil and traitID >= 0 and SnowveIsTraitOfCiv(traitID, civilizationID)
	end
	return false
end

-- Is civilizationID's UA in this game: that civ is, or a Las Vegas player rolled its trait?
-- Use it in a UA script in place of JFD_IsCivilisationActive(iCiv).
function SnowveIsTraitActive(civilizationID)
	if JFD_IsCivilisationActive(civilizationID) then
		return true
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[iPlayer]
		if player ~= nil and player:IsEverAlive() and player:GetCivilizationType() ~= civilizationID and SnowvePlayerHasTraitOf(player, civilizationID) then
			return true
		end
	end
	return false
end

-- Is the UB buildingID of civilizationID in this game: that civ is, or a Las Vegas player rolled it?
function SnowveIsUniqueBuildingActive(civilizationID, buildingID)
	if JFD_IsCivilisationActive(civilizationID) then
		return true
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[iPlayer]
		if player ~= nil and player:IsEverAlive() and player.GetRandomGrantedUBType and player:GetRandomGrantedUBType() == buildingID then
			return true
		end
	end
	return false
end

-- Same for a UU
function SnowveIsUniqueUnitActive(civilizationID, unitID)
	if JFD_IsCivilisationActive(civilizationID) then
		return true
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[iPlayer]
		if player ~= nil and player:IsEverAlive() and player.GetRandomGrantedUUType and player:GetRandomGrantedUUType() == unitID then
			return true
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

-- countNationalWondersInCity is gone: it walked every building row per city and kept its own
-- list of wonder classes. CvPlayer::GetNumNationalWonders uses the game's isNationalWonderClass.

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
