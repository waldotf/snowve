include("snowveutilities.lua")

local VARIANT_OPTION_TYPES = {
	"GAMEOPTION_VARIANT_BRAIN_DRAIN",
	"GAMEOPTION_VARIANT_COLLECTIVE_RESEARCH",
	"GAMEOPTION_VARIANT_INDUSTRIALIZATION",
	"GAMEOPTION_VARIANT_DISRUPTIVE_TECHNOLOGY",
	"GAMEOPTION_VARIANT_ANTI_MOUNTED_DRILL",
}

local iNumCityPlots = GameDefines.NUM_CITY_PLOTS or 37
local iMaxMajorCivs = GameDefines.MAX_MAJOR_CIVS or 22

local iImprovementPasture = GameInfoTypes["IMPROVEMENT_PASTURE"]
local iResourceCoal = GameInfoTypes["RESOURCE_COAL"]
local iResourceOil = GameInfoTypes["RESOURCE_OIL"]
local iBuildingClassWorkshop = GameInfoTypes["BUILDINGCLASS_WORKSHOP"]
local iBuildingClassFactory = GameInfoTypes["BUILDINGCLASS_FACTORY"]
local iSciencePenaltyBuilding = GameInfoTypes["BUILDING_CITY_SCIENCE_PENALTY"]

