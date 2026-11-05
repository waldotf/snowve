
-- Author: EnormousApplePie & Lek10

include("PlotIterators")
include("FLuaVector.lua")
include("snowveutilities.lua")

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
local iArsenalDemocracyPolicy = GameInfoTypes["POLICY_ARSENAL_DEMOCRACY"]
local iArsenalDemocracyBuilding = GameInfoTypes["BUILDING_ARSENAL_DEMOCRACY"]

-- Every city, not just the ones standing when the policy was adopted: a city founded or
-- captured later went without the building until the player adopted something else.
function Arsenal_Democracy_Sync(playerID)
	local player = Players[playerID]
	if player == nil or not player:IsAlive() or not player:HasPolicy(iArsenalDemocracyPolicy) then
		return
	end

	for pCity in player:Cities() do
		if pCity:GetNumBuilding(iArsenalDemocracyBuilding) < 1 then
			pCity:SetNumRealBuilding(iArsenalDemocracyBuilding, 1)
		end
	end
end

GameEvents.PlayerAdoptPolicy.Add(Arsenal_Democracy_Sync);
GameEvents.PlayerCityFounded.Add(Arsenal_Democracy_Sync);
function Arsenal_Democracy_OnCityCaptured(oldOwnerID, bCapital, iX, iY, newOwnerID)
	Arsenal_Democracy_Sync(newOwnerID)
end
GameEvents.CityCaptureComplete.Add(Arsenal_Democracy_OnCityCaptured);

-- Alternative Energy Uranium spawn
-- Author: Ashwin 
-- DateCreated: 9/5/2023
-------------------------------------------------------------
function Alternative_Energy_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]

	if (policyID == GameInfo.Policies["POLICY_ALTERNATIVE_ENERGY"].ID) then 
		local UraniumBuilding = GameInfoTypes["BUILDING_URANIUM_ENRICHMENT_PLANT"];
		local pCity = player:GetCapitalCity(); 
		if pCity ~= nil then
			local iNumToSet = pCity:GetNumBuilding(UraniumBuilding) + 1
			pCity:SetNumRealBuilding(UraniumBuilding, iNumToSet)
		end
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

-- Exploration finisher sea-luxury Happiness is now Policies.HappinessPerImprovedSeaLuxury,
-- counted live in CvPlayer::GetNumImprovedSeaLuxuries. It used to walk every plot on the map each turn.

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

-- Honor, Tradition and Fascism national-wonder Happiness is now
-- Policies.HappinessPerNationalWonder, counted live in CvPlayer::GetNumNationalWonders off the
-- game's own isNationalWonderClass. The dummy-building counters went stale on conquest and razing.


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
		local city = player:GetCityByID(holyCityID)
		if city ~= nil then
			local iNumToSet = city:GetNumBuilding(foodBuilding) + 2
			city:SetNumRealBuilding(foodBuilding, iNumToSet)
		end
	end
end
GameEvents.ReligionFounded.Add(Piety_AddHolyCityFoodOnFound)

-- City of God: free Great Prophet when this Reformation belief is picked. It is UNIT_COG_PROPHET, the Great Prophet
-- with FoundReligion off: it can spread or build a Holy Site but cannot enhance the religion.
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
			player:InitUnit(GameInfoTypes["UNIT_COG_PROPHET"], pCity:GetX(), pCity:GetY())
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
local function rememberHooverCity(plotX, plotY)
	for _, v in ipairs(hooverCities) do
		if v[1] == plotX and v[2] == plotY then
			return
		end
	end
	table.insert(hooverCities, {plotX, plotY})
end

function addHoover(playerID, cityID, buildingID)

	local building = GameInfo.Buildings[buildingID]
    if building.Type == "BUILDING_HYDRO_WONDER" then
		local player = Players[playerID]
		local city = player:GetCityByID(cityID)
		if city ~= nil then
			city:SetNumRealBuilding(riverHammers, 1)
			rememberHooverCity(city:GetX(), city:GetY())
		end
	end
end

GameEvents.CityConstructed.Add(addHoover)

function fillHooverTable()
	for playerID, player in pairs(Players) do
		for city in player:Cities() do
			if city:GetNumBuilding(buildingHoover) > 0 then
				rememberHooverCity(city:GetX(), city:GetY())
			end
		end
	end
