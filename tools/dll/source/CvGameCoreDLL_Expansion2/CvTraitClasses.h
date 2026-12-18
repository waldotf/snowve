/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#pragma once

#ifndef CIV5_TRAIT_CLASSES_H
#define CIV5_TRAIT_CLASSES_H

struct FreeResourceXCities
{
	FreeResourceXCities():
		m_iNumCities(0),
		m_iResourceQuantity(0)
	{};

	int m_iNumCities;
	int m_iResourceQuantity;
};

#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
struct TraitTechResourceSpawn
{
	TraitTechResourceSpawn():
		m_eTech(NO_TECH),
		m_eResource(NO_RESOURCE)
	{};

	TechTypes m_eTech;
	ResourceTypes m_eResource;
};
#endif

struct MayaBonusChoice
{
	MayaBonusChoice():
		m_eUnitType(NO_UNIT),
		m_iBaktunJustFinished(0)
	{};

	MayaBonusChoice(const MayaBonusChoice& in)
	{
		m_eUnitType = in.m_eUnitType;
		m_iBaktunJustFinished = in.m_iBaktunJustFinished;
	};

	UnitTypes m_eUnitType;
	int m_iBaktunJustFinished;
};

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvTraitEntry
//!  \brief		A single entry in the trait XML file
//
//!  Key Attributes:
//!  - Used to be called CvTraitInfo
//!  - Populated from XML\Civilizations\CIV5Traits.xml
//!  - Array of these contained in CvTraitXMLEntries class
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvTraitEntry: public CvBaseInfo
{
public:
	CvTraitEntry(void);
	~CvTraitEntry(void);

	int GetLevelExperienceModifier() const;
	int GetGreatPeopleRateModifier() const;
	int GetGreatScientistRateModifier() const;
	int GetGreatGeneralRateModifier() const;
	int GetGreatGeneralExtraBonus() const;
	int GetGreatPersonGiftInfluence() const;
	int GetMaxGlobalBuildingProductionModifier() const;
	int GetMaxTeamBuildingProductionModifier() const;
	int GetMaxPlayerBuildingProductionModifier() const;
	int GetCityUnhappinessModifier() const;
	int GetPopulationUnhappinessModifier() const;
	int GetBuildingClassLocalPopulationUnhappinessModifier(BuildingClassTypes eBuildingClass) const;
	int GetCityStateBonusModifier() const;
	int GetCityStateFriendshipModifier() const;
	int GetCityStateCombatModifier() const;
	int GetLandBarbarianConversionPercent() const;
	int GetLandBarbarianConversionExtraUnits() const;
	int GetSeaBarbarianConversionPercent() const;
	int GetCapitalBuildingModifier() const;
	int GetPlotBuyCostModifier() const;
	int GetPlotCultureCostModifier() const;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	int GetSciencePerGreatPersonBorn() const;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	int GetNumTurnsBeforeMinorAlliesRefuseBribes() const;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	int GetGoldenAgeTileBonusFaith() const;
#endif
	int GetCultureFromKills() const;
	int GetFaithFromKills() const;
	int GetCityCultureBonus() const;
	int GetCapitalThemingBonusModifier() const;
	int GetPolicyCostModifier() const;
	int GetCityConnectionTradeRouteChange() const;
	int GetWonderProductionModifier() const;
	int GetPlunderModifier() const;
	int GetImprovementMaintenanceModifier() const;
	int GetGoldenAgeDurationModifier() const;
	int GetGoldenAgeMoveChange() const;
	int GetGoldenAgeCombatModifier() const;
	int GetGoldenAgeTourismModifier() const;
	int GetGoldenAgeGreatArtistRateModifier() const;
	int GetGoldenAgeGreatMusicianRateModifier() const;
	int GetGoldenAgeGreatWriterRateModifier() const;
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	int GetGoldenAgeCultureModifier() const;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	int GetProphetFaithCostModifier() const;
#endif
#ifdef SKIRM_TOKUGAWA
	int GetForeignTradeRouteGoldChange() const { return m_iForeignTradeRouteGoldChange; }
	int GetInternalTradeRouteBuildingYield(const CvCity& kCity, YieldTypes eYield) const;
#endif
	// Skirm TraitReformation
	bool IsReligionEnhanceReformation() const;
#ifdef SKIRM_AKSUM
	bool IsSpreadFoundedReligionFully() const;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	bool IsGrowthExpansion() const;
#endif
#ifdef SKIRM_NOFOODLOSS
	bool IsNoFoodLoss() const;
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	bool IsFriendlyForestDoubleMove() const;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	bool IsAdjacentFriendlyFormationBonus() const;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	bool IsDoubleSpecialistUnhappiness() const;
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	bool IsExpandMining() const;
#endif
#ifdef SKIRM_NEBRASKA
	bool IsNebraskaFarms() const;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	bool IsCityAdjacentFreshWater() const;
#endif
#ifdef SKIRM_TRAIT_MOORS
	bool IsMoors() const;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	bool IsRevealNonTeamTrebuchets() const;
#endif
#ifdef SKIRM_BOLIVIA_UA
	bool IsGreatPersonMineYield() const;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	bool IsCityCaptureProdRedistribution() const;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	bool IsFirstCaptureGoldenAge() const;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	bool IsFreeNationalWonderPrereqBuildingsOnTech() const;
#endif
#ifdef SKIRM_RANDOM_UA
	bool IsRandomUA() const;
	bool IsExcludeFromRandomUA() const;
#endif
	int GetExtraEmbarkMoves() const;
	int GetFreeUnitClassType() const;
	int GetNaturalWonderFirstFinderGold() const;
	int GetNaturalWonderSubsequentFinderGold() const;
	int GetNaturalWonderYieldModifier() const;
	int GetNaturalWonderHappinessModifier() const;
	int GetNearbyImprovementCombatBonus() const;
	int GetNearbyImprovementBonusRange() const;
	int GetCultureBuildingYieldChange() const;
	int GetCombatBonusVsHigherTech() const;
	int GetCombatBonusVsLargerCiv() const;
	int GetLandUnitMaintenanceModifier() const;
	int GetNavalUnitMaintenanceModifier() const;
	int GetRazeSpeedModifier() const;
	int GetDOFGreatPersonModifier() const;
	int GetLuxuryHappinessRetention() const;
	int GetExtraHappinessPerLuxury() const; // NQMP GJS - New Netherlands UA
	int GetExtraSpies() const;
	int GetGreatWriterCultureModifier() const;
	int GetStartingDefenseUnitChange() const;
	int GetRoadConnectedCityYieldChange(int i) const;
	int GetRailroadConnectedCityYieldChange(int i) const;
	int GetYieldFromKillsNearBorders(int i) const;
	BuildingClassTypes GetSequenceUnitBuildingClass() const;
	BuildingTypes GetSequenceUnitMarkBuilding() const;
	const std::vector<UnitClassTypes>& GetSequenceUnits() const;
	int GetHappinessPerReligion() const; // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	float GetTrainedUnitXPPerFaithPerTurn() const;
#endif
	int GetUnresearchedTechBonusFromKills() const;
	int GetExtraFoundedCityTerritoryClaimRange() const;
	int GetFreeSocialPoliciesPerEra() const;
	int GetNumTradeRoutesModifier() const;
	int GetTradeRouteResourceModifier() const;
	int GetUniqueLuxuryCities() const;
	int GetUniqueLuxuryQuantity() const;
	int GetWorkerSpeedModifier() const;
	int GetAfraidMinorPerTurnInfluence() const;
	int GetLandTradeRouteRangeBonus() const;
	int GetTradeReligionModifier() const;
	int GetTradeBuildingModifier() const;
#ifdef SKIRM_MOROCCO
	int GetInternalTradeGoldYieldChange() const;
	int GetInternalTradeCultureYieldChange() const;
#endif
#ifdef SKIRM_ICELAND_UA
	int GetSameTypeProductionModifier() const;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	int GetTrainedUnitExtraMoves() const;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	int GetEarlyGameExtraMoves() const;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	int GetEnemyForestAttrition() const;
#endif
#ifdef SKIRM_ENGLAND
	int GetCivilianExtraMoves() const;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	int GetCivilianOwnBorderExtraMoves() const;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	int GetCombatModifierPerAdjacentDifferentType() const;
#endif
#ifdef SKIRM_BAVARIA_UA
	int GetWonderCompletionCulturePercent() const;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	int GetCulturePerRevealedCapitalCulture() const;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	int GetGoldPerCapitalPassingTradeRoute() const;
	int GetGoldPerNonCapitalPassingTradeRoute() const;
#endif
	int GetFoodFromChops() const;
	int GetProdFromChops() const;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	int GetWLTKDProductionModifier() const;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	int GetWLTKDCulture() const;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	int GetLuxuryPlotProductionPopulation() const;
#endif
#ifdef SKIRM_MISSOURI
	int GetStarvingProductionModifier() const;
#endif
#ifdef SKIRM_FORTIFICATION
	int GetFortificationModifier() const;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	int GetCityFoundBuildingProductionBurst() const;
#endif
	
	// Here we insert usefull new table entries to smooth out existing code (From the Community-Patch DLL) ~EAP
	TechTypes GetFreeBuildingPrereqTech() const; 
	TechTypes GetCapitalFreeBuildingPrereqTech() const;
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	TechTypes GetEnhancedImprovementYieldTech() const;
	int GetEnhancedImprovementYieldChange(int i, int j) const;
#endif

#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	UnitTypes GetYieldSettleUnit() const;
#endif
	TechTypes GetFreeUnitPrereqTech() const;
	ImprovementTypes GetCombatBonusImprovement() const;
	BuildingTypes GetFreeBuilding() const;
	BuildingTypes GetFreeCapitalBuilding() const;
#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
	/// BuildingType granted as a free building in the current capital only (Traits.FreeBuildingCapital); moves when capital changes.
	BuildingTypes GetFreeBuildingCapital() const;
#endif
	BuildingTypes GetFreeBuildingOnConquest() const;
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	PromotionTypes GetLowestTeamMilitaryPromotion() const;
#endif

	bool IsFightWellDamaged() const;
	bool IsMoveFriendlyWoodsAsRoad() const;
	bool IsFasterAlongRiver() const;
	bool IsFasterInHills() const;
	bool IsEmbarkedAllWater() const;
	bool IsEmbarkedToLandFlatCost() const;
	bool IsNoHillsImprovementMaintenance() const;
	bool IsTechBoostFromCapitalScienceBuildings() const;
	bool IsStaysAliveZeroCities() const;
	bool IsFaithFromUnimprovedForest() const;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	bool IsSeaTradeRoutesArePlunderImmune() const;
#endif
	// NQMP GJS - New France UA begin
	bool IsEarnsGreatPersonOnSlotOrGuild() const;
	bool IsHasBuiltWritersGuild() const;
	void SetHasBuiltWritersGuild(bool hasBuilt);
	bool IsHasBuiltArtistsGuild() const;
	void SetHasBuiltArtistsGuild(bool hasBuilt);
	bool IsHasBuiltMusiciansGuild() const;
	void SetHasBuiltMusiciansGuild(bool hasBuilt);
	// NQMP GJS - New France UA end

	bool IsBonusReligiousBelief() const;
	bool IsAbleToAnnexCityStates() const;
	bool IsCrossesMountainsAfterGreatGeneral() const;
	bool IsMayaCalendarBonuses() const;
	bool IsNoAnnexing() const;
	bool IsTechFromCityConquer() const;
	bool IsUniqueLuxuryRequiresNewArea() const;
	bool IsRiverTradeRoad() const;
	bool IsAngerFreeIntrusionOfCityStates() const;

	const char* getShortDescription() const;
	void setShortDescription(const char* szVal);

	// Arrays
	int GetExtraYieldThreshold(int i) const;
	int GetResourceYieldChanges(int i, int j) const; // Skirm TraitResourceYields
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	int GetTerrainYieldChanges(int i, int j) const;
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	int GetFeatureYieldChanges(int i, int j) const;
#endif
	int GetRouteMovementChange(int i) const; // Skirm TraitRoad
	int GetYieldChange(int i) const;
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	int GetCapitalYieldChange(int i) const;
	int GetCapitalEraYieldChange(int i, int j) const;
	int GetCapitalTechYieldChange(int i, int j) const;
	int GetCityYieldChange(int i) const;
	int GetCityEraYieldChange(int i, int j) const;
	int GetCityTechYieldChange(int i, int j) const;
#endif
	int GetYieldChangeStrategicResources(int i) const;
	int GetYieldChangeLuxuryResources(int i) const; // NQMP GJS - New Netherlands UA
	int GetYieldChangeNaturalWonder(int i) const;
#ifdef LEKMOD_GEORGIA
	int GetBuildingCostOverride(int i, int j) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	bool IsBuildingConstructionAllowed(int i) const;
#endif
	int GetYieldChangePerTradePartner(int i) const;
	int GetYieldChangeIncomingTradeRoute(int i) const;
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	int GetInternalTradeRouteYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	int GetCityYieldChangePerForeignTradeRoute(int i) const;
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	int GetRiverCityYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	int GetBorderCivCityYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	int GetOwnBorderCityYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	int GetGreatWorkYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	int GetGoldSpentYieldChange(int i) const;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	int GetMajorityReligionYieldModifier(int i) const;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	int GetMajorityReligionPopulationLoss() const;
#endif
#ifdef SKIRM_TRAIT_MOURNING
	int GetMourningInterval() const;
	int GetMourningTurns() const;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	int GetForeignConversionHolyCityPopulation() const;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	int GetFirstTwoExpandCitiesPopulation() const;
#endif
	int GetYieldModifier(int i) const;
	int GetStrategicResourceQuantityModifier(int i) const;
	int GetYieldChangePerImportedLuxury(int i) const;
	int GetYieldChangePerExportedLuxury(int i) const;
	int GetObsoleteTech() const;
	int GetPrereqTech() const;
	int GetResourceQuantityModifier(int i) const;
	int GetMovesChangeUnitCombat(const int unitCombatID) const;
	int GetMaintenanceModifierUnitCombat(const int unitCombatID) const;
	int GetImprovementYieldChanges(ImprovementTypes eIndex1, YieldTypes eIndex2) const;
	//Skirm TraitNoFreshWater
	int GetImprovementYieldChangesNoFreshWater(ImprovementTypes eIndex1, YieldTypes eIndex2) const;
	int GetSpecialistYieldChanges(SpecialistTypes eIndex1, YieldTypes eIndex2) const;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	int GetBuildingClassYieldChange(int i, int j) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	int GetBuildingClassHappiness(int i) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	int GetBuildingClassProductionModifier(int i) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	bool IsBuildingClassFaithPurchaseEnabled(int i) const;
#endif
#ifdef SKIRM_GERMANY
	int GetBuildingClassCompletionYieldBurstPercent(int i, int j) const;
#endif
	int GetUnimprovedFeatureYieldChanges(FeatureTypes eIndex1, YieldTypes eIndex2) const;
	FreeResourceXCities GetFreeResourceXCities(ResourceTypes eResource) const;
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	const std::vector<TraitTechResourceSpawn>& GetTechResourceSpawns() const;
#endif

	bool IsFreePromotionUnitCombat(const int promotionID, const int unitCombatID) const;
	bool IsObsoleteByTech(TeamTypes eTeam) const;
	bool IsEnabledByTech(TeamTypes eTeam) const;

	bool NoTrain(UnitClassTypes eUnitClassType);

	//Skirm_LekmodNoBuild
	bool NoBuildImprovements(ImprovementTypes eImprovement);

	virtual bool CacheResults(Database::Results& kResults, CvDatabaseUtility& kUtility);

protected:
	int m_iLevelExperienceModifier;
	int m_iGreatPeopleRateModifier;
	int m_iGreatScientistRateModifier;
	int m_iGreatGeneralRateModifier;
	int m_iGreatGeneralExtraBonus;
	int m_iGreatPersonGiftInfluence;
	int m_iMaxGlobalBuildingProductionModifier;
	int m_iMaxTeamBuildingProductionModifier;
	int m_iMaxPlayerBuildingProductionModifier;
	int m_iCityUnhappinessModifier;
	int m_iPopulationUnhappinessModifier;
	int m_iCityStateBonusModifier;
	int m_iCityStateFriendshipModifier;
	int m_iCityStateCombatModifier;
	int m_iLandBarbarianConversionPercent;
	int m_iLandBarbarianConversionExtraUnits;
	int m_iSeaBarbarianConversionPercent;
	int m_iCapitalBuildingModifier;
	int m_iPlotBuyCostModifier;
	int m_iPlotCultureCostModifier;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	int m_iSciencePerGreatPersonBorn;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	int m_iNumTurnsBeforeMinorAlliesRefuseBribes;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	int m_iGoldenAgeTileBonusFaith;
#endif

	int m_iCultureFromKills;
	int m_iFaithFromKills;
	int m_iCityCultureBonus;
	int m_iCapitalThemingBonusModifier;
	int m_iPolicyCostModifier;
	int m_iCityConnectionTradeRouteChange;
	int m_iWonderProductionModifier;
	int m_iPlunderModifier;
	int m_iImprovementMaintenanceModifier;
	int m_iGoldenAgeDurationModifier;
	int m_iGoldenAgeMoveChange;
	int m_iGoldenAgeCombatModifier;
	int m_iGoldenAgeTourismModifier;
	int m_iGoldenAgeGreatArtistRateModifier;
	int m_iGoldenAgeGreatMusicianRateModifier;
	int m_iGoldenAgeGreatWriterRateModifier;
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	int m_iGoldenAgeCultureModifier;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	int m_iProphetFaithCostModifier;
#endif
#ifdef SKIRM_TOKUGAWA
	struct InternalTradeBuildingYield
	{
		BuildingClassTypes eBuildingClass;
		YieldTypes eYield;
		int iYield;
	};
	std::vector<InternalTradeBuildingYield> m_vInternalTradeBuildingYields;
	int m_iForeignTradeRouteGoldChange;
#endif
	int m_iObsoleteTech;
	int m_iPrereqTech;
	int m_iExtraEmbarkMoves;
	int m_iFreeUnitClassType;
	int m_iNaturalWonderFirstFinderGold;
	int m_iNaturalWonderSubsequentFinderGold;
	int m_iNaturalWonderYieldModifier;
	int m_iNaturalWonderHappinessModifier;
	int m_iNearbyImprovementCombatBonus;
	bool m_bReligionEnhanceReformation; // Skirm TraitReformation
#ifdef SKIRM_AKSUM
	bool m_bSpreadFoundedReligionFully;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	bool m_bGrowthExpansion; 
#endif
#ifdef SKIRM_NOFOODLOSS
	bool m_bNoFoodLoss;
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	bool m_bFriendlyForestDoubleMove;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	bool m_bAdjacentFriendlyFormationBonus;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	bool m_bDoubleSpecialistUnhappiness;
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	bool m_bIsExpandMining;
#endif
#ifdef SKIRM_NEBRASKA
	bool m_bIsNebraskaFarms;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	bool m_bCityAdjacentFreshWater;
#endif
#ifdef SKIRM_TRAIT_MOORS
	bool m_bIsMoors;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	bool m_bRevealNonTeamTrebuchets;
#endif
#ifdef SKIRM_BOLIVIA_UA
	bool m_bIsGreatPersonMineYield;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	bool m_bCityCaptureProdRedistribution;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	bool m_bFirstCaptureGoldenAge;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	bool m_bFreeNationalWonderPrereqBuildingsOnTech;
#endif
#ifdef SKIRM_RANDOM_UA
	bool m_bRandomUA;
	bool m_bExcludeFromRandomUA;
#endif
	int m_iNearbyImprovementBonusRange;
	int m_iCultureBuildingYieldChange;
	int m_iCombatBonusVsHigherTech;
	int m_iCombatBonusVsLargerCiv;
	int m_iLandUnitMaintenanceModifier;
	int m_iNavalUnitMaintenanceModifier;
	int m_iRazeSpeedModifier;
	int m_iDOFGreatPersonModifier;
	int m_iLuxuryHappinessRetention;
	int m_iExtraHappinessPerLuxury; // NQMP GJS - New Netherlands UA
	int m_iExtraSpies;
	int m_iGreatWriterCultureModifier;
	int m_iStartingDefenseUnitChange;
	int m_iHappinessPerReligion; // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	float m_fTrainedUnitXPPerFaithPerTurn;
#endif
	int m_iUnresearchedTechBonusFromKills;
	int m_iExtraFoundedCityTerritoryClaimRange;
	int m_iFreeSocialPoliciesPerEra;
	int m_iNumTradeRoutesModifier;
	int m_iTradeRouteResourceModifier;
	int m_iUniqueLuxuryCities;
	int m_iUniqueLuxuryQuantity;
	int m_iWorkerSpeedModifier;
	int m_iAfraidMinorPerTurnInfluence;
	int m_iLandTradeRouteRangeBonus;
	int m_iTradeReligionModifier;
	int m_iTradeBuildingModifier;
#ifdef SKIRM_MOROCCO
	int m_iInternalTradeGoldYieldChange;
	int m_iInternalTradeCultureYieldChange;
#endif
#ifdef SKIRM_ICELAND_UA
	int m_iSameTypeProductionModifier;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	int m_iTrainedUnitExtraMoves;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	int m_iEarlyGameExtraMoves;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	int m_iEnemyForestAttrition;
#endif
#ifdef SKIRM_ENGLAND
	int m_iCivilianExtraMoves;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	int m_iCivilianOwnBorderExtraMoves;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	int m_iCombatModifierPerAdjacentDifferentType;
#endif
#ifdef SKIRM_BAVARIA_UA
	int m_iWonderCompletionCulturePercent;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	int m_iCulturePerRevealedCapitalCulture;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	int m_iGoldPerCapitalPassingTradeRoute;
	int m_iGoldPerNonCapitalPassingTradeRoute;
#endif
	int m_iFoodFromChops;
	int m_iProdFromChops;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	int m_iWLTKDProductionModifier;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	int m_iWLTKDCulture;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	int m_iLuxuryPlotProductionPopulation;
#endif
#ifdef SKIRM_MISSOURI
	int m_iStarvingProductionModifier;
#endif
#ifdef SKIRM_FORTIFICATION
	int m_iFortificationModifier;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	int m_iCityFoundBuildingProductionBurst;
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	UnitTypes m_eYieldSettleUnit;
#endif
	TechTypes m_eFreeUnitPrereqTech;
	ImprovementTypes m_eCombatBonusImprovement;
	BuildingTypes m_eFreeBuilding;
	BuildingTypes m_eFreeCapitalBuilding;
#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
	BuildingTypes m_eFreeBuildingCapital;
#endif
	TechTypes m_eFreeBuildingPrereqTech;
	TechTypes m_eCapitalFreeBuildingPrereqTech;
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	TechTypes m_eEnhancedImprovementYieldTech;
#endif
	BuildingTypes m_eFreeBuildingOnConquest;
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	PromotionTypes m_eLowestTeamMilitaryPromotion;
#endif

	bool m_bFightWellDamaged;
	bool m_bMoveFriendlyWoodsAsRoad;
	bool m_bFasterAlongRiver;
	bool m_bFasterInHills;
	bool m_bEmbarkedAllWater;
	bool m_bEmbarkedToLandFlatCost;
	bool m_bNoHillsImprovementMaintenance;
	bool m_bTechBoostFromCapitalScienceBuildings;
	bool m_bStaysAliveZeroCities;
	bool m_bFaithFromUnimprovedForest;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	bool m_bSeaTradeRoutesArePlunderImmune;
#endif

	// NQMP GJS - New France UA begin
	bool m_bEarnsGreatPersonOnSlotOrGuild;
	bool m_bHasBuiltWritersGuild;
	bool m_bHasBuiltArtistsGuild;
	bool m_bHasBuiltMusiciansGuild;
	// NQMP GJS - New France UA end

	bool m_bBonusReligiousBelief;
	bool m_bAbleToAnnexCityStates;
	bool m_bCrossesMountainsAfterGreatGeneral;
	bool m_bMayaCalendarBonuses;
	bool m_bNoAnnexing;
	bool m_bTechFromCityConquer;
	bool m_bUniqueLuxuryRequiresNewArea;
	bool m_bRiverTradeRoad;
	bool m_bAngerFreeIntrusionOfCityStates;

	CvString m_strShortDescription;

	// Arrays
	int* m_paiExtraYieldThreshold;
	int* m_paiYieldChange;
#ifdef LEKMOD_GEORGIA
	int** m_ppiBuildingCostOverride;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	bool* m_pbBuildingConstructionAllowed;
#endif
	int* m_paiRoadConnectedCityYieldChange;
	int* m_paiRailroadConnectedCityYieldChange;
	int* m_paiYieldFromKillsNearBorders;
	BuildingClassTypes m_eSequenceUnitBuildingClass;
	BuildingTypes m_eSequenceUnitMarkBuilding;
	std::vector<UnitClassTypes> m_aeSequenceUnits;
	int* m_paiYieldChangeStrategicResources;
	int* m_paiYieldChangeLuxuryResources; // NQMP GJS - New Netherlands UA
	int* m_paiYieldChangeNaturalWonder;
	int** m_ppiResourceYieldChanges; // Skirm TraitResourceYieldChanges
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	int** m_ppiTerrainYieldChanges;
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	int** m_ppiFeatureYieldChanges;
#endif
	int* m_paiYieldChangePerTradePartner;
	int* m_paiYieldChangeIncomingTradeRoute;
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	int* m_paiInternalTradeRouteYieldChange;
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	int* m_paiCityYieldChangePerForeignTradeRoute;
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	int* m_paiRiverCityYieldChange;
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	int* m_paiBorderCivCityYieldChange;
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	int* m_paiOwnBorderCityYieldChange;
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	int* m_piGreatWorkYieldChange;
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	int* m_piGoldSpentYieldChange;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	int* m_paiMajorityReligionYieldModifier;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	int m_iMajorityReligionPopulationLoss;
#endif
#ifdef SKIRM_TRAIT_MOURNING
	int m_iMourningInterval;
	int m_iMourningTurns;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	int m_iForeignConversionHolyCityPopulation;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	int m_iFirstTwoExpandCitiesPopulation;
#endif
	std::vector<int> m_vBuildingClassLocalPopulationUnhappinessModifiers;
	int* m_paiYieldModifier;
	int* m_piStrategicResourceQuantityModifier;
	int* m_piResourceQuantityModifiers;
	int* m_piMovesChangeUnitCombats;
	int* m_piMaintenanceModifierUnitCombats;
	int* m_paiYieldChangePerImportedLuxury;
	int* m_paiYieldChangePerExportedLuxury;
	int* m_paiRouteMovementChange; // Skirm TraitRoad
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	std::pair<int**, size_t> m_ppiImprovementYieldChanges;
	std::pair<int**, size_t> m_ppiSpecialistYieldChanges;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	std::pair<int**, size_t> m_ppiBuildingClassYieldChanges;
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	std::pair<int**, size_t> m_ppiEnhancedImprovementYieldChanges;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	int* m_paiBuildingClassHappiness;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	int* m_paiBuildingClassProductionModifiers;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	bool* m_pbBuildingClassFaithPurchaseEnabled;
#endif
#ifdef SKIRM_GERMANY
	std::pair<int**, size_t> m_ppiBuildingClassCompletionYieldBurstPercents;
#endif
	std::pair<int**, size_t> m_ppiUnimprovedFeatureYieldChanges;
#else
	int** m_ppiImprovementYieldChanges;
	//Skirm TraitNoFreshWater
	int** m_ppiImprovementYieldChangesNoFreshWater;
	int** m_ppiSpecialistYieldChanges;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	int** m_ppiBuildingClassYieldChanges;
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	int** m_ppiEnhancedImprovementYieldChanges;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	int* m_paiBuildingClassHappiness;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	int* m_paiBuildingClassProductionModifiers;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	bool* m_pbBuildingClassFaithPurchaseEnabled;
#endif
#ifdef SKIRM_GERMANY
	int** m_ppiBuildingClassCompletionYieldBurstPercents;
#endif
	int** m_ppiUnimprovedFeatureYieldChanges;
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	int* m_piCapitalYieldChange;
	int** m_ppiCapitalEraYieldChange;
	int** m_ppiCapitalTechYieldChange;
	int* m_piCityYieldChange;
	int** m_ppiCityEraYieldChange;
	int** m_ppiCityTechYieldChange;
#endif
	std::multimap<int, int> m_FreePromotionUnitCombats;
	std::vector<FreeResourceXCities> m_aFreeResourceXCities;
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	std::vector<TraitTechResourceSpawn> m_vTechResourceSpawns;
#endif
	std::vector<bool> m_abNoTrainUnitClass;

	//Skirm_LekmodNoBuild
	std::vector<bool> m_abNoBuildImprovements;

private:
	CvTraitEntry(const CvTraitEntry&);
	CvTraitEntry& operator=(const CvTraitEntry&);
};

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvTraitXMLEntries
//!  \brief		Game-wide information about civilization traits
//
//! Key Attributes:
//! - Plan is it will be contained in CvGameRules object within CvGame class
//! - Populated from XML\GameInfo\CIV5Traits.xml
//! - Contains an array of CvTraitEntry from the above XML file
//! - One instance for the entire game
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvTraitXMLEntries
{
public:
	CvTraitXMLEntries(void);
	~CvTraitXMLEntries(void);

	// Accessor functions
	std::vector<CvTraitEntry*>& GetTraitEntries();
	int GetNumTraits();
	CvTraitEntry* GetEntry(int index);

	void DeleteArray();

private:
	std::vector<CvTraitEntry*> m_paTraitEntries;
};