local tWorkshopBuildings = {}
local tFactoryBuildings = {}
for building in GameInfo.Buildings() do
	if building.BuildingClass == "BUILDINGCLASS_WORKSHOP" then
		tWorkshopBuildings[#tWorkshopBuildings + 1] = building.ID
	elseif building.BuildingClass == "BUILDINGCLASS_FACTORY" then
		tFactoryBuildings[#tFactoryBuildings + 1] = building.ID
	end
end

local function IsVariantsEnabled()
	for _, optionType in ipairs(VARIANT_OPTION_TYPES) do
		if Game.IsOption(optionType) then
			return true
		end
	end
	return false
end

local function IsVariantOptionEnabled(optionType)
	return IsVariantsEnabled() and Game.IsOption(optionType)
end

local function IsMajorPlayer(player)
	return player and player:IsAlive() and not player:IsMinorCiv() and not player:IsBarbarian()
end

local function CityHasAnyBuilding(city, tBuildingIds)
	for _, buildingID in ipairs(tBuildingIds) do
		if city:IsHasBuilding(buildingID) then
			return true
		end
	end
	return false
end

local function RemoveAllBuildings(city, tBuildingIds)
	for _, buildingID in ipairs(tBuildingIds) do
		if city:IsHasBuilding(buildingID) then
			city:SetNumRealBuilding(buildingID, 0)
		end
	end
end

local function CountCityPastures(city, iPlayer)
	local iCount = 0
	for iPlotIndex = 0, iNumCityPlots - 1 do
		local pPlot = city:GetCityIndexPlot(iPlotIndex)
		if pPlot and pPlot:GetOwner() == iPlayer and pPlot:GetImprovementType() == iImprovementPasture then
			iCount = iCount + 1
		end
	end
	return iCount
end

local function CityBordersTeammate(city, iPlayer, iTeam)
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

local function CountOutgoingCaravans(player, city)
	local iNumRoutes = 0
	for _, tradeRoute in ipairs(player:GetTradeRoutes()) do
		if tradeRoute.FromCity == city and tradeRoute.Domain == DomainTypes.DOMAIN_LAND then
			iNumRoutes = iNumRoutes + 1
		end
	end
	return iNumRoutes
end

local function RefreshPlayerVariants(iPlayer)
	if not IsVariantsEnabled() then
		return
	end

	local player = Players[iPlayer]
	if not IsMajorPlayer(player) then
		return
	end

	local iTeam = player:GetTeam()
	local iTotalCulture = 0
	local iTotalGold = 0
	local bHasCoal = player:GetNumResourceAvailable(iResourceCoal, true) > 0
	local bBrainDrain = IsVariantOptionEnabled("GAMEOPTION_VARIANT_BRAIN_DRAIN")
	local bCollectiveResearch = IsVariantOptionEnabled("GAMEOPTION_VARIANT_COLLECTIVE_RESEARCH") and not bBrainDrain

	local iCityCount = player:GetNumCities()
	local iSciencePenalty = 0
	if bBrainDrain then
		iSciencePenalty = math.max(0, (iCityCount - 1) * 2)
	elseif bCollectiveResearch then
		iSciencePenalty = 0
	end

	for city in player:Cities() do
		if iSciencePenaltyBuilding then
			city:SetNumRealBuilding(iSciencePenaltyBuilding, iSciencePenalty)
		end

		if not bHasCoal and CityHasAnyBuilding(city, tFactoryBuildings) then
			RemoveAllBuildings(city, tFactoryBuildings)
		end

		if CityHasAnyBuilding(city, tWorkshopBuildings) then
			city:ChangeProduction(1)
		end

		iTotalCulture = iTotalCulture + CountCityPastures(city, iPlayer)
		iTotalCulture = iTotalCulture + math.floor(city:GetPopulation() / 5)

		if city:Plot() and city:Plot():IsCoastalLand() then
			iTotalCulture = iTotalCulture + 2
		end

		if player:IsCapitalConnectedToCity(city) then
			iTotalCulture = iTotalCulture + 1
			iTotalGold = iTotalGold + 1
		end

		if CountOutgoingCaravans(player, city) > 0 then
			iTotalCulture = iTotalCulture + 1
			iTotalGold = iTotalGold + 2
		end

		if city:GetGarrisonedUnit() then
			iTotalCulture = iTotalCulture + math.floor(city:GetStrengthValue() / 15)
		end

		if CityBordersTeammate(city, iPlayer, iTeam) then
			iTotalCulture = iTotalCulture + 1
		end
	end

	if iTotalCulture > 0 then
		player:ChangeJONSCulture(iTotalCulture)
	end

	if iTotalGold > 0 then
		player:ChangeGold(iTotalGold)
	end
end

local function GameVariantsOnPlayerDoTurn(iPlayer)
	RefreshPlayerVariants(iPlayer)
end

local function GameVariantsOnCityTrained(iPlayer, iCityID, iUnitType)
	if not IsVariantsEnabled() then
		return
	end

	local player = Players[iPlayer]
	if IsMajorPlayer(player) and iUnitType ~= -1 then
		player:ChangeJONSCulture(2)
	end
end

local function GameVariantsOnCityConstructed(iPlayer, iCityID, iBuildingType)
	if not IsVariantsEnabled() then
		return
	end

	local player = Players[iPlayer]
	if not IsMajorPlayer(player) then
		return
	end

	local city = player:GetCityByID(iCityID)
	if not city then
		return
	end

	local building = GameInfo.Buildings[iBuildingType]
	if building and building.BuildingClass == "BUILDINGCLASS_FACTORY" then
		if player:GetNumResourceAvailable(iResourceCoal, true) <= 0 then
			city:SetNumRealBuilding(iBuildingType, 0)
			if player:IsHuman() then
				player:AddNotification(
					NotificationTypes.NOTIFICATION_GENERIC,
					"Factory construction requires [ICON_RES_COAL] Coal while Game Variants is enabled.",
					"Factory Removed",
					city:GetX(),
					city:GetY(),
					iBuildingType
				)
			end
		end
	end

	RefreshPlayerVariants(iPlayer)
end

local function GameVariantsOnCityFounded(iPlayer)
	RefreshPlayerVariants(iPlayer)
end

local function GameVariantsOnTeamTechResearched()
	if not IsVariantsEnabled() then
		return
	end

	for iPlayer = 0, iMaxMajorCivs - 1 do
		RefreshPlayerVariants(iPlayer)
	end
end

local function GameVariantsCapOilNodes()
	if not IsVariantsEnabled() then
		return
	end

	if not iResourceOil then
		return
	end

	for iPlot = 0, Map.GetNumPlots() - 1 do
		local pPlot = Map.GetPlotByIndex(iPlot)
		if pPlot and pPlot:GetResourceType(-1) == iResourceOil then
			local iAmount = pPlot:GetNumResource()
			if iAmount > 5 then
				pPlot:SetNumResource(iResourceOil, 5)
			end
		end
	end
end

GameEvents.PlayerDoTurn.Add(GameVariantsOnPlayerDoTurn)
GameEvents.CityTrained.Add(GameVariantsOnCityTrained)
GameEvents.CityConstructed.Add(GameVariantsOnCityConstructed)
GameEvents.PlayerCityFounded.Add(GameVariantsOnCityFounded)
GameEvents.TeamSetHasTech.Add(GameVariantsOnTeamTechResearched)
Events.SequenceGameInitComplete.Add(GameVariantsCapOilNodes)