end

Events.SequenceGameInitComplete.Add(fillHooverTable)


-- hoover dam alternates river hammers and river gold
function HooverHammerSwitch(playerID)
	local player = Players[playerID]
	local stillStanding = {}

	for _, v in ipairs(hooverCities) do
		local plot = Map.GetPlot(v[1], v[2])
		-- The city can have been razed or the wonder destroyed since it went on this list
		local city = plot and plot:GetPlotCity()
		if city ~= nil and city:GetNumBuilding(buildingHoover) > 0 then
			table.insert(stillStanding, v)
			if city:GetOwner() == playerID and player ~= nil then
				local countHammerBuilding = city:GetNumBuilding(riverHammers)
				local countGoldBuilding = city:GetNumBuilding(riverGold)
				city:SetNumRealBuilding(riverHammers, countGoldBuilding)
				city:SetNumRealBuilding(riverGold, countHammerBuilding)
			end
		end
	end

	hooverCities = stillStanding
end

GameEvents.PlayerDoTurn.Add(HooverHammerSwitch)

-- Snow attrition is now Terrains.TurnDamage / TurnDamageObsoleteTech / TurnDamageGameOption,
-- applied in CvUnit::doTurn beside the feature turn damage so a unit it kills dies properly.

function FourYearPlanBuildingConstructed(playerId, cityId)
	local player = Players[playerId]
	local fourYearPlanID = GameInfoTypes["POLICY_FOUR_YEAR_PLAN"]
	-- the policy row is commented out in CIV5Units.xml, so the ID can be nil
	if fourYearPlanID and player:HasPolicy(fourYearPlanID) then
		local city = player:GetCityByID(cityId)
		local numBuildings = city:GetNumBuilding(GameInfoTypes["BUILDING_FOUR_YEAR_PLAN_GOLD"])
		city:SetNumRealBuilding(GameInfoTypes["BUILDING_FOUR_YEAR_PLAN_GOLD"], numBuildings + 1)
	end
end

GameEvents.CityConstructed.Add(FourYearPlanBuildingConstructed)

-- Fascist Art is now Policies.GreatGeneralFreeUnitClass, handed out in
-- CvPlayer::createGreatGeneral. That is the only route a General is earned, so the old
-- UnitSetXY listener and its gifted-General heuristic are gone.


-- The per-city science penalty is now the SCIENCE_PENALTY_PER_EXTRA_CITY define, applied live
-- in CvCity::GetEmpireSizeYieldPenalty. Stamping it on founding left it wrong after a
-- conquest, a razing or a city lost.

-- Golem Sacrifice Notifications
-- Author: GitHub Copilot
-- Shows notifications to all players when Golem sacrifice buildings are completed

function GolemSacrificeNotification(playerID, cityID, buildingID)
    local player = Players[playerID]
    local city = player:GetCityByID(cityID)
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
        
    end
end

-- Hook the function to building construction events
GameEvents.CityConstructed.Add(GolemSacrificeNotification)

-- Fertility Rites Pantheon City Growth Reward
local fertilityRitesBeliefID = GameInfoTypes["BELIEF_FERTILITY_RITES"]
local fertilityRitesFaithReward = 7
local pantheonReligionID = GameInfoTypes["RELIGION_PANTHEON"]
local function ReligionHasFertilityRites(religionID)
	if not religionID or religionID == -1 or religionID == pantheonReligionID then
		return false
	end

	local beliefs = Game.GetBeliefsInReligion(religionID)
	for _, beliefID in ipairs(beliefs) do
		if beliefID == fertilityRitesBeliefID then
			return true
		end
	end

	return false
end