#define SAFE_ESTIMATE_NUM_FREE_UNITS 5

struct FreeTraitUnit
{
#ifdef AUI_WARNING_FIXES
	UnitClassTypes m_iFreeUnit;
#else
	UnitTypes m_iFreeUnit;
#endif
	TechTypes m_ePrereqTech;
};

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvPlayerTraits
//!  \brief		Information about the traits of a player
//
//!  Key Attributes:
//!  - One instance for each player
//!  - Accessed by any class that needs to check trait info
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvPlayerTraits
{
public:
	CvPlayerTraits(void);
	~CvPlayerTraits(void);
	void Init(CvTraitXMLEntries* pTraits, CvPlayer* pPlayer);
	void Uninit();
	void Reset();
	void InitPlayerTraits();

	// Accessor functions
	bool HasTrait(TraitTypes eTrait) const;
#ifdef SKIRM_TOKUGAWA
	int GetForeignTradeRouteGoldChange() const;
	int GetInternalTradeRouteBuildingYield(const CvCity& kCity, YieldTypes eYield) const;
#endif
	int GetBuildingClassLocalPopulationUnhappinessModifier(BuildingClassTypes eBuildingClass) const;
#ifdef SKIRM_TRAIT_MOURNING
	int GetMourningInterval() const;
	int GetMourningTurns() const;
#endif
#ifdef SKIRM_RANDOM_UA
	TraitTypes GetRandomGrantedTrait() const;
	UnitClassTypes GetRandomGrantedUUClass() const;
	UnitTypes GetRandomGrantedUUType() const;
	BuildingClassTypes GetRandomGrantedUBClass() const;
	BuildingTypes GetRandomGrantedUBType() const;
	BuildingTypes GetEffectiveCivilizationBuilding(BuildingClassTypes eClass) const;
	UnitTypes GetEffectiveCivilizationUnit(UnitClassTypes eClass) const;
	bool HasCivilizationInfo() const;
	// Per-player copy of the civ's unit/building table with this player's random UU/UB.
	// NULL unless the player has the RandomUA trait. Several players of the same civ
	// must never share their picks, so the global CvCivilizationInfo stays untouched.
	CvCivilizationInfo* GetRandomUACivilizationInfo() const;
#endif
	int GetGreatPeopleRateModifier() const
	{
		return m_iGreatPeopleRateModifier;
	};
	int GetGreatScientistRateModifier() const
	{
		return m_iGreatScientistRateModifier;
	};
	int GetGreatGeneralRateModifier() const
	{
		return m_iGreatGeneralRateModifier;
	};
	int GetGreatGeneralExtraBonus() const
	{
		return m_iGreatGeneralExtraBonus;
	};
	int GetGreatPersonGiftInfluence() const
	{
		return m_iGreatPersonGiftInfluence;
	};
	int GetLevelExperienceModifier() const
	{
		return m_iLevelExperienceModifier;
	};
	int GetMaxGlobalBuildingProductionModifier() const
	{
		return m_iMaxGlobalBuildingProductionModifier;
	};
	int GetMaxTeamBuildingProductionModifier() const
	{
		return m_iMaxTeamBuildingProductionModifier;
	};
	int GetMaxPlayerBuildingProductionModifier() const
	{
		return m_iMaxPlayerBuildingProductionModifier;
	};
	int GetCityUnhappinessModifier() const
	{
		return m_iCityUnhappinessModifier;
	};
	int GetPopulationUnhappinessModifier() const
	{
		return m_iPopulationUnhappinessModifier;
	};
	int GetCityStateBonusModifier() const
	{
		return m_iCityStateBonusModifier;
	};
	int GetCityStateFriendshipModifier() const
	{
		return m_iCityStateFriendshipModifier;
	};
	int GetCityStateCombatModifier() const
	{
		return m_iCityStateCombatModifier;
	};
	int GetLandBarbarianConversionPercent() const
	{
		return m_iLandBarbarianConversionPercent;
	};
	int GetLandBarbarianConversionExtraUnits() const
	{
		return m_iLandBarbarianConversionExtraUnits;
	};
	int GetSeaBarbarianConversionPercent() const
	{
		return m_iSeaBarbarianConversionPercent;
	};
	int GetCapitalBuildingModifier() const
	{
		return m_iCapitalBuildingModifier;
	};
	int GetPlotBuyCostModifier() const
	{
		return m_iPlotBuyCostModifier;
	};
	int GetPlotCultureCostModifier() const
	{
		return m_iPlotCultureCostModifier;
	};
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	int GetSciencePerGreatPersonBorn() const
	{
		return m_iSciencePerGreatPersonBorn;
	}
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	int GetNumTurnsBeforeMinorAlliesRefuseBribes() const
	{
		return m_iNumTurnsBeforeMinorAlliesRefuseBribes;
	}
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	int GetGoldenAgeTileBonusFaith() const
	{
		return m_iGoldenAgeTileBonusFaith;
	}
#endif
	int GetCultureFromKills() const
	{
		return m_iCultureFromKills;
	};
	int GetFaithFromKills() const
	{
		return m_iFaithFromKills;
	};
	int GetCityCultureBonus() const
	{
		return m_iCityCultureBonus;
	};
	int GetCapitalThemingBonusModifier() const
	{
		return m_iCapitalThemingBonusModifier;
	}
	int GetPolicyCostModifier() const
	{
		return m_iPolicyCostModifier;
	};
	int GetCityConnectionTradeRouteChange() const
	{
		return m_iCityConnectionTradeRouteChange;
	};
	int GetWonderProductionModifier() const
	{
		return m_iWonderProductionModifier;
	};
	int GetPlunderModifier() const
	{
		return m_iPlunderModifier;
	};
	int GetImprovementMaintenanceModifier() const
	{
		return m_iImprovementMaintenanceModifier;
	};
	int GetGoldenAgeDurationModifier() const
	{
		return m_iGoldenAgeDurationModifier;
	};
	int GetGoldenAgeMoveChange() const
	{
		return m_iGoldenAgeMoveChange;
	};
	int GetGoldenAgeCombatModifier() const
	{
		return m_iGoldenAgeCombatModifier;
	};
	int GetGoldenAgeTourismModifier() const
	{
		return m_iGoldenAgeTourismModifier;
	};
	int GetGoldenAgeGreatArtistRateModifier() const
	{
		return m_iGoldenAgeGreatArtistRateModifier;
	};
	int GetGoldenAgeGreatMusicianRateModifier() const
	{
		return m_iGoldenAgeGreatMusicianRateModifier;
	};
	int GetGoldenAgeGreatWriterRateModifier() const
	{
		return m_iGoldenAgeGreatWriterRateModifier;
	};
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	int GetGoldenAgeCultureModifier() const
	{
		return m_iGoldenAgeCultureModifier;
	};
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	int GetProphetFaithCostModifier() const
	{
		return m_iProphetFaithCostModifier;
	};
#endif
	int GetExtraEmbarkMoves() const
	{
		return m_iExtraEmbarkMoves;
	};
	int GetFirstFreeUnit(TechTypes eTech);
	int GetNextFreeUnit();
	int GetNaturalWonderFirstFinderGold() const
	{
		return m_iNaturalWonderFirstFinderGold;
	};
	int GetNaturalWonderSubsequentFinderGold() const
	{
		return m_iNaturalWonderSubsequentFinderGold;
	};
	int GetNaturalWonderYieldModifier() const
	{
		return m_iNaturalWonderYieldModifier;
	};
	int GetNaturalWonderHappinessModifier() const
	{
		return m_iNaturalWonderHappinessModifier;
	};
	int GetNearbyImprovementCombatBonus() const
	{
		return m_iNearbyImprovementCombatBonus;
	};
	int GetNearbyImprovementBonusRange() const
	{
		return m_iNearbyImprovementBonusRange;
	};
	int GetCultureBuildingYieldChange() const
	{
		return m_iCultureBuildingYieldChange;
	};
	int GetCombatBonusVsHigherTech() const
	{
		return m_iCombatBonusVsHigherTech;
	};
	int GetCombatBonusVsLargerCiv() const
	{
		return m_iCombatBonusVsLargerCiv;
	};
	int GetLandUnitMaintenanceModifier() const
	{
		return m_iLandUnitMaintenanceModifier;
	};
	int GetNavalUnitMaintenanceModifier() const
	{
		return m_iNavalUnitMaintenanceModifier;
	};
	int GetRazeSpeedModifier() const
	{
		return m_iRazeSpeedModifier;
	};
	int GetDOFGreatPersonModifier() const
	{
		return m_iDOFGreatPersonModifier;
	};
	int GetLuxuryHappinessRetention() const
	{
		return m_iLuxuryHappinessRetention;
	};
	// NQMP GJS - New Netherlands UA gives +1 Happiness per unique Luxury for the empire BEGIN
	int GetExtraHappinessPerLuxury() const
	{
		return m_iExtraHappinessPerLuxury;
	};
	// NQMP GJS - New Netherlands UA gives +1 Happiness per unique Luxury for the empire END
	int GetExtraSpies() const
	{
		return m_iExtraSpies;
	};
	// NQMP GJS - New Ottoman UA begin
	int GetHappinessPerReligion() const
	{
		return m_iHappinessPerReligion;
	};
#ifdef SKIRM_OTTOMAN_UA
	float GetTrainedUnitXPPerFaithPerTurn() const
	{
		return m_fTrainedUnitXPPerFaithPerTurn;
	};
#endif
	// NQMP GJS - New Ottoman UA end
	int GetGreatWriterCultureModifier() const { return m_iGreatWriterCultureModifier; }
	int GetStartingDefenseUnitChange() const { return m_iStartingDefenseUnitChange; }
	int GetRoadConnectedCityYieldChange(YieldTypes eYield) const { return m_iRoadConnectedCityYieldChange[eYield]; }
	int GetRailroadConnectedCityYieldChange(YieldTypes eYield) const { return m_iRailroadConnectedCityYieldChange[eYield]; }
	int GetYieldFromKillsNearBorders(YieldTypes eYield) const { return m_iYieldFromKillsNearBorders[eYield]; }
	bool IsAnyRoadConnectedCityYieldChange() const;
	bool IsAnyRailroadConnectedCityYieldChange() const;
	bool GetSequenceUnits(BuildingClassTypes eBuildingClass, const std::vector<UnitClassTypes>*& paeUnits, BuildingTypes& eMarkBuilding) const;

	int GetUnresearchedTechBonusFromKills() const
	{
		return m_iUnresearchedTechBonusFromKills;
	}
	int GetExtraFoundedCityTerritoryClaimRange () const
	{
		return m_iExtraFoundedCityTerritoryClaimRange;
	}
	int GetFreeSocialPoliciesPerEra() const
	{
		return m_iFreeSocialPoliciesPerEra;
	}
	int GetNumTradeRoutesModifier() const
	{
		return m_iNumTradeRoutesModifier;
	}
	int GetTradeRouteResourceModifier() const
	{
		return m_iTradeRouteResourceModifier;
	}
	int GetUniqueLuxuryCities() const
	{
		return m_iUniqueLuxuryCities;
	}
	int GetUniqueLuxuryQuantity() const
	{
		return m_iUniqueLuxuryQuantity;
	}
	int GetWorkerSpeedModifier() const
	{
		return m_iWorkerSpeedModifier;
	}
	int GetAfraidMinorPerTurnInfluence() const
	{
		return m_iAfraidMinorPerTurnInfluence;
	}
	int GetLandTradeRouteRangeBonus() const
	{
		return m_iLandTradeRouteRangeBonus;
	}
	int GetTradeReligionModifier() const
	{
		return m_iTradeReligionModifier;
	}
	int GetTradeBuildingModifier() const
	{
		return m_iTradeBuildingModifier;
	}
#ifdef SKIRM_MOROCCO
	int GetInternalTradeGoldYieldChange() const;
	int GetInternalTradeCultureYieldChange() const;
#endif
#ifdef SKIRM_ICELAND_UA
	int GetSameTypeProductionModifier() const
	{
		return m_iSameTypeProductionModifier;
	}
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	int GetTrainedUnitExtraMoves() const
	{
		return m_iTrainedUnitExtraMoves;
	}
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	int GetEarlyGameExtraMoves() const
	{
		return m_iEarlyGameExtraMoves;
	}
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	int GetEnemyForestAttrition() const
	{
		return m_iEnemyForestAttrition;
	}
#endif
#ifdef SKIRM_ENGLAND
	int GetCivilianExtraMoves() const
	{
		return m_iCivilianExtraMoves;
	}
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	int GetCivilianOwnBorderExtraMoves() const
	{
		return m_iCivilianOwnBorderExtraMoves;
	}
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	int GetCombatModifierPerAdjacentDifferentType() const
	{
		return m_iCombatModifierPerAdjacentDifferentType;
	}
#endif
#ifdef SKIRM_BAVARIA_UA
	int GetWonderCompletionCulturePercent() const
	{
		return m_iWonderCompletionCulturePercent;
	}
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	int GetCulturePerRevealedCapitalCulture() const
	{
		return m_iCulturePerRevealedCapitalCulture;
	}
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	int GetGoldPerCapitalPassingTradeRoute() const
	{
		return m_iGoldPerCapitalPassingTradeRoute;
	}
	int GetGoldPerNonCapitalPassingTradeRoute() const
	{
		return m_iGoldPerNonCapitalPassingTradeRoute;
	}
#endif
	int GetFoodFromChops() const
	{
		return m_iFoodFromChops;
	}

	int GetProdFromChops() const
	{
		return m_iProdFromChops;
	}

#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	int GetWLTKDProductionModifier() const
	{
		return m_iWLTKDProductionModifier;
	}
#endif

#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	int GetWLTKDCulture() const
	{
		return m_iWLTKDCulture;
	}
#endif

#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	int GetLuxuryPlotProductionPopulation() const
	{
		return m_iLuxuryPlotProductionPopulation;
	}
#endif

#ifdef SKIRM_MISSOURI
	int GetStarvingProductionModifier() const
	{
		return m_iStarvingProductionModifier;
	}
#endif

#ifdef SKIRM_FORTIFICATION
	int GetFortificationModifier() const
	{
		return m_iFortificationModifier;
	}
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	int GetCityFoundBuildingProductionBurst() const
	{
		return m_iCityFoundBuildingProductionBurst;
	}
#endif

	bool IsFightWellDamaged() const
	{
		return m_bFightWellDamaged;
	};
	bool IsMoveFriendlyWoodsAsRoad() const
	{
		return m_bMoveFriendlyWoodsAsRoad;
	};
	// Skirm TraitReformation
	bool IsReligionEnhanceReformation() const
	{
		return m_bReligionEnhanceReformation;
	};
#ifdef SKIRM_AKSUM
	bool IsSpreadFoundedReligionFully() const
	{
		return m_bSpreadFoundedReligionFully;
	};
#endif
#ifdef SKIRM_GROWTHEXPANSION
	bool IsGrowthExpansion() const
	{
		return m_bGrowthExpansion;
	};
#endif
#ifdef SKIRM_NOFOODLOSS
	bool IsNoFoodLoss() const
	{
		return m_bNoFoodLoss;;
	};
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	bool IsFriendlyForestDoubleMove() const
	{
		return m_bFriendlyForestDoubleMove;
	};
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	bool IsAdjacentFriendlyFormationBonus() const
	{
		return m_bAdjacentFriendlyFormationBonus;
	};
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	bool IsDoubleSpecialistUnhappiness() const
	{
		return m_bDoubleSpecialistUnhappiness;
	};
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	bool IsExpandMining() const
	{
		return m_bExpandMining;
	};
#endif
#ifdef SKIRM_NEBRASKA
	bool IsNebraskaFarms() const;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	bool IsCityAdjacentFreshWater() const
	{
		return m_bCityAdjacentFreshWater;
	};
#endif
#ifdef SKIRM_TRAIT_MOORS
	bool IsMoors() const
	{
		return m_bMoors;
	};
	int GetMoorsBuildingProductionModifier() const;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	bool IsRevealNonTeamTrebuchets() const
	{
		return m_bRevealNonTeamTrebuchets;
	};
#endif
#ifdef SKIRM_BOLIVIA_UA
	bool IsGreatPersonMineYield() const
	{
		return m_bGreatPersonMineYield;
	};
#endif
#ifdef SKIRM_SOVIET_TRAIT
	bool IsCityCaptureProdRedistribution() const
	{
		return m_bCityCaptureProdRedistribution;
	};
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	bool IsFirstCaptureGoldenAge() const
	{
		return m_bFirstCaptureGoldenAge;
	};
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	bool IsFreeNationalWonderPrereqBuildingsOnTech() const
	{
		return m_bFreeNationalWonderPrereqBuildingsOnTech;
	};
#endif
	bool IsFasterAlongRiver() const
	{
		return m_bFasterAlongRiver;
	};
	bool IsFasterInHills() const
	{
		return m_bFasterInHills;
	};
	bool IsEmbarkedAllWater() const
	{
		return m_bEmbarkedAllWater;
	};
	bool IsEmbarkedToLandFlatCost() const
	{
		return m_bEmbarkedToLandFlatCost;
	};
	bool IsNoHillsImprovementMaintenance() const
	{
		return m_bNoHillsImprovementMaintenance;
	};
	bool IsTechBoostFromCapitalScienceBuildings() const
	{
		return m_bTechBoostFromCapitalScienceBuildings;
	};
	bool IsStaysAliveZeroCities() const
	{
		return m_bStaysAliveZeroCities;
	};
	// NQMP GJS - New France UA begin
	bool IsEarnsGreatPersonOnSlotOrGuild() const
	{
		return m_bEarnsGreatPersonOnSlotOrGuild;
	};
	bool IsHasBuiltWritersGuild() const
	{
		return m_bHasBuiltWritersGuild;
	};
	void SetHasBuiltWritersGuild(bool hasBuilt)
	{
		m_bHasBuiltWritersGuild = hasBuilt;
	};
	bool IsHasBuiltArtistsGuild() const
	{
		return m_bHasBuiltArtistsGuild;
	};
	void SetHasBuiltArtistsGuild(bool hasBuilt)
	{
		m_bHasBuiltArtistsGuild = hasBuilt;
	};
	bool IsHasBuiltMusiciansGuild() const
	{
		return m_bHasBuiltMusiciansGuild;
	};
	void SetHasBuiltMusiciansGuild(bool hasBuilt)
	{
		m_bHasBuiltMusiciansGuild = hasBuilt;
	};
	// NQMP GJS - New France UA end
	bool IsFaithFromUnimprovedForest() const
	{
		return m_bFaithFromUnimprovedForest;
	};
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	bool IsSeaTradeRoutesArePlunderImmune() const
	{
		return m_bSeaTradeRoutesArePlunderImmune;
	};
#endif
	bool IsBonusReligiousBelief() const
	{
		return m_bBonusReligiousBelief;
	};
	bool IsAbleToAnnexCityStates() const
	{
		return m_bAbleToAnnexCityStates;
	};
	bool IsCrossesMountainsAfterGreatGeneral() const
	{
		return m_bCrossesMountainsAfterGreatGeneral;
	};
	bool IsMayaCalendarBonuses() const
	{
		return m_bMayaCalendarBonuses;
	};
	bool IsNoAnnexing() const
	{
		return m_bNoAnnexing;
	};
	bool IsTechFromCityConquer() const
	{
		return m_bTechFromCityConquer;
	};
	bool IsUniqueLuxuryRequiresNewArea() const
	{
		return m_bUniqueLuxuryRequiresNewArea;
	}
	bool WillGetUniqueLuxury(CvArea *pArea) const;
	bool IsRiverTradeRoad() const
	{
		return m_bRiverTradeRoad;
	}
	bool IsAngerFreeIntrusionOfCityStates() const
	{
		return m_bAngerFreeIntrusionOfCityStates;
	}
	int GetExtraYieldThreshold(YieldTypes eYield) const
	{
		return m_iExtraYieldThreshold[(int)eYield];
	};
	int GetFreeCityYield(YieldTypes eYield) const
	{
		return m_iFreeCityYield[(int)eYield];
	};
	int GetYieldChangeStrategicResources(YieldTypes eYield) const
	{
		return m_iYieldChangeStrategicResources[(int)eYield];
	};
	// NQMP GJS - New Netherlands UA BEGIN
	int GetYieldChangeLuxuryResources(YieldTypes eYield) const
	{
		return m_iYieldChangeLuxuryResources[(int)eYield];
	};
	// NQMP GJS - New Netherlands UA END
	int GetYieldChangeNaturalWonder(YieldTypes eYield) const
	{
		return m_iYieldChangeNaturalWonder[(int)eYield];
	};
	int GetYieldChangePerTradePartner(YieldTypes eYield) const
	{
		return m_iYieldChangePerTradePartner[(int)eYield];
	};
    // Skirm TraitRoad
	int GetRouteMovementChange(RouteTypes eRoute) const
	{
		return m_iRouteMovementChange[(int)eRoute];
	};
	// NQMP GJS - Morocco UA Gateway To Africa now scales with era BEGIN
	int GetTradePartnerYieldFlatBonusPerEra() const
	{
		return 1; //m_iYieldChangePerTradePartner[(int)eYield]; // TODO: finish this to get the trait "TradePartnerYieldFlatBonusPerEra" from SQL
	};
	// NQMP GJS - Morocco UA Gateway To Africa now scales with era END
	int GetYieldChangeIncomingTradeRoute(YieldTypes eYield) const
	{
		return m_iYieldChangeIncomingTradeRoute[(int)eYield];
	};
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	int GetInternalTradeRouteYieldChange(YieldTypes eYield) const
	{
		return m_iInternalTradeRouteYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	int GetCityYieldChangePerForeignTradeRoute(YieldTypes eYield) const
	{
		return m_aiCityYieldChangePerForeignTradeRoute[eYield];
	}
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	int GetRiverCityYieldChange(YieldTypes eYield) const
	{
		return m_iRiverCityYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	int GetBorderCivCityYieldChange(YieldTypes eYield) const
	{
		return m_iBorderCivCityYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	int GetOwnBorderCityYieldChange(YieldTypes eYield) const
	{
		return m_iOwnBorderCityYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	int GetGreatWorkYieldChange(YieldTypes eYield) const
	{
		return m_iGreatWorkYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	int GetGoldSpentYieldChange(YieldTypes eYield) const
	{
		return m_iGoldSpentYieldChange[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	int GetMajorityReligionYieldModifier(YieldTypes eYield) const
	{
		return m_iMajorityReligionYieldModifier[(int)eYield];
	};
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	int GetMajorityReligionPopulationLoss() const
	{
		return m_iMajorityReligionPopulationLoss;
	};
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	int GetForeignConversionHolyCityPopulation() const
	{
		return m_iForeignConversionHolyCityPopulation;
	};
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	int GetFirstTwoExpandCitiesPopulation() const
	{
		return m_iFirstTwoExpandCitiesPopulation;
	};
#endif

	int GetYieldChangePerImportedLuxury(YieldTypes eYield) const
	{
		return m_iYieldChangePerImportedLuxury[(int)eYield];
	}

	int GetYieldChangePerExportedLuxury(YieldTypes eYield) const
	{
		return m_iYieldChangePerExportedLuxury[(int)eYield];
	}
	int GetYieldRateModifier(YieldTypes eYield) const
	{
		return m_iYieldRateModifier[(int)eYield];
	};
	int GetStrategicResourceQuantityModifier(TerrainTypes eTerrain) const
	{
		return m_iStrategicResourceQuantityModifier[(int)eTerrain];
	};
	int GetResourceQuantityModifier(ResourceTypes eResource) const
	{
		return ((uint)eResource < m_aiResourceQuantityModifier.size())?m_aiResourceQuantityModifier[(int)eResource]:0;
	};
	int GetMovesChangeUnitCombat(const int unitCombatID) const;
	int GetMaintenanceModifierUnitCombat(const int unitCombatID) const;
	int GetImprovementYieldChange(ImprovementTypes eImprovement, YieldTypes eYield) const;
	// Skirm TraitNoFreshWater
	int GetImprovementYieldChangeNoFreshWater(ImprovementTypes eImprovement, YieldTypes eYield) const;
	int GetSpecialistYieldChange(SpecialistTypes eSpecialist, YieldTypes eYield) const;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	int GetBuildingClassYieldChange(BuildingClassTypes eBuildingClass, YieldTypes eYield) const;
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	int GetEnhancedImprovementYieldChange(ImprovementTypes eImprovement, YieldTypes eYield) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	int GetBuildingClassHappiness(BuildingClassTypes eBuildingClass) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	int GetBuildingClassProductionModifier(BuildingClassTypes eBuildingClass) const;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	bool IsBuildingClassFaithPurchaseEnabled(BuildingClassTypes eBuildingClass) const;
#endif
#ifdef SKIRM_GERMANY
	int GetBuildingClassCompletionYieldBurstPercent(BuildingClassTypes eBuildingClass, YieldTypes eYield) const;
	void DoBuildingClassCompletionYieldBursts(CvCity* pCity, BuildingClassTypes eBuildingClass, int iProductionCost);
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	void DoCityFoundBuildingProductionBurst(CvCity* pCity);
#endif
	int GetUnimprovedFeatureYieldChange(FeatureTypes eFeature, YieldTypes eYield) const;
	FreeResourceXCities GetFreeResourceXCities(ResourceTypes eResource) const;
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	const std::vector<TraitTechResourceSpawn>& GetTechResourceSpawns() const;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	void DoFreeNationalWonderPrereqBuildingsOnTech(TechTypes eTech);
#endif

	bool HasFreePromotionUnitCombat(const int promotionID, const int unitCombatID) const;

	// Public functions to make trait-based game state changes
	void AddUniqueLuxuries(CvCity *pCity);
	bool CheckForBarbarianConversion(CvPlot* pPlot);
	int GetCapitalBuildingDiscount(BuildingTypes eBuilding);
	
	// Inserted Table Entries from CMP DLL ~EAP
	TechTypes GetFreeBuildingPrereqTech() const;
	TechTypes GetCapitalFreeBuildingPrereqTech() const;
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	UnitTypes GetYieldSettleUnit() const;
#endif

	BuildingTypes GetFreeBuilding() const;
	BuildingTypes GetFreeCapitalBuilding() const;
#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
	/// BuildingType granted as a free building in the current capital only (Traits.FreeBuildingCapital); moves when capital changes.
	BuildingTypes GetFreeBuildingCapital() const;
#endif
	BuildingTypes GetFreeBuildingOnConquest() const;
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	PromotionTypes GetLowestTeamMilitaryPromotion() const;
	void UpdateLowestTeamMilitaryPromotion();
	static void UpdateTeamLowestTeamMilitaryPromotions(TeamTypes eTeam);
	bool IsValidLowestTeamMilitaryPromotionUnit(UnitTypes eUnit) const;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	static void UpdateNonTeamTrebuchetVisibilityForAllTraitPlayers();
#endif
	void SetDefeatedBarbarianCampGuardType(UnitTypes eType)
	{
		m_eCampGuardType = eType;
	};
	UnitTypes GetDefeatedBarbarianCampGuardType() const
	{
		return m_eCampGuardType;
	};
	void SetCombatBonusImprovementType(ImprovementTypes eType)
	{
		m_eCombatBonusImprovement = eType;
	};
	ImprovementTypes GetCombatBonusImprovementType() const
	{
		return m_eCombatBonusImprovement;
	};
	bool IsAbleToCrossMountains() const;

	bool NoTrain(UnitClassTypes eUnitClassType);
	// Skirm TraitResourceYields
	int GetResourceYieldChange(ResourceTypes eResource, YieldTypes eYield);
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	int GetTerrainYieldChange(TerrainTypes eTerrain, YieldTypes eYield);
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	int GetFeatureYieldChange(FeatureTypes eFeature, YieldTypes eYield);
#endif
	//Skirm_LekmodNoBuild
	bool NoBuild(ImprovementTypes eImprovement);

#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	int GetCapitalYieldChange(YieldTypes eYield);
	int GetCapitalEraYieldChange(EraTypes eEra, YieldTypes eYield);
	int GetCapitalTechYieldChange(TechTypes eTech, YieldTypes eYield);
	int GetCityYieldChange(YieldTypes eYield);
	int GetCityEraYieldChange(EraTypes eEra, YieldTypes eYield);
	int GetCityTechYieldChange(TechTypes eTech, YieldTypes eYield);
#endif
	// Maya calendar routines
	bool IsUsingMayaCalendar() const;
	bool IsEndOfMayaLongCount();
#ifdef LEKMOD_GEORGIA
	int GetBuildingCostOverride(BuildingTypes eBuilding, YieldTypes eYieldType);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	bool IsBuildingConstructionAllowed(BuildingTypes eBuilding) const;
#endif
	CvString GetMayaCalendarString();
	CvString GetMayaCalendarLongString();
	void ChooseMayaBoost();
	void ComputeMayaDate();
	int GetUnitBaktun(UnitTypes eUnit) const;
	void SetUnitBaktun(UnitTypes eUnit);
	bool IsFreeMayaGreatPersonChoice() const;

	// Serialization
	void Read(FDataStream& kStream);
	void Write(FDataStream& kStream);

	const std::vector<TraitTypes> GetPotentiallyActiveTraits() { return m_vPotentiallyActiveLeaderTraits; }

private:
	bool ConvertBarbarianCamp(CvPlot* pPlot);
	bool ConvertBarbarianNavalUnit(UnitHandle pUnit);
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	bool IsLowestTeamMilitaryMight() const;
	void SyncLowestTeamMilitaryPromotionOnUnits(PromotionTypes ePromotion, bool bGive);
#endif
#if defined(SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS) || defined(SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS) || defined(SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE) || defined(SKIRM_GERMANY) || defined(SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED)
	void RefreshDerivedBuildingClassTraitData();
#endif
	void RefreshTraitDataNotInSave();
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	void RefreshCityYieldChangesPerForeignTradeRoute();
#endif
#ifdef SKIRM_RANDOM_UA
	void ApplyRandomUATrait();
	void RefreshRandomUACivilizationInfo();
	void DeleteRandomUACivilizationInfo();
	static bool IsTraitUsedByMajorLeader(TraitTypes eTrait);
#endif

	CvTraitXMLEntries* m_pTraits;
	CvPlayer* m_pPlayer;
#ifdef SKIRM_RANDOM_UA
	CvCivilizationInfo* m_pkRandomUACivilizationInfo;
	TraitTypes m_eRandomGrantedTrait;
	UnitClassTypes m_eRandomGrantedUUClass;
	UnitTypes m_eRandomGrantedUUType;
	BuildingClassTypes m_eRandomGrantedUBClass;
	BuildingTypes m_eRandomGrantedUBType;
	bool m_bRandomUAStartStateProcessed;
#endif
	std::vector<bool> m_vLeaderHasTrait;
	std::vector<TraitTypes> m_vPotentiallyActiveLeaderTraits;

	// Cached data about this player's traits
	int m_iGreatPeopleRateModifier;
	int m_iGreatScientistRateModifier;
	int m_iGreatGeneralRateModifier;
	int m_iGreatGeneralExtraBonus;
	int m_iGreatPersonGiftInfluence;
	int m_iLevelExperienceModifier;
	int m_iMaxGlobalBuildingProductionModifier;
	int m_iMaxTeamBuildingProductionModifier;
	int m_iMaxPlayerBuildingProductionModifier;
	int m_iCityUnhappinessModifier;
	int m_iPopulationUnhappinessModifier;
	int m_iCityStateBonusModifier;
	int m_iCityStateFriendshipModifier;
	int m_iCityStateCombatModifier;
	int m_iLandBarbarianConversionPercent;
	int m_iLandBarbarianConversionExtraUnits;
	int m_iSeaBarbarianConversionPercent;
	int m_iCapitalBuildingModifier;
	int m_iPlotBuyCostModifier;
	int m_iPlotCultureCostModifier;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	int m_iSciencePerGreatPersonBorn;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	int m_iNumTurnsBeforeMinorAlliesRefuseBribes;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	int m_iGoldenAgeTileBonusFaith;
#endif
	int m_iCultureFromKills;
	int m_iFaithFromKills;
	int m_iCityCultureBonus;
	int m_iCapitalThemingBonusModifier;
	int m_iPolicyCostModifier;
	int m_iCityConnectionTradeRouteChange;
	int m_iWonderProductionModifier;
	int m_iPlunderModifier;
	int m_iImprovementMaintenanceModifier;
	int m_iGoldenAgeDurationModifier;
	int m_iGoldenAgeMoveChange;
	int m_iGoldenAgeCombatModifier;
	int m_iGoldenAgeTourismModifier;
	int m_iGoldenAgeGreatArtistRateModifier;
	int m_iGoldenAgeGreatMusicianRateModifier;
	int m_iGoldenAgeGreatWriterRateModifier;
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	int m_iGoldenAgeCultureModifier;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	int m_iProphetFaithCostModifier;
#endif
	int m_iExtraEmbarkMoves;
	int m_iNaturalWonderFirstFinderGold;
	int m_iNaturalWonderSubsequentFinderGold;
	int m_iNaturalWonderYieldModifier;
	bool m_bReligionEnhanceReformation; // Skirm TraitReformation
#ifdef SKIRM_AKSUM
	bool m_bSpreadFoundedReligionFully;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	bool m_bGrowthExpansion; // Skirm TraitReformation
#endif
#ifdef SKIRM_NOFOODLOSS
	bool m_bNoFoodLoss; // Skirm TraitReformation
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	bool m_bFriendlyForestDoubleMove;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	bool m_bAdjacentFriendlyFormationBonus;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	bool m_bDoubleSpecialistUnhappiness;
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	bool m_bExpandMining; // Skirm TraitExpandMining
#endif
#ifdef SKIRM_NEBRASKA
	bool m_bNebraskaFarms;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	bool m_bCityAdjacentFreshWater;
#endif
#ifdef SKIRM_TRAIT_MOORS
	bool m_bMoors;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	bool m_bRevealNonTeamTrebuchets;
#endif
#ifdef SKIRM_BOLIVIA_UA
	bool m_bGreatPersonMineYield;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	bool m_bCityCaptureProdRedistribution;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	bool m_bFirstCaptureGoldenAge;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	bool m_bFreeNationalWonderPrereqBuildingsOnTech;
#endif
	int m_iNaturalWonderHappinessModifier;
	int m_iNearbyImprovementCombatBonus;
	int m_iNearbyImprovementBonusRange;
	int m_iCultureBuildingYieldChange;
	int m_iCombatBonusVsHigherTech;
	int m_iCombatBonusVsLargerCiv;
	int m_iLandUnitMaintenanceModifier;
	int m_iNavalUnitMaintenanceModifier;
	int m_iRazeSpeedModifier;
	int m_iDOFGreatPersonModifier;
	int m_iLuxuryHappinessRetention;
	int m_iExtraHappinessPerLuxury; // NQMP GJS - New Netherlands UA
	int m_iExtraSpies;
	int m_iGreatWriterCultureModifier;
	int m_iStartingDefenseUnitChange;
	int m_iHappinessPerReligion; //NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	float m_fTrainedUnitXPPerFaithPerTurn;
#endif
	int m_iUnresearchedTechBonusFromKills;
	int m_iExtraFoundedCityTerritoryClaimRange;
	int m_iFreeSocialPoliciesPerEra;
	int m_iNumTradeRoutesModifier;
	int m_iTradeRouteResourceModifier;
	int m_iUniqueLuxuryCities;
	int m_iUniqueLuxuryQuantity;
	int m_iUniqueLuxuryCitiesPlaced;  
	int m_iWorkerSpeedModifier;
	int m_iAfraidMinorPerTurnInfluence; 
	int m_iLandTradeRouteRangeBonus;
	int m_iTradeReligionModifier;
	int m_iTradeBuildingModifier;
#ifdef SKIRM_MOROCCO
	int m_iInternalTradeGoldYieldChange;
	int m_iInternalTradeCultureYieldChange;
#endif
#ifdef SKIRM_ICELAND_UA
	int m_iSameTypeProductionModifier;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	int m_iTrainedUnitExtraMoves;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	int m_iEarlyGameExtraMoves;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	int m_iEnemyForestAttrition;
#endif
#ifdef SKIRM_ENGLAND
	int m_iCivilianExtraMoves;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	int m_iCivilianOwnBorderExtraMoves;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	int m_iCombatModifierPerAdjacentDifferentType;
#endif
#ifdef SKIRM_BAVARIA_UA
	int m_iWonderCompletionCulturePercent;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	int m_iCulturePerRevealedCapitalCulture;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	int m_iGoldPerCapitalPassingTradeRoute;
	int m_iGoldPerNonCapitalPassingTradeRoute;
#endif
	int m_iFoodFromChops;
	int m_iProdFromChops;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	int m_iWLTKDProductionModifier;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	int m_iWLTKDCulture;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	int m_iLuxuryPlotProductionPopulation;
#endif
#ifdef SKIRM_MISSOURI
	int m_iStarvingProductionModifier;
#endif
#ifdef SKIRM_FORTIFICATION
	int m_iFortificationModifier;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	int m_iCityFoundBuildingProductionBurst;
#endif
	// Saved

	bool m_bFightWellDamaged;
	bool m_bMoveFriendlyWoodsAsRoad;
	bool m_bFasterAlongRiver;
	bool m_bFasterInHills;
	bool m_bEmbarkedAllWater;
	bool m_bEmbarkedToLandFlatCost;
	bool m_bNoHillsImprovementMaintenance;
	bool m_bTechBoostFromCapitalScienceBuildings;
	bool m_bStaysAliveZeroCities;
	bool m_bFaithFromUnimprovedForest;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	bool m_bSeaTradeRoutesArePlunderImmune;
#endif

	// NQMP GJS - New France UA begin
	bool m_bEarnsGreatPersonOnSlotOrGuild;
	bool m_bHasBuiltWritersGuild;
	bool m_bHasBuiltArtistsGuild;
	bool m_bHasBuiltMusiciansGuild;
	// NQMP GJS - New France UA end

	bool m_bBonusReligiousBelief;
	bool m_bAbleToAnnexCityStates;
	bool m_bCrossesMountainsAfterGreatGeneral;
	bool m_bMayaCalendarBonuses;
	bool m_bNoAnnexing;
	bool m_bTechFromCityConquer;
	bool m_bUniqueLuxuryRequiresNewArea;
	bool m_bRiverTradeRoad;
	bool m_bAngerFreeIntrusionOfCityStates;

	UnitTypes m_eCampGuardType;
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	UnitTypes m_eYieldSettleUnit;
#endif
	unsigned int m_uiFreeUnitIndex;
	TechTypes m_eFreeUnitPrereqTech;
	ImprovementTypes m_eCombatBonusImprovement;
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	PromotionTypes m_eLowestTeamMilitaryPromotion;
#endif
	BuildingTypes m_eFreeBuilding;
	BuildingTypes m_eFreeCapitalBuilding;
	

	BuildingTypes m_eFreeBuildingOnConquest;

	int m_iExtraYieldThreshold[NUM_YIELD_TYPES];
	int m_iFreeCityYield[NUM_YIELD_TYPES];
	int m_iRoadConnectedCityYieldChange[NUM_YIELD_TYPES];
	int m_iRailroadConnectedCityYieldChange[NUM_YIELD_TYPES];
	int m_iYieldFromKillsNearBorders[NUM_YIELD_TYPES];
	int m_iYieldChangeStrategicResources[NUM_YIELD_TYPES];
	int m_iYieldChangeLuxuryResources[NUM_YIELD_TYPES]; // NQMP GJS - New Netherlands UA
	int m_iYieldChangeNaturalWonder[NUM_YIELD_TYPES];
	int m_iYieldChangePerTradePartner[NUM_YIELD_TYPES];
	int m_iYieldChangeIncomingTradeRoute[NUM_YIELD_TYPES];
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	int m_iInternalTradeRouteYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	int m_aiCityYieldChangePerForeignTradeRoute[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	int m_iRiverCityYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	int m_iBorderCivCityYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	int m_iOwnBorderCityYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	int m_iGreatWorkYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	int m_iGoldSpentYieldChange[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	int m_iMajorityReligionYieldModifier[NUM_YIELD_TYPES];
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	int m_iMajorityReligionPopulationLoss;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	int m_iForeignConversionHolyCityPopulation;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	int m_iFirstTwoExpandCitiesPopulation;
#endif
	int m_iYieldRateModifier[NUM_YIELD_TYPES];
	int m_iYieldChangePerImportedLuxury[NUM_YIELD_TYPES];
	int m_iYieldChangePerExportedLuxury[NUM_YIELD_TYPES];
	int m_iStrategicResourceQuantityModifier[NUM_TERRAIN_TYPES];
	std::vector<int> m_aiResourceQuantityModifier;
	std::vector<bool> m_abNoTrain;
	//Skirm_LekmodNoBuild
	std::vector<bool> m_abNoBuild;
	FStaticVector<FreeTraitUnit, SAFE_ESTIMATE_NUM_FREE_UNITS, true, c_eCiv5GameplayDLL, 0> m_aFreeTraitUnits;
	std::vector<int> m_aUniqueLuxuryAreas;

	// Maya calendar bonus data
	int m_iBaktunPreviousTurn;  // Saved
	int m_iBaktun;	 // Not saved
	int m_iKatun;    // Not saved
	int m_iTun;      // Not saved
	int m_iWinal;    // Not saved
	int m_iKin;      // Not saved
	std::vector<MayaBonusChoice> m_aMayaBonusChoices;  // Saved

	std::vector<int> m_paiMovesChangeUnitCombat;
	std::vector<int> m_paiMaintenanceModifierUnitCombat;

	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiImprovementYieldChange;
	//Skirm TraitNoFreshWater
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiImprovementYieldChangeNoFreshWater;
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiSpecialistYieldChange;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiBuildingClassYieldChange;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	std::vector<int> m_paiBuildingClassHappiness;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	std::vector<int> m_paiBuildingClassProductionModifiers;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	std::vector<bool> m_pbBuildingClassFaithPurchaseEnabled;
#endif
#ifdef SKIRM_GERMANY
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiBuildingClassCompletionYieldBurstPercent;
#endif
#ifdef LEKMOD_GEORGIA
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiBuildingCostOverride;
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	std::vector<bool> m_pbBuildingConstructionAllowed;
#endif
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiUnimprovedFeatureYieldChange;
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiResourceYieldChange; // Skirm ResourceYieldChanges
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiTerrainYieldChange;
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiFeatureYieldChange;
#endif

	int m_iRouteMovementChange[NUM_ROUTE_TYPES]; // Skirm TraitRoad
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	int m_aiCapitalYieldChange[NUM_YIELD_TYPES];
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiCapitalEraYieldChange;
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiCapitalTechYieldChange;
	int m_aiCityYieldChange[NUM_YIELD_TYPES];
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiCityEraYieldChange;
	std::vector< Firaxis::Array<int, NUM_YIELD_TYPES > > m_ppaaiCityTechYieldChange;
#endif
	std::vector<FreeResourceXCities> m_aFreeResourceXCities;
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	std::vector<TraitTechResourceSpawn> m_vTechResourceSpawns;
#endif
};

#endif //CIV5_TRAIT_CLASSES_H