
-- Author: EnormousApplePie & Lek10

include("PlotIterators")
include("FLuaVector.lua")
include("snowveutilities.lua")

print("snowve: loaded UI/prophetreplace.lua (sea-lux fix v2026-05-14)")

--=================================================================================================================
--=================================================================================================================
--									UA					UB				UU			
--=================================================================================================================
--=================================================================================================================

-- Civilization-specific logic moved to UI/Civilizations/*.lua contexts.



-- ProphetReplacer
-- Author: LastSword
-- DateCreated: 8/24/2013 2:56:18 PM
--------------------------------------------------------------

-- Prophet/unit civilization-specific overrides moved to UI/Civilizations/*.lua contexts.





-- Arsenal of Democracy Updates
-- Author: Glossen
--DateCreated: 3/19/2023 11:38:ish PM
--------------------------------------------------------------
function Arsenal_Democracy_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	local hasArsenal_Democracy = (policyID==GameInfo.Policies["POLICY_ARSENAL_DEMOCRACY"].ID)

	if	(hasArsenal_Democracy) then

		for pCity in player:Cities() do
			pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_ARSENAL_DEMOCRACY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(Arsenal_Democracy_OnPolicyAdopted);

-- Alternative Energy Uranium spawn
-- Author: Ashwin 
-- DateCreated: 9/5/2023
-------------------------------------------------------------
function Alternative_Energy_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]

	if (policyID == GameInfo.Policies["POLICY_ALTERNATIVE_ENERGY"].ID) then 
		local UraniumBuilding = GameInfoTypes["BUILDING_URANIUM_ENRICHMENT_PLANT"];
		local pCity = player:GetCapitalCity(); 
		local iNumToSet = pCity:GetNumBuilding(UraniumBuilding) + 1
		pCity:SetNumRealBuilding(UraniumBuilding, iNumToSet)
	end
end

GameEvents.PlayerAdoptPolicy.Add(Alternative_Energy_OnPolicyAdopted);

-- Economic union free trade route
-- Author: Ashwin
-- DateCreated: 9/5/2023
-------------------------------------------------------------

-- Economic union yields
-- Author: Ashwin
-- DateCreated: 9/5/2023

function Economic_Union(playerID)

	local player = Players[playerID]
	local building_Food = GameInfoTypes["BUILDING_EU_FOOD"]
	local building_Prod = GameInfoTypes["BUILDING_EU_PROD"]
	local tradeRoutes = player:GetTradeRoutes();
	local numRoutesInternal = 0; local numRoutesExternal = 0;
	for city in player:Cities() do
		numRoutesInternal = 0;
		numRoutesExternal = 0;
		for tradeRouteID, tradeRoute in ipairs(tradeRoutes) do
			if tradeRoute.FromCity == city then
				if tradeRoute.ToID == playerID then
					numRoutesInternal = numRoutesInternal + 1;
				else
					numRoutesExternal = numRoutesExternal + 1;
				end
			end
		end
		city:SetNumRealBuilding(building_Food, numRoutesExternal);
		city:SetNumRealBuilding(building_Prod, numRoutesInternal);
	end
end

function Economic_Union_OnPlayerAdoptPolicy(playerID, policyID)
	if policyID == GameInfo.Policies["POLICY_ECONOMIC_UNION"].ID then
		Economic_Union(playerID)
	end
end

function Economic_Union_OnPlayerDoTurn(playerID)
	local player = Players[playerID]
	if player:HasPolicy(GameInfo.Policies["POLICY_ECONOMIC_UNION"].ID) then
		Economic_Union(playerID)
	end
end

GameEvents.PlayerDoTurn.Add(Economic_Union_OnPlayerDoTurn);
GameEvents.PlayerAdoptPolicy.Add(Economic_Union_OnPlayerAdoptPolicy);

-- Exploration finisher: +1 global happiness per improved sea luxury
local EXPLORATION_FINISHER_POLICY = GameInfoTypes["POLICY_EXPLORATION_FINISHER"]
local EXPLORATION_SEA_LUX_HAPPY_BUILDING = GameInfoTypes["BUILDING_EXPLORATION_SEA_LUX_HAPPY"]
local IMPROVEMENT_FISHING_BOATS = GameInfoTypes["IMPROVEMENT_FISHING_BOATS"]

local function CountImprovedSeaLuxuryPlots(player)
	local iCount = 0
	for iPlot = 0, Map.GetNumPlots() - 1 do
		local plot = Map.GetPlotByIndex(iPlot)
		if plot and plot:GetOwner() == player:GetID() and plot:IsWater() then
			local resourceID = plot:GetResourceType(-1)
			if resourceID ~= -1 then
				local resource = GameInfo.Resources[resourceID]
				if IsLuxuryResource(resource) then
					local improvementID = plot:GetImprovementType()
					if improvementID == IMPROVEMENT_FISHING_BOATS and not plot:IsImprovementPillaged() then
						iCount = iCount + 1
					end
				end
			end
		end
	end
	return iCount
end

local function Exploration_UpdateSeaLuxuryHappiness(playerID)
	local player = Players[playerID]
	print(string.format("Checking exploration finisher sea luxury happiness for Player %d (%s)", playerID, player:GetName()))
	if not player:HasPolicy(EXPLORATION_FINISHER_POLICY) then
		return
	end

	local pCapital = player:GetCapitalCity()
	local iNumToSet = CountImprovedSeaLuxuryPlots(player)
	print(string.format("Exploration finisher sea lux count - Player %d (%s): %d", playerID, player:GetName(), iNumToSet))
	if pCapital then
		pCapital:SetNumRealBuilding(EXPLORATION_SEA_LUX_HAPPY_BUILDING, iNumToSet)
	end
end

GameEvents.PlayerDoTurn.Add(Exploration_UpdateSeaLuxuryHappiness)
GameEvents.PlayerAdoptPolicy.Add(Exploration_UpdateSeaLuxuryHappiness)

-- Iron Fist
-- Author: Ashwin
-- DateCreated: March 3 2025

-- function IronFist_OnPolicyAdopted(playerID, policyID)
-- 	local player = Players[playerID]

-- 	if(policyID == GameInfo.Policies["POLICY_IRON_FIST"].ID) then
-- 		local pCity = player:GetCapitalCity();
-- 		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_IRON_FIST"], 1)
-- 	end
-- end

-- GameEvents.PlayerAdoptPolicy.Add(IronFist_OnPolicyAdopted)

-- PietyChanges
-- Author: Cirra
-- DateCreated: 10/17/2019 1:22:18 AM
--------------------------------------------------------------
function Patronage_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	
	if	(policyID == GameInfo.Policies["POLICY_CONSULATES"].ID) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_PIETY_FINISHER"], 1);
	end
end

GameEvents.PlayerAdoptPolicy.Add(Patronage_OnPolicyAdopted);

-- HonorChanges
-- Author: Cirra
-- DateCreated: 7/27/2019 1:22:18 AM
--------------------------------------------------------------
--[[
function Honor_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]

	-- Honor Finisher
	if	(policyID == GameInfo.Policies["POLICY_DISCIPLINE"].ID 
		and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID)
		and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_CASTE"].ID)) or
		(policyID == GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID 
		and player:HasPolicy(GameInfo.Policies["POLICY_DISCIPLINE"].ID)
		and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_CASTE"].ID)) or
		(policyID == GameInfo.Policies["POLICY_MILITARY_CASTE"].ID 
		and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID)
		and player:HasPolicy(GameInfo.Policies["POLICY_DISCIPLINE"].ID)) then

		-- The player has finished Honor. Add old ToA to the capital, which gives +10% food everywhere.
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_HONOR_FINISHER"], 1);

	end
end
GameEvents.PlayerAdoptPolicy.Add(Honor_OnPolicyAdopted); --]]

local HONOR_HAPPY_BUILDING = GameInfoTypes["BUILDING_HONOR_GLOBAL_HAPPY"]

function Honor_CheckBuiltBuildingIsNationalWonder(playerID, cityID, buildingID)
	local player = Players[playerID]
	if (player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_CASTE"].ID)) then
		if (isNationalWonder(buildingID)) then
			print('National Wonder constructed, applying honor happiness')
			local city = player:GetCityByID(cityID)
			local iNumToSet = city:GetNumBuilding(HONOR_HAPPY_BUILDING) + 1
			city:SetNumRealBuilding(HONOR_HAPPY_BUILDING, iNumToSet)
		end
	end
end
GameEvents.CityConstructed.Add(Honor_CheckBuiltBuildingIsNationalWonder);

function Honor_AddGlobalHappinessFromWondersOnPolicy(playerID, policyId)
	local player = Players[playerID]
	if (player:IsEverAlive() and policyId == GameInfo.Policies["POLICY_MILITARY_CASTE"].ID) then
		for city in player:Cities() do
			local numNationalWonders = countNationalWondersInCity(city)
      		city:SetNumRealBuilding(HONOR_HAPPY_BUILDING, numNationalWonders)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(Honor_AddGlobalHappinessFromWondersOnPolicy);

local TRAD_HAPPY_BUILDING = GameInfoTypes["BUILDING_TRAD_GLOBAL_HAPPY"]

function Trad_CheckBuiltBuildingIsNationalWonder(playerID, cityID, buildingID)
	local player = Players[playerID]
	if (player:HasPolicy(GameInfo.Policies["POLICY_TRADITION_FINISHER"].ID)) then
		if (isNationalWonder(buildingID)) then
			print('National Wonder constructed, applying trad happiness')
			local city = player:GetCityByID(cityID)
			local iNumToSet = city:GetNumBuilding(TRAD_HAPPY_BUILDING) + 1
			city:SetNumRealBuilding(TRAD_HAPPY_BUILDING, iNumToSet)
		end
	end
end
GameEvents.CityConstructed.Add(Trad_CheckBuiltBuildingIsNationalWonder);

function Trad_AddGlobalHappinessFromWondersOnPolicy(playerID, policyID)
    local player = Players[playerID]
    local policy = GameInfo.Policies[policyID]
    local policy_branch = GameInfo.PolicyBranchTypes[policy.PolicyBranchType]

    if player:IsEverAlive() then
        if policy_branch.ID == GameInfoTypes["POLICY_BRANCH_TRADITION"] then
			if player:HasPolicy(GameInfoTypes["POLICY_TRADITION_FINISHER"]) then
				print('tradition finished, adding happiness')
				for city in player:Cities() do
					local numNationalWonders = countNationalWondersInCity(city)
					city:SetNumRealBuilding(TRAD_HAPPY_BUILDING, numNationalWonders)
				end
			end
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(Trad_AddGlobalHappinessFromWondersOnPolicy);

local FASCISM_DUMMY_BUILDING = GameInfoTypes["BUILDING_FASCISM_NATIONAL_WONDER"]

function Fascism_CheckBuiltBuildingIsNationalWonder(playerID, cityID, buildingID)
	local player = Players[playerID]
	if (player:HasPolicy(GameInfo.Policies["POLICY_FORTIFIED_BORDERS"].ID)) then
		if (isNationalWonder(buildingID)) then
			print('National Wonder constructed, applying fascism happiness')
			local city = player:GetCityByID(cityID)
			local iNumToSet = city:GetNumBuilding(FASCISM_DUMMY_BUILDING) + 1
			city:SetNumRealBuilding(FASCISM_DUMMY_BUILDING, iNumToSet)
		end
	end
end
GameEvents.CityConstructed.Add(Fascism_CheckBuiltBuildingIsNationalWonder);

function Fascism_AddGlobalHappinessFromWondersOnPolicy(playerID, policyID)
	local player = Players[playerID]
	if (player:IsEverAlive() and policyID == GameInfo.Policies["POLICY_FORTIFIED_BORDERS"].ID) then
		for city in player:Cities() do
			local numNationalWonders = countNationalWondersInCity(city)
			city:SetNumRealBuilding(FASCISM_DUMMY_BUILDING, numNationalWonders)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(Fascism_AddGlobalHappinessFromWondersOnPolicy);


-- piety reformation food changes
-- author: Ashwin

function Piety_AddHolyCityFoodOnPolicy(playerID, policyID)
	local player = Players[playerID]
	local foodBuilding = GameInfoTypes["BUILDING_DUMMY_FOOD"]
	if (player:IsEverAlive() and policyID == GameInfo.Policies["POLICY_REFORMATION"].ID) then
		for city in player:Cities() do
			if city:IsHolyCityAnyReligion() then
				local iNumToSet = city:GetNumBuilding(foodBuilding) + 2
				city:SetNumRealBuilding(foodBuilding, iNumToSet)
			end
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(Piety_AddHolyCityFoodOnPolicy)

function Piety_AddHolyCityFoodOnFound(playerID, holyCityID, belief1, belief2, belief3, belief4)
	local player = Players[playerID]
	local foodBuilding = GameInfoTypes["BUILDING_DUMMY_FOOD"]
	if (player:IsEverAlive() and player:HasPolicy(GameInfoTypes["POLICY_REFORMATION"])) then
		city = player:GetCityByID(holyCityID)
		local iNumToSet = city:GetNumBuilding(foodBuilding) + 2
		city:SetNumRealBuilding(foodBuilding, iNumToSet)
	end
end
GameEvents.ReligionFounded.Add(Piety_AddHolyCityFoodOnFound)

-- City of God: free Great Prophet when this Reformation belief is picked
-- author: snowve
function CityOfGod_FreeProphetOnReformation(playerID, religionID, beliefID)
	local player = Players[playerID]
	if (player:IsEverAlive() and beliefID == GameInfoTypes["BELIEF_CITY_OF_GOD"]) then
		local pCity = nil
		for city in player:Cities() do
			if city:IsHolyCityAnyReligion() then
				pCity = city
				break
			end
		end
		if pCity == nil then
			pCity = player:GetCapitalCity()
		end
		if pCity ~= nil then
			player:InitUnit(GameInfoTypes["UNIT_PROPHET"], pCity:GetX(), pCity:GetY())
		end
	end
end
GameEvents.ReformationAdded.Add(CityOfGod_FreeProphetOnReformation)


function Patronage_MC_OnPolicyAdopted(playerID, policyID)
	
	local player = Players[playerID];
	if (player:IsEverAlive() and policyID == GameInfo.Policies["POLICY_MERCHANT_CONFEDERACY"].ID ) then
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CAP_EMBASSAY"], 1);
	end
end
GameEvents.PlayerAdoptPolicy.Add(Patronage_MC_OnPolicyAdopted);


-- Hoover Dam 
-- Author: Ashwin

local riverHammers = GameInfoTypes["BUILDING_RIVER_HAMMERS"]
local riverGold = GameInfoTypes["BUILDING_RIVER_GOLD"]

local buildingHoover = GameInfoTypes["BUILDING_HYDRO_WONDER"];
hooverCities = {};
function addHoover(playerID, cityID, buildingID)

	local building = GameInfo.Buildings[buildingID]
    if building.Type == "BUILDING_HYDRO_WONDER" then
		local player = Players[playerID]
		local city = player:GetCityByID(cityID)
		local plotX = city:GetX()
		local plotY = city:GetY()
		city:SetNumRealBuilding(riverHammers, 1)
		table.insert(hooverCities, {plotX, plotY})
		print(string.format('added to hoover table at x: %d, y: %d', plotX, plotY))
	end
end

GameEvents.CityConstructed.Add(addHoover)

function fillHooverTable()
	for playerID, player in pairs(Players) do
		for city in player:Cities() do
			if city:GetNumBuilding(buildingHoover) > 0 then
				table.insert(hooverCities, {city:GetX(), city:GetY()})
				print(string.format('added to hoover table at x: %d, y: %d', city:GetX(), city:GetY()))
			end
		end
	end
end

Events.SequenceGameInitComplete.Add(fillHooverTable)


-- hoover dam alternates river hammers and river gold
function HooverHammerSwitch(playerID)
	for i, v in ipairs(hooverCities) do
		local plot = Map.GetPlot(v[1], v[2])
		local city = plot:GetPlotCity()
		local player = Players[playerID]
		if player:GetCityByID(city:GetID()) == city then
			--print("running hoover switch at " plot.getX() " and " plot.getY())
			local countHammerBuilding = city:GetNumBuilding(riverHammers)
			local countGoldBuilding = city:GetNumBuilding(riverGold)
			city:SetNumRealBuilding(riverHammers, countGoldBuilding)
			city:SetNumRealBuilding(riverGold, countHammerBuilding)
		end
	end
end

GameEvents.PlayerDoTurn.Add(HooverHammerSwitch)

local biologyTechID = GameInfoTypes["TECH_BIOLOGY"]
local snowTerrainID = TerrainTypes.TERRAIN_SNOW

function BiologySnowAttrition(playerID)
	local player = Players[playerID]

	if not Game.IsOption("GAMEOPTION_SNOW_PENALTY") then
		return
	end

	local team = Teams[player:GetTeam()]
	if team:IsHasTech(biologyTechID) then
		return
	end

	for unit in player:Units() do
		local unitPlot = unit:GetPlot()
		if unitPlot and unitPlot:GetTerrainType() == snowTerrainID then
			unit:ChangeDamage(50)
		end
	end
end

GameEvents.PlayerDoTurn.Add(BiologySnowAttrition)

function FourYearPlanBuildingConstructed(playerId, cityId)
	local player = Players[playerId]
	if player:HasPolicy(GameInfo.Policies["POLICY_FOUR_YEAR_PLAN"].ID) then
		print('FourYearPlan: Building constructed, adding cost')
		local city = player:GetCityByID(cityId)
		local numBuildings = city:GetNumBuilding(GameInfoTypes["BUILDING_FOUR_YEAR_PLAN_GOLD"])
		city:SetNumRealBuilding(GameInfoTypes["BUILDING_FOUR_YEAR_PLAN_GOLD"], numBuildings + 1)
	end
end

GameEvents.CityConstructed.Add(FourYearPlanBuildingConstructed)


local sciencePenaltyBuildingId = GameInfoTypes["BUILDING_CITY_SCIENCE_PENALTY"]
function OnCitySettledSciencePenalty(playerID, plotX, plotY)
    local player = Players[playerID]
    if player:IsAlive() then
        local numCities = player:GetNumCities()
        for city in player:Cities() do
            city:SetNumRealBuilding(sciencePenaltyBuildingId, numCities - 1)
        end
    end
end

GameEvents.PlayerCityFounded.Add(OnCitySettledSciencePenalty)

-- Golem Sacrifice Notifications
-- Author: GitHub Copilot
-- Shows notifications to all players when Golem sacrifice buildings are completed

function GolemSacrificeNotification(playerID, cityID, buildingID)
    local player = Players[playerID]
    local city = player:GetCityByID(cityID)
    print(buildingID)
    if buildingID == GameInfoTypes["BUILDING_GOLEM_SACRIFICE_GENERAL"] then
        -- Notification for General sacrifice
        local message = string.format("mét! %s has sacrificed the Golem!", 
            player:GetName())
        
        for otherPlayerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
            local otherPlayer = Players[otherPlayerID]
            if otherPlayer:IsAlive() and otherPlayer:IsHuman() then
                if otherPlayerID == Game.GetActivePlayer() then
                    Events.GameplayAlertMessage(message)
                end
            end
        end
        
        print("Golem General Sacrifice: " .. message)
        
    elseif buildingID == GameInfoTypes["BUILDING_GOLEM_SACRIFICE_DECLINE"] then
        -- Notification for decline sacrifice
        local message = string.format("emét! %s has chosen to cherish the Golem.", 
            player:GetName())
        
        for otherPlayerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
            local otherPlayer = Players[otherPlayerID]
            if otherPlayer:IsAlive() and otherPlayer:IsHuman() then
                if otherPlayerID == Game.GetActivePlayer() then
                    Events.GameplayAlertMessage(message)
                end
            end
        end
        
        print("Golem Decline: " .. message)
    end
end

-- Hook the function to building construction events
GameEvents.CityConstructed.Add(GolemSacrificeNotification)

-- Fertility Rites Pantheon City Growth Reward
local fertilityRitesBeliefID = GameInfoTypes["BELIEF_FERTILITY_RITES"]
local fertilityRitesFaithReward = 15
local pantheonReligionID = GameInfoTypes["RELIGION_PANTHEON"]
local function ReligionHasFertilityRites(religionID)
	if not religionID or religionID == -1 or religionID == pantheonReligionID then
		print("FertilityRites: ReligionHasFertilityRites -> invalid religion", religionID)
		return false
	end

	local beliefs = Game.GetBeliefsInReligion(religionID, beliefs)
	print(string.format("FertilityRites: Checking religion %d for Fertility Rites (%d beliefs)", religionID, #beliefs))
	for _, beliefID in ipairs(beliefs) do
		print("FertilityRites: belief", beliefID)
		if beliefID == fertilityRitesBeliefID then
			print("FertilityRites: Religion", religionID, "contains Fertility Rites")
			return true
		end
	end

	print("FertilityRites: Religion", religionID, "does not contain Fertility Rites")
	return false
end

local function PlayerHasFertilityRites(player, city)
	if not player or not player:IsAlive() then
		print("FertilityRites: Invalid player passed to PlayerHasFertilityRites")
		return false
	end

	if not city then
		print("FertilityRites: No city provided for pantheon validation")
		return false
	end

	local pantheonBelief = player:GetBeliefInPantheon()
	if pantheonBelief and pantheonBelief ~= -1 and pantheonBelief == fertilityRitesBeliefID then
		local majorityReligion = city:GetReligiousMajority()
		print("FertilityRites: City majority for pantheon check", majorityReligion)
		if majorityReligion == pantheonReligionID or majorityReligion == -1 then
			print("FertilityRites: City is still following the pantheon; pantheon reward applicable")
			return true
		end

		print("FertilityRites: City majority religion is not pantheon; pantheon reward skipped")
	end

	return false
end

local function GrantFertilityRitesGrowthFaith(cityX, cityY, oldPopulation, newPopulation)
	local plot = Map.GetPlot(cityX, cityY)
	local city = plot:GetPlotCity()
	if not city then
		return
	end

	local ownerID = city:GetOwner()
	local owner = Players[ownerID]

	if newPopulation <= oldPopulation or newPopulation == 1 then
		print(string.format("FertilityRites: Population change not a growth (old: %s, new: %s)", tostring(oldPopulation), tostring(newPopulation)))
		return
	end

	print(string.format("FertilityRites: City growth detected - Player %d (%s), City %s (%d -> %d)", ownerID, owner:GetName(), city:GetName(), oldPopulation, newPopulation))

	local hasFertilityRites = PlayerHasFertilityRites(owner, city)
	if hasFertilityRites then
		print("FertilityRites: Owner already has Fertility Rites pantheon or religion")
	end

	if not hasFertilityRites then
		local majorityReligion = city:GetReligiousMajority()
		print("FertilityRites: City majority religion", majorityReligion)
		if ReligionHasFertilityRites(majorityReligion) then
			hasFertilityRites = true
			print("FertilityRites: Majority religion grants Fertility Rites to city owner")
		end
	end

	if not hasFertilityRites then
		print("FertilityRites: No Fertility Rites found for this growth")
		return
	end

	print("FertilityRites: Granting", fertilityRitesFaithReward, "faith to player", ownerID)
	owner:ChangeFaith(fertilityRitesFaithReward)

	if owner:IsHuman() and ownerID == Game.GetActivePlayer() then
		local hexPosition = ToHexFromGrid(Vector2(city:GetX(), city:GetY()))
		local worldPosition = HexToWorld(hexPosition)
		Events.AddPopupTextEvent(worldPosition, Locale.ConvertTextKey("[COLOR_YIELD_FAITH]+{1_Num}[ENDCOLOR] [ICON_PEACE]", fertilityRitesFaithReward))
	else
		print("FertilityRites: Popup skipped for the player who did not grow", ownerID)
	end

end

GameEvents.SetPopulation.Add(GrantFertilityRitesGrowthFaith)

local iPolicyFuturism = GameInfoTypes["POLICY_FUTURISM"]
local iWriter = GameInfoTypes["UNIT_WRITER"]
local iArtist = GameInfoTypes["UNIT_ARTIST"]
local iMusician = GameInfoTypes["UNIT_MUSICIAN"]

function FuturismGoldenAgeOnGreatWorkUnitSpawn(iPlayer, iUnit)
	local pPlayer = Players[iPlayer]

	if not pPlayer:HasPolicy(iPolicyFuturism) then
		return
	end

	local pUnit = pPlayer:GetUnitByID(iUnit)
	if not pUnit then
		return
	end
	local unitType = pUnit:GetUnitType()
	if unitType == iWriter or unitType == iArtist or unitType == iMusician then
		pPlayer:ChangeGoldenAgeTurns(3)
	end
end

Events.SerialEventUnitCreated.Add(FuturismGoldenAgeOnGreatWorkUnitSpawn)

-- ===========================================================================
-- Game Variants (docs/variants.md) -- Phase 1 + Phase 2
-- GAMEOPTION_GAME_VARIANTS is the master toggle; each sub-option only takes
-- effect while it is also enabled. Brain Drain, Collective Research,
-- Disruptive Technology, Industrialization's ideology gate, Expansionism,
-- The Second Awakening are DLL-side (see CvCity.cpp / CvTechClasses.cpp /
-- CvPolicyClasses.cpp) and only take effect once the DLL is rebuilt; their
-- GAMEOPTION rows and notification text are wired up here regardless.
-- Defective Design and Cultivation are not implemented yet (see Claude.md).
-- author: snowve
-- ===========================================================================

local VARIANT_OPTION_TYPES = {
	"GAMEOPTION_VARIANT_MILITARY_REFORM",
	"GAMEOPTION_VARIANT_RELIGIOUS_FERVOR",
	"GAMEOPTION_VARIANT_FRIENDLY_NEIGHBOURS",
	"GAMEOPTION_VARIANT_OIL_SHORTAGE",
	"GAMEOPTION_VARIANT_CULTURAL_CENTER",
	"GAMEOPTION_VARIANT_MARITIME_TRAFFIC",
	"GAMEOPTION_VARIANT_INDUSTRIAL_FOCUS",
	"GAMEOPTION_VARIANT_GARRISONED_GATES",
	"GAMEOPTION_VARIANT_EXPANSIONISM",
	"GAMEOPTION_VARIANT_BRAIN_DRAIN",
	"GAMEOPTION_VARIANT_COLLECTIVE_RESEARCH",
	"GAMEOPTION_VARIANT_DISRUPTIVE_TECHNOLOGY",
	"GAMEOPTION_VARIANT_INDUSTRIALIZATION",
	"GAMEOPTION_VARIANT_SECOND_AWAKENING",
	"GAMEOPTION_VARIANT_CONNECTIVITY",
	"GAMEOPTION_VARIANT_INDUSTRIAL_FATIGUE",
	"GAMEOPTION_VARIANT_CARAVAN_KINGDOM",
}

local VARIANT_OPTION_NAMES = {
	GAMEOPTION_VARIANT_MILITARY_REFORM = "Military Reform",
	GAMEOPTION_VARIANT_RELIGIOUS_FERVOR = "Religious Fervor",
	GAMEOPTION_VARIANT_FRIENDLY_NEIGHBOURS = "Friendly Neighbours",
	GAMEOPTION_VARIANT_OIL_SHORTAGE = "Oil Shortage",
	GAMEOPTION_VARIANT_CULTURAL_CENTER = "Cultural Center",
	GAMEOPTION_VARIANT_MARITIME_TRAFFIC = "Maritime Traffic",
	GAMEOPTION_VARIANT_INDUSTRIAL_FOCUS = "Industrial Focus",
	GAMEOPTION_VARIANT_GARRISONED_GATES = "Garrisoned Gates",
	GAMEOPTION_VARIANT_EXPANSIONISM = "Expansionism",
	GAMEOPTION_VARIANT_BRAIN_DRAIN = "Brain Drain",
	GAMEOPTION_VARIANT_COLLECTIVE_RESEARCH = "Collective Research",
	GAMEOPTION_VARIANT_DISRUPTIVE_TECHNOLOGY = "Disruptive Technology",
	GAMEOPTION_VARIANT_INDUSTRIALIZATION = "Industrialization",
	GAMEOPTION_VARIANT_SECOND_AWAKENING = "The Second Awakening",
	GAMEOPTION_VARIANT_CONNECTIVITY = "Connectivity",
	GAMEOPTION_VARIANT_INDUSTRIAL_FATIGUE = "Industrial Fatigue",
	GAMEOPTION_VARIANT_CARAVAN_KINGDOM = "Caravan Kingdom",
}

local iBuildingReligiousFervor = GameInfoTypes["BUILDING_VARIANT_RELIGIOUS_FERVOR"]
local iBuildingIndustrialFocus = GameInfoTypes["BUILDING_VARIANT_INDUSTRIAL_FOCUS"]
local iResourceOil = GameInfoTypes["RESOURCE_OIL"]
local iResourceCoal = GameInfoTypes["RESOURCE_COAL"]
local iBuildingFactory = GameInfoTypes["BUILDING_FACTORY"]

local tVariantWorkshopBuildings = {}
for building in GameInfo.Buildings() do
	if building.BuildingClass == "BUILDINGCLASS_WORKSHOP" then
		tVariantWorkshopBuildings[#tVariantWorkshopBuildings + 1] = building.ID
	end
end

local function IsGameVariantsEnabled()
	return Game.IsOption("GAMEOPTION_GAME_VARIANTS")
end

local function IsVariantOptionEnabled(sOptionType)
	return IsGameVariantsEnabled() and Game.IsOption(sOptionType)
end

local function Variant_IsMajorPlayer(player)
	return player ~= nil and player:IsAlive() and not player:IsMinorCiv() and not player:IsBarbarian()
end

local function Variant_CityHasAnyBuilding(city, tBuildingIds)
	for _, buildingID in ipairs(tBuildingIds) do
		if city:IsHasBuilding(buildingID) then
			return true
		end
	end
	return false
end

local function Variant_CityBordersTeammate(city, iPlayer, iTeam)
	local iNumCityPlots = GameDefines.NUM_CITY_PLOTS or 37
	for iPlotIndex = 0, iNumCityPlots - 1 do
		local pCityPlot = city:GetCityIndexPlot(iPlotIndex)
		if pCityPlot and pCityPlot:GetOwner() == iPlayer then
			for iDirection = 0, DirectionTypes.NUM_DIRECTION_TYPES - 1 do
				local pAdjacentPlot = Map.PlotDirection(pCityPlot:GetX(), pCityPlot:GetY(), iDirection)
				if pAdjacentPlot then
					local iAdjacentOwner = pAdjacentPlot:GetOwner()
					if iAdjacentOwner ~= -1 and iAdjacentOwner ~= iPlayer then
						local pAdjacentPlayer = Players[iAdjacentOwner]
						if pAdjacentPlayer and pAdjacentPlayer:IsAlive() and pAdjacentPlayer:GetTeam() == iTeam then
							return true
						end
					end
				end
			end
		end
	end
	return false
end

-- Toggles the hidden Religious Fervor / Industrial Focus buildings on/off
-- each turn based on whether the city currently qualifies.
local function Variant_RefreshCityToggles(city)
	if iBuildingReligiousFervor then
		local bWant = IsVariantOptionEnabled("GAMEOPTION_VARIANT_RELIGIOUS_FERVOR") and city:IsReligionInCity()
		local bHave = city:IsHasBuilding(iBuildingReligiousFervor)
		if bWant and not bHave then
			city:SetNumRealBuilding(iBuildingReligiousFervor, 1)
		elseif not bWant and bHave then
			city:SetNumRealBuilding(iBuildingReligiousFervor, 0)
		end
	end

	if iBuildingIndustrialFocus then
		local bWant = IsVariantOptionEnabled("GAMEOPTION_VARIANT_INDUSTRIAL_FOCUS") and Variant_CityHasAnyBuilding(city, tVariantWorkshopBuildings)
		local bHave = city:IsHasBuilding(iBuildingIndustrialFocus)
		if bWant and not bHave then
			city:SetNumRealBuilding(iBuildingIndustrialFocus, 1)
		elseif not bWant and bHave then
			city:SetNumRealBuilding(iBuildingIndustrialFocus, 0)
		end
	end
end

function GameVariants_OnPlayerDoTurn(iPlayer)
	if not IsGameVariantsEnabled() then
		return
	end

	local player = Players[iPlayer]
	if not Variant_IsMajorPlayer(player) then
		return
	end

	local iTeam = player:GetTeam()
	local iTotalCulture = 0
	local iTotalGold = 0

	local bFriendlyNeighbours = IsVariantOptionEnabled("GAMEOPTION_VARIANT_FRIENDLY_NEIGHBOURS")
	local bCulturalCenter = IsVariantOptionEnabled("GAMEOPTION_VARIANT_CULTURAL_CENTER")
	local bMaritimeTraffic = IsVariantOptionEnabled("GAMEOPTION_VARIANT_MARITIME_TRAFFIC")
	local bGarrisonedGates = IsVariantOptionEnabled("GAMEOPTION_VARIANT_GARRISONED_GATES")
	local bConnectivity = IsVariantOptionEnabled("GAMEOPTION_VARIANT_CONNECTIVITY")
	local bCaravanKingdom = IsVariantOptionEnabled("GAMEOPTION_VARIANT_CARAVAN_KINGDOM")

	for city in player:Cities() do
		Variant_RefreshCityToggles(city)

		if bCulturalCenter then
			iTotalCulture = iTotalCulture + math.floor(city:GetPopulation() / 5)
		end

		if bMaritimeTraffic and city:Plot() and city:Plot():IsCoastalLand() then
			iTotalCulture = iTotalCulture + 2
		end

		if bGarrisonedGates and city:GetGarrisonedUnit() then
			iTotalCulture = iTotalCulture + math.floor(city:GetStrengthValue() / 15)
		end

		if bFriendlyNeighbours and Variant_CityBordersTeammate(city, iPlayer, iTeam) then
			iTotalCulture = iTotalCulture + 1
		end
	end

	-- Connectivity / Caravan Kingdom both key off this player's outgoing Land
	-- (Caravan) trade routes -- GetTradeRoutes() only returns routes this
	-- player originates, so no ownership check is needed on FromCity.
	if bConnectivity or bCaravanKingdom then
		for _, tRoute in ipairs(player:GetTradeRoutes()) do
			if tRoute.Domain == DomainTypes.DOMAIN_LAND then
				if bConnectivity then
					iTotalCulture = iTotalCulture + 1
					iTotalGold = iTotalGold + 1
				end
				if bCaravanKingdom then
					iTotalCulture = iTotalCulture + 1
					iTotalGold = iTotalGold + 2
				end
			end
		end
	end

	if iTotalCulture > 0 then
		player:ChangeJONSCulture(iTotalCulture)
	end
	if iTotalGold > 0 then
		player:ChangeGold(iTotalGold)
	end
end
GameEvents.PlayerDoTurn.Add(GameVariants_OnPlayerDoTurn)

-- CityTrained args are (iPlayer, iCityID, iUnitID, bGold, bFaith)
function GameVariants_OnCityTrained(iPlayer, iCityID, iUnitID)
	if not IsVariantOptionEnabled("GAMEOPTION_VARIANT_MILITARY_REFORM") then
		return
	end
	local player = Players[iPlayer]
	if Variant_IsMajorPlayer(player) and iUnitID ~= nil and iUnitID ~= -1 then
		player:ChangeJONSCulture(2)
	end
end
GameEvents.CityTrained.Add(GameVariants_OnCityTrained)

function GameVariants_CapOilNodes()
	if not IsVariantOptionEnabled("GAMEOPTION_VARIANT_OIL_SHORTAGE") then
		return
	end
	if not iResourceOil then
		return
	end
	for iPlotIndex = 0, Map.GetNumPlots() - 1 do
		local pPlot = Map.GetPlotByIndex(iPlotIndex)
		if pPlot and pPlot:GetResourceType(-1) == iResourceOil and pPlot:GetNumResource() > 5 then
			pPlot:SetNumResource(iResourceOil, 5)
		end
	end
end
Events.SequenceGameInitComplete.Add(GameVariants_CapOilNodes)

-- Industrialization and Industrial Fatigue both require Coal to build a
-- Factory. GameEvents.CityCanConstruct fires for every building eligibility
-- check; returning false here blocks construction (any listener returning
-- false blocks it, so this only ever adds a restriction, never removes one).
function GameVariants_OnCityCanConstruct(iPlayer, iCityID, iBuildingType)
	if iBuildingType ~= iBuildingFactory or not iResourceCoal then
		return true
	end
	if not (IsVariantOptionEnabled("GAMEOPTION_VARIANT_INDUSTRIALIZATION") or IsVariantOptionEnabled("GAMEOPTION_VARIANT_INDUSTRIAL_FATIGUE")) then
		return true
	end
	local player = Players[iPlayer]
	if not player then
		return true
	end
	if player:GetNumResourceAvailable(iResourceCoal, true) <= 0 then
		return false
	end
	return true
end
GameEvents.CityCanConstruct.Add(GameVariants_OnCityCanConstruct)

function GameVariants_AnnounceActiveVariants()
	if not IsGameVariantsEnabled() then
		return
	end

	local tActiveNames = {}
	for _, sOptionType in ipairs(VARIANT_OPTION_TYPES) do
		if Game.IsOption(sOptionType) then
			tActiveNames[#tActiveNames + 1] = VARIANT_OPTION_NAMES[sOptionType]
		end
	end
	if #tActiveNames == 0 then
		return
	end

	local sMessage = "Game Variants active: " .. table.concat(tActiveNames, ", ")
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[iPlayer]
		if player and player:IsAlive() and player:IsHuman() then
			player:AddNotification(NotificationTypes.NOTIFICATION_GENERIC, sMessage, "Game Variants", -1, -1)
		end
	end
end
Events.SequenceGameInitComplete.Add(GameVariants_AnnounceActiveVariants)