local function PlayerHasFertilityRites(player, city)
	if not player or not player:IsAlive() then
		return false
	end

	if not city then
		return false
	end

	local pantheonBelief = player:GetBeliefInPantheon()
	if pantheonBelief and pantheonBelief ~= -1 and pantheonBelief == fertilityRitesBeliefID then
		local majorityReligion = city:GetReligiousMajority()
		if majorityReligion == pantheonReligionID or majorityReligion == -1 then
			return true
		end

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
		return
	end


	local hasFertilityRites = PlayerHasFertilityRites(owner, city)
	if not hasFertilityRites then
		local majorityReligion = city:GetReligiousMajority()
		if ReligionHasFertilityRites(majorityReligion) then
			hasFertilityRites = true
		end
	end

	if not hasFertilityRites then
		return
	end

	owner:ChangeFaith(fertilityRitesFaithReward)
	owner:ChangeReligionYieldTimes100(YieldTypes.YIELD_FAITH, fertilityRitesFaithReward * 100)

	if owner:IsHuman() and ownerID == Game.GetActivePlayer() then
		local hexPosition = ToHexFromGrid(Vector2(city:GetX(), city:GetY()))
		local worldPosition = HexToWorld(hexPosition)
		Events.AddPopupTextEvent(worldPosition, Locale.ConvertTextKey("[COLOR_YIELD_FAITH]+{1_Num}[ENDCOLOR] [ICON_PEACE]", fertilityRitesFaithReward))
	end

end

GameEvents.SetPopulation.Add(GrantFertilityRitesGrowthFaith)

-- Futurism is now Policy_GoldenAgeTurnsFromGreatPerson, applied in
-- CvCityCitizens::DoSpawnGreatPerson. It used to change Golden Age turns from
-- Events.SerialEventUnitCreated, a per-client event, which can desync a multiplayer game.

-- Autocracy Workers ignoring terrain is now PolicyBranchTypes.WorkerIgnoreTerrainCost, read live
-- in CvUnit::ignoreTerrainCost. No dummy policy, no per-turn unit sweep, and a Worker given
-- away loses it because the check follows the current owner.


-- Federalism (Freedom Tier 3)
-- Most of the tenet is XML (Policy_BuildingClass* rows and CapitalGrowthMod). Three effects have no
-- per-building policy table, so a hidden building carries each one in the city that holds the wonder:
-- Heroic Epic +30 Experience, National Epic +25% Great People, Hermitage +25% Culture.
-- The sync both adds and removes, so it is safe to run any time: a wonder lost with its city, rebuilt
-- elsewhere, or the tenet lost to an ideology switch (no Lua hook; caught on the next PlayerDoTurn).
local iFederalismPolicy = GameInfoTypes["POLICY_FEDERALISM"]
local tFederalismDummies = {}
for _, pair in ipairs({
	{ "BUILDINGCLASS_HEROIC_EPIC", "BUILDING_FEDERALISM_HEROIC_EPIC" },
	{ "BUILDINGCLASS_NATIONAL_EPIC", "BUILDING_FEDERALISM_NATIONAL_EPIC" },
	{ "BUILDINGCLASS_HERMITAGE", "BUILDING_FEDERALISM_HERMITAGE" },
}) do
	local tWonders = {}
	-- every building of the class, so a civ's unique replacement counts too
	for row in GameInfo.Buildings{ BuildingClass = pair[1] } do
		table.insert(tWonders, row.ID)
	end
	table.insert(tFederalismDummies, { wonders = tWonders, dummy = GameInfoTypes[pair[2]] })
end

function Federalism_Sync(playerID)
	local player = Players[playerID]
	if iFederalismPolicy == nil or player == nil or not player:IsAlive() then
		return
	end

	local bHasPolicy = player:HasPolicy(iFederalismPolicy)
	for pCity in player:Cities() do
		for _, entry in ipairs(tFederalismDummies) do
			local iWant = 0
			if bHasPolicy then
				for _, iWonder in ipairs(entry.wonders) do
					if pCity:GetNumBuilding(iWonder) > 0 then
						iWant = 1
						break
					end
				end
			end
			if pCity:GetNumRealBuilding(entry.dummy) ~= iWant then
				pCity:SetNumRealBuilding(entry.dummy, iWant)
			end
		end
	end
end

GameEvents.PlayerAdoptPolicy.Add(Federalism_Sync)
GameEvents.CityConstructed.Add(Federalism_Sync)
GameEvents.PlayerDoTurn.Add(Federalism_Sync)
function Federalism_OnCityCaptured(oldOwnerID, bCapital, iX, iY, newOwnerID)
	Federalism_Sync(oldOwnerID)
	Federalism_Sync(newOwnerID)
end
GameEvents.CityCaptureComplete.Add(Federalism_OnCityCaptured)
