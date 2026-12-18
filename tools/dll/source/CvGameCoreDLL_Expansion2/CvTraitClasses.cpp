/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvGameCoreDLLUtil.h"
#include "ICvDLLUserInterface.h"
#include "CvGameCoreUtils.h"
#include "CvInfosSerializationHelper.h"
#include "CvDiplomacyAI.h"
#include "CvGrandStrategyAI.h"
#include "CvTechClasses.h"
#include "CvInternalGameCoreUtils.h"
#include <fstream>


#ifdef SKIRM_RANDOM_UA
static void SkirmClearNonNativeRandomUAOverrides(CvCivilizationInfo& kCiv)
{
	const int iNumUnitClasses = GC.getNumUnitClassInfos();
	for(int iClass = 0; iClass < iNumUnitClasses; iClass++)
	{
		if(kCiv.isCivilizationUnitOverridden(iClass) && !kCiv.isCivilizationUnitExcludedFromRandomUA(iClass))
		{
			const UnitClassTypes eUnitClass = (UnitClassTypes)iClass;
			CvUnitClassInfo* pkUnitClass = GC.getUnitClassInfo(eUnitClass);
			if(pkUnitClass)
			{
				kCiv.setCivilizationUnitOverride(iClass, pkUnitClass->getDefaultUnitIndex(), false);
			}
		}
	}

	const int iNumBuildingClasses = GC.getNumBuildingClassInfos();
	for(int iClass = 0; iClass < iNumBuildingClasses; iClass++)
	{
		if(kCiv.isCivilizationBuildingOverridden(iClass) && !kCiv.isCivilizationBuildingExcludedFromRandomUA(iClass))
		{
			const BuildingClassTypes eBuildingClass = (BuildingClassTypes)iClass;
			CvBuildingClassInfo* pkBuildingClass = GC.getBuildingClassInfo(eBuildingClass);
			if(pkBuildingClass)
			{
				kCiv.setCivilizationBuildingOverride(iClass, pkBuildingClass->getDefaultBuildingIndex(), false);
			}
		}
	}
}

// Loads a fresh, private CvCivilizationInfo for eCiv straight from the game database,
// the same way CvDllDatabaseUtility::PrefetchCollection fills the global table.
static CvCivilizationInfo* SkirmLoadPrivateCivilizationInfo(CivilizationTypes eCiv)
{
	if(eCiv == NO_CIVILIZATION)
	{
		return NULL;
	}

	char szWhere[64];
	sprintf_s(szWhere, "ID = %d", (int)eCiv);

	Database::Results kResults;
	CvDatabaseUtility kUtility;
	if(!DB.SelectWhere(kResults, "Civilizations", szWhere) || !kResults.Step())
	{
		return NULL;
	}

	CvCivilizationInfo* pkInfo = FNEW(CvCivilizationInfo, c_eCiv5GameplayDLL, 0);
	if(!pkInfo->CacheResults(kResults, kUtility))
	{
		delete pkInfo;
		return NULL;
	}

	return pkInfo;
}
#endif

#include "LintFree.h"

//======================================================================================================
//					CvTraitEntry
//======================================================================================================
/// Constructor
CvTraitEntry::CvTraitEntry() :
	m_iLevelExperienceModifier(0),
	m_iGreatPeopleRateModifier(0),
	m_iGreatScientistRateModifier(0),
	m_iGreatGeneralRateModifier(0),
	m_iGreatGeneralExtraBonus(0),
	m_iGreatPersonGiftInfluence(0),
	m_iMaxGlobalBuildingProductionModifier(0),
	m_iMaxTeamBuildingProductionModifier(0),
	m_iMaxPlayerBuildingProductionModifier(0),
	m_iCityUnhappinessModifier(0),
	m_iPopulationUnhappinessModifier(0),
	m_iCityStateBonusModifier(0),
	m_iCityStateFriendshipModifier(0),
	m_iCityStateCombatModifier(0),
	m_iLandBarbarianConversionPercent(0),
	m_iLandBarbarianConversionExtraUnits(0),
	m_iSeaBarbarianConversionPercent(0),
	m_iCapitalBuildingModifier(0),
	m_iPlotBuyCostModifier(0),
	m_iPlotCultureCostModifier(0),
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	m_iSciencePerGreatPersonBorn(0),
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	m_iNumTurnsBeforeMinorAlliesRefuseBribes(0),
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	m_iGoldenAgeTileBonusFaith(0),
#endif
	m_iCultureFromKills(0),
	m_iFaithFromKills(0),
	m_iCityCultureBonus(0),
	m_iCapitalThemingBonusModifier(0),
	m_iPolicyCostModifier(0),
	m_iCityConnectionTradeRouteChange(0),
	m_iWonderProductionModifier(0),
	m_iPlunderModifier(0),
	m_iImprovementMaintenanceModifier(0),
	m_iGoldenAgeDurationModifier(0),
	m_iGoldenAgeMoveChange(0),
	m_iGoldenAgeCombatModifier(0),
	m_iGoldenAgeTourismModifier(0),
	m_iGoldenAgeGreatArtistRateModifier(0),
	m_iGoldenAgeGreatMusicianRateModifier(0),
	m_iGoldenAgeGreatWriterRateModifier(0),
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	m_iGoldenAgeCultureModifier(0),
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	m_iProphetFaithCostModifier(0),
#endif
#ifdef SKIRM_TOKUGAWA
	m_iForeignTradeRouteGoldChange(0),
#endif
	m_iObsoleteTech(NO_TECH),
	m_iPrereqTech(NO_TECH),
	m_iExtraEmbarkMoves(0),
	m_iFreeUnitClassType(NO_UNITCLASS),
	m_iNaturalWonderFirstFinderGold(0),
	m_iNaturalWonderSubsequentFinderGold(0),
	m_iNaturalWonderYieldModifier(0),
	m_iNaturalWonderHappinessModifier(0),
	m_iNearbyImprovementCombatBonus(0),
	m_iNearbyImprovementBonusRange(0),
	m_iCultureBuildingYieldChange(0),
	m_iCombatBonusVsHigherTech(0),
	m_iCombatBonusVsLargerCiv(0),
	m_iLandUnitMaintenanceModifier(0),
	m_iNavalUnitMaintenanceModifier(0),
	m_iRazeSpeedModifier(0),
	m_iDOFGreatPersonModifier(0),
	m_iLuxuryHappinessRetention(0),
	m_iExtraHappinessPerLuxury(0), // NQMP GJS - New Netherlands UA
	m_iExtraSpies(0),
	m_iGreatWriterCultureModifier(0),
	m_iStartingDefenseUnitChange(0),
	m_iHappinessPerReligion(0), // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	m_fTrainedUnitXPPerFaithPerTurn(0.0f),
#endif
	m_iUnresearchedTechBonusFromKills(0),
	m_iExtraFoundedCityTerritoryClaimRange(0),
	m_iFreeSocialPoliciesPerEra(0),
	m_iNumTradeRoutesModifier(0),
	m_iTradeRouteResourceModifier(0),
#ifdef SKIRM_MOROCCO
	m_iInternalTradeGoldYieldChange(0),
	m_iInternalTradeCultureYieldChange(0),
#endif
	m_iUniqueLuxuryCities(0),
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	m_eYieldSettleUnit(NO_UNIT),
#endif
	m_iUniqueLuxuryQuantity(0),
#ifdef SKIRM_ICELAND_UA
	m_iSameTypeProductionModifier(0),
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	m_iTrainedUnitExtraMoves(0),
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	m_iEarlyGameExtraMoves(0),
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	m_iEnemyForestAttrition(0),
#endif
#ifdef SKIRM_ENGLAND
	m_iCivilianExtraMoves(0),
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	m_iCivilianOwnBorderExtraMoves(0),
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	m_iCombatModifierPerAdjacentDifferentType(0),
#endif
#ifdef SKIRM_BAVARIA_UA
	m_iWonderCompletionCulturePercent(0),
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	m_iCulturePerRevealedCapitalCulture(0),
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	m_iGoldPerCapitalPassingTradeRoute(0),
	m_iGoldPerNonCapitalPassingTradeRoute(0),
#endif
	m_iFoodFromChops(0),
	m_iProdFromChops(0),
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	m_iWLTKDProductionModifier(0),
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	m_iWLTKDCulture(0),
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	m_iLuxuryPlotProductionPopulation(0),
#endif
#ifdef SKIRM_MISSOURI
	m_iStarvingProductionModifier(0),
#endif
#ifdef SKIRM_FORTIFICATION
	m_iFortificationModifier(0),
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	m_iCityFoundBuildingProductionBurst(0),
#endif

	m_eSequenceUnitBuildingClass(NO_BUILDINGCLASS),
	m_eSequenceUnitMarkBuilding(NO_BUILDING),
	m_eFreeUnitPrereqTech(NO_TECH),
	m_eFreeBuilding(NO_BUILDING),

	m_eFreeCapitalBuilding(NO_BUILDING),
#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
	m_eFreeBuildingCapital(NO_BUILDING),
#endif
	m_eFreeBuildingPrereqTech(NO_TECH),
	m_eCapitalFreeBuildingPrereqTech(NO_TECH),
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	m_eEnhancedImprovementYieldTech(NO_TECH),
#endif

	m_eFreeBuildingOnConquest(NO_BUILDING),
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	m_eLowestTeamMilitaryPromotion(NO_PROMOTION),
#endif
	// Skirm TraitReformation
	m_bReligionEnhanceReformation(false),
#ifdef SKIRM_AKSUM
	m_bSpreadFoundedReligionFully(false),
#endif
#ifdef SKIRM_GROWTHEXPANSION
	m_bGrowthExpansion(false),
#endif
#ifdef SKIRM_NOFOODLOSS
	m_bNoFoodLoss(false),
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	m_bFriendlyForestDoubleMove(false),
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	m_bAdjacentFriendlyFormationBonus(false),
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	m_bDoubleSpecialistUnhappiness(false),
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	m_bIsExpandMining(false),
#endif
#ifdef SKIRM_NEBRASKA
	m_bIsNebraskaFarms(false),
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	m_bCityAdjacentFreshWater(false),
#endif
#ifdef SKIRM_TRAIT_MOORS
	m_bIsMoors(false),
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	m_bRevealNonTeamTrebuchets(false),
#endif
#ifdef SKIRM_BOLIVIA_UA
	m_bIsGreatPersonMineYield(false),
#endif
#ifdef SKIRM_SOVIET_TRAIT
	m_bCityCaptureProdRedistribution(false),
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	m_bFirstCaptureGoldenAge(false),
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	m_bFreeNationalWonderPrereqBuildingsOnTech(false),
#endif
#ifdef SKIRM_RANDOM_UA
	m_bRandomUA(false),
	m_bExcludeFromRandomUA(false),
#endif
	m_bFightWellDamaged(false),
	m_bMoveFriendlyWoodsAsRoad(false),
	m_bFasterAlongRiver(false),
	m_bFasterInHills(false),
	m_bEmbarkedAllWater(false),
	m_bEmbarkedToLandFlatCost(false),
	m_bNoHillsImprovementMaintenance(false),
	m_bTechBoostFromCapitalScienceBuildings(false),
	m_bStaysAliveZeroCities(false),
	m_bFaithFromUnimprovedForest(false),
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	m_bSeaTradeRoutesArePlunderImmune(false),
#endif

	// NQMP GJS - New France UA begin
	m_bEarnsGreatPersonOnSlotOrGuild(false),
	m_bHasBuiltWritersGuild(false),
	m_bHasBuiltArtistsGuild(false),
	m_bHasBuiltMusiciansGuild(false),
	// NQMP GJS - New France UA end

	m_bBonusReligiousBelief(false),
	m_bAbleToAnnexCityStates(false),
	m_bCrossesMountainsAfterGreatGeneral(false),
	m_bMayaCalendarBonuses(false),
	m_bNoAnnexing(false),
	m_bTechFromCityConquer(false),
	m_bUniqueLuxuryRequiresNewArea(false),
#ifdef LEKMOD_GEORGIA
	m_ppiBuildingCostOverride(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	m_pbBuildingConstructionAllowed(NULL),
#endif

	m_paiRouteMovementChange(NULL), // Skirm TraitRoad
	m_paiExtraYieldThreshold(NULL),
	m_paiYieldChange(NULL),
	m_paiRoadConnectedCityYieldChange(NULL),
	m_paiRailroadConnectedCityYieldChange(NULL),
	m_paiYieldFromKillsNearBorders(NULL),
	m_paiYieldChangeStrategicResources(NULL),
	m_paiYieldChangeLuxuryResources(NULL), // NQMP GJS - New Netherlands UA
	m_paiYieldChangeNaturalWonder(NULL),
	m_ppiResourceYieldChanges(NULL),// Skirm TraitResourceYieldChanges
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	m_ppiTerrainYieldChanges(NULL),
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	m_ppiFeatureYieldChanges(NULL),
#endif
	m_paiYieldChangePerTradePartner(NULL),
	m_paiYieldChangeIncomingTradeRoute(NULL),
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	m_paiInternalTradeRouteYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	m_paiCityYieldChangePerForeignTradeRoute(NULL),
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	m_paiRiverCityYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	m_paiBorderCivCityYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	m_paiOwnBorderCityYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	m_piGreatWorkYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	m_piGoldSpentYieldChange(NULL),
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	m_paiMajorityReligionYieldModifier(NULL),
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	m_iMajorityReligionPopulationLoss(0),
#endif
#ifdef SKIRM_TRAIT_MOURNING
	m_iMourningInterval(0),
	m_iMourningTurns(0),
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	m_iForeignConversionHolyCityPopulation(0),
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	m_iFirstTwoExpandCitiesPopulation(0),
#endif
	m_paiYieldModifier(NULL),
	m_piStrategicResourceQuantityModifier(NULL),
	m_piResourceQuantityModifiers(NULL),
	m_paiYieldChangePerImportedLuxury(NULL),
	m_paiYieldChangePerExportedLuxury(NULL),
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	m_piCapitalYieldChange(NULL),
	m_ppiCapitalEraYieldChange(NULL),
	m_ppiCapitalTechYieldChange(NULL),
	m_piCityYieldChange(NULL),
	m_ppiCityEraYieldChange(NULL),
	m_ppiCityTechYieldChange(NULL),
#endif
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	m_ppiImprovementYieldChanges(std::pair<int**, size_t>(NULL, 0)),
	m_ppiSpecialistYieldChanges(std::pair<int**, size_t>(NULL, 0)),
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	m_ppiBuildingClassYieldChanges(std::pair<int**, size_t>(NULL, 0)),
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	m_ppiEnhancedImprovementYieldChanges(std::pair<int**, size_t>(NULL, 0)),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	m_paiBuildingClassHappiness(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	m_paiBuildingClassProductionModifiers(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	m_pbBuildingClassFaithPurchaseEnabled(NULL),
#endif
#ifdef SKIRM_GERMANY
	m_ppiBuildingClassCompletionYieldBurstPercents(std::pair<int**, size_t>(NULL, 0)),
#endif
	m_ppiUnimprovedFeatureYieldChanges(std::pair<int**, size_t>(NULL, 0))
#else
	m_ppiImprovementYieldChanges(NULL),
	//Skirm TraitNoFreshWater
	m_ppiImprovementYieldChangesNoFreshWater(NULL),
	m_ppiSpecialistYieldChanges(NULL),
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	m_ppiBuildingClassYieldChanges(NULL),
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	m_ppiEnhancedImprovementYieldChanges(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	m_paiBuildingClassHappiness(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	m_paiBuildingClassProductionModifiers(NULL),
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	m_pbBuildingClassFaithPurchaseEnabled(NULL),
#endif
#ifdef SKIRM_GERMANY
	m_ppiBuildingClassCompletionYieldBurstPercents(NULL),
#endif
	m_ppiUnimprovedFeatureYieldChanges(NULL)
#endif
{
}

/// Destructor
CvTraitEntry::~CvTraitEntry()
{
	SAFE_DELETE_ARRAY(m_paiRoadConnectedCityYieldChange);
	SAFE_DELETE_ARRAY(m_paiRailroadConnectedCityYieldChange);
	SAFE_DELETE_ARRAY(m_paiYieldFromKillsNearBorders);
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	CvDatabaseUtility::SafeDelete2DArray(m_ppiImprovementYieldChanges.first, m_ppiImprovementYieldChanges.second);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiSpecialistYieldChanges.first, m_ppiSpecialistYieldChanges.second);
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiBuildingClassYieldChanges.first, m_ppiBuildingClassYieldChanges.second);
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiEnhancedImprovementYieldChanges.first, m_ppiEnhancedImprovementYieldChanges.second);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	SAFE_DELETE_ARRAY(m_paiBuildingClassHappiness);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	SAFE_DELETE_ARRAY(m_paiBuildingClassProductionModifiers);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	SAFE_DELETE_ARRAY(m_pbBuildingClassFaithPurchaseEnabled);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	SAFE_DELETE_ARRAY(m_pbBuildingConstructionAllowed);
#endif
#ifdef SKIRM_GERMANY
	CvDatabaseUtility::SafeDelete2DArray(m_ppiBuildingClassCompletionYieldBurstPercents.first, m_ppiBuildingClassCompletionYieldBurstPercents.second);
#endif
	CvDatabaseUtility::SafeDelete2DArray(m_ppiUnimprovedFeatureYieldChanges.first, m_ppiUnimprovedFeatureYieldChanges.second);
#else
	CvDatabaseUtility::SafeDelete2DArray(m_ppiImprovementYieldChanges);
#ifdef LEKMOD_GEORGIA
	CvDatabaseUtility::SafeDelete2DArray(m_ppiBuildingCostOverride);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	SAFE_DELETE_ARRAY(m_pbBuildingConstructionAllowed);
#endif
	//Skirm TraitNoFreshWater
	CvDatabaseUtility::SafeDelete2DArray(m_ppiImprovementYieldChangesNoFreshWater);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiSpecialistYieldChanges);
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiBuildingClassYieldChanges);
#endif
#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiEnhancedImprovementYieldChanges);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	SAFE_DELETE_ARRAY(m_paiBuildingClassHappiness);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	SAFE_DELETE_ARRAY(m_paiBuildingClassProductionModifiers);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	SAFE_DELETE_ARRAY(m_pbBuildingClassFaithPurchaseEnabled);
#endif
#ifdef SKIRM_GERMANY
	CvDatabaseUtility::SafeDelete2DArray(m_ppiBuildingClassCompletionYieldBurstPercents);
#endif
	CvDatabaseUtility::SafeDelete2DArray(m_ppiUnimprovedFeatureYieldChanges);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiResourceYieldChanges); // Skirm TraitResourceYieldChanges
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiTerrainYieldChanges);
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	CvDatabaseUtility::SafeDelete2DArray(m_ppiFeatureYieldChanges);
#endif
	SAFE_DELETE_ARRAY(m_paiRouteMovementChange); // Skirm TraitRoad
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	SAFE_DELETE_ARRAY(m_paiCityYieldChangePerForeignTradeRoute);
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	SAFE_DELETE_ARRAY(m_piCapitalYieldChange);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiCapitalEraYieldChange);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiCapitalTechYieldChange);
	SAFE_DELETE_ARRAY(m_piCityYieldChange);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiCityEraYieldChange);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiCityTechYieldChange);
#endif
}

/// Accessor:: Modifier to experience needed for new level
int CvTraitEntry::GetLevelExperienceModifier() const
{
	return m_iLevelExperienceModifier;
}

/// Accessor:: Great person generation rate change
int CvTraitEntry::GetGreatPeopleRateModifier() const
{
	return m_iGreatPeopleRateModifier;
}

/// Accessor:: Great scientist generation rate change
int CvTraitEntry::GetGreatScientistRateModifier() const
{
	return m_iGreatScientistRateModifier;
}

/// Accessor:: Great general generation rate change
int CvTraitEntry::GetGreatGeneralRateModifier() const
{
	return m_iGreatGeneralRateModifier;
}

/// Accessor:: Great general additional combat bonus
int CvTraitEntry::GetGreatGeneralExtraBonus() const
{
	return m_iGreatGeneralExtraBonus;
}

/// Accessor:: Influence gained for gifting GP to city state
int CvTraitEntry::GetGreatPersonGiftInfluence() const
{
	return m_iGreatPersonGiftInfluence;
}

/// Accessor:: Overall production boost
int CvTraitEntry::GetMaxGlobalBuildingProductionModifier() const
{
	return m_iMaxGlobalBuildingProductionModifier;
}

/// Accessor:: Team production boost
int CvTraitEntry::GetMaxTeamBuildingProductionModifier() const
{
	return m_iMaxTeamBuildingProductionModifier;
}

/// Accessor:: Player production boost
int CvTraitEntry::GetMaxPlayerBuildingProductionModifier() const
{
	return m_iMaxPlayerBuildingProductionModifier;
}

/// Accessor:: City unhappiness change
int CvTraitEntry::GetCityUnhappinessModifier() const
{
	return m_iCityUnhappinessModifier;
}

/// Accessor:: Unhappiness change based on overall population
int CvTraitEntry::GetBuildingClassLocalPopulationUnhappinessModifier(BuildingClassTypes eBuildingClass) const
{
    const int iClass = (int)eBuildingClass;
    if(iClass < 0 || iClass >= (int)m_vBuildingClassLocalPopulationUnhappinessModifiers.size())
        return 0;
    return m_vBuildingClassLocalPopulationUnhappinessModifiers[iClass];
}

int CvTraitEntry::GetPopulationUnhappinessModifier() const
{
	return m_iPopulationUnhappinessModifier;
}

/// Accessor:: percent boost in value of city state bonuses
int CvTraitEntry::GetCityStateBonusModifier() const
{
	return m_iCityStateBonusModifier;
}

/// Accessor:: percent boost in value of city state bonuses
int CvTraitEntry::GetCityStateFriendshipModifier() const
{
	return m_iCityStateFriendshipModifier;
}

/// Accessor:: percent boost in value of city state bonuses
int CvTraitEntry::GetCityStateCombatModifier() const
{
	return m_iCityStateCombatModifier;
}

/// Accessor:: percent chance a barbarian camp joins this civ
int CvTraitEntry::GetLandBarbarianConversionPercent() const
{
	return m_iLandBarbarianConversionPercent;
}

/// Accessor:: extra copies of the camp guard created if it joins this civ
int CvTraitEntry::GetLandBarbarianConversionExtraUnits() const
{
	return m_iLandBarbarianConversionExtraUnits;
}

/// Accessor:: percent chance a barbarian naval unit joins this civ
int CvTraitEntry::GetSeaBarbarianConversionPercent() const
{
	return m_iSeaBarbarianConversionPercent;
}

/// Accessor:: discount when constructing a building that is already present in capital
int CvTraitEntry::GetCapitalBuildingModifier() const
{
	return m_iCapitalBuildingModifier;
}

/// Accessor:: cheaper purchase of tiles for culture border expansion
int CvTraitEntry::GetPlotBuyCostModifier() const
{
	return m_iPlotBuyCostModifier;
}

/// Accessor:: increased rate of culture border expansion
int CvTraitEntry::GetPlotCultureCostModifier() const
{
	return m_iPlotCultureCostModifier;
}

#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
/// Accessor:: science from great person spawning
int CvTraitEntry::GetSciencePerGreatPersonBorn() const
{
	return m_iSciencePerGreatPersonBorn;
}
#endif

#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
/// Accessor:: num turns before minor allies refuse bribes
int CvTraitEntry::GetNumTurnsBeforeMinorAlliesRefuseBribes() const
{
	return m_iNumTurnsBeforeMinorAlliesRefuseBribes;
}
#endif

#ifdef NQ_GOLDEN_PILGRIMAGE
/// Accessor:: during golden ages, tiles that get bonus gold also get this much bonus faith
int CvTraitEntry::GetGoldenAgeTileBonusFaith() const
{
	return m_iGoldenAgeTileBonusFaith;
}
#endif


/// Accessor:: culture for kills
int CvTraitEntry::GetCultureFromKills() const
{
	return m_iCultureFromKills;
}

/// Accessor:: faith for kills
int CvTraitEntry::GetFaithFromKills() const
{
	return m_iFaithFromKills;
}

/// Accessor:: extra culture from buildings that provide culture
int CvTraitEntry::GetCityCultureBonus() const
{
	return m_iCityCultureBonus;
}

/// Accessor:: boost to theming bonuses in capital
int CvTraitEntry::GetCapitalThemingBonusModifier() const
{
	return m_iCapitalThemingBonusModifier;
}

/// Accessor:: discount on buying policies
int CvTraitEntry::GetPolicyCostModifier() const
{
	return m_iPolicyCostModifier;
}

/// Accessor:: extra money from trade routes
int CvTraitEntry::GetCityConnectionTradeRouteChange() const
{
	return m_iCityConnectionTradeRouteChange;
}

/// Accessor:: boost in wonder building speed
int CvTraitEntry::GetWonderProductionModifier() const
{
	return m_iWonderProductionModifier;
}

/// Accessor:: boost in gold received from cities and barbarian camps
int CvTraitEntry::GetPlunderModifier() const
{
	return m_iPlunderModifier;
}

/// Accessor:: percent change to cost of improvement maintenance
int CvTraitEntry::GetImprovementMaintenanceModifier() const
{
	return m_iImprovementMaintenanceModifier;
}

/// Accessor:: extra length of each golden age
int CvTraitEntry::GetGoldenAgeDurationModifier() const
{
	return m_iGoldenAgeDurationModifier;
}

/// Accessor:: movement bonus during golden ages
int CvTraitEntry::GetGoldenAgeMoveChange() const
{
	return m_iGoldenAgeMoveChange;
}

/// Accessor:: combat bonus during golden ages
int CvTraitEntry::GetGoldenAgeCombatModifier() const
{
	return m_iGoldenAgeCombatModifier;
}

/// Accessor:: tourism bonus during golden ages
int CvTraitEntry::GetGoldenAgeTourismModifier() const
{
	return m_iGoldenAgeTourismModifier;
}

/// Accessor:: artist bonus during golden ages
int CvTraitEntry::GetGoldenAgeGreatArtistRateModifier() const
{
	return m_iGoldenAgeGreatArtistRateModifier;
}

/// Accessor:: musician bonus during golden ages
int CvTraitEntry::GetGoldenAgeGreatMusicianRateModifier() const
{
	return m_iGoldenAgeGreatMusicianRateModifier;
}

/// Accessor:: writer bonus during golden ages
int CvTraitEntry::GetGoldenAgeGreatWriterRateModifier() const
{
	return m_iGoldenAgeGreatWriterRateModifier;
}

#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
int CvTraitEntry::GetGoldenAgeCultureModifier() const
{
	return m_iGoldenAgeCultureModifier;
}
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
/// % change of the Faith needed for the next Great Prophet
int CvTraitEntry::GetProphetFaithCostModifier() const
{
	return m_iProphetFaithCostModifier;
}
#endif

/// Accessor:: combat bonus during golden ages
int CvTraitEntry::GetExtraEmbarkMoves() const
{
	return m_iExtraEmbarkMoves;
}

/// Accessor: what unit does this trait provide?
int CvTraitEntry::GetFreeUnitClassType() const
{
	return m_iFreeUnitClassType;
}

/// Accessor:: bonus gold for being first to find a natural wonder
int CvTraitEntry::GetNaturalWonderFirstFinderGold() const
{
	return m_iNaturalWonderFirstFinderGold;
}

/// Accessor:: bonus gold for being first to find a natural wonder
int CvTraitEntry::GetNaturalWonderSubsequentFinderGold() const
{
	return m_iNaturalWonderSubsequentFinderGold;
}

/// Accessor:: modifier to bonuses for having natural wonders worked or in territory
int CvTraitEntry::GetNaturalWonderYieldModifier() const
{
	return m_iNaturalWonderYieldModifier;
}

/// Accessor: modifier to happiness received from finding natural wonders
int CvTraitEntry::GetNaturalWonderHappinessModifier() const
{
	return m_iNaturalWonderHappinessModifier;
}

/// Accessor: size of combat bonus for nearby improvements
int CvTraitEntry::GetNearbyImprovementCombatBonus() const
{
	return m_iNearbyImprovementCombatBonus;
}

/// Skirm TraitReformation 
bool CvTraitEntry::IsReligionEnhanceReformation() const
{
	return m_bReligionEnhanceReformation;
}

#ifdef SKIRM_AKSUM
bool CvTraitEntry::IsSpreadFoundedReligionFully() const
{
	return m_bSpreadFoundedReligionFully;
}
#endif

#ifdef SKIRM_GROWTHEXPANSION
bool CvTraitEntry::IsGrowthExpansion() const
{
	return m_bGrowthExpansion;
}
#endif

#ifdef SKIRM_NOFOODLOSS
bool CvTraitEntry::IsNoFoodLoss() const
{
	return m_bNoFoodLoss;
}
#endif

#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
bool CvTraitEntry::IsFriendlyForestDoubleMove() const
{
	return m_bFriendlyForestDoubleMove;
}
#endif

#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
bool CvTraitEntry::IsAdjacentFriendlyFormationBonus() const
{
	return m_bAdjacentFriendlyFormationBonus;
}
#endif

#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
bool CvTraitEntry::IsDoubleSpecialistUnhappiness() const
{
	return m_bDoubleSpecialistUnhappiness;
}
#endif

#ifdef SKIRM_TRAIT_EXPAND_MINING
bool CvTraitEntry::IsExpandMining() const
{
	return m_bIsExpandMining;
}
#endif

#ifdef SKIRM_NEBRASKA
bool CvTraitEntry::IsNebraskaFarms() const
{
	return m_bIsNebraskaFarms;
}
#endif

#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
bool CvTraitEntry::IsCityAdjacentFreshWater() const
{
	return m_bCityAdjacentFreshWater;
}
#endif

#ifdef SKIRM_TRAIT_MOORS
bool CvTraitEntry::IsMoors() const
{
	return m_bIsMoors;
}
#endif

#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
bool CvTraitEntry::IsRevealNonTeamTrebuchets() const
{
	return m_bRevealNonTeamTrebuchets;
}
#endif

#ifdef SKIRM_BOLIVIA_UA
bool CvTraitEntry::IsGreatPersonMineYield() const
{
	return m_bIsGreatPersonMineYield;
}
#endif

#ifdef SKIRM_SOVIET_TRAIT
bool CvTraitEntry::IsCityCaptureProdRedistribution() const
{
	return m_bCityCaptureProdRedistribution;
}
#endif

#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
bool CvTraitEntry::IsFirstCaptureGoldenAge() const
{
	return m_bFirstCaptureGoldenAge;
}
#endif

#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
bool CvTraitEntry::IsFreeNationalWonderPrereqBuildingsOnTech() const
{
	return m_bFreeNationalWonderPrereqBuildingsOnTech;
}
#endif

#ifdef SKIRM_RANDOM_UA
bool CvTraitEntry::IsRandomUA() const
{
	return m_bRandomUA;
}

bool CvTraitEntry::IsExcludeFromRandomUA() const
{
	return m_bExcludeFromRandomUA;
}
#endif

/// Accessor: range of bonus from nearby improvements
int CvTraitEntry::GetNearbyImprovementBonusRange() const
{
	return m_iNearbyImprovementBonusRange;
}

/// Accessor: extra yield for culture buildings
int CvTraitEntry::GetCultureBuildingYieldChange() const
{
	return m_iCultureBuildingYieldChange;
}

/// Accessor: combat bonus in own territory vs. higher tech units
int CvTraitEntry::GetCombatBonusVsHigherTech() const
{
	return m_iCombatBonusVsHigherTech;
}

/// Accessor: combat bonus vs. civ with more cities
int CvTraitEntry::GetCombatBonusVsLargerCiv() const
{
	return m_iCombatBonusVsLargerCiv;
}

/// Accessor: change to speed razing cities
int CvTraitEntry::GetRazeSpeedModifier() const
{
	return m_iRazeSpeedModifier;
}

/// Accessor: great person boost from friendship
int CvTraitEntry::GetDOFGreatPersonModifier() const
{
	return m_iDOFGreatPersonModifier;
}

/// Accessor: change to usual cost for maintaining land units
int CvTraitEntry::GetLandUnitMaintenanceModifier() const
{
	return m_iLandUnitMaintenanceModifier;
}

/// Accessor: change to usual cost for maintaining naval units
int CvTraitEntry::GetNavalUnitMaintenanceModifier() const
{
	return m_iNavalUnitMaintenanceModifier;
}

/// Accessor: percentage of happiness retained from luxuries traded away
int CvTraitEntry::GetLuxuryHappinessRetention() const
{
	return m_iLuxuryHappinessRetention;
}

// NQMP GJS - New Netherlands UA BEGIN
/// Accessor: extra happiness for the empire per unique luxury
int CvTraitEntry::GetExtraHappinessPerLuxury() const
{
	return m_iExtraHappinessPerLuxury;
}

// NQMP GJS - New Netherlands UA END

/// Accessor: number of extra spies
int CvTraitEntry::GetExtraSpies() const
{
	return m_iExtraSpies;
}

// NQMP GJS - New Ottoman UA begin
/// Accessor: number of extra spies
int CvTraitEntry::GetGreatWriterCultureModifier() const
{
	return m_iGreatWriterCultureModifier;
}

int CvTraitEntry::GetStartingDefenseUnitChange() const
{
	return m_iStartingDefenseUnitChange;
}

BuildingClassTypes CvTraitEntry::GetSequenceUnitBuildingClass() const
{
	return m_eSequenceUnitBuildingClass;
}

BuildingTypes CvTraitEntry::GetSequenceUnitMarkBuilding() const
{
	return m_eSequenceUnitMarkBuilding;
}

const std::vector<UnitClassTypes>& CvTraitEntry::GetSequenceUnits() const
{
	return m_aeSequenceUnits;
}

int CvTraitEntry::GetRoadConnectedCityYieldChange(int i) const
{
	return m_paiRoadConnectedCityYieldChange ? m_paiRoadConnectedCityYieldChange[i] : 0;
}

int CvTraitEntry::GetRailroadConnectedCityYieldChange(int i) const
{
	return m_paiRailroadConnectedCityYieldChange ? m_paiRailroadConnectedCityYieldChange[i] : 0;
}

int CvTraitEntry::GetYieldFromKillsNearBorders(int i) const
{
	return m_paiYieldFromKillsNearBorders ? m_paiYieldFromKillsNearBorders[i] : 0;
}

int CvTraitEntry::GetHappinessPerReligion() const
{
	return m_iHappinessPerReligion;
}
#ifdef SKIRM_OTTOMAN_UA
float CvTraitEntry::GetTrainedUnitXPPerFaithPerTurn() const
{
	return m_fTrainedUnitXPPerFaithPerTurn;
}
#endif
// NQMP GJS - New Ottoman UA end

/// Accessor: modifier for beaker bonus towards unresearched tech upon killing unit from that tech
int CvTraitEntry::GetUnresearchedTechBonusFromKills() const
{
	return m_iUnresearchedTechBonusFromKills;
}

int CvTraitEntry::GetExtraFoundedCityTerritoryClaimRange() const
{
	return m_iExtraFoundedCityTerritoryClaimRange;
}

/// Accessor: extra social policy from advancing to the next age
int CvTraitEntry::GetFreeSocialPoliciesPerEra() const
{
	return m_iFreeSocialPoliciesPerEra;
}

int CvTraitEntry::GetNumTradeRoutesModifier() const
{
	return m_iNumTradeRoutesModifier;
}

int CvTraitEntry::GetTradeRouteResourceModifier() const
{
	return m_iTradeRouteResourceModifier;
}

int CvTraitEntry::GetUniqueLuxuryCities() const
{
	return m_iUniqueLuxuryCities;
}

int CvTraitEntry::GetUniqueLuxuryQuantity() const
{
	return m_iUniqueLuxuryQuantity;
}

int CvTraitEntry::GetWorkerSpeedModifier() const
{
	return m_iWorkerSpeedModifier;
}

int CvTraitEntry::GetAfraidMinorPerTurnInfluence() const
{
	return m_iAfraidMinorPerTurnInfluence;
}

int CvTraitEntry::GetLandTradeRouteRangeBonus() const
{
	return m_iLandTradeRouteRangeBonus;
}

int CvTraitEntry::GetTradeReligionModifier() const
{
	return m_iTradeReligionModifier;
}

int CvTraitEntry::GetTradeBuildingModifier() const
{
	return m_iTradeBuildingModifier;
}

#ifdef SKIRM_MOROCCO
int CvTraitEntry::GetInternalTradeGoldYieldChange() const
{
	return m_iInternalTradeGoldYieldChange;
}

int CvTraitEntry::GetInternalTradeCultureYieldChange() const
{
	return m_iInternalTradeCultureYieldChange;
}
#endif
#ifdef SKIRM_ICELAND_UA
int CvTraitEntry::GetSameTypeProductionModifier() const
{
	return m_iSameTypeProductionModifier;
}
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
int CvTraitEntry::GetTrainedUnitExtraMoves() const
{
	return m_iTrainedUnitExtraMoves;
}
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
int CvTraitEntry::GetEarlyGameExtraMoves() const
{
	return m_iEarlyGameExtraMoves;
}
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
int CvTraitEntry::GetEnemyForestAttrition() const
{
	return m_iEnemyForestAttrition;
}
#endif
#ifdef SKIRM_ENGLAND
int CvTraitEntry::GetCivilianExtraMoves() const
{
	return m_iCivilianExtraMoves;
}
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
int CvTraitEntry::GetCivilianOwnBorderExtraMoves() const
{
	return m_iCivilianOwnBorderExtraMoves;
}
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
int CvTraitEntry::GetCombatModifierPerAdjacentDifferentType() const
{
	return m_iCombatModifierPerAdjacentDifferentType;
}
#endif
#ifdef SKIRM_BAVARIA_UA
int CvTraitEntry::GetWonderCompletionCulturePercent() const
{
	return m_iWonderCompletionCulturePercent;
}
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
int CvTraitEntry::GetCulturePerRevealedCapitalCulture() const
{
	return m_iCulturePerRevealedCapitalCulture;
}
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
int CvTraitEntry::GetGoldPerCapitalPassingTradeRoute() const
{
	return m_iGoldPerCapitalPassingTradeRoute;
}
int CvTraitEntry::GetGoldPerNonCapitalPassingTradeRoute() const
{
	return m_iGoldPerNonCapitalPassingTradeRoute;
}
#endif
int CvTraitEntry::GetFoodFromChops() const
{
	return m_iFoodFromChops;
}

int CvTraitEntry::GetProdFromChops() const
{
	return m_iProdFromChops;
}

#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
int CvTraitEntry::GetWLTKDProductionModifier() const
{
	return m_iWLTKDProductionModifier;
}
#endif

#ifdef SKIRM_TRAIT_WLTKD_CULTURE
int CvTraitEntry::GetWLTKDCulture() const
{
	return m_iWLTKDCulture;
}
#endif

#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
int CvTraitEntry::GetLuxuryPlotProductionPopulation() const
{
	return m_iLuxuryPlotProductionPopulation;
}
#endif

#ifdef SKIRM_MISSOURI
int CvTraitEntry::GetStarvingProductionModifier() const
{
	return m_iStarvingProductionModifier;
}
#endif

#ifdef SKIRM_FORTIFICATION
int CvTraitEntry::GetFortificationModifier() const
{
	return m_iFortificationModifier;
}

#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
int CvTraitEntry::GetCityFoundBuildingProductionBurst() const
{
	return m_iCityFoundBuildingProductionBurst;
}
#endif

// CMP DLL Table inserts ~EAP

TechTypes CvTraitEntry::GetFreeBuildingPrereqTech() const
{
	return m_eFreeBuildingPrereqTech;
}
TechTypes CvTraitEntry::GetCapitalFreeBuildingPrereqTech() const
{
	return m_eCapitalFreeBuildingPrereqTech;
}

/// Accessor: tech that triggers this free unit
TechTypes CvTraitEntry::GetFreeUnitPrereqTech() const
{
	return m_eFreeUnitPrereqTech;
}
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
UnitTypes CvTraitEntry::GetYieldSettleUnit() const
{
	return m_eYieldSettleUnit;
}
#endif

/// Accessor: tech that triggers this free unit
ImprovementTypes CvTraitEntry::GetCombatBonusImprovement() const
{
	return m_eCombatBonusImprovement;
}

/// Accessor: free building in each city
BuildingTypes CvTraitEntry::GetFreeBuilding() const
{
	return m_eFreeBuilding;
}

/// Does the capital get a free building? -- From CMP DLL
BuildingTypes CvTraitEntry::GetFreeCapitalBuilding() const
{
	return m_eFreeCapitalBuilding;
}

#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
BuildingTypes CvTraitEntry::GetFreeBuildingCapital() const
{
	return m_eFreeBuildingCapital;
}
#endif

/// Accessor: free building in each city conquered
BuildingTypes CvTraitEntry::GetFreeBuildingOnConquest() const
{
	return m_eFreeBuildingOnConquest;
}

#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
//	--------------------------------------------------------------------------------
PromotionTypes CvTraitEntry::GetLowestTeamMilitaryPromotion() const
{
	return m_eLowestTeamMilitaryPromotion;
}
#endif

/// Accessor:: does this civ get combat bonuses when damaged?
bool CvTraitEntry::IsFightWellDamaged() const
{
	return m_bFightWellDamaged;
}

/// Accessor:: does this civ move units through forest as if it is road?
bool CvTraitEntry::IsMoveFriendlyWoodsAsRoad() const
{
	return m_bMoveFriendlyWoodsAsRoad;
}

/// Accessor:: does this civ move along rivers like a Scout?
bool CvTraitEntry::IsFasterAlongRiver() const
{
	return m_bFasterAlongRiver;
}

/// Accessor:: does this civ move in Hills like a Scout?
bool CvTraitEntry::IsFasterInHills() const
{
	return m_bFasterInHills;
}

/// Accessor:: are our embarked units allowed to enter ocean?
bool CvTraitEntry::IsEmbarkedAllWater() const
{
	return m_bEmbarkedAllWater;
}

/// Accessor:: are our embarked units able to move to land for 1 MP?
bool CvTraitEntry::IsEmbarkedToLandFlatCost() const
{
	return m_bEmbarkedToLandFlatCost;
}

/// Accessor:: free improvement maintenance in hills?
bool CvTraitEntry::IsNoHillsImprovementMaintenance() const
{
	return m_bNoHillsImprovementMaintenance;
}

/// Accessor:: tech boost when build science building in capital?
bool CvTraitEntry::IsTechBoostFromCapitalScienceBuildings() const
{
	return m_bTechBoostFromCapitalScienceBuildings;
}

/// Accessor:: does this civ still exist with zero cities?
bool CvTraitEntry::IsStaysAliveZeroCities() const
{
	return m_bStaysAliveZeroCities;
}

/// Accessor: does this civ get Faith from settling cities near Forest?
bool CvTraitEntry::IsFaithFromUnimprovedForest() const
{
	return m_bFaithFromUnimprovedForest;
}

#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
/// Accessor: does this civ have naval trade units that are immune to plundering?
bool CvTraitEntry::IsSeaTradeRoutesArePlunderImmune() const
{
	return m_bSeaTradeRoutesArePlunderImmune;
}
#endif

// NQMP GJS - New France UA begin
// Accessor: does this civ get free cultural Great People from Guilds and Wonders with Great Works Slots?
bool CvTraitEntry::IsEarnsGreatPersonOnSlotOrGuild() const
{
	return m_bEarnsGreatPersonOnSlotOrGuild;
}
// Accessor: has this civ already built a writer's guild?
bool CvTraitEntry::IsHasBuiltWritersGuild() const
{
	return m_bHasBuiltWritersGuild;
};
// Mutator: set whether this civ has already built a writer's guild
void CvTraitEntry::SetHasBuiltWritersGuild(bool hasBuilt)
{
	m_bHasBuiltWritersGuild = hasBuilt;
};
// Accessor: has this civ already built an artist's guild?
bool CvTraitEntry::IsHasBuiltArtistsGuild() const
{
	return m_bHasBuiltArtistsGuild;
};
// Mutator: set whether this civ has already built a writer's guild
void CvTraitEntry::SetHasBuiltArtistsGuild(bool hasBuilt)
{
	m_bHasBuiltArtistsGuild = hasBuilt;
};
// Accessor: has this civ already built a musician's guild?
bool CvTraitEntry::IsHasBuiltMusiciansGuild() const
{
	return m_bHasBuiltMusiciansGuild;
};
// Mutator: set whether this civ has already built a writer's guild
void CvTraitEntry::SetHasBuiltMusiciansGuild(bool hasBuilt)
{
	m_bHasBuiltMusiciansGuild = hasBuilt;
};
// NQMP GJS - New France UA end

/// Accessor: does this civ get a bonus religious belief?
bool CvTraitEntry::IsBonusReligiousBelief() const
{
	return m_bBonusReligiousBelief;
}

/// Accessor: does this civ have the ability to use gold to annex city states?
bool CvTraitEntry::IsAbleToAnnexCityStates() const
{
	return m_bAbleToAnnexCityStates;
}

/// Accessor: do combat units have the ability to cross mountains after a great general is born?
bool CvTraitEntry::IsCrossesMountainsAfterGreatGeneral() const
{
	return m_bCrossesMountainsAfterGreatGeneral;
}

/// Accessor: is this civ receiving bonuses based on the Maya calendar?
bool CvTraitEntry::IsMayaCalendarBonuses() const
{
	return m_bMayaCalendarBonuses;
}

/// Accessor: is this civ prevented from annexing cities?
bool CvTraitEntry::IsNoAnnexing() const
{
	return m_bNoAnnexing;
}

/// Accessor: does this civ get a tech from conquering a city?
bool CvTraitEntry::IsTechFromCityConquer() const
{
	return m_bTechFromCityConquer;
}

/// Accessor: do unique luxuries only get added into cities founded on new continents?
bool CvTraitEntry::IsUniqueLuxuryRequiresNewArea() const
{
	return m_bUniqueLuxuryRequiresNewArea;
}

/// Accessor: Do rivers count as trade roads
bool CvTraitEntry::IsRiverTradeRoad() const
{
	return m_bRiverTradeRoad;
}

/// Accessor: Do our units not anger City-States when they intrude in their lands?
bool CvTraitEntry::IsAngerFreeIntrusionOfCityStates() const
{
	return m_bAngerFreeIntrusionOfCityStates;
}

/// Accessor:: Get brief text description
const char* CvTraitEntry::getShortDescription() const
{
	return m_strShortDescription;
}

/// Accessor:: Set brief text description
void CvTraitEntry::setShortDescription(const char* szVal)
{
	m_strShortDescription = szVal;
}

/// Accessor:: 1 extra yield comes all tiles with a base yield of this
int CvTraitEntry::GetExtraYieldThreshold(int i) const
{
	return m_paiExtraYieldThreshold ? m_paiExtraYieldThreshold[i] : -1;
}

/// Accessor:: Additional yield
int CvTraitEntry::GetYieldChange(int i) const
{
	return m_paiYieldChange ? m_paiYieldChange[i] : -1;
}
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
int CvTraitEntry::GetCapitalYieldChange(int i) const
{
	return m_piCapitalYieldChange ? m_piCapitalYieldChange[i] : 0;
}
int CvTraitEntry::GetCapitalEraYieldChange(int i, int j) const
{
	return m_ppiCapitalEraYieldChange ? m_ppiCapitalEraYieldChange[i][j] : 0;
}
int CvTraitEntry::GetCapitalTechYieldChange(int i, int j) const
{
	return m_ppiCapitalTechYieldChange ? m_ppiCapitalTechYieldChange[i][j] : 0;
}
int CvTraitEntry::GetCityYieldChange(int i) const
{
	return m_piCityYieldChange ? m_piCityYieldChange[i] : 0;
}
int CvTraitEntry::GetCityEraYieldChange(int i, int j) const
{
	return m_ppiCityEraYieldChange ? m_ppiCityEraYieldChange[i][j] : 0;
}
int CvTraitEntry::GetCityTechYieldChange(int i, int j) const
{
	return m_ppiCityTechYieldChange ? m_ppiCityTechYieldChange[i][j] : 0;
}
#endif
/// Accessor:: Extra yield from strategic resources
int CvTraitEntry::GetYieldChangeStrategicResources(int i) const
{
	return m_paiYieldChangeStrategicResources ? m_paiYieldChangeStrategicResources[i] : -1;
}

// NQMP GJS - New Netherlands UA BEGIN 
/// Accessor:: Extra yield from luxury resources
int CvTraitEntry::GetYieldChangeLuxuryResources(int i) const
{
	return m_paiYieldChangeLuxuryResources ? m_paiYieldChangeLuxuryResources[i] : -1;
}
// NQMP GJS - New Netherlands UA END

/// Accessor:: Extra yield from natural wonders
int CvTraitEntry::GetYieldChangeNaturalWonder(int i) const
{
	return m_paiYieldChangeNaturalWonder ? m_paiYieldChangeNaturalWonder[i] : -1;
}

/// Accessor:: Extra yield from trade partners
int CvTraitEntry::GetYieldChangePerTradePartner(int i) const
{
	return m_paiYieldChangePerTradePartner ? m_paiYieldChangePerTradePartner[i] : -1;
}

/// Accessor:: Extra yield from incoming trade routes
int CvTraitEntry::GetYieldChangeIncomingTradeRoute(int i) const
{
	return m_paiYieldChangeIncomingTradeRoute ? m_paiYieldChangeIncomingTradeRoute[i] : -1;
}

#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
int CvTraitEntry::GetInternalTradeRouteYieldChange(int i) const
{
	return m_paiInternalTradeRouteYieldChange ? m_paiInternalTradeRouteYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
int CvTraitEntry::GetCityYieldChangePerForeignTradeRoute(int i) const
{
	return m_paiCityYieldChangePerForeignTradeRoute ? m_paiCityYieldChangePerForeignTradeRoute[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
int CvTraitEntry::GetRiverCityYieldChange(int i) const
{
	return m_paiRiverCityYieldChange ? m_paiRiverCityYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
int CvTraitEntry::GetBorderCivCityYieldChange(int i) const
{
	return m_paiBorderCivCityYieldChange ? m_paiBorderCivCityYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
int CvTraitEntry::GetOwnBorderCityYieldChange(int i) const
{
	return m_paiOwnBorderCityYieldChange ? m_paiOwnBorderCityYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
int CvTraitEntry::GetGreatWorkYieldChange(int i) const
{
	return m_piGreatWorkYieldChange ? m_piGreatWorkYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
int CvTraitEntry::GetGoldSpentYieldChange(int i) const
{
	return m_piGoldSpentYieldChange ? m_piGoldSpentYieldChange[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
int CvTraitEntry::GetMajorityReligionYieldModifier(int i) const
{
	return m_paiMajorityReligionYieldModifier ? m_paiMajorityReligionYieldModifier[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
int CvTraitEntry::GetMajorityReligionPopulationLoss() const
{
	return m_iMajorityReligionPopulationLoss;
}
#endif

#ifdef SKIRM_TRAIT_MOURNING
/// Kim Dynasty: elapsed turns between two mournings (0 = never)
int CvTraitEntry::GetMourningInterval() const
{
	return m_iMourningInterval;
}

/// Kim Dynasty: length of one mourning in turns
int CvTraitEntry::GetMourningTurns() const
{
	return m_iMourningTurns;
}
#endif

#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
int CvTraitEntry::GetForeignConversionHolyCityPopulation() const
{
	return m_iForeignConversionHolyCityPopulation;
}
#endif

#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
int CvTraitEntry::GetFirstTwoExpandCitiesPopulation() const
{
	return m_iFirstTwoExpandCitiesPopulation;
}
#endif

/// Accessor:: Modifier to yield
int CvTraitEntry::GetYieldModifier(int i) const
{
	return m_paiYieldModifier ? m_paiYieldModifier[i] : -1;
}

/// Accessor:: Additional quantity of strategic resources
int CvTraitEntry::GetStrategicResourceQuantityModifier(int i) const
{
	return m_piStrategicResourceQuantityModifier ? m_piStrategicResourceQuantityModifier[i] : -1;
}

/// Accessor:: Additional quantity of a specific resource
int CvTraitEntry::GetResourceQuantityModifier(int i) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_piResourceQuantityModifiers ? m_piResourceQuantityModifiers[i] : -1;
}

/// Accessor:: Yields from imported luxuries
int CvTraitEntry::GetYieldChangePerImportedLuxury(int i) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of b ounds");
	return m_paiYieldChangePerImportedLuxury ? m_paiYieldChangePerImportedLuxury[i] : -1;
}

/// Accessor:: Yields from exported luxuries
int CvTraitEntry::GetYieldChangePerExportedLuxury(int i) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of b ounds");
	return m_paiYieldChangePerExportedLuxury ? m_paiYieldChangePerExportedLuxury[i] : -1;
}

// Skirm TraitRoad
int CvTraitEntry::GetRouteMovementChange(int i) const
{
	CvAssertMsg(i < GC.getNumRouteInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_paiRouteMovementChange ? m_paiRouteMovementChange[i] : 0;
}

/// Accessor:: Extra yield from an improvement
int CvTraitEntry::GetImprovementYieldChanges(ImprovementTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumImprovementInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiImprovementYieldChanges.first ? m_ppiImprovementYieldChanges.first[eIndex1][eIndex2] : 0;
#else
	return m_ppiImprovementYieldChanges ? m_ppiImprovementYieldChanges[eIndex1][eIndex2] : 0;
#endif
}

/// Skirm TraitNoFreshWater
int CvTraitEntry::GetImprovementYieldChangesNoFreshWater(ImprovementTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumImprovementInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiImprovementYieldChanges.first ? m_ppiImprovementYieldChanges.first[eIndex1][eIndex2] : 0;
#else
	return m_ppiImprovementYieldChangesNoFreshWater ? m_ppiImprovementYieldChangesNoFreshWater[eIndex1][eIndex2] : 0;
#endif
}

/// Accessor:: Extra yield from an improvement
int CvTraitEntry::GetSpecialistYieldChanges(SpecialistTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumSpecialistInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiSpecialistYieldChanges.first ? m_ppiSpecialistYieldChanges.first[eIndex1][eIndex2] : 0;
#else
	return m_ppiSpecialistYieldChanges ? m_ppiSpecialistYieldChanges[eIndex1][eIndex2] : 0;
#endif
}

#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
/// Accessor:: Extra yield from a building class
int CvTraitEntry::GetBuildingClassYieldChange(int i, int j) const
{
	CvAssertMsg(i < GC.getNumBuildingClassInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiBuildingClassYieldChanges.first ? m_ppiBuildingClassYieldChanges.first[i][j] : 0;
#else
	return m_ppiBuildingClassYieldChanges ? m_ppiBuildingClassYieldChanges[i][j] : 0;
#endif
}
#endif

#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
TechTypes CvTraitEntry::GetEnhancedImprovementYieldTech() const
{
	return m_eEnhancedImprovementYieldTech;
}

/// Accessor:: Extra yield from an improvement after the trait's enhanced-improvement tech is researched
int CvTraitEntry::GetEnhancedImprovementYieldChange(int i, int j) const
{
	CvAssertMsg(i < GC.getNumImprovementInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiEnhancedImprovementYieldChanges.first ? m_ppiEnhancedImprovementYieldChanges.first[i][j] : 0;
#else
	return m_ppiEnhancedImprovementYieldChanges ? m_ppiEnhancedImprovementYieldChanges[i][j] : 0;
#endif
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
/// Accessor:: Extra happiness from a building class
int CvTraitEntry::GetBuildingClassHappiness(int i) const
{
	CvAssertMsg(i < GC.getNumBuildingClassInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_paiBuildingClassHappiness ? m_paiBuildingClassHappiness[i] : -1;
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
/// Accessor:: Production modifier for a building class
int CvTraitEntry::GetBuildingClassProductionModifier(int i) const
{
	CvAssertMsg(i < GC.getNumBuildingClassInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_paiBuildingClassProductionModifiers ? m_paiBuildingClassProductionModifiers[i] : 0;
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
/// Can this building class be purchased with faith via this trait?
bool CvTraitEntry::IsBuildingClassFaithPurchaseEnabled(int i) const
{
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(i < GC.getNumBuildingClassInfos(), "Index out of bounds");
	return m_pbBuildingClassFaithPurchaseEnabled ? m_pbBuildingClassFaithPurchaseEnabled[i] : false;
}
#endif

#ifdef SKIRM_GERMANY
/// Accessor:: Completion yield burst percent for a building class and yield
int CvTraitEntry::GetBuildingClassCompletionYieldBurstPercent(int i, int j) const
{
	CvAssertMsg(i < GC.getNumBuildingClassInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiBuildingClassCompletionYieldBurstPercents.first ? m_ppiBuildingClassCompletionYieldBurstPercents.first[i][j] : 0;
#else
	return m_ppiBuildingClassCompletionYieldBurstPercents ? m_ppiBuildingClassCompletionYieldBurstPercents[i][j] : 0;
#endif
}
#endif

/// Accessor:: Extra yield from an unimproved feature
int CvTraitEntry::GetUnimprovedFeatureYieldChanges(FeatureTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumFeatureInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	return m_ppiUnimprovedFeatureYieldChanges.first ? m_ppiUnimprovedFeatureYieldChanges.first[eIndex1][eIndex2] : 0;
#else
	return m_ppiUnimprovedFeatureYieldChanges ? m_ppiUnimprovedFeatureYieldChanges[eIndex1][eIndex2] : 0;
#endif
}

/// Accessor:: Additional moves for a class of combat unit
int CvTraitEntry::GetMovesChangeUnitCombat(const int unitCombatID) const
{
	CvAssertMsg((unitCombatID >= 0), "unitCombatID is less than zero");
	CvAssertMsg((unitCombatID < GC.getNumUnitCombatClassInfos()), "unitCombatID exceeds number of combat classes");

	return m_piMovesChangeUnitCombats[unitCombatID];
}

/// Accessor:: Maintenance Modifier for a class of combat unit
int CvTraitEntry::GetMaintenanceModifierUnitCombat(const int unitCombatID) const
{
	CvAssertMsg((unitCombatID >= 0), "unitCombatID is less than zero");
	CvAssertMsg((unitCombatID < GC.getNumUnitCombatClassInfos()), "unitCombatID exceeds number of combat classes");

	return m_piMaintenanceModifierUnitCombats[unitCombatID];
}

/// Does this trait provide free resources in the first X cities?
FreeResourceXCities CvTraitEntry::GetFreeResourceXCities(ResourceTypes eResource) const
{
	return m_aFreeResourceXCities[(int)eResource];
}

#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
const std::vector<TraitTechResourceSpawn>& CvTraitEntry::GetTechResourceSpawns() const
{
	return m_vTechResourceSpawns;
}
#endif

/// Tech that makes this trait obsolete
int CvTraitEntry::GetObsoleteTech() const
{
	return m_iObsoleteTech;
}

/// Tech that enables Maya calendar bonuses
int CvTraitEntry::GetPrereqTech() const
{
	return m_iPrereqTech;
}

#ifdef LEKMOD_GEORGIA
// Override prod/gold/faith cost of buildings
int CvTraitEntry::GetBuildingCostOverride(int i, int j) const
{
	CvAssertMsg(i < GC.getNumBuildingInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
	return m_ppiBuildingCostOverride[i][j];
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
bool CvTraitEntry::IsBuildingConstructionAllowed(int i) const
{
	CvAssertMsg(i < GC.getNumBuildingInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_pbBuildingConstructionAllowed ? m_pbBuildingConstructionAllowed[i] : false;
}
#endif

/// Accessor:: Does the civ get free promotions?
bool CvTraitEntry::IsFreePromotionUnitCombat(const int promotionID, const int unitCombatID) const
{
	std::multimap<int, int>::const_iterator it = m_FreePromotionUnitCombats.find(promotionID);
	if(it != m_FreePromotionUnitCombats.end())
	{
		// get an iterator to the element that is one past the last element associated with key
		std::multimap<int, int>::const_iterator lastElement = m_FreePromotionUnitCombats.upper_bound(promotionID);

		// for each element in the sequence [itr, lastElement)
		for(; it != lastElement; ++it)
		{
			if(it->second == unitCombatID)
			{
				return true;
			}
		}
	}

	return false;
}

/// Has this trait become obsolete?
bool CvTraitEntry::IsObsoleteByTech(TeamTypes eTeam) const
{
	if(m_iObsoleteTech != NO_TECH)
	{
		if(GET_TEAM(eTeam).GetTeamTechs()->HasTech((TechTypes)m_iObsoleteTech))
		{
			return true;
		}
	}
	return false;
}

/// Is this trait enabled by tech?
bool CvTraitEntry::IsEnabledByTech(TeamTypes eTeam) const
{
	if(m_iPrereqTech != NO_TECH)
	{
		if(GET_TEAM(eTeam).GetTeamTechs()->HasTech((TechTypes)m_iPrereqTech))
		{
			return true;
		}
		else
		{
			return false;
		}
	}
	return true;
}

bool CvTraitEntry::NoTrain(UnitClassTypes eUnitClass)
{
	if (eUnitClass != NO_UNITCLASS)
	{
		return m_abNoTrainUnitClass[eUnitClass];
	}
	else
	{
		return false;
	}
}

//Skirm_LekmodNoBuild
bool CvTraitEntry::NoBuildImprovements(ImprovementTypes eImprovement)
{
	if (eImprovement != NO_IMPROVEMENT)
	{
		return m_abNoBuildImprovements[eImprovement];
	}
	else
	{
		return false;
	}
}

// Skirm_TraitResourceYieldChanges
int CvTraitEntry::GetResourceYieldChanges(int i, int j) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
	return m_ppiResourceYieldChanges ? m_ppiResourceYieldChanges[i][j] : 0;
}

#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
int CvTraitEntry::GetTerrainYieldChanges(int i, int j) const
{
	CvAssertMsg(i < GC.getNumTerrainInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
	return m_ppiTerrainYieldChanges ? m_ppiTerrainYieldChanges[i][j] : 0;
}
#endif

#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
int CvTraitEntry::GetFeatureYieldChanges(int i, int j) const
{
	CvAssertMsg(i < GC.getNumFeatureInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	CvAssertMsg(j < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(j > -1, "Index out of bounds");
	return m_ppiFeatureYieldChanges ? m_ppiFeatureYieldChanges[i][j] : 0;
}
#endif

/// Load XML data
bool CvTraitEntry::CacheResults(Database::Results& kResults, CvDatabaseUtility& kUtility)
{
	if(!CvBaseInfo::CacheResults(kResults, kUtility))
		return false;

	//Basic Properties
	setShortDescription(kResults.GetText("ShortDescription"));

	m_iLevelExperienceModifier				= kResults.GetInt("LevelExperienceModifier");
	m_iGreatPeopleRateModifier				= kResults.GetInt("GreatPeopleRateModifier");
	m_iGreatScientistRateModifier			= kResults.GetInt("GreatScientistRateModifier");
	m_iGreatGeneralRateModifier				= kResults.GetInt("GreatGeneralRateModifier");
	m_iGreatGeneralExtraBonus				= kResults.GetInt("GreatGeneralExtraBonus");
	m_iGreatPersonGiftInfluence				= kResults.GetInt("GreatPersonGiftInfluence");
	m_iMaxGlobalBuildingProductionModifier	= kResults.GetInt("MaxGlobalBuildingProductionModifier");
	m_iMaxTeamBuildingProductionModifier	= kResults.GetInt("MaxTeamBuildingProductionModifier");
	m_iMaxPlayerBuildingProductionModifier	= kResults.GetInt("MaxPlayerBuildingProductionModifier");
	m_iCityUnhappinessModifier           	= kResults.GetInt("CityUnhappinessModifier");
	m_iPopulationUnhappinessModifier    	= kResults.GetInt("PopulationUnhappinessModifier");
	m_iCityStateBonusModifier               = kResults.GetInt("CityStateBonusModifier");
	m_iCityStateFriendshipModifier          = kResults.GetInt("CityStateFriendshipModifier");
	m_iCityStateCombatModifier				= kResults.GetInt("CityStateCombatModifier");
	m_iLandBarbarianConversionPercent       = kResults.GetInt("LandBarbarianConversionPercent");
	m_iLandBarbarianConversionExtraUnits    = kResults.GetInt("LandBarbarianConversionExtraUnits");
	m_iSeaBarbarianConversionPercent        = kResults.GetInt("SeaBarbarianConversionPercent");
	m_iCapitalBuildingModifier				= kResults.GetInt("CapitalBuildingModifier");
	m_iPlotBuyCostModifier					= kResults.GetInt("PlotBuyCostModifier");
	m_iPlotCultureCostModifier              = kResults.GetInt("PlotCultureCostModifier");
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	m_iSciencePerGreatPersonBorn			= kResults.GetInt("SciencePerGreatPersonBorn");
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	m_iNumTurnsBeforeMinorAlliesRefuseBribes = kResults.GetInt("NumTurnsBeforeMinorAlliesRefuseBribes");
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	m_iGoldenAgeTileBonusFaith              = kResults.GetInt("GoldenAgeTileBonusFaith");
#endif
	m_iCultureFromKills						= kResults.GetInt("CultureFromKills");
	m_iFaithFromKills						= kResults.GetInt("FaithFromKills");
	m_iCityCultureBonus						= kResults.GetInt("CityCultureBonus");
	m_iCapitalThemingBonusModifier          = kResults.GetInt("CapitalThemingBonusModifier");
	m_iPolicyCostModifier					= kResults.GetInt("PolicyCostModifier");
	m_iCityConnectionTradeRouteChange		= kResults.GetInt("CityConnectionTradeRouteChange");
	m_iWonderProductionModifier				= kResults.GetInt("WonderProductionModifier");
	m_iPlunderModifier						= kResults.GetInt("PlunderModifier");
	m_iImprovementMaintenanceModifier       = kResults.GetInt("ImprovementMaintenanceModifier");
	m_iGoldenAgeDurationModifier			= kResults.GetInt("GoldenAgeDurationModifier");
	m_iGoldenAgeMoveChange				    = kResults.GetInt("GoldenAgeMoveChange");
	m_iGoldenAgeCombatModifier				= kResults.GetInt("GoldenAgeCombatModifier");
	m_iGoldenAgeTourismModifier				= kResults.GetInt("GoldenAgeTourismModifier");
	m_iGoldenAgeGreatArtistRateModifier		= kResults.GetInt("GoldenAgeGreatArtistRateModifier");
	m_iGoldenAgeGreatMusicianRateModifier	= kResults.GetInt("GoldenAgeGreatMusicianRateModifier");
	m_iGoldenAgeGreatWriterRateModifier		= kResults.GetInt("GoldenAgeGreatWriterRateModifier");
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	m_iGoldenAgeCultureModifier				= kResults.GetInt("GoldenAgeCultureModifier");
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	m_iProphetFaithCostModifier				= kResults.GetInt("ProphetFaithCostModifier");
#endif
	m_iExtraEmbarkMoves						= kResults.GetInt("ExtraEmbarkMoves");
	m_iNaturalWonderFirstFinderGold         = kResults.GetInt("NaturalWonderFirstFinderGold");
	// Skirm TraitReformation
	m_bReligionEnhanceReformation           = kResults.GetBool("ReligionEnhanceReformation");
#ifdef SKIRM_AKSUM
	m_bSpreadFoundedReligionFully           = kResults.GetBool("SpreadFoundedReligionFully");
#endif
#ifdef SKIRM_GROWTHEXPANSION
	m_bGrowthExpansion                      = kResults.GetBool("GrowthExpansion");
#endif
#ifdef SKIRM_NOFOODLOSS
	m_bNoFoodLoss                           = kResults.GetBool("NoFoodLoss");
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	m_bFriendlyForestDoubleMove             = kResults.GetBool("FriendlyForestDoubleMove");
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	m_bAdjacentFriendlyFormationBonus       = kResults.GetBool("AdjacentFriendlyFormationBonus");
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	m_bDoubleSpecialistUnhappiness          = kResults.GetBool("DoubleSpecialistUnhappiness");
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	m_bIsExpandMining                       = kResults.GetBool("ExpandMining");
#endif
#ifdef SKIRM_NEBRASKA
	m_bIsNebraskaFarms                      = kResults.GetBool("NebraskaFarms");
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	m_bCityAdjacentFreshWater               = kResults.GetBool("CityAdjacentFreshWater");
#endif
#ifdef SKIRM_TRAIT_MOORS
	m_bIsMoors                              = kResults.GetBool("Moors");
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	m_bRevealNonTeamTrebuchets              = kResults.GetBool("RevealNonTeamTrebuchets");
#endif
#ifdef SKIRM_BOLIVIA_UA
	m_bIsGreatPersonMineYield               = kResults.GetBool("GreatPersonMineYield");
#endif
#ifdef SKIRM_SOVIET_TRAIT
	m_bCityCaptureProdRedistribution        = kResults.GetBool("CityCaptureProdRedistribution");
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	m_bFirstCaptureGoldenAge                = kResults.GetBool("FirstCaptureGoldenAge");
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	m_bFreeNationalWonderPrereqBuildingsOnTech = kResults.GetBool("FreeNationalWonderPrereqBuildingsOnTech");
#endif
#ifdef SKIRM_RANDOM_UA
	m_bRandomUA                             = kResults.GetBool("RandomUA");
	m_bExcludeFromRandomUA                  = kResults.GetBool("ExcludeFromRandomUA");
#endif
	m_iNaturalWonderSubsequentFinderGold    = kResults.GetInt("NaturalWonderSubsequentFinderGold");
	m_iNaturalWonderYieldModifier           = kResults.GetInt("NaturalWonderYieldModifier");
	m_iNaturalWonderHappinessModifier       = kResults.GetInt("NaturalWonderHappinessModifier");
	m_iNearbyImprovementCombatBonus			= kResults.GetInt("NearbyImprovementCombatBonus");
	m_iNearbyImprovementBonusRange			= kResults.GetInt("NearbyImprovementBonusRange");
	m_iCultureBuildingYieldChange			= kResults.GetInt("CultureBuildingYieldChange");
	m_iCombatBonusVsHigherTech				= kResults.GetInt("CombatBonusVsHigherTech");
	m_iCombatBonusVsLargerCiv				= kResults.GetInt("CombatBonusVsLargerCiv");
	m_iLandUnitMaintenanceModifier          = kResults.GetInt("LandUnitMaintenanceModifier");
	m_iNavalUnitMaintenanceModifier         = kResults.GetInt("NavalUnitMaintenanceModifier");
	m_iRazeSpeedModifier					= kResults.GetInt("RazeSpeedModifier");
	m_iDOFGreatPersonModifier				= kResults.GetInt("DOFGreatPersonModifier");
	m_iLuxuryHappinessRetention				= kResults.GetInt("LuxuryHappinessRetention");
	m_iExtraHappinessPerLuxury				= kResults.GetInt("ExtraHappinessPerLuxury"); // NQMP GJS - New Netherlands UA
	m_iExtraSpies							= kResults.GetInt("ExtraSpies");
	m_iGreatWriterCultureModifier = kResults.GetInt("GreatWriterCultureModifier");
	m_iStartingDefenseUnitChange = kResults.GetInt("StartingDefenseUnitChange");
	m_iHappinessPerReligion					= kResults.GetInt("HappinessPerReligion"); // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	m_fTrainedUnitXPPerFaithPerTurn			= kResults.GetFloat("TrainedUnitXPPerFaithPerTurn");
#endif
	m_iUnresearchedTechBonusFromKills		= kResults.GetInt("UnresearchedTechBonusFromKills");
	m_iExtraFoundedCityTerritoryClaimRange  = kResults.GetInt("ExtraFoundedCityTerritoryClaimRange");
	m_iFreeSocialPoliciesPerEra				= kResults.GetInt("FreeSocialPoliciesPerEra");
	m_iNumTradeRoutesModifier				= kResults.GetInt("NumTradeRoutesModifier");
	m_iTradeRouteResourceModifier			= kResults.GetInt("TradeRouteResourceModifier");
	m_iUniqueLuxuryCities					= kResults.GetInt("UniqueLuxuryCities");
	m_iUniqueLuxuryQuantity					= kResults.GetInt("UniqueLuxuryQuantity");
	m_iWorkerSpeedModifier					= kResults.GetInt("WorkerSpeedModifier");
	m_iAfraidMinorPerTurnInfluence			= kResults.GetInt("AfraidMinorPerTurnInfluence");
	m_iLandTradeRouteRangeBonus				= kResults.GetInt("LandTradeRouteRangeBonus");
	m_iTradeReligionModifier				= kResults.GetInt("TradeReligionModifier");
	m_iTradeBuildingModifier				= kResults.GetInt("TradeBuildingModifier");
#ifdef SKIRM_MOROCCO
	m_iInternalTradeGoldYieldChange			= kResults.GetInt("InternalTradeGoldYieldChange");
	m_iInternalTradeCultureYieldChange		= kResults.GetInt("InternalTradeCultureYieldChange");
#endif
#ifdef SKIRM_ICELAND_UA
	m_iSameTypeProductionModifier			= kResults.GetInt("SameTypeProductionModifier");
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	m_iTrainedUnitExtraMoves				= kResults.GetInt("TrainedUnitExtraMoves");
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	m_iEarlyGameExtraMoves					= kResults.GetInt("EarlyGameExtraMoves");
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	m_iEnemyForestAttrition					= kResults.GetInt("EnemyForestAttrition");
#endif
#ifdef SKIRM_ENGLAND
	m_iCivilianExtraMoves					= kResults.GetInt("CivilianExtraMoves");
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	m_iCivilianOwnBorderExtraMoves			= kResults.GetInt("CivilianOwnBorderExtraMoves");
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	m_iCombatModifierPerAdjacentDifferentType = kResults.GetInt("CombatModifierPerAdjacentDifferentType");
#endif
#ifdef SKIRM_BAVARIA_UA
	m_iWonderCompletionCulturePercent		= kResults.GetInt("WonderCompletionCulturePercent");
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	m_iCulturePerRevealedCapitalCulture		= kResults.GetInt("CulturePerRevealedCapitalCulture");
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	m_iGoldPerCapitalPassingTradeRoute		= kResults.GetInt("GoldPerCapitalPassingTradeRoute");
	m_iGoldPerNonCapitalPassingTradeRoute	= kResults.GetInt("GoldPerNonCapitalPassingTradeRoute");
#endif
	m_iFoodFromChops						= kResults.GetInt("FoodFromChops");
	m_iProdFromChops						= kResults.GetInt("ProdFromChops");
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	m_iWLTKDProductionModifier				= kResults.GetInt("WLTKDProduction");
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	m_iWLTKDCulture							= kResults.GetInt("WLTKDCulture");
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	m_iLuxuryPlotProductionPopulation		= kResults.GetInt("LuxuryPlotProductionPopulation");
#endif
#ifdef SKIRM_MISSOURI
	m_iStarvingProductionModifier			= kResults.GetInt("StarvingProductionModifier");
#endif
#ifdef SKIRM_FORTIFICATION
	m_iFortificationModifier                = kResults.GetInt("FortificationModifier");
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	m_iCityFoundBuildingProductionBurst     = kResults.GetInt("CityFoundBuildingProductionBurst");
#endif

	const char* szTextVal = NULL;
	szTextVal = kResults.GetText("SequenceUnitBuildingClass");
	if(szTextVal)
	{
		m_eSequenceUnitBuildingClass = (BuildingClassTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("SequenceUnitMarkBuilding");
	if(szTextVal)
	{
		m_eSequenceUnitMarkBuilding = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}


	szTextVal = kResults.GetText("FreeUnit");
	if(szTextVal)
	{
		m_iFreeUnitClassType = GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("FreeUnitPrereqTech");
	if(szTextVal)
	{
		m_eFreeUnitPrereqTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	szTextVal = kResults.GetText("YieldSettleUnit");
	if (szTextVal)
	{
		m_eYieldSettleUnit = (UnitTypes)GC.getInfoTypeForString(szTextVal, true);
	}
#endif
	//// CMP DLL THING

	szTextVal = kResults.GetText("FreeBuildingPrereqTech");
	if(szTextVal)
	{
		m_eFreeBuildingPrereqTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}
	szTextVal = kResults.GetText("CapitalFreeBuildingPrereqTech");
	if(szTextVal)
	{
		m_eCapitalFreeBuildingPrereqTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}

#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	szTextVal = kResults.GetText("EnhancedImprovementYieldTech");
	if(szTextVal)
	{
		m_eEnhancedImprovementYieldTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}
#endif

	///


	szTextVal = kResults.GetText("CombatBonusImprovement");
	if(szTextVal)
	{
		m_eCombatBonusImprovement = (ImprovementTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("ObsoleteTech");
	if(szTextVal)
	{
		m_iObsoleteTech = GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("PrereqTech");
	if(szTextVal)
	{
		m_iPrereqTech = GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("FreeBuilding");
	if(szTextVal)
	{
		m_eFreeBuilding = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("FreeCapitalBuilding");
	if(szTextVal)
	{
		m_eFreeCapitalBuilding = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
	szTextVal = kResults.GetText("FreeBuildingCapital");
	if(szTextVal)
	{
		m_eFreeBuildingCapital = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}
#endif

	szTextVal = kResults.GetText("FreeBuildingOnConquest");
	if(szTextVal)
	{
		m_eFreeBuildingOnConquest = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	szTextVal = kResults.GetText("LowestTeamMilitaryPromotion");
	if(szTextVal)
	{
		m_eLowestTeamMilitaryPromotion = (PromotionTypes)GC.getInfoTypeForString(szTextVal, true);
	}
#endif

	m_bFightWellDamaged = kResults.GetBool("FightWellDamaged");
	m_bMoveFriendlyWoodsAsRoad = kResults.GetBool("MoveFriendlyWoodsAsRoad");
	m_bFasterAlongRiver = kResults.GetBool("FasterAlongRiver");
	m_bFasterInHills = kResults.GetBool("FasterInHills");
	m_bEmbarkedAllWater = kResults.GetBool("EmbarkedAllWater");
	m_bEmbarkedToLandFlatCost = kResults.GetBool("EmbarkedToLandFlatCost");
	m_bNoHillsImprovementMaintenance = kResults.GetBool("NoHillsImprovementMaintenance");
	m_bTechBoostFromCapitalScienceBuildings = kResults.GetBool("TechBoostFromCapitalScienceBuildings");
	m_bStaysAliveZeroCities = kResults.GetBool("StaysAliveZeroCities");
	m_bFaithFromUnimprovedForest = kResults.GetBool("FaithFromUnimprovedForest");
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	m_bSeaTradeRoutesArePlunderImmune = kResults.GetBool("SeaTradeRoutesArePlunderImmune");
#endif
	m_bEarnsGreatPersonOnSlotOrGuild = kResults.GetBool("EarnsGreatPersonOnSlotOrGuild"); // NQMP GJS - New France UA
	m_bBonusReligiousBelief = kResults.GetBool("BonusReligiousBelief");
	m_bAbleToAnnexCityStates = kResults.GetBool("AbleToAnnexCityStates");
	m_bCrossesMountainsAfterGreatGeneral = kResults.GetBool("CrossesMountainsAfterGreatGeneral");
	m_bMayaCalendarBonuses = kResults.GetBool("MayaCalendarBonuses");
	m_bNoAnnexing = kResults.GetBool("NoAnnexing");
	m_bTechFromCityConquer = kResults.GetBool("TechFromCityConquer");
	m_bUniqueLuxuryRequiresNewArea = kResults.GetBool("UniqueLuxuryRequiresNewArea");
	m_bRiverTradeRoad = kResults.GetBool("RiverTradeRoad");
	m_bAngerFreeIntrusionOfCityStates = kResults.GetBool("AngerFreeIntrusionOfCityStates");

	//Arrays
	const char* szTraitType = GetType();
	kUtility.SetYields(m_paiExtraYieldThreshold, "Trait_ExtraYieldThresholds", "TraitType", szTraitType);

	kUtility.SetYields(m_paiYieldChange, "Trait_YieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiRoadConnectedCityYieldChange, "Trait_RoadConnectedCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiRailroadConnectedCityYieldChange, "Trait_RailroadConnectedCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldFromKillsNearBorders, "Trait_YieldFromKillsNearBorders", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeStrategicResources, "Trait_YieldChangesStrategicResources", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeLuxuryResources, "Trait_YieldChangesLuxuryResources", "TraitType", szTraitType); // NQMP GJS - New Netherlands UA
	kUtility.SetYields(m_paiYieldChangeNaturalWonder, "Trait_YieldChangesNaturalWonder", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangePerTradePartner, "Trait_YieldChangesPerTradePartner", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeIncomingTradeRoute, "Trait_YieldChangesIncomingTradeRoute", "TraitType", szTraitType);
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	kUtility.SetYields(m_paiInternalTradeRouteYieldChange, "Trait_InternalTradeRouteYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	kUtility.SetYields(m_paiCityYieldChangePerForeignTradeRoute, "Trait_CityYieldChangesPerForeignTradeRoute", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	kUtility.SetYields(m_paiRiverCityYieldChange, "Trait_RiverCityYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	kUtility.SetYields(m_paiBorderCivCityYieldChange, "Trait_BorderCivCityYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	kUtility.SetYields(m_paiOwnBorderCityYieldChange, "Trait_OwnBorderCityYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	kUtility.SetYields(m_piGreatWorkYieldChange, "Trait_GreatWorkYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	kUtility.SetYields(m_piGoldSpentYieldChange, "Trait_GoldSpentYieldChanges", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	kUtility.SetYields(m_paiMajorityReligionYieldModifier, "Trait_MajorityReligionYieldModifiers", "TraitType", szTraitType);
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	m_iMajorityReligionPopulationLoss			= kResults.GetInt("MajorityReligionPopulationLoss");
#endif
#ifdef SKIRM_TRAIT_MOURNING
	m_iMourningInterval = kResults.GetInt("MourningInterval");
	m_iMourningTurns = kResults.GetInt("MourningTurns");
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	m_iForeignConversionHolyCityPopulation		= kResults.GetInt("ForeignConversionHolyCityPopulation");
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	m_iFirstTwoExpandCitiesPopulation			= kResults.GetInt("FirstTwoExpandCitiesPopulation");
#endif
	kUtility.SetYields(m_paiYieldModifier, "Trait_YieldModifiers", "TraitType", szTraitType);
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	kUtility.SetYields(m_piCapitalYieldChange, "Trait_CapitalYieldChange", "TraitType", szTraitType);
	{
		kUtility.Initialize2DArray(m_ppiCapitalEraYieldChange, "Eras", "Yields");
		std::string strKey("Trait_CapitalEraYieldChange");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT COALESCE(Eras.ID, -1) AS EraID, Yields.ID AS YieldID, YieldChange "
				"FROM Trait_CapitalEraYieldChange "
				"INNER JOIN Eras ON Eras.Type = EraType "
				"INNER JOIN Yields ON Yields.Type = YieldType "
				"WHERE TraitType = ?");
		}
		pResults->Bind(1, szTraitType);
		while (pResults->Step())
		{
			const int EraID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int YieldChange = pResults->GetInt(2);
			m_ppiCapitalEraYieldChange[EraID][YieldID] = YieldChange;
		}
		pResults->Reset();
	}
	{
		kUtility.Initialize2DArray(m_ppiCapitalTechYieldChange, "Technologies", "Yields");
		std::string strKey("Trait_CapitalTechYieldChange");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT COALESCE(Technologies.ID, -1) as TechID, Yields.ID AS YieldID, YieldChange "
				"FROM Trait_CapitalTechYieldChange "
				"INNER JOIN Technologies ON Technologies.Type = TechType "
				"INNER JOIN Yields ON Yields.Type = YieldType "
				"WHERE TraitType = ?");
		}
		pResults->Bind(1, szTraitType);
		while (pResults->Step())
		{
			const int TechID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int YieldChange = pResults->GetInt(2);
			m_ppiCapitalTechYieldChange[TechID][YieldID] = YieldChange;
		}
		pResults->Reset();
	}
	kUtility.SetYields(m_piCityYieldChange, "Trait_CityYieldChange", "TraitType", szTraitType);
	{
		kUtility.Initialize2DArray(m_ppiCityEraYieldChange, "Eras", "Yields");
		kUtility.Initialize2DArray(m_ppiCityTechYieldChange, "Technologies", "Yields");
		std::string strKey("Trait_CityEraYieldChange");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT COALESCE(Eras.ID, -1) AS EraID, Yields.ID AS YieldID, YieldChange "
				"FROM Trait_CityEraYieldChange "
				"INNER JOIN Eras ON Eras.Type = EraType "
				"INNER JOIN Yields ON Yields.Type = YieldType "
				"WHERE TraitType = ?");
		}
		pResults->Bind(1, szTraitType);
		while (pResults->Step())
		{
			const int EraID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int YieldChange = pResults->GetInt(2);
			m_ppiCityEraYieldChange[EraID][YieldID] = YieldChange;
		}
		pResults->Reset();
	}
	{
		kUtility.Initialize2DArray(m_ppiCityTechYieldChange, "Technologies", "Yields");
		std::string strKey("Trait_CityTechYieldChange");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT COALESCE(Technologies.ID, -1) AS TechID, Yields.ID AS YieldID, YieldChange "
				"FROM Trait_CityTechYieldChange "
				"INNER JOIN Technologies ON Technologies.Type = TechType "
				"INNER JOIN Yields ON Yields.Type = YieldType "
				"WHERE TraitType = ?");
		}
		pResults->Bind(1, szTraitType);
		while (pResults->Step())
		{
			const int TechID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int YieldChange = pResults->GetInt(2);
			m_ppiCityTechYieldChange[TechID][YieldID] = YieldChange;
		}
		pResults->Reset();
	}
#endif
	kUtility.SetYields(m_paiYieldChangePerImportedLuxury, "Trait_YieldChangesPerImportedLuxury", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangePerExportedLuxury, "Trait_YieldChangesPerExportedLuxury", "TraitType", szTraitType);

	const int iNumTerrains = GC.getNumTerrainInfos();


#ifdef SKIRM_TOKUGAWA
	m_iForeignTradeRouteGoldChange = kResults.GetInt("ForeignTradeRouteGoldChange");
	m_vInternalTradeBuildingYields.clear();
	const char* szTradeYieldKey = "Trait_InternalTradeRouteYieldPerBuildingClass";
	Database::Results* pTradeYields = kUtility.GetResults(szTradeYieldKey);
	if (pTradeYields == NULL)
	{
		pTradeYields = kUtility.PrepareResults(szTradeYieldKey,
			"SELECT BuildingClasses.ID, Yields.ID, T.Yield "
			"FROM Trait_InternalTradeRouteYieldPerBuildingClass T "
			"JOIN BuildingClasses ON BuildingClasses.Type = T.BuildingClassType "
			"JOIN Yields ON Yields.Type = T.YieldType WHERE T.TraitType = ?");
	}
	pTradeYields->Bind(1, szTraitType);
	while (pTradeYields->Step())
	{
		InternalTradeBuildingYield kYield = {
			(BuildingClassTypes)pTradeYields->GetInt(0),
			(YieldTypes)pTradeYields->GetInt(1),
			pTradeYields->GetInt(2)
		};
		m_vInternalTradeBuildingYields.push_back(kYield);
	}
	pTradeYields->Reset();
#endif

	// Skirm TraitRoateMovementChanges
	{
		kUtility.InitializeArray(m_paiRouteMovementChange, "Routes", 0);

		std::string strKey("Trait_RouteMovementChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT Routes.ID, Trait_RouteMovementChanges.MovementChange "
				"FROM Trait_RouteMovementChanges "
				"INNER JOIN Routes ON Trait_RouteMovementChanges.RouteType = Routes.Type "
				"WHERE Trait_RouteMovementChanges.TraitType = ?");
		}
		pResults->Bind(1, szTraitType);
		while (pResults->Step())
		{
			const int RouteID = pResults->GetInt(0);
			const int MovementChange = pResults->GetInt(1);
			m_paiRouteMovementChange[RouteID] = MovementChange;
		}
		pResults->Reset();
	}
	//Trait_Terrains
	{
		kUtility.InitializeArray(m_piStrategicResourceQuantityModifier, iNumTerrains, 0);

		std::string sqlKey = "Trait_Terrains";
		Database::Results* pResults = kUtility.GetResults(sqlKey);
		if(pResults == NULL)
		{
			const char* szSQL = "select TraitType, Terrains.ID as TerrainID, StrategicResourceQuantityModifier from Trait_Terrains join Terrains on Terrains.Type = TerrainType where TraitType = ?";
			pResults = kUtility.PrepareResults(sqlKey, szSQL);
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int iTerrainID = pResults->GetInt("TerrainID");
			CvAssert(iTerrainID > -1 && iTerrainID < iNumTerrains);

			const int iStrategicResourceQuantityModifier = pResults->GetInt("StrategicResourceQuantityModifier");
			m_piStrategicResourceQuantityModifier[iTerrainID] = iStrategicResourceQuantityModifier;
		}
	}

	//Populate m_FreePromotionUnitCombats
	{
		std::string sqlKey = "FreePromotionUnitCombats";
		Database::Results* pResults = kUtility.GetResults(sqlKey);
		if(pResults == NULL)
		{
			const char* szSQL = "select UnitPromotions.ID, UnitCombatInfos.ID from Trait_FreePromotionUnitCombats, UnitPromotions, UnitCombatInfos where TraitType = ? and PromotionType = UnitPromotions.Type and UnitCombatType = UnitCombatInfos.Type";
			pResults = kUtility.PrepareResults(sqlKey, szSQL);
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int unitPromotionID = pResults->GetInt(0);
			const int unitCombatInfoID = pResults->GetInt(1);

			m_FreePromotionUnitCombats.insert(std::pair<int, int>(unitPromotionID, unitCombatInfoID));
		}

		pResults->Reset();

		//Trim extra memory off container since this is mostly read-only.
		std::multimap<int,int>(m_FreePromotionUnitCombats).swap(m_FreePromotionUnitCombats);

		kUtility.PopulateArrayByValue(m_piResourceQuantityModifiers, "Resources", "Trait_ResourceQuantityModifiers", "ResourceType", "TraitType", szTraitType, "ResourceQuantityModifier");
	}

	//Populate m_MovesChangeUnitCombats
	{
		const int iNumUnitCombatClasses = kUtility.MaxRows("UnitCombatInfos");
		kUtility.InitializeArray(m_piMovesChangeUnitCombats, iNumUnitCombatClasses, 0);

		std::string sqlKey = "Trait_MovesChangeUnitCombats";
		Database::Results* pResults = kUtility.GetResults(sqlKey);
		if(pResults == NULL)
		{
			const char* szSQL = "select UnitCombatInfos.ID, MovesChange from Trait_MovesChangeUnitCombats inner join UnitCombatInfos on UnitCombatInfos.Type = UnitCombatType where TraitType = ?;";
			pResults = kUtility.PrepareResults(sqlKey, szSQL);
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int iUnitCombatID = pResults->GetInt(0);
			CvAssert(iUnitCombatID > -1 && iUnitCombatID < iNumUnitCombatClasses);

			const int iMovesChange = pResults->GetInt(1);
			m_piMovesChangeUnitCombats[iUnitCombatID] = iMovesChange;
		}

		pResults->Reset();
	}
#ifdef LEKMOD_GEORGIA
	//Building Cost Override
	{
		kUtility.Initialize2DArray(m_ppiBuildingCostOverride, "Buildings", "Yields");

		std::string strKey("Trait_BuildingCostOverride");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT Buildings.ID AS BuildingID, Yields.ID AS YieldID, Trait_BuildingCostOverride.Cost "
				"FROM Trait_BuildingCostOverride "
				"INNER JOIN Buildings ON Buildings.Type = Trait_BuildingCostOverride.BuildingType "
				"INNER JOIN Yields ON Yields.Type = Trait_BuildingCostOverride.YieldType "
				"WHERE Trait_BuildingCostOverride.TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int iBuildingID = pResults->GetInt(0);
			const int iYieldID = pResults->GetInt(1);
			const int iCost = pResults->GetInt(2);

			m_ppiBuildingCostOverride[iBuildingID][iYieldID] = iCost;
		}
	}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	kUtility.PopulateArrayByExistence(m_pbBuildingConstructionAllowed, "Buildings", "Trait_BuildingConstructionAllowed", "BuildingType", "TraitType", szTraitType);
#endif
	//Skirm_Trait_ResourceYieldChanges
	{
		kUtility.Initialize2DArray(m_ppiResourceYieldChanges, "Resources", "Yields");

		std::string strKey("Trait_ResourceYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"select Resources.ID as ResourceID, Yields.ID as YieldID, Yield from Trait_ResourceYieldChanges "
				"inner join Resources on Resources.Type = ResourceType "
				"inner join Yields on Yields.Type = YieldType "
				"where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int ResourceID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

			m_ppiResourceYieldChanges[ResourceID][YieldID] = yield;
		}
	}

#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	//Trait_TerrainYieldChanges
	{
		kUtility.Initialize2DArray(m_ppiTerrainYieldChanges, "Terrains", "Yields");

		std::string strKey("Trait_TerrainYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"select Terrains.ID as TerrainID, Yields.ID as YieldID, Yield from Trait_TerrainYieldChanges "
				"inner join Terrains on Terrains.Type = TerrainType "
				"inner join Yields on Yields.Type = YieldType "
				"where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int TerrainID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

			m_ppiTerrainYieldChanges[TerrainID][YieldID] = yield;
		}
	}
#endif

#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	//Trait_FeatureYieldChanges
	{
		kUtility.Initialize2DArray(m_ppiFeatureYieldChanges, "Features", "Yields");

		std::string strKey("Trait_FeatureYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"select Features.ID as FeatureID, Yields.ID as YieldID, Yield from Trait_FeatureYieldChanges "
				"inner join Features on Features.Type = FeatureType "
				"inner join Yields on Yields.Type = YieldType "
				"where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int FeatureID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

			m_ppiFeatureYieldChanges[FeatureID][YieldID] = yield;
		}
	}
#endif

	//Populate m_MaintenanceModifierUnitCombats
	{
		const int iNumUnitCombatClasses = kUtility.MaxRows("UnitCombatInfos");
		kUtility.InitializeArray(m_piMaintenanceModifierUnitCombats, iNumUnitCombatClasses, 0);

		std::string sqlKey = "Trait_MaintenanceModifierUnitCombats";
		Database::Results* pResults = kUtility.GetResults(sqlKey);
		if(pResults == NULL)
		{
			const char* szSQL = "select UnitCombatInfos.ID, MaintenanceModifier from Trait_MaintenanceModifierUnitCombats inner join UnitCombatInfos on UnitCombatInfos.Type = UnitCombatType where TraitType = ?;";
			pResults = kUtility.PrepareResults(sqlKey, szSQL);
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int iUnitCombatID = pResults->GetInt(0);
			CvAssert(iUnitCombatID > -1 && iUnitCombatID < iNumUnitCombatClasses);

			const int iMaintenanceModifier = pResults->GetInt(1);
			m_piMaintenanceModifierUnitCombats[iUnitCombatID] = iMaintenanceModifier;
		}

		pResults->Reset();
	}

	//ImprovementYieldChanges
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiImprovementYieldChanges.first, "Improvements", "Yields");
		m_ppiImprovementYieldChanges.second = kUtility.MaxRows("Improvements");
#else
		kUtility.Initialize2DArray(m_ppiImprovementYieldChanges, "Improvements", "Yields");
#endif

		std::string strKey("Trait_ImprovementYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Improvements.ID as ImprovementID, Yields.ID as YieldID, Yield from Trait_ImprovementYieldChanges inner join Improvements on Improvements.Type = ImprovementType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int ImprovementID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiImprovementYieldChanges.first[ImprovementID][YieldID] = yield;
#else
			m_ppiImprovementYieldChanges[ImprovementID][YieldID] = yield;
#endif
		}
	}

	//Skirm TraitNoFreshWater
	{

		kUtility.Initialize2DArray(m_ppiImprovementYieldChangesNoFreshWater, "Improvements", "Yields");


		std::string strKey("Improvement_TraitNoFreshWaterYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Improvements.ID as ImprovementID, Yields.ID as YieldID, Yield from Improvement_TraitNoFreshWaterYieldChanges inner join Improvements on Improvements.Type = ImprovementType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int ImprovementID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);


			m_ppiImprovementYieldChangesNoFreshWater[ImprovementID][YieldID] = yield;

		}
	}

	//SpecialistYieldChanges
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiSpecialistYieldChanges.first, "Specialists", "Yields");
		m_ppiSpecialistYieldChanges.second = kUtility.MaxRows("Specialists");
#else
		kUtility.Initialize2DArray(m_ppiSpecialistYieldChanges, "Specialists", "Yields");
#endif

		std::string strKey("Building_SpecialistYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Specialists.ID as SpecialistID, Yields.ID as YieldID, Yield from Trait_SpecialistYieldChanges inner join Specialists on Specialists.Type = SpecialistType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int SpecialistID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiSpecialistYieldChanges.first[SpecialistID][YieldID] = yield;
#else
			m_ppiSpecialistYieldChanges[SpecialistID][YieldID] = yield;
#endif
		}
	}

#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	//BuildingClassYieldChanges
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiBuildingClassYieldChanges.first, "BuildingClasses", "Yields");
		m_ppiBuildingClassYieldChanges.second = kUtility.MaxRows("BuildingClasses");
#else
		kUtility.Initialize2DArray(m_ppiBuildingClassYieldChanges, "BuildingClasses", "Yields");
#endif

		std::string strKey("Trait_BuildingClassYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select BuildingClasses.ID as BuildingClassID, Yields.ID as YieldID, YieldChange from Trait_BuildingClassYieldChanges inner join BuildingClasses on BuildingClasses.Type = BuildingClassType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int BuildingClassID = pResults->GetInt(0);
			const int iYieldID = pResults->GetInt(1);
			const int iYieldChange = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiBuildingClassYieldChanges.first[BuildingClassID][iYieldID] = iYieldChange;
#else
			m_ppiBuildingClassYieldChanges[BuildingClassID][iYieldID] = iYieldChange;
#endif
		}
	}
#endif

#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
	//EnhancedImprovementYieldChanges
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiEnhancedImprovementYieldChanges.first, "Improvements", "Yields");
		m_ppiEnhancedImprovementYieldChanges.second = kUtility.MaxRows("Improvements");
#else
		kUtility.Initialize2DArray(m_ppiEnhancedImprovementYieldChanges, "Improvements", "Yields");
#endif

		std::string strKey("Trait_EnhancedImprovementYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Improvements.ID as ImprovementID, Yields.ID as YieldID, YieldChange from Trait_EnhancedImprovementYieldChanges inner join Improvements on Improvements.Type = ImprovementType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int ImprovementID = pResults->GetInt(0);
			const int iYieldID = pResults->GetInt(1);
			const int iYieldChange = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiEnhancedImprovementYieldChanges.first[ImprovementID][iYieldID] = iYieldChange;
#else
			m_ppiEnhancedImprovementYieldChanges[ImprovementID][iYieldID] = iYieldChange;
#endif
		}
	}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	kUtility.PopulateArrayByValue(m_paiBuildingClassHappiness, "BuildingClasses", "Trait_BuildingClassHappiness", "BuildingClassType", "TraitType", szTraitType, "Happiness");
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	kUtility.PopulateArrayByValue(m_paiBuildingClassProductionModifiers, "BuildingClasses", "Trait_BuildingClassProductionModifiers", "BuildingClassType", "TraitType", szTraitType, "ProductionModifier");
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	kUtility.PopulateArrayByExistence(m_pbBuildingClassFaithPurchaseEnabled, "BuildingClasses", "Trait_BuildingClassFaithPurchase", "BuildingClassType", "TraitType", szTraitType);
#endif
#ifdef SKIRM_GERMANY
	//BuildingClassCompletionYieldBursts
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiBuildingClassCompletionYieldBurstPercents.first, "BuildingClasses", "Yields");
		m_ppiBuildingClassCompletionYieldBurstPercents.second = kUtility.MaxRows("BuildingClasses");
#else
		kUtility.Initialize2DArray(m_ppiBuildingClassCompletionYieldBurstPercents, "BuildingClasses", "Yields");
#endif

		std::string strKey("Trait_BuildingClassCompletionYieldBursts");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select BuildingClasses.ID as BuildingClassID, Yields.ID as YieldID, Percent from Trait_BuildingClassCompletionYieldBursts inner join BuildingClasses on BuildingClasses.Type = BuildingClassType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int BuildingClassID = pResults->GetInt(0);
			const int iYieldID = pResults->GetInt(1);
			const int iPercent = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiBuildingClassCompletionYieldBurstPercents.first[BuildingClassID][iYieldID] = iPercent;
#else
			m_ppiBuildingClassCompletionYieldBurstPercents[BuildingClassID][iYieldID] = iPercent;
#endif
		}
	}
#endif

	//UnimprovedFeatureYieldChanges
	{
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
		kUtility.Initialize2DArray(m_ppiUnimprovedFeatureYieldChanges.first, "Features", "Yields");
		m_ppiUnimprovedFeatureYieldChanges.second = kUtility.MaxRows("Features");
#else
		kUtility.Initialize2DArray(m_ppiUnimprovedFeatureYieldChanges, "Features", "Yields");
#endif

		std::string strKey("Trait_UnimprovedFeatureYieldChanges");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Features.ID as FeatureID, Yields.ID as YieldID, Yield from Trait_UnimprovedFeatureYieldChanges inner join Features on Features.Type = FeatureType inner join Yields on Yields.Type = YieldType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			const int FeatureID = pResults->GetInt(0);
			const int YieldID = pResults->GetInt(1);
			const int yield = pResults->GetInt(2);

#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
			m_ppiUnimprovedFeatureYieldChanges.first[FeatureID][YieldID] = yield;
#else
			m_ppiUnimprovedFeatureYieldChanges[FeatureID][YieldID] = yield;
#endif
		}
	}

	// NoTrain
	{
#ifdef AUI_WARNING_FIXES
		for (uint iUnitClassLoop = 0; iUnitClassLoop < GC.getNumUnitClassInfos(); iUnitClassLoop++)
#else
		int iUnitClassLoop;
		for (iUnitClassLoop = 0; iUnitClassLoop < GC.getNumUnitClassInfos(); iUnitClassLoop++)
#endif
		{
			m_abNoTrainUnitClass.push_back(false);
		}

		std::string strKey("Trait_NoTrain");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "SELECT Traits.ID, UnitClasses.ID FROM Trait_NoTrain inner join Traits on Trait_NoTrain.TraitType = Traits.Type inner join UnitClasses on Trait_NoTrain.UnitClassType = UnitClasses.Type where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int iUnitClass = pResults->GetInt(1);
			m_abNoTrainUnitClass[iUnitClass] = true;
		}
	}

	//Skirm_LekmodNoBuild
	{
		for (int iImprovementLoop = 0; iImprovementLoop < GC.getNumImprovementInfos(); iImprovementLoop++)
		{
			m_abNoBuildImprovements.push_back(false);
		}

		std::string strKey("Trait_NoBuildImprovement");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "SELECT Traits.ID, Improvements.ID FROM Trait_NoBuildImprovement inner join Traits on Trait_NoBuildImprovement.TraitType = Traits.Type inner join Improvements on Trait_NoBuildImprovement.ImprovementType = Improvements.Type where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			const int iImprovement = pResults->GetInt(1);
			m_abNoBuildImprovements[iImprovement] = true;
		}

	}

    // Database-derived trait data only: no additional serialized player/city state.
    m_vBuildingClassLocalPopulationUnhappinessModifiers.assign(GC.getNumBuildingClassInfos(), 0);
    {
        const std::string strKey("Trait_BuildingClassLocalUnhappinessModifiers");
        Database::Results* pResults = kUtility.GetResults(strKey);
        if(pResults == NULL)
            pResults = kUtility.PrepareResults(strKey,
                "SELECT BuildingClasses.ID, Modifier FROM Trait_BuildingClassLocalUnhappinessModifiers "
                "INNER JOIN BuildingClasses ON BuildingClassType = BuildingClasses.Type WHERE TraitType = ?");
        if(pResults != NULL)
        {
            pResults->Bind(1, szTraitType);
            while(pResults->Step())
            {
                const int iClass = pResults->GetInt(0);
                if(iClass >= 0 && iClass < (int)m_vBuildingClassLocalPopulationUnhappinessModifiers.size())
                    m_vBuildingClassLocalPopulationUnhappinessModifiers[iClass] += pResults->GetInt(1);
            }
            pResults->Reset();
        }
    }

	// Trait_SequenceUnits, in Sequence order
	{
		m_aeSequenceUnits.clear();

		std::string strKey("Trait_SequenceUnits");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "SELECT UnitClasses.ID FROM Trait_SequenceUnits inner join UnitClasses on Trait_SequenceUnits.UnitClassType = UnitClasses.Type where TraitType = ? ORDER BY Trait_SequenceUnits.Sequence, UnitClasses.ID");
		}

		if (pResults != NULL)
		{
			pResults->Bind(1, szTraitType);
			while (pResults->Step())
			{
				m_aeSequenceUnits.push_back((UnitClassTypes)pResults->GetInt(0));
			}
			pResults->Reset();
		}
	}

	// FreeResourceXCities
	{
		// Init vector
#ifdef AUI_WARNING_FIXES
		for (uint iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
#else
		int iResourceLoop;
		for(iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
#endif
		{
			FreeResourceXCities temp;
			m_aFreeResourceXCities.push_back(temp);
		}

		std::string strKey("Trait_FreeResourceFirstXCities");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Resources.ID as ResourceID, ResourceQuantity, NumCities from Trait_FreeResourceFirstXCities inner join Resources on Resources.Type = ResourceType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			FreeResourceXCities temp;

			const int iResource = pResults->GetInt(0);
			temp.m_iResourceQuantity = pResults->GetInt(1);
			temp.m_iNumCities = pResults->GetInt(2);

			m_aFreeResourceXCities[iResource] = temp;
		}
	}

#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	{
		std::string strKey("Trait_TechResourceSpawns");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey,
				"SELECT Technologies.ID, Resources.ID "
				"FROM Trait_TechResourceSpawns "
				"INNER JOIN Technologies ON Technologies.Type = TechType "
				"INNER JOIN Resources ON Resources.Type = ResourceType "
				"WHERE TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			TraitTechResourceSpawn kEntry;
			kEntry.m_eTech = (TechTypes)pResults->GetInt(0);
			kEntry.m_eResource = (ResourceTypes)pResults->GetInt(1);
			if(kEntry.m_eTech != NO_TECH && kEntry.m_eResource != NO_RESOURCE)
			{
				m_vTechResourceSpawns.push_back(kEntry);
			}
		}

		pResults->Reset();
	}
#endif

	return true;
}

//=====================================
// CvTraitXMLEntries
//=====================================
/// Constructor
CvTraitXMLEntries::CvTraitXMLEntries(void)
{

}

/// Destructor
CvTraitXMLEntries::~CvTraitXMLEntries(void)
{
	DeleteArray();
}

/// Returns vector of trait entries
std::vector<CvTraitEntry*>& CvTraitXMLEntries::GetTraitEntries()
{
	return m_paTraitEntries;
}

/// Number of defined traits
int CvTraitXMLEntries::GetNumTraits()
{
	return m_paTraitEntries.size();
}

/// Clear trait entries
void CvTraitXMLEntries::DeleteArray()
{
	for(std::vector<CvTraitEntry*>::iterator it = m_paTraitEntries.begin(); it != m_paTraitEntries.end(); ++it)
	{
		SAFE_DELETE(*it);
	}

	m_paTraitEntries.clear();
}

/// Get a specific entry
CvTraitEntry* CvTraitXMLEntries::GetEntry(int index)
{
	return m_paTraitEntries[index];
}

//=====================================
// CvPlayerTraits
//=====================================
/// Constructor
CvPlayerTraits::CvPlayerTraits()
#ifdef SKIRM_RANDOM_UA
	: m_pkRandomUACivilizationInfo(NULL)
	, m_eRandomGrantedTrait(NO_TRAIT)
	, m_eRandomGrantedUUClass(NO_UNITCLASS)
	, m_eRandomGrantedUUType(NO_UNIT)
	, m_eRandomGrantedUBClass(NO_BUILDINGCLASS)
	, m_eRandomGrantedUBType(NO_BUILDING)
	, m_bRandomUAStartStateProcessed(false)
#endif
{
}

/// Destructor
CvPlayerTraits::~CvPlayerTraits(void)
{
	Uninit();
#ifdef SKIRM_RANDOM_UA
	DeleteRandomUACivilizationInfo();
#endif
}

/// Initialize
void CvPlayerTraits::Init(CvTraitXMLEntries* pTraits, CvPlayer* pPlayer)
{
	// Store off the pointers to objects we'll need later
	m_pTraits = pTraits;
	m_pPlayer = pPlayer;

#ifdef SKIRM_RANDOM_UA
	// Drop the previous game's private civ table before anything can read it.
	DeleteRandomUACivilizationInfo();
#endif

	Reset();

#ifdef SKIRM_RANDOM_UA
	// Init() is only called from CvPlayer::reset() (new game / restart), not from tech Refresh+InitPlayerTraits.
	m_eRandomGrantedTrait = NO_TRAIT;
	m_eRandomGrantedUUClass = NO_UNITCLASS;
	m_eRandomGrantedUUType = NO_UNIT;
	m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
	m_eRandomGrantedUBType = NO_BUILDING;
	m_bRandomUAStartStateProcessed = false;
#endif

	// Initialize items that can't be reset everytime we earn a new tech (which resets all the other
	// trait data that can rebuilt from the trait entries)
	m_iBaktunPreviousTurn = 0;
	m_aMayaBonusChoices.clear();
	m_iBaktun = 0;
	m_iKatun = 0;
	m_iTun = 0;
	m_iWinal = 0;
	m_iKin = 0;

	m_aUniqueLuxuryAreas.clear();
	m_iUniqueLuxuryCitiesPlaced = 0;

	m_vLeaderHasTrait = std::vector<bool>( GC.getNumTraitInfos(), false );
}

/// Store off data on bonuses from traits
void CvPlayerTraits::InitPlayerTraits()
{
	// precompute the traits our leader has
	m_vPotentiallyActiveLeaderTraits.clear();
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		m_vLeaderHasTrait[iI] = false;
		if (m_pPlayer && m_pPlayer->isMajorCiv() && m_pPlayer->isAlive() && m_pPlayer->getLeaderInfo().hasTrait( (TraitTypes)iI ))
		{
			m_vLeaderHasTrait[iI] = true;
			m_vPotentiallyActiveLeaderTraits.push_back( (TraitTypes)iI );
		}
	}

#ifdef SKIRM_RANDOM_UA
	ApplyRandomUATrait();
#endif

#ifdef SKIRM_OPTIMIZATIONS // Oops, forgot again, I changed this from simply looping through all policies to looping through only the ones the player has.
#endif
	for (std::vector<TraitTypes>::iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
	{
		if(HasTrait((TraitTypes)*it))
		{
			CvTraitEntry* trait = GC.getTraitInfo(*it);
			m_iGreatPeopleRateModifier += trait->GetGreatPeopleRateModifier();
			m_iGreatScientistRateModifier += trait->GetGreatScientistRateModifier();
			m_iGreatGeneralRateModifier += trait->GetGreatGeneralRateModifier();
			m_iGreatGeneralExtraBonus += trait->GetGreatGeneralExtraBonus();
			m_iGreatPersonGiftInfluence += trait->GetGreatPersonGiftInfluence();
			m_iLevelExperienceModifier += trait->GetLevelExperienceModifier();
			m_iMaxGlobalBuildingProductionModifier += trait->GetMaxGlobalBuildingProductionModifier();
			m_iMaxTeamBuildingProductionModifier += trait->GetMaxTeamBuildingProductionModifier();
			m_iMaxPlayerBuildingProductionModifier += trait->GetMaxPlayerBuildingProductionModifier();
			m_iCityUnhappinessModifier += trait->GetCityUnhappinessModifier();
			m_iPopulationUnhappinessModifier += trait->GetPopulationUnhappinessModifier();
			m_iCityStateBonusModifier += trait->GetCityStateBonusModifier();
			m_iCityStateFriendshipModifier += trait->GetCityStateFriendshipModifier();
			m_iCityStateCombatModifier += trait->GetCityStateCombatModifier();
			m_iLandBarbarianConversionPercent += trait->GetLandBarbarianConversionPercent();
			m_iLandBarbarianConversionExtraUnits += trait->GetLandBarbarianConversionExtraUnits();
			m_iSeaBarbarianConversionPercent += trait->GetSeaBarbarianConversionPercent();
			m_iCapitalBuildingModifier += trait->GetCapitalBuildingModifier();
			m_iPlotBuyCostModifier += trait->GetPlotBuyCostModifier();
			m_iPlotCultureCostModifier += trait->GetPlotCultureCostModifier();
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
			m_iSciencePerGreatPersonBorn += trait->GetSciencePerGreatPersonBorn();
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
			m_iNumTurnsBeforeMinorAlliesRefuseBribes += trait->GetNumTurnsBeforeMinorAlliesRefuseBribes();
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
			m_iGoldenAgeTileBonusFaith += trait->GetGoldenAgeTileBonusFaith();
#endif
			m_iCultureFromKills += trait->GetCultureFromKills();
			m_iFaithFromKills += trait->GetFaithFromKills();
			m_iCityCultureBonus += trait->GetCityCultureBonus();
			m_iCapitalThemingBonusModifier += trait->GetCapitalThemingBonusModifier();
			m_iPolicyCostModifier += trait->GetPolicyCostModifier();
			m_iCityConnectionTradeRouteChange += trait->GetCityConnectionTradeRouteChange();
			m_iWonderProductionModifier += trait->GetWonderProductionModifier();
			m_iPlunderModifier += trait->GetPlunderModifier();
			m_iImprovementMaintenanceModifier += trait->GetImprovementMaintenanceModifier();
			m_iGoldenAgeDurationModifier += trait->GetGoldenAgeDurationModifier();
			m_iGoldenAgeMoveChange += trait->GetGoldenAgeMoveChange();
			m_iGoldenAgeCombatModifier += trait->GetGoldenAgeCombatModifier();
			m_iGoldenAgeTourismModifier += trait->GetGoldenAgeTourismModifier();
			m_iGoldenAgeGreatArtistRateModifier += trait->GetGoldenAgeGreatArtistRateModifier();
			m_iGoldenAgeGreatMusicianRateModifier += trait->GetGoldenAgeGreatMusicianRateModifier();
			m_iGoldenAgeGreatWriterRateModifier += trait->GetGoldenAgeGreatWriterRateModifier();
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
			m_iGoldenAgeCultureModifier += trait->GetGoldenAgeCultureModifier();
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
			m_iProphetFaithCostModifier += trait->GetProphetFaithCostModifier();
#endif
			m_iExtraEmbarkMoves += trait->GetExtraEmbarkMoves();
			m_iNaturalWonderFirstFinderGold += trait->GetNaturalWonderFirstFinderGold();
			m_iNaturalWonderSubsequentFinderGold += trait->GetNaturalWonderSubsequentFinderGold();
			m_iNaturalWonderYieldModifier += trait->GetNaturalWonderYieldModifier();
			m_iNaturalWonderHappinessModifier += trait->GetNaturalWonderHappinessModifier();
			m_iNearbyImprovementCombatBonus += trait->GetNearbyImprovementCombatBonus();
			m_iNearbyImprovementBonusRange += trait->GetNearbyImprovementBonusRange();
			m_iCultureBuildingYieldChange += trait->GetCultureBuildingYieldChange();
			m_iCombatBonusVsHigherTech += trait->GetCombatBonusVsHigherTech();
			m_iCombatBonusVsLargerCiv += trait->GetCombatBonusVsLargerCiv();
			m_iLandUnitMaintenanceModifier += trait->GetLandUnitMaintenanceModifier();
			m_iNavalUnitMaintenanceModifier += trait->GetNavalUnitMaintenanceModifier();
			m_iRazeSpeedModifier += trait->GetRazeSpeedModifier();
			m_iDOFGreatPersonModifier += trait->GetDOFGreatPersonModifier();
			m_iLuxuryHappinessRetention += trait->GetLuxuryHappinessRetention();
			m_iExtraHappinessPerLuxury += trait->GetExtraHappinessPerLuxury(); // NQMP GJS - New Netherlands UA
			m_iExtraSpies += trait->GetExtraSpies();
			m_iGreatWriterCultureModifier += trait->GetGreatWriterCultureModifier();
			m_iStartingDefenseUnitChange += trait->GetStartingDefenseUnitChange();
			m_iHappinessPerReligion += trait->GetHappinessPerReligion(); // NQMP GJS - New Ottoman UA
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
			m_iMajorityReligionPopulationLoss += trait->GetMajorityReligionPopulationLoss();
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
			m_iForeignConversionHolyCityPopulation += trait->GetForeignConversionHolyCityPopulation();
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
			m_iFirstTwoExpandCitiesPopulation += trait->GetFirstTwoExpandCitiesPopulation();
#endif
#ifdef SKIRM_OTTOMAN_UA
			m_fTrainedUnitXPPerFaithPerTurn += trait->GetTrainedUnitXPPerFaithPerTurn();
#endif
			m_iUnresearchedTechBonusFromKills += trait->GetUnresearchedTechBonusFromKills();
			m_iExtraFoundedCityTerritoryClaimRange += trait->GetExtraFoundedCityTerritoryClaimRange();
			m_iFreeSocialPoliciesPerEra += trait->GetFreeSocialPoliciesPerEra();
			m_iNumTradeRoutesModifier += trait->GetNumTradeRoutesModifier();
			m_iTradeRouteResourceModifier += trait->GetTradeRouteResourceModifier();
			m_iUniqueLuxuryCities += trait->GetUniqueLuxuryCities();
			m_iUniqueLuxuryQuantity	+= trait->GetUniqueLuxuryQuantity();
			m_iWorkerSpeedModifier += trait->GetWorkerSpeedModifier();
			m_iAfraidMinorPerTurnInfluence += trait->GetAfraidMinorPerTurnInfluence();
			m_iLandTradeRouteRangeBonus += trait->GetLandTradeRouteRangeBonus();
			m_iTradeReligionModifier += trait->GetTradeReligionModifier();
			m_iTradeBuildingModifier += trait->GetTradeBuildingModifier();
#ifdef SKIRM_ICELAND_UA
			m_iSameTypeProductionModifier += trait->GetSameTypeProductionModifier();
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
			m_iTrainedUnitExtraMoves += trait->GetTrainedUnitExtraMoves();
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
			m_iEarlyGameExtraMoves += trait->GetEarlyGameExtraMoves();
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
			m_iEnemyForestAttrition += trait->GetEnemyForestAttrition();
#endif
#ifdef SKIRM_ENGLAND
			m_iCivilianExtraMoves += trait->GetCivilianExtraMoves();
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
			m_iCivilianOwnBorderExtraMoves += trait->GetCivilianOwnBorderExtraMoves();
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
			m_iCombatModifierPerAdjacentDifferentType += trait->GetCombatModifierPerAdjacentDifferentType();
#endif
#ifdef SKIRM_BAVARIA_UA
			m_iWonderCompletionCulturePercent += trait->GetWonderCompletionCulturePercent();
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
			m_iCulturePerRevealedCapitalCulture += trait->GetCulturePerRevealedCapitalCulture();
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
			m_iGoldPerCapitalPassingTradeRoute += trait->GetGoldPerCapitalPassingTradeRoute();
			m_iGoldPerNonCapitalPassingTradeRoute += trait->GetGoldPerNonCapitalPassingTradeRoute();
#endif
			m_iFoodFromChops += trait->GetFoodFromChops();
			m_iProdFromChops += trait->GetProdFromChops();
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
			m_iWLTKDProductionModifier += trait->GetWLTKDProductionModifier();
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
			m_iWLTKDCulture += trait->GetWLTKDCulture();
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
			if (trait->GetLuxuryPlotProductionPopulation() > 0)
			{
				if (m_iLuxuryPlotProductionPopulation <= 0)
				{
					m_iLuxuryPlotProductionPopulation = trait->GetLuxuryPlotProductionPopulation();
				}
				else
				{
					m_iLuxuryPlotProductionPopulation = MIN(m_iLuxuryPlotProductionPopulation, trait->GetLuxuryPlotProductionPopulation());
				}
			}
#endif
#ifdef SKIRM_MISSOURI
			m_iStarvingProductionModifier += trait->GetStarvingProductionModifier();
#endif
#ifdef SKIRM_FORTIFICATION
			m_iFortificationModifier += trait->GetFortificationModifier();
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
			m_iCityFoundBuildingProductionBurst += trait->GetCityFoundBuildingProductionBurst();
#endif

			if(trait->IsFightWellDamaged())
			{
				m_bFightWellDamaged = true;
				// JON: Changing the way this works. Above line can/should probably be removed at some point
				int iWoundedUnitDamageMod = /*-50*/ GC.getTRAIT_WOUNDED_DAMAGE_MOD();
				m_pPlayer->ChangeWoundedUnitDamageMod(iWoundedUnitDamageMod);
			}
			// Skirm TraitReformation
			if (trait->IsReligionEnhanceReformation())
			{
				m_bReligionEnhanceReformation = true;
			}
#ifdef SKIRM_AKSUM
			if (trait->IsSpreadFoundedReligionFully())
			{
				m_bSpreadFoundedReligionFully = true;
			}
#endif
#ifdef SKIRM_GROWTHEXPANSION
			if (trait->IsGrowthExpansion())
			{
				m_bGrowthExpansion = true;
			}
#endif
#ifdef SKIRM_NOFOODLOSS
		if (trait->IsNoFoodLoss())
		{
			m_bNoFoodLoss = true;
		}
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
		if (trait->IsFriendlyForestDoubleMove())
		{
			m_bFriendlyForestDoubleMove = true;
		}
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
		if (trait->IsAdjacentFriendlyFormationBonus())
		{
			m_bAdjacentFriendlyFormationBonus = true;
		}
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
		if (trait->IsDoubleSpecialistUnhappiness())
		{
			m_bDoubleSpecialistUnhappiness = true;
		}
#endif
#ifdef SKIRM_NEBRASKA
			if (trait->IsNebraskaFarms())
			{
				m_bNebraskaFarms = true;
			}
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
			if (trait->IsCityAdjacentFreshWater())
			{
				m_bCityAdjacentFreshWater = true;
			}
#endif
#ifdef SKIRM_SOVIET_TRAIT
			if (trait->IsCityCaptureProdRedistribution())
			{
				m_bCityCaptureProdRedistribution = true;
			}
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
			if (trait->IsFirstCaptureGoldenAge())
			{
				m_bFirstCaptureGoldenAge = true;
			}
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
			if(trait->IsFreeNationalWonderPrereqBuildingsOnTech())
			{
				m_bFreeNationalWonderPrereqBuildingsOnTech = true;
			}
#endif
			if(trait->IsMoveFriendlyWoodsAsRoad())
			{
				m_bMoveFriendlyWoodsAsRoad = true;
			}
			if(trait->IsFasterAlongRiver())
			{
				m_bFasterAlongRiver = true;
			}
			if(trait->IsFasterInHills())
			{
				m_bFasterInHills = true;
			}
			if(trait->IsEmbarkedAllWater())
			{
				m_bEmbarkedAllWater = true;
			}
			if(trait->IsEmbarkedToLandFlatCost())
			{
				m_bEmbarkedToLandFlatCost = true;
			}
			if(trait->IsNoHillsImprovementMaintenance())
			{
				m_bNoHillsImprovementMaintenance = true;
			}
			if(trait->IsTechBoostFromCapitalScienceBuildings())
			{
				m_bTechBoostFromCapitalScienceBuildings = true;
			}
			if(trait->IsStaysAliveZeroCities())
			{
				m_bStaysAliveZeroCities = true;
			}
			if(trait->IsFaithFromUnimprovedForest())
			{
				m_bFaithFromUnimprovedForest = true;
			}
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
			if(trait->IsSeaTradeRoutesArePlunderImmune())
			{
				m_bSeaTradeRoutesArePlunderImmune = true;
			}
#endif
			// NQMP GJS - New France UA begin
			if(trait->IsEarnsGreatPersonOnSlotOrGuild())
			{
				m_bEarnsGreatPersonOnSlotOrGuild = true;
			}
			// NQMP GJS - New France UA end
			if(trait->IsBonusReligiousBelief())
			{
				m_bBonusReligiousBelief = true;
			}
			if(trait->IsAbleToAnnexCityStates())
			{
				m_bAbleToAnnexCityStates = true;
			}
			if(trait->IsCrossesMountainsAfterGreatGeneral())
			{
				m_bCrossesMountainsAfterGreatGeneral = true;
			}
			if(trait->IsMayaCalendarBonuses())
			{
				m_bMayaCalendarBonuses = true;
			}
			if (trait->IsNoAnnexing())
			{
				m_bNoAnnexing = true;
			}
			if (trait->IsTechFromCityConquer())
			{
				m_bTechFromCityConquer = true;
			}
			if (trait->IsUniqueLuxuryRequiresNewArea())
			{
				m_bUniqueLuxuryRequiresNewArea = true;
			}
			if (trait->IsRiverTradeRoad())
			{
				m_bRiverTradeRoad = true;
			}
			if (trait->IsAngerFreeIntrusionOfCityStates())
			{
				m_bAngerFreeIntrusionOfCityStates = true;
			}

			for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				if(trait->GetExtraYieldThreshold(iYield) > m_iExtraYieldThreshold[iYield])
				{
					m_iExtraYieldThreshold[iYield] = trait->GetExtraYieldThreshold(iYield);
				}
				m_iFreeCityYield[iYield] = trait->GetYieldChange(iYield);
				m_iRoadConnectedCityYieldChange[iYield] = trait->GetRoadConnectedCityYieldChange(iYield);
				m_iRailroadConnectedCityYieldChange[iYield] = trait->GetRailroadConnectedCityYieldChange(iYield);
				m_iYieldFromKillsNearBorders[iYield] = trait->GetYieldFromKillsNearBorders(iYield);
				m_iYieldChangeStrategicResources[iYield] = trait->GetYieldChangeStrategicResources(iYield);
				m_iYieldChangeLuxuryResources[iYield] = trait->GetYieldChangeLuxuryResources(iYield); // NQMP GJS - New Netherlands UA
				m_iYieldChangeNaturalWonder[iYield] = trait->GetYieldChangeNaturalWonder(iYield);
				m_iYieldChangePerTradePartner[iYield] = trait->GetYieldChangePerTradePartner(iYield);
				m_iYieldChangeIncomingTradeRoute[iYield] = trait->GetYieldChangeIncomingTradeRoute(iYield);
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
				m_iInternalTradeRouteYieldChange[iYield] += trait->GetInternalTradeRouteYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
				m_iRiverCityYieldChange[iYield] += trait->GetRiverCityYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
				m_iBorderCivCityYieldChange[iYield] += trait->GetBorderCivCityYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
				m_iOwnBorderCityYieldChange[iYield] += trait->GetOwnBorderCityYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
				m_iGreatWorkYieldChange[iYield] += trait->GetGreatWorkYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
				m_iGoldSpentYieldChange[iYield] += trait->GetGoldSpentYieldChange(iYield);
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
				m_iMajorityReligionYieldModifier[iYield] += trait->GetMajorityReligionYieldModifier(iYield);
#endif
				m_iYieldRateModifier[iYield] = trait->GetYieldModifier(iYield);
				m_iYieldChangePerImportedLuxury[iYield] = trait->GetYieldChangePerImportedLuxury(iYield);
				m_iYieldChangePerExportedLuxury[iYield] = trait->GetYieldChangePerExportedLuxury(iYield);
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
				m_aiCapitalYieldChange[iYield] += trait->GetCapitalYieldChange(iYield);
				// CURSORSTART - Trait_YieldChanges (vanilla) was applied via ChangeCityYieldChange; LEKMOD uses plot city yields instead
				m_aiCityYieldChange[iYield] = trait->GetCityYieldChange(iYield) + trait->GetYieldChange(iYield);
				// CURSOREND
				for (int iEraLoop = 0; iEraLoop < GC.getNumEraInfos(); iEraLoop++)
				{
					int iChange = trait->GetCapitalEraYieldChange((EraTypes)iEraLoop, (YieldTypes)iYield);
					if (iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiCapitalEraYieldChange[iEraLoop];
						yields[iYield] = (m_ppaaiCapitalEraYieldChange[iEraLoop][iYield] + iChange);
						m_ppaaiCapitalEraYieldChange[iEraLoop] = yields;
					}
					iChange = trait->GetCityEraYieldChange((EraTypes)iEraLoop, (YieldTypes)iYield);
					if (iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiCityEraYieldChange[iEraLoop];
						yields[iYield] = (m_ppaaiCityEraYieldChange[iEraLoop][iYield] + iChange);
						m_ppaaiCityEraYieldChange[iEraLoop] = yields;
					}
				}
				for (int iTechLoop = 0; iTechLoop < GC.getNumTechInfos(); iTechLoop++)
				{
					int iChange = trait->GetCapitalTechYieldChange((TechTypes)iTechLoop, (YieldTypes)iYield);
					if (iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiCapitalTechYieldChange[iTechLoop];
						yields[iYield] = (m_ppaaiCapitalTechYieldChange[iTechLoop][iYield] + iChange);
						m_ppaaiCapitalTechYieldChange[iTechLoop] = yields;
					}
					iChange = trait->GetCityTechYieldChange((TechTypes)iTechLoop, (YieldTypes)iYield);
					if (iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiCityTechYieldChange[iTechLoop];
						yields[iYield] = (m_ppaaiCityTechYieldChange[iTechLoop][iYield] + iChange);
						m_ppaaiCityTechYieldChange[iTechLoop] = yields;
					}
				}
#endif
				for(int iFeatureLoop = 0; iFeatureLoop < GC.getNumFeatureInfos(); iFeatureLoop++)

				{
					int iChange = trait->GetUnimprovedFeatureYieldChanges((FeatureTypes)iFeatureLoop, (YieldTypes)iYield);
					if(iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop];
						yields[iYield] = (m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop][iYield] + iChange);
						m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop] = yields;
					}
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
					iChange = trait->GetFeatureYieldChanges(iFeatureLoop, iYield);
					if (iChange)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiFeatureYieldChange[iFeatureLoop];
						yields[iYield] = (m_ppaaiFeatureYieldChange[iFeatureLoop][iYield] + iChange);
						m_ppaaiFeatureYieldChange[iFeatureLoop] = yields;
					}
#endif
				}

				// Skirm_Trait_ResourceYieldChanges
				for (int iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
				{
					int iChange = trait->GetResourceYieldChanges((ResourceTypes)iResourceLoop, (YieldTypes)iYield);
					if (iChange)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiResourceYieldChange[iResourceLoop];
						yields[iYield] = (m_ppaaiResourceYieldChange[iResourceLoop][iYield] + iChange);
						m_ppaaiResourceYieldChange[iResourceLoop] = yields;
					}
				}
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
				for (int iTerrainLoop = 0; iTerrainLoop < GC.getNumTerrainInfos(); iTerrainLoop++)
				{
					const int iChange = trait->GetTerrainYieldChanges(iTerrainLoop, iYield);
					if (iChange)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiTerrainYieldChange[iTerrainLoop];
						yields[iYield] = (m_ppaaiTerrainYieldChange[iTerrainLoop][iYield] + iChange);
						m_ppaaiTerrainYieldChange[iTerrainLoop] = yields;
					}
				}
#endif
#ifdef AUI_WARNING_FIXES
				for (uint iImprovementLoop = 0; iImprovementLoop < GC.getNumImprovementInfos(); iImprovementLoop++)
#else
				for(int iImprovementLoop = 0; iImprovementLoop < GC.getNumImprovementInfos(); iImprovementLoop++)
#endif
				{
					int iChange = trait->GetImprovementYieldChanges((ImprovementTypes)iImprovementLoop, (YieldTypes)iYield);
					if(iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiImprovementYieldChange[iImprovementLoop];
						yields[iYield] = (m_ppaaiImprovementYieldChange[iImprovementLoop][iYield] + iChange);
						m_ppaaiImprovementYieldChange[iImprovementLoop] = yields;
					}
				}

// Skirm TraitNoFreshWater
				for (int iImprovementLoop = 0; iImprovementLoop < GC.getNumImprovementInfos(); iImprovementLoop++)
				{
					int iChange = trait->GetImprovementYieldChangesNoFreshWater((ImprovementTypes)iImprovementLoop, (YieldTypes)iYield);
					if (iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiImprovementYieldChangeNoFreshWater[iImprovementLoop];
						yields[iYield] = (m_ppaaiImprovementYieldChangeNoFreshWater[iImprovementLoop][iYield] + iChange);
						m_ppaaiImprovementYieldChangeNoFreshWater[iImprovementLoop] = yields;
					}
				}

#ifdef AUI_WARNING_FIXES
				for (uint iSpecialistLoop = 0; iSpecialistLoop < GC.getNumSpecialistInfos(); iSpecialistLoop++)
#else
				for(int iSpecialistLoop = 0; iSpecialistLoop < GC.getNumSpecialistInfos(); iSpecialistLoop++)
#endif
				{
					int iChange = trait->GetSpecialistYieldChanges((SpecialistTypes)iSpecialistLoop, (YieldTypes)iYield);
					if(iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiSpecialistYieldChange[iSpecialistLoop];
						yields[iYield] = (m_ppaaiSpecialistYieldChange[iSpecialistLoop][iYield] + iChange);
						m_ppaaiSpecialistYieldChange[iSpecialistLoop] = yields;
					} 
				}
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
#ifdef AUI_WARNING_FIXES
				for (uint iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#else
				for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#endif
				{
					int iChange = trait->GetBuildingClassYieldChange((BuildingClassTypes)iBuildingClassLoop, (YieldTypes)iYield);
					if(iChange != 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiBuildingClassYieldChange[iBuildingClassLoop];
						yields[iYield] = (m_ppaaiBuildingClassYieldChange[iBuildingClassLoop][iYield] + iChange);
						m_ppaaiBuildingClassYieldChange[iBuildingClassLoop] = yields;
					}
				}
#endif
#ifdef LEKMOD_GEORGIA
				for (int iBuildingLoop = 0; iBuildingLoop < GC.getNumBuildingInfos(); iBuildingLoop++)
				{
					int iChange = trait->GetBuildingCostOverride((BuildingTypes)iBuildingLoop, (YieldTypes)iYield);
					if (iChange != 0) // 0 is not allowed, but negatives are.
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiBuildingCostOverride[iBuildingLoop];
						yields[iYield] = (m_ppaaiBuildingCostOverride[iBuildingLoop][iYield] + iChange);
						m_ppaaiBuildingCostOverride[iBuildingLoop] = yields;
					}
				}
#endif
			}
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
#ifdef AUI_WARNING_FIXES
			for (uint iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#else
			for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#endif
			{
				const int iChange = trait->GetBuildingClassHappiness((BuildingClassTypes)iBuildingClassLoop);
				if(iChange != 0)
				{
					m_paiBuildingClassHappiness[iBuildingClassLoop] += iChange;
				}
			}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
#ifdef AUI_WARNING_FIXES
			for (uint iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#else
			for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#endif
			{
				const int iChange = trait->GetBuildingClassProductionModifier((BuildingClassTypes)iBuildingClassLoop);
				if(iChange != 0)
				{
					m_paiBuildingClassProductionModifiers[iBuildingClassLoop] += iChange;
				}
			}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
#ifdef AUI_WARNING_FIXES
			for (uint iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#else
			for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#endif
			{
				if(trait->IsBuildingClassFaithPurchaseEnabled((BuildingClassTypes)iBuildingClassLoop))
				{
					m_pbBuildingClassFaithPurchaseEnabled[iBuildingClassLoop] = true;
				}
			}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
#ifdef AUI_WARNING_FIXES
			for (uint iBuildingLoop = 0; iBuildingLoop < GC.getNumBuildingInfos(); iBuildingLoop++)
#else
			for (int iBuildingLoop = 0; iBuildingLoop < GC.getNumBuildingInfos(); iBuildingLoop++)
#endif
			{
				if (trait->IsBuildingConstructionAllowed((BuildingTypes)iBuildingLoop))
				{
					m_pbBuildingConstructionAllowed[iBuildingLoop] = true;
				}
			}
#endif
#ifdef SKIRM_GERMANY
#ifdef AUI_WARNING_FIXES
			for (uint iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#else
			for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
#endif
			{
				for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
				{
					const int iChange = trait->GetBuildingClassCompletionYieldBurstPercent((BuildingClassTypes)iBuildingClassLoop, (YieldTypes)iYield);
					if(iChange != 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop];
						yields[iYield] = (m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop][iYield] + iChange);
						m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop] = yields;
					}
				}
			}
#endif
			// Skirm TraitRoad
			for (int iRouteType = 0; iRouteType < NUM_ROUTE_TYPES; iRouteType++)
			{
				m_iRouteMovementChange[iRouteType] = trait->GetRouteMovementChange((RouteTypes)iRouteType);
			}
			CvAssert(GC.getNumTerrainInfos() <= NUM_TERRAIN_TYPES);
#ifdef AUI_WARNING_FIXES
			for (uint iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
#else
			for(int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
#endif
			{
				m_iStrategicResourceQuantityModifier[iTerrain] = trait->GetStrategicResourceQuantityModifier(iTerrain);
			}

#ifdef AUI_WARNING_FIXES
			for (uint iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
#else
			for(int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
#endif
			{
				m_aiResourceQuantityModifier[iResource] = trait->GetResourceQuantityModifier(iResource);
			}

#ifdef AUI_WARNING_FIXES
			for (uint iUnitClass = 0; iUnitClass < GC.getNumUnitClassInfos(); iUnitClass++)
#else
			for (int iUnitClass = 0; iUnitClass < GC.getNumUnitClassInfos(); iUnitClass++)
#endif
			{
				m_abNoTrain[iUnitClass] = trait->NoTrain((UnitClassTypes)iUnitClass);
			}

			//Skirm_LekmodNoBuild	
			for (int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
			{
				m_abNoBuild[iImprovement] = trait->NoBuildImprovements((ImprovementTypes)iImprovement);
			}

			FreeTraitUnit traitUnit;
#ifdef AUI_WARNING_FIXES
			traitUnit.m_iFreeUnit = (UnitClassTypes)trait->GetFreeUnitClassType();
#else
			traitUnit.m_iFreeUnit = (UnitTypes)trait->GetFreeUnitClassType();
#endif
			if(traitUnit.m_iFreeUnit != NO_UNITCLASS)
			{
				traitUnit.m_ePrereqTech = trait->GetFreeUnitPrereqTech();
				m_aFreeTraitUnits.push_back(traitUnit);
			}

			m_eCombatBonusImprovement = trait->GetCombatBonusImprovement();

#ifdef AUI_WARNING_FIXES
			for (uint jJ = 0; jJ < GC.getNumUnitCombatClassInfos(); jJ++)
#else
			int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
			for(int jJ= 0; jJ < iNumUnitCombatClassInfos; jJ++)
#endif
			{
				m_paiMovesChangeUnitCombat[jJ] += trait->GetMovesChangeUnitCombat(jJ);
				m_paiMaintenanceModifierUnitCombat[jJ] += trait->GetMaintenanceModifierUnitCombat(jJ);
			}

		}
	}

	RefreshTraitDataNotInSave();
#if defined(SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS) || defined(SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS) || defined(SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE) || defined(SKIRM_GERMANY) || defined(SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED)
	RefreshDerivedBuildingClassTraitData();
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	RefreshCityYieldChangesPerForeignTradeRoute();
#endif

#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	UpdateLowestTeamMilitaryPromotion();
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	if(m_pPlayer != NULL)
	{
		m_pPlayer->doUpdateNonTeamTrebuchetVisibility();
	}
#endif

	if(m_pPlayer != NULL && m_pPlayer->isAlive())
	{
		m_pPlayer->updateExtraSpecialistYield();

		CvCity* pLoopCity;
		int iLoop;
		for(pLoopCity = m_pPlayer->firstCity(&iLoop); pLoopCity != NULL; pLoopCity = m_pPlayer->nextCity(&iLoop))
		{
			int iNewCulture = 0;
			for(int iSpecialistLoop = 0; iSpecialistLoop < GC.getNumSpecialistInfos(); iSpecialistLoop++)
			{
				const SpecialistTypes eSpecialist = (SpecialistTypes)iSpecialistLoop;
				const int iCount = pLoopCity->GetCityCitizens()->GetSpecialistCount(eSpecialist);
				iNewCulture += iCount * pLoopCity->GetCultureFromSpecialist(eSpecialist);
			}

			const int iOldCulture = pLoopCity->GetJONSCulturePerTurnFromSpecialists();
			if(iNewCulture != iOldCulture)
			{
				pLoopCity->ChangeJONSCulturePerTurnFromSpecialists(iNewCulture - iOldCulture);
			}
		}
	}
}

/// Deallocate memory created in initialize
void CvPlayerTraits::Uninit()
{
	m_aiResourceQuantityModifier.clear();
	m_abNoTrain.clear();
	//Skirm_LekmodNoBuild
	m_abNoBuild.clear();
	m_paiMovesChangeUnitCombat.clear();
	m_paiMaintenanceModifierUnitCombat.clear();
	m_ppaaiImprovementYieldChange.clear();
	// Skirm TraitNoFreshWater
	m_ppaaiImprovementYieldChangeNoFreshWater.clear();
	m_ppaaiSpecialistYieldChange.clear();
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	m_ppaaiBuildingClassYieldChange.clear();
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	m_paiBuildingClassHappiness.clear();
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	m_paiBuildingClassProductionModifiers.clear();
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	m_pbBuildingClassFaithPurchaseEnabled.clear();
#endif
#ifdef SKIRM_GERMANY
	m_ppaaiBuildingClassCompletionYieldBurstPercent.clear();
#endif
	m_ppaaiUnimprovedFeatureYieldChange.clear();
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	m_ppaaiCapitalEraYieldChange.clear();
	m_ppaaiCapitalTechYieldChange.clear();
	m_ppaaiCityEraYieldChange.clear();
	m_ppaaiCityTechYieldChange.clear();
#endif
#ifdef LEKMOD_GEORGIA
	m_ppaaiBuildingCostOverride.clear();
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	m_pbBuildingConstructionAllowed.clear();
#endif
	m_aFreeResourceXCities.clear();
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	m_vTechResourceSpawns.clear();
#endif
	m_ppaaiResourceYieldChange.clear(); // Skirm_Trait_ResourceYieldChanges
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	m_ppaaiTerrainYieldChange.clear();
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	m_ppaaiFeatureYieldChange.clear();
#endif
}

bool CvPlayerTraits::GetSequenceUnits(BuildingClassTypes eBuildingClass, const std::vector<UnitClassTypes>*& paeUnits, BuildingTypes& eMarkBuilding) const
{
	paeUnits = NULL;
	eMarkBuilding = NO_BUILDING;
	if(m_pTraits == NULL || eBuildingClass == NO_BUILDINGCLASS)
	{
		return false;
	}

	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		const TraitTypes eTrait = (TraitTypes)iI;
		CvTraitEntry* pkTrait = m_pTraits->GetEntry(eTrait);
		if(pkTrait == NULL || pkTrait->GetSequenceUnitBuildingClass() != eBuildingClass || pkTrait->GetSequenceUnits().empty() || !HasTrait(eTrait))
		{
			continue;
		}

		paeUnits = &pkTrait->GetSequenceUnits();
		eMarkBuilding = pkTrait->GetSequenceUnitMarkBuilding();
		return true;
	}

	return false;
}

bool CvPlayerTraits::IsAnyRoadConnectedCityYieldChange() const
{
	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		if(m_iRoadConnectedCityYieldChange[iYield] != 0)
		{
			return true;
		}
	}

	return false;
}

bool CvPlayerTraits::IsAnyRailroadConnectedCityYieldChange() const
{
	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		if(m_iRailroadConnectedCityYieldChange[iYield] != 0)
		{
			return true;
		}
	}

	return false;
}

/// Reset data members
void CvPlayerTraits::Reset()
{
	Uninit();


	m_vLeaderHasTrait = std::vector<bool>( GC.getNumTraitInfos(), false );
	m_vPotentiallyActiveLeaderTraits.clear();

	m_iGreatPeopleRateModifier = 0;
	m_iGreatScientistRateModifier = 0;
	m_iGreatGeneralRateModifier = 0;
	m_iGreatGeneralExtraBonus = 0;
	m_iGreatPersonGiftInfluence = 0;
	m_iLevelExperienceModifier= 0;
	m_iMaxGlobalBuildingProductionModifier = 0;
	m_iMaxTeamBuildingProductionModifier = 0;
	m_iMaxPlayerBuildingProductionModifier = 0;
	m_iCityUnhappinessModifier = 0;
	m_iPopulationUnhappinessModifier = 0;
	m_iCityStateBonusModifier = 0;
	m_iCityStateFriendshipModifier = 0;
	m_iCityStateCombatModifier = 0;
	m_iLandBarbarianConversionPercent = 0;
	m_iLandBarbarianConversionExtraUnits = 0;
	m_iSeaBarbarianConversionPercent = 0;
	m_iCapitalBuildingModifier = 0;
	m_iPlotBuyCostModifier = 0;
	m_iPlotCultureCostModifier = 0;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	m_iSciencePerGreatPersonBorn = 0;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	m_iNumTurnsBeforeMinorAlliesRefuseBribes = 0;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	m_iGoldenAgeTileBonusFaith = 0;
#endif
	m_iCultureFromKills = 0;
	m_iFaithFromKills = 0;
	m_iCityCultureBonus = 0;
	m_iCapitalThemingBonusModifier = 0;
	m_iPolicyCostModifier = 0;
	m_iCityConnectionTradeRouteChange = 0;
	m_iWonderProductionModifier = 0;
	m_iPlunderModifier = 0;
	m_iImprovementMaintenanceModifier = 0;
	m_iGoldenAgeDurationModifier = 0;
	m_iGoldenAgeMoveChange = 0;
	m_iGoldenAgeCombatModifier = 0;
	m_iGoldenAgeTourismModifier = 0;
	m_iGoldenAgeGreatArtistRateModifier = 0;
	m_iGoldenAgeGreatMusicianRateModifier = 0;
	m_iGoldenAgeGreatWriterRateModifier = 0;
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	m_iGoldenAgeCultureModifier = 0;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	m_iProphetFaithCostModifier = 0;
#endif
	m_iExtraEmbarkMoves = 0;
	m_iNaturalWonderFirstFinderGold = 0;
	m_iNaturalWonderSubsequentFinderGold = 0;
	m_iNaturalWonderYieldModifier = 0;
	m_iNaturalWonderHappinessModifier = 0;
	m_iNearbyImprovementCombatBonus = 0;
	m_iNearbyImprovementBonusRange = 0;
	m_iCultureBuildingYieldChange = 0;
	m_iCombatBonusVsHigherTech = 0;
	m_iCombatBonusVsLargerCiv = 0;
	m_iLandUnitMaintenanceModifier = 0;
	m_iNavalUnitMaintenanceModifier = 0;
	m_iRazeSpeedModifier = 0;
	m_iDOFGreatPersonModifier = 0;
	m_iLuxuryHappinessRetention = 0;
	m_iExtraHappinessPerLuxury = 0; // NQMP GJS - New Netherlands UA
	m_iExtraSpies = 0;
	m_iGreatWriterCultureModifier = 0;
	m_iStartingDefenseUnitChange = 0;
	m_iHappinessPerReligion = 0; // NQMP GJS - New Ottoman UA
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	m_iMajorityReligionPopulationLoss = 0;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	m_iForeignConversionHolyCityPopulation = 0;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	m_iFirstTwoExpandCitiesPopulation = 0;
#endif
#ifdef SKIRM_OTTOMAN_UA
	m_fTrainedUnitXPPerFaithPerTurn = 0.0f;
#endif
	m_iUnresearchedTechBonusFromKills = 0;
	m_iExtraFoundedCityTerritoryClaimRange = 0;
	m_iFreeSocialPoliciesPerEra = 0;
	m_iNumTradeRoutesModifier = 0;
	m_iTradeRouteResourceModifier = 0;
	m_iUniqueLuxuryCities = 0;
	m_iUniqueLuxuryQuantity = 0;
	m_iWorkerSpeedModifier = 0;
	m_iAfraidMinorPerTurnInfluence = 0;
	m_iLandTradeRouteRangeBonus = 0;
	m_iTradeReligionModifier = 0;
	m_iTradeBuildingModifier = 0;
#ifdef SKIRM_ICELAND_UA
	m_iSameTypeProductionModifier = 0;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	m_iTrainedUnitExtraMoves = 0;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	m_iEarlyGameExtraMoves = 0;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	m_iEnemyForestAttrition = 0;
#endif
#ifdef SKIRM_ENGLAND
	m_iCivilianExtraMoves = 0;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	m_iCivilianOwnBorderExtraMoves = 0;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	m_iCombatModifierPerAdjacentDifferentType = 0;
#endif
#ifdef SKIRM_BAVARIA_UA
	m_iWonderCompletionCulturePercent = 0;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	m_iCulturePerRevealedCapitalCulture = 0;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	m_iGoldPerCapitalPassingTradeRoute = 0;
	m_iGoldPerNonCapitalPassingTradeRoute = 0;
#endif
	m_iFoodFromChops = 0;
	m_iProdFromChops = 0;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	m_iWLTKDProductionModifier = 0;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	m_iWLTKDCulture = 0;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	m_iLuxuryPlotProductionPopulation = 0;
#endif
#ifdef SKIRM_MISSOURI
	m_iStarvingProductionModifier = 0;
#endif
#ifdef SKIRM_FORTIFICATION
	m_iFortificationModifier = 0;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	m_iCityFoundBuildingProductionBurst = 0;
#endif
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	m_eLowestTeamMilitaryPromotion = NO_PROMOTION;
#endif

	m_bFightWellDamaged = false;
	// Skirm TraitReformation
	m_bReligionEnhanceReformation = false;
#ifdef SKIRM_AKSUM
	m_bSpreadFoundedReligionFully = false;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	m_bGrowthExpansion = false;
#endif
#ifdef SKIRM_NOFOODLOSS
	m_bNoFoodLoss = false;
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	m_bFriendlyForestDoubleMove = false;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	m_bAdjacentFriendlyFormationBonus = false;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	m_bDoubleSpecialistUnhappiness = false;
#endif
#ifdef SKIRM_TRAIT_EXPAND_MINING
	m_bExpandMining = false;
#endif
#ifdef SKIRM_NEBRASKA
	m_bNebraskaFarms = false;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	m_bCityAdjacentFreshWater = false;
#endif
#ifdef SKIRM_TRAIT_MOORS
	m_bMoors = false;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	m_bRevealNonTeamTrebuchets = false;
#endif
#ifdef SKIRM_BOLIVIA_UA
	m_bGreatPersonMineYield = false;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	m_bCityCaptureProdRedistribution = false;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	m_bFirstCaptureGoldenAge = false;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	m_bFreeNationalWonderPrereqBuildingsOnTech = false;
#endif
	m_bMoveFriendlyWoodsAsRoad = false;
	m_bFasterAlongRiver = false;
	m_bFasterInHills = false;
	m_bEmbarkedAllWater = false;
	m_bEmbarkedToLandFlatCost = false;
	m_bNoHillsImprovementMaintenance = false;
	m_bTechBoostFromCapitalScienceBuildings = false;
	m_bStaysAliveZeroCities = false;
	m_bFaithFromUnimprovedForest = false;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	m_bSeaTradeRoutesArePlunderImmune = false;
#endif
	
	// NQMP GJS - New France UA begin
	m_bEarnsGreatPersonOnSlotOrGuild = false;
	m_bHasBuiltWritersGuild = false;
	m_bHasBuiltArtistsGuild = false;
	m_bHasBuiltMusiciansGuild = false;
	// NQMP GJS - New France UA end
	
	m_bBonusReligiousBelief = false;
	m_bAbleToAnnexCityStates = false;
	m_bCrossesMountainsAfterGreatGeneral = false;
	m_bMayaCalendarBonuses = false;
	m_bNoAnnexing = false;
	m_bTechFromCityConquer = false;
	m_bUniqueLuxuryRequiresNewArea = false;
	m_bRiverTradeRoad = false;
	m_bAngerFreeIntrusionOfCityStates = false;

	m_eCampGuardType = NO_UNIT;
	m_eCombatBonusImprovement = NO_IMPROVEMENT;

	m_ppaaiImprovementYieldChange.clear();
	m_ppaaiImprovementYieldChange.resize(GC.getNumImprovementInfos());
	// Skirm ResourceYieldChanges
	m_ppaaiResourceYieldChange.clear();
	m_ppaaiResourceYieldChange.resize(GC.getNumResourceInfos());
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	m_ppaaiTerrainYieldChange.clear();
	m_ppaaiTerrainYieldChange.resize(GC.getNumTerrainInfos());
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	m_ppaaiFeatureYieldChange.clear();
	m_ppaaiFeatureYieldChange.resize(GC.getNumFeatureInfos());
#endif
	//Skirm TraitNoFreshWater
	m_ppaaiImprovementYieldChangeNoFreshWater.clear();
	m_ppaaiImprovementYieldChangeNoFreshWater.resize(GC.getNumImprovementInfos());
	m_ppaaiSpecialistYieldChange.clear();
	m_ppaaiSpecialistYieldChange.resize(GC.getNumSpecialistInfos());
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	m_ppaaiBuildingClassYieldChange.clear();
	m_ppaaiBuildingClassYieldChange.resize(GC.getNumBuildingClassInfos());
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	m_paiBuildingClassHappiness.clear();
	m_paiBuildingClassHappiness.resize(GC.getNumBuildingClassInfos(), 0);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	m_paiBuildingClassProductionModifiers.clear();
	m_paiBuildingClassProductionModifiers.resize(GC.getNumBuildingClassInfos(), 0);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	m_pbBuildingClassFaithPurchaseEnabled.clear();
	m_pbBuildingClassFaithPurchaseEnabled.resize(GC.getNumBuildingClassInfos(), false);
#endif
#ifdef SKIRM_GERMANY
	m_ppaaiBuildingClassCompletionYieldBurstPercent.clear();
	m_ppaaiBuildingClassCompletionYieldBurstPercent.resize(GC.getNumBuildingClassInfos());
#endif
	m_ppaaiUnimprovedFeatureYieldChange.clear();
	m_ppaaiUnimprovedFeatureYieldChange.resize(GC.getNumFeatureInfos());
#ifdef LEKMOD_GEORGIA
	m_ppaaiBuildingCostOverride.clear();
	m_ppaaiBuildingCostOverride.resize(GC.getNumBuildingInfos());
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	m_pbBuildingConstructionAllowed.clear();
	m_pbBuildingConstructionAllowed.resize(GC.getNumBuildingInfos(), false);
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	m_ppaaiCapitalEraYieldChange.clear();
	m_ppaaiCapitalEraYieldChange.resize(GC.getNumEraInfos());
	m_ppaaiCapitalTechYieldChange.clear();
	m_ppaaiCapitalTechYieldChange.resize(GC.getNumTechInfos());
	m_ppaaiCityEraYieldChange.clear();
	m_ppaaiCityEraYieldChange.resize(GC.getNumEraInfos());
	m_ppaaiCityTechYieldChange.clear();
	m_ppaaiCityTechYieldChange.resize(GC.getNumTechInfos());
#endif

	Firaxis::Array< int, NUM_YIELD_TYPES > yield;
	for(unsigned int j = 0; j < NUM_YIELD_TYPES; ++j)
	{
		yield[j] = 0;
	}

	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		m_iExtraYieldThreshold[iYield] = 0;
		m_iFreeCityYield[iYield] = 0;
		m_iRoadConnectedCityYieldChange[iYield] = 0;
		m_iRailroadConnectedCityYieldChange[iYield] = 0;
		m_iYieldFromKillsNearBorders[iYield] = 0;
		m_iYieldChangeStrategicResources[iYield] = 0;
		m_iYieldChangeLuxuryResources[iYield] = 0; // NQMP GJS - New Netherlands UA
		m_iYieldChangeNaturalWonder[iYield] = 0;
		m_iYieldChangePerTradePartner[iYield] = 0;
		m_iYieldChangeIncomingTradeRoute[iYield] = 0;
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
		m_iInternalTradeRouteYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
		m_aiCityYieldChangePerForeignTradeRoute[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
		m_iRiverCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
		m_iBorderCivCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
		m_iOwnBorderCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
		m_iGreatWorkYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
		m_iGoldSpentYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
		m_iMajorityReligionYieldModifier[iYield] = 0;
#endif
		m_iYieldRateModifier[iYield] = 0;
		m_iYieldChangePerImportedLuxury[iYield] = 0;
		m_iYieldChangePerExportedLuxury[iYield] = 0;
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
		m_aiCapitalYieldChange[iYield] = 0;
		m_aiCityYieldChange[iYield] = 0;
		for (int iEra = 0; iEra < GC.getNumEraInfos(); iEra++)
		{
			m_ppaaiCapitalEraYieldChange[iEra] = yield;
			m_ppaaiCityEraYieldChange[iEra] = yield;
		}
		for (int iTech = 0; iTech < GC.getNumTechInfos(); iTech++)
		{
			m_ppaaiCapitalTechYieldChange[iTech] = yield;
			m_ppaaiCityTechYieldChange[iTech] = yield;
		}
#endif

#ifndef SKIRM_OPTIMIZATIONS
		for(int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
		{
			m_ppaaiImprovementYieldChange[iImprovement] = yield;
		}
		//Skirm TraitNoFreshWater
		for (int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
		{
			m_ppaaiImprovementYieldChangeNoFreshWater[iImprovement] = yield;
		}
		for(int iSpecialist = 0; iSpecialist < GC.getNumSpecialistInfos(); iSpecialist++)
		{
			m_ppaaiSpecialistYieldChange[iSpecialist] = yield;
		}
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
		for(int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
		{
			m_ppaaiBuildingClassYieldChange[iBuildingClass] = yield;
		}
#endif
#ifdef SKIRM_GERMANY
		for(int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
		{
			m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClass] = yield;
		}
#endif
		for(int iFeature = 0; iFeature < GC.getNumFeatureInfos(); iFeature++)

		{
			m_ppaaiUnimprovedFeatureYieldChange[iFeature] = yield;
		}
#ifdef LEKMOD_GEORGIA
		for (int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
		{
			m_ppaaiBuildingCostOverride[iBuilding] = yield;
		}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
		for (int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
		{
			m_pbBuildingConstructionAllowed[iBuilding] = false;
		}
#endif
		// Skirm Trait ResourceYieldChanges
		for (int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
		{
			m_ppaaiResourceYieldChange[iResource] = yield;
		}
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
		for (int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
		{
			m_ppaaiTerrainYieldChange[iTerrain] = yield;
		}
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
		for (int iFeature = 0; iFeature < GC.getNumFeatureInfos(); iFeature++)
		{
			m_ppaaiFeatureYieldChange[iFeature] = yield;
		}
#endif
#endif
	}
#ifdef SKIRM_OPTIMIZATIONS
	for (int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
	{
		m_ppaaiImprovementYieldChange[iImprovement] = yield;
	}
	//Skirm TraitNoFreshWater
	for (int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
	{
		m_ppaaiImprovementYieldChangeNoFreshWater[iImprovement] = yield;
	}
	for (int iSpecialist = 0; iSpecialist < GC.getNumSpecialistInfos(); iSpecialist++)
	{
		m_ppaaiSpecialistYieldChange[iSpecialist] = yield;
	}
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	for (int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
	{
		m_ppaaiBuildingClassYieldChange[iBuildingClass] = yield;
	}
#endif
#ifdef SKIRM_GERMANY
	for (int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
	{
		m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClass] = yield;
	}
#endif
	for (int iFeature = 0; iFeature < GC.getNumFeatureInfos(); iFeature++)

	{
		m_ppaaiUnimprovedFeatureYieldChange[iFeature] = yield;
	}
#ifdef LEKMOD_GEORGIA
	for (int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
	{
		m_ppaaiBuildingCostOverride[iBuilding] = yield;
	}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	for (int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
	{
		m_pbBuildingConstructionAllowed[iBuilding] = false;
	}
#endif

	// Skirm Trait ResourceYieldChanges
	for (int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
	{
		m_ppaaiResourceYieldChange[iResource] = yield;
	}
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	for (int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
	{
		m_ppaaiTerrainYieldChange[iTerrain] = yield;
	}
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	for (int iFeature = 0; iFeature < GC.getNumFeatureInfos(); iFeature++)
	{
		m_ppaaiFeatureYieldChange[iFeature] = yield;
	}
#endif
#endif
	for(int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
	{
		m_iStrategicResourceQuantityModifier[iTerrain] = 0;
	}
	// Skirm TraitRoad
	for (int iRouteType = 0; iRouteType < NUM_ROUTE_TYPES; iRouteType++)
	{
		m_iRouteMovementChange[iRouteType] = 0;
	}

	m_aiResourceQuantityModifier.clear();
	m_aiResourceQuantityModifier.resize(GC.getNumResourceInfos());

	for(int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
	{
		m_aiResourceQuantityModifier[iResource] = 0;
	}

	m_abNoTrain.clear();
	m_abNoTrain.resize(GC.getNumUnitClassInfos());
	for (int iUnitClass = 0; iUnitClass < GC.getNumUnitClassInfos(); iUnitClass++)
	{
		m_abNoTrain[iUnitClass] = false;
	}

	//Skirm_LekmodNoBuild
	m_abNoBuild.clear();
	m_abNoBuild.resize(GC.getNumImprovementInfos());

	for (int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
	{
		m_abNoBuild[iImprovement] = false;
	}

	m_aFreeTraitUnits.clear();
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	m_vTechResourceSpawns.clear();
#endif

	int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
	CvAssertMsg((0 < iNumUnitCombatClassInfos),  "GC.getNumUnitCombatClassInfos() is not greater than zero but an array is being allocated in CvPlayerTraits::Reset");
	m_paiMovesChangeUnitCombat.clear();
	m_paiMaintenanceModifierUnitCombat.clear();
	m_paiMovesChangeUnitCombat.resize(iNumUnitCombatClassInfos);
	m_paiMaintenanceModifierUnitCombat.resize(iNumUnitCombatClassInfos);
	for(int iI = 0; iI < iNumUnitCombatClassInfos; iI++)

	{
		m_paiMovesChangeUnitCombat[iI] = 0;
		m_paiMaintenanceModifierUnitCombat[iI] = 0;
	}

	int iResourceLoop;
	for(iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)

	{
		FreeResourceXCities temp;
		m_aFreeResourceXCities.push_back(temp);
	}
}

/// Does this player possess a specific trait?
int CvPlayerTraits::GetBuildingClassLocalPopulationUnhappinessModifier(BuildingClassTypes eBuildingClass) const
{
    int iModifier = 0;
    for(size_t i = 0; i < m_vPotentiallyActiveLeaderTraits.size(); ++i)
    {
        const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[i];
        const CvTraitEntry* pTrait = GC.getTraitInfo(eTrait);
        if(pTrait != NULL && HasTrait(eTrait))
            iModifier += pTrait->GetBuildingClassLocalPopulationUnhappinessModifier(eBuildingClass);
    }
    return iModifier;
}

#ifdef SKIRM_TRAIT_MOURNING
/// Kim Dynasty: read from the active traits on demand, nothing to save
int CvPlayerTraits::GetMourningInterval() const
{
	int iInterval = 0;
	for(size_t i = 0; i < m_vPotentiallyActiveLeaderTraits.size(); ++i)
	{
		const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[i];
		const CvTraitEntry* pTrait = GC.getTraitInfo(eTrait);
		if(pTrait != NULL && HasTrait(eTrait) && pTrait->GetMourningInterval() > 0)
			iInterval = (iInterval == 0) ? pTrait->GetMourningInterval() : std::min(iInterval, pTrait->GetMourningInterval());
	}
	return iInterval;
}

int CvPlayerTraits::GetMourningTurns() const
{
	int iTurns = 0;
	for(size_t i = 0; i < m_vPotentiallyActiveLeaderTraits.size(); ++i)
	{
		const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[i];
		const CvTraitEntry* pTrait = GC.getTraitInfo(eTrait);
		if(pTrait != NULL && HasTrait(eTrait))
			iTurns = std::max(iTurns, pTrait->GetMourningTurns());
	}
	return iTurns;
}
#endif

#ifdef SKIRM_TOKUGAWA
int CvTraitEntry::GetInternalTradeRouteBuildingYield(const CvCity& kCity, YieldTypes eYield) const
{
	int iYield = 0;
	for (size_t i = 0; i < m_vInternalTradeBuildingYields.size(); ++i)
	{
		const InternalTradeBuildingYield& kBonus = m_vInternalTradeBuildingYields[i];
		if (kBonus.eYield == eYield && kCity.GetCityBuildings()->HasBuildingClass(kBonus.eBuildingClass))
			iYield += kBonus.iYield;
	}
	return iYield;
}

int CvPlayerTraits::GetForeignTradeRouteGoldChange() const
{
	int iChange = 0;
	for (size_t i = 0; i < m_vPotentiallyActiveLeaderTraits.size(); ++i)
	{
		const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[i];
		const CvTraitEntry* pkTrait = GC.getTraitInfo(eTrait);
		if (pkTrait && HasTrait(eTrait))
			iChange += pkTrait->GetForeignTradeRouteGoldChange();
	}
	return iChange;
}

int CvPlayerTraits::GetInternalTradeRouteBuildingYield(const CvCity& kCity, YieldTypes eYield) const
{
	int iYield = 0;
	for (size_t i = 0; i < m_vPotentiallyActiveLeaderTraits.size(); ++i)
	{
		const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[i];
		const CvTraitEntry* pkTrait = GC.getTraitInfo(eTrait);
		if (pkTrait && HasTrait(eTrait))
			iYield += pkTrait->GetInternalTradeRouteBuildingYield(kCity, eYield);
	}
	return iYield;
}
#endif

bool CvPlayerTraits::HasTrait(TraitTypes eTrait) const
{
	CvAssert(m_pPlayer);

	if(m_pPlayer != NULL)
	{
		CvAssertMsg((m_pPlayer->getLeaderType() >= 0), "getLeaderType() is less than zero");
		CvAssertMsg((eTrait >= 0), "eTrait is less than zero");
#ifdef SKIRM_RANDOM_UA
		const bool bHasTrait = (eTrait < (int)m_vLeaderHasTrait.size() && m_vLeaderHasTrait[eTrait]);
#else
		const bool bHasTrait = m_pPlayer->getLeaderInfo().hasTrait(eTrait);
#endif
		const CvTraitEntry* pTraitEntry = m_pTraits->GetEntry(eTrait);
		if(bHasTrait && pTraitEntry)
		{
			if(pTraitEntry->IsObsoleteByTech(m_pPlayer->getTeam()))
			{
				return false;
			}
#ifdef SKIRM_RANDOM_UA
			// Granted random UA applies in full at game start (no PrereqTech gate).
			if(eTrait == m_eRandomGrantedTrait)
			{
				return true;
			}
#endif
			return pTraitEntry->IsEnabledByTech(m_pPlayer->getTeam());
		}
		return false;
	}
	else
	{
		return false;
	}
}

#ifdef SKIRM_NEBRASKA
bool CvPlayerTraits::IsNebraskaFarms() const
{
	if(m_bNebraskaFarms)
	{
		return true;
	}

	if(m_pTraits == NULL)
	{
		return false;
	}

	for(std::vector<TraitTypes>::const_iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
	{
		const TraitTypes eTrait = (TraitTypes)*it;
		if(!HasTrait(eTrait))
		{
			continue;
		}

		const CvTraitEntry* pTrait = m_pTraits->GetEntry(eTrait);
		if(pTrait != NULL && pTrait->IsNebraskaFarms())
		{
			return true;
		}
	}

	return false;
}
#endif

#ifdef SKIRM_RANDOM_UA
TraitTypes CvPlayerTraits::GetRandomGrantedTrait() const
{
	return m_eRandomGrantedTrait;
}

UnitClassTypes CvPlayerTraits::GetRandomGrantedUUClass() const
{
	return m_eRandomGrantedUUClass;
}

UnitTypes CvPlayerTraits::GetRandomGrantedUUType() const
{
	return m_eRandomGrantedUUType;
}

BuildingClassTypes CvPlayerTraits::GetRandomGrantedUBClass() const
{
	return m_eRandomGrantedUBClass;
}

BuildingTypes CvPlayerTraits::GetRandomGrantedUBType() const
{
	return m_eRandomGrantedUBType;
}

CvCivilizationInfo* CvPlayerTraits::GetRandomUACivilizationInfo() const
{
	return m_pkRandomUACivilizationInfo;
}

void CvPlayerTraits::DeleteRandomUACivilizationInfo()
{
	if(m_pkRandomUACivilizationInfo != NULL)
	{
		delete m_pkRandomUACivilizationInfo;
		m_pkRandomUACivilizationInfo = NULL;
	}
}

// Builds (once) this player's own copy of its civ table and writes the random UU/UB into it.
// Before this existed the picks went into the shared GC civ table, so two players of the
// same RandomUA civ (e.g. two Las Vegas) got each other's units through every code path
// that reads getCivilizationInfo() directly (upgrades, free units, ruins, great people ...).
void CvPlayerTraits::RefreshRandomUACivilizationInfo()
{
	if(m_pPlayer == NULL)
	{
		return;
	}

	if(m_eRandomGrantedUUType == NO_UNIT && m_eRandomGrantedUBType == NO_BUILDING && m_pkRandomUACivilizationInfo == NULL)
	{
		return;
	}

	if(m_pkRandomUACivilizationInfo == NULL)
	{
		m_pkRandomUACivilizationInfo = SkirmLoadPrivateCivilizationInfo(m_pPlayer->getCivilizationType());
		if(m_pkRandomUACivilizationInfo == NULL)
		{
			CvAssertMsg(false, "SKIRM_RANDOM_UA: could not load private civilization info");
			return;
		}
	}

	CvCivilizationInfo& kCiv = *m_pkRandomUACivilizationInfo;
	SkirmClearNonNativeRandomUAOverrides(kCiv);

	if(m_eRandomGrantedUUClass != NO_UNITCLASS && m_eRandomGrantedUUType != NO_UNIT)
	{
		kCiv.setCivilizationUnitOverride(m_eRandomGrantedUUClass, m_eRandomGrantedUUType, true);
	}

	if(m_eRandomGrantedUBClass != NO_BUILDINGCLASS && m_eRandomGrantedUBType != NO_BUILDING)
	{
		kCiv.setCivilizationBuildingOverride(m_eRandomGrantedUBClass, m_eRandomGrantedUBType, true);
	}
}

/// Has this player a civ table to read? An empty slot (NO_CIVILIZATION) has none, and
/// CvPlayer::getCivilizationInfo() then dereferences NULL. Lua reaches empty slots through
/// pairs(Players): Snowve 9.3.5 crashed every client at turn 0 that way (from Snowve 34444af1).
bool CvPlayerTraits::HasCivilizationInfo() const
{
	return GetRandomUACivilizationInfo() != NULL || GC.getCivilizationInfo(m_pPlayer->getCivilizationType()) != NULL;
}

BuildingTypes CvPlayerTraits::GetEffectiveCivilizationBuilding(BuildingClassTypes eClass) const
{
	if(m_pPlayer == NULL || eClass == NO_BUILDINGCLASS || !HasCivilizationInfo())
	{
		return NO_BUILDING;
	}

	const CvCivilizationInfo& kCiv = m_pPlayer->getCivilizationInfo();

	if(m_eRandomGrantedTrait != NO_TRAIT)
	{
		if(eClass == m_eRandomGrantedUBClass && m_eRandomGrantedUBType != NO_BUILDING)
		{
			return m_eRandomGrantedUBType;
		}

		if(kCiv.isCivilizationBuildingOverridden(eClass) && !kCiv.isCivilizationBuildingExcludedFromRandomUA(eClass))
		{
			CvBuildingClassInfo* pkBuildingClass = GC.getBuildingClassInfo(eClass);
			if(pkBuildingClass)
			{
				return (BuildingTypes)pkBuildingClass->getDefaultBuildingIndex();
			}
		}
	}

	return (BuildingTypes)kCiv.getCivilizationBuildings(eClass);
}

UnitTypes CvPlayerTraits::GetEffectiveCivilizationUnit(UnitClassTypes eClass) const
{
	if(m_pPlayer == NULL || eClass == NO_UNITCLASS || !HasCivilizationInfo())
	{
		return NO_UNIT;
	}

	const CvCivilizationInfo& kCiv = m_pPlayer->getCivilizationInfo();

	if(m_eRandomGrantedTrait != NO_TRAIT)
	{
		if(eClass == m_eRandomGrantedUUClass && m_eRandomGrantedUUType != NO_UNIT)
		{
			return m_eRandomGrantedUUType;
		}

		if(kCiv.isCivilizationUnitOverridden(eClass) && !kCiv.isCivilizationUnitExcludedFromRandomUA(eClass))
		{
			CvUnitClassInfo* pkUnitClass = GC.getUnitClassInfo(eClass);
			if(pkUnitClass)
			{
				return (UnitTypes)pkUnitClass->getDefaultUnitIndex();
			}
		}
	}

	return (UnitTypes)kCiv.getCivilizationUnits(eClass);
}

bool CvPlayerTraits::IsTraitUsedByMajorLeader(TraitTypes eTrait)
{
	if(eTrait < 0)
	{
		return false;
	}

	for(int iLeader = 0; iLeader < GC.getNumLeaderHeadInfos(); iLeader++)
	{
		if(iLeader == GC.getBARBARIAN_LEADER() || iLeader == GC.getMINOR_CIVILIZATION())
		{
			continue;
		}

		CvLeaderHeadInfo* pLeaderInfo = GC.getLeaderHeadInfo((LeaderHeadTypes)iLeader);
		if(pLeaderInfo != NULL && pLeaderInfo->hasTrait(eTrait))
		{
			return true;
		}
	}

	return false;
}

void CvPlayerTraits::ApplyRandomUATrait()
{
	if(m_pPlayer == NULL || !m_pPlayer->isMajorCiv() || !m_pPlayer->isAlive() || m_pTraits == NULL)
	{
		return;
	}

	bool bHasRandomUAMarker = false;
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		const TraitTypes eTrait = (TraitTypes)iI;
		if(m_pPlayer->getLeaderInfo().hasTrait(eTrait))
		{
			const CvTraitEntry* pTrait = m_pTraits->GetEntry(eTrait);
			if(pTrait && pTrait->IsRandomUA())
			{
				bHasRandomUAMarker = true;
				break;
			}
		}
	}

	if(!bHasRandomUAMarker)
	{
		return;
	}

	if(GC.getCivilizationInfo(m_pPlayer->getCivilizationType()) == NULL)
	{
		return;
	}

	// Game start: roll everything fresh and rebuild the private civ table.
	if(!m_bRandomUAStartStateProcessed && m_pPlayer->getNumCities() == 0)
	{
		DeleteRandomUACivilizationInfo();

		m_eRandomGrantedTrait = NO_TRAIT;
		m_eRandomGrantedUUClass = NO_UNITCLASS;
		m_eRandomGrantedUUType = NO_UNIT;
		m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
		m_eRandomGrantedUBType = NO_BUILDING;
	}

	if(!m_bRandomUAStartStateProcessed && m_pPlayer->getNumCities() == 0)
	{
		m_bRandomUAStartStateProcessed = true;
	}

	if(m_eRandomGrantedTrait == NO_TRAIT)
	{
		std::vector<TraitTypes> vCandidates;
		for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
		{
			const TraitTypes eTrait = (TraitTypes)iI;
			const CvTraitEntry* pTrait = m_pTraits->GetEntry(eTrait);
			if(pTrait == NULL || pTrait->IsRandomUA() || pTrait->IsExcludeFromRandomUA())
			{
				continue;
			}

			if(m_pPlayer->getLeaderInfo().hasTrait(eTrait))
			{
				continue;
			}

			if(!IsTraitUsedByMajorLeader(eTrait))
			{
				continue;
			}

			vCandidates.push_back(eTrait);
		}

		if(!vCandidates.empty())
		{
			const int iIndex = GC.getGame().getJonRandNum(vCandidates.size(), "SKIRM_RANDOM_UA trait pick");
			m_eRandomGrantedTrait = vCandidates[iIndex];
		}
	}

	if(m_eRandomGrantedUUType == NO_UNIT || m_eRandomGrantedUUClass == NO_UNITCLASS)
	{
		std::vector<std::pair<UnitClassTypes, UnitTypes> > vUnitCandidates;
		for(int iCiv = 0; iCiv < GC.getNumCivilizationInfos(); iCiv++)
		{
			const CvCivilizationInfo* pkLoopCiv = GC.getCivilizationInfo((CivilizationTypes)iCiv);
			if(pkLoopCiv == NULL)
			{
				continue;
			}

			for(int iClass = 0; iClass < GC.getNumUnitClassInfos(); iClass++)
			{
				if(!pkLoopCiv->isCivilizationUnitOverridden(iClass))
				{
					continue;
				}
				if(pkLoopCiv->isCivilizationUnitExcludedFromRandomUA(iClass))
				{
					continue;
				}

				const UnitTypes eUniqueUnit = (UnitTypes)pkLoopCiv->getCivilizationUnits(iClass);
				if(eUniqueUnit == NO_UNIT)
				{
					continue;
				}

				vUnitCandidates.push_back(std::make_pair((UnitClassTypes)iClass, eUniqueUnit));
			}
		}

		if(!vUnitCandidates.empty())
		{
			const int iUUIndex = GC.getGame().getJonRandNum(vUnitCandidates.size(), "SKIRM_RANDOM_UA uu pick");
			m_eRandomGrantedUUClass = vUnitCandidates[iUUIndex].first;
			m_eRandomGrantedUUType = vUnitCandidates[iUUIndex].second;
		}
	}

	if(m_eRandomGrantedUBType == NO_BUILDING || m_eRandomGrantedUBClass == NO_BUILDINGCLASS)
	{
		std::vector<std::pair<BuildingClassTypes, BuildingTypes> > vBuildingCandidates;
		for(int iCiv = 0; iCiv < GC.getNumCivilizationInfos(); iCiv++)
		{
			const CvCivilizationInfo* pkLoopCiv = GC.getCivilizationInfo((CivilizationTypes)iCiv);
			if(pkLoopCiv == NULL)
			{
				continue;
			}

			for(int iClass = 0; iClass < GC.getNumBuildingClassInfos(); iClass++)
			{
				if(!pkLoopCiv->isCivilizationBuildingOverridden(iClass))
				{
					continue;
				}
				if(pkLoopCiv->isCivilizationBuildingExcludedFromRandomUA(iClass))
				{
					continue;
				}

				const BuildingTypes eUniqueBuilding = (BuildingTypes)pkLoopCiv->getCivilizationBuildings(iClass);
				if(eUniqueBuilding == NO_BUILDING)
				{
					continue;
				}

				vBuildingCandidates.push_back(std::make_pair((BuildingClassTypes)iClass, eUniqueBuilding));
			}
		}

		if(!vBuildingCandidates.empty())
		{
			const int iUBIndex = GC.getGame().getJonRandNum(vBuildingCandidates.size(), "SKIRM_RANDOM_UA ub pick");
			m_eRandomGrantedUBClass = vBuildingCandidates[iUBIndex].first;
			m_eRandomGrantedUBType = vBuildingCandidates[iUBIndex].second;
		}
	}

	RefreshRandomUACivilizationInfo();

	if(m_pPlayer != NULL && m_pPlayer->GetPlayerTechs() != NULL)
	{
		m_pPlayer->GetPlayerTechs()->RefreshCivTechUniqueCaches();
	}

	if(m_eRandomGrantedTrait != NO_TRAIT && m_eRandomGrantedTrait < (int)m_vLeaderHasTrait.size())
	{
		m_vLeaderHasTrait[m_eRandomGrantedTrait] = true;

		bool bAlreadyInList = false;
		for(std::vector<TraitTypes>::const_iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
		{
			if(*it == m_eRandomGrantedTrait)
			{
				bAlreadyInList = true;
				break;
			}
		}

		if(!bAlreadyInList)
		{
			m_vPotentiallyActiveLeaderTraits.push_back(m_eRandomGrantedTrait);
		}
	}
}
#endif

#ifdef SKIRM_MOROCCO
int CvPlayerTraits::GetInternalTradeGoldYieldChange() const
{
	if (!m_pTraits)
	{
		return 0;
	}

	int iModifier = 0;
	for (int iTrait = 0; iTrait < m_pTraits->GetNumTraits(); iTrait++)
	{
		const TraitTypes eTrait = static_cast<TraitTypes>(iTrait);
		if (HasTrait(eTrait))
		{
			const CvTraitEntry* pTraitEntry = m_pTraits->GetEntry(eTrait);
			if (pTraitEntry)
			{
				iModifier += pTraitEntry->GetInternalTradeGoldYieldChange();
			}
		}
	}

	return iModifier;
}

int CvPlayerTraits::GetInternalTradeCultureYieldChange() const
{
	if (!m_pTraits)
	{
		return 0;
	}

	int iModifier = 0;
	for (int iTrait = 0; iTrait < m_pTraits->GetNumTraits(); iTrait++)
	{
		const TraitTypes eTrait = static_cast<TraitTypes>(iTrait);
		if (HasTrait(eTrait))
		{
			const CvTraitEntry* pTraitEntry = m_pTraits->GetEntry(eTrait);
			if (pTraitEntry)
			{
				iModifier += pTraitEntry->GetInternalTradeCultureYieldChange();
			}
		}
	}

	return iModifier;
}
#endif

/// Will settling a city in this new area unlock a unique luxury?
bool CvPlayerTraits::WillGetUniqueLuxury(CvArea *pArea) const
{
	// Still have more of these cities to award?
	if (m_iUniqueLuxuryCities > m_iUniqueLuxuryCitiesPlaced)
	{
		// NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area BEGIN
		if (m_pPlayer->GetNumCitiesFounded() == 0)
		{
			return false;
		}
		// NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area END

		int iArea = pArea->GetID();

		// If we have to be in a new area, check to see if this area is okay
		if (m_bUniqueLuxuryRequiresNewArea)
		{
			/* NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area
			// Can't be the capital itself
			if (m_pPlayer->GetNumCitiesFounded() == 0)
			{
				return false;
			}
			*/

			CvPlot *pOriginalCapitalPlot = GC.getMap().plot(m_pPlayer->GetOriginalCapitalX(), m_pPlayer->GetOriginalCapitalY());
			if (pOriginalCapitalPlot)
			{
				if (pOriginalCapitalPlot->getArea() == iArea)
				{
					return false;
				}
			}

			// Already in the list?
			if (std::find (m_aUniqueLuxuryAreas.begin(), m_aUniqueLuxuryAreas.end(), iArea) != m_aUniqueLuxuryAreas.end())
			{
				return false;
			}
		}

		int iNumUniqueResourcesGiven = m_aUniqueLuxuryAreas.size();

		// Loop through all resources and see if we can find one more
		int iNumUniquesFound = 0;
		for(int iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
		{
			ResourceTypes eResource = (ResourceTypes) iResourceLoop;
			CvResourceInfo* pkResource = GC.getResourceInfo(eResource);
			if (pkResource != NULL && pkResource->GetRequiredCivilization() == m_pPlayer->getCivilizationType())
			{
				iNumUniquesFound++;
				if (iNumUniquesFound > iNumUniqueResourcesGiven)
				{
					return true;
				}
			}
		}
	}

	return false;
}

/// Bonus movement for this combat class
int CvPlayerTraits::GetMovesChangeUnitCombat(const int unitCombatID) const
{
	CvAssertMsg(unitCombatID < GC.getNumUnitCombatClassInfos(),  "Invalid unitCombatID parameter in call to CvPlayerTraits::GetMovesChangeUnitCombat()");

	if(unitCombatID == NO_UNITCLASS)
	{
		return 0;
	}

	return m_paiMovesChangeUnitCombat[unitCombatID];
}

/// Maintenance modifier for this combat class
int CvPlayerTraits::GetMaintenanceModifierUnitCombat(const int unitCombatID) const
{
	CvAssertMsg(unitCombatID < GC.getNumUnitCombatClassInfos(),  "Invalid unitCombatID parameter in call to CvPlayerTraits::GetMaintenanceModifierUnitCombat()");

	if(unitCombatID == NO_UNITCLASS)
	{
		return 0;
	}

	return m_paiMaintenanceModifierUnitCombat[unitCombatID];
}

/// Extra yield from this improvement
int CvPlayerTraits::GetImprovementYieldChange(ImprovementTypes eImprovement, YieldTypes eYield) const
{
	CvAssertMsg(eImprovement < GC.getNumImprovementInfos(),  "Invalid eImprovement parameter in call to CvPlayerTraits::GetImprovementYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES,  "Invalid eYield parameter in call to CvPlayerTraits::GetImprovementYieldChange()");

	if(eImprovement == NO_IMPROVEMENT)
	{
		return 0;
	}

	return m_ppaaiImprovementYieldChange[(int)eImprovement][(int)eYield];
}

/// Skirm TraitNoFreshWater
int CvPlayerTraits::GetImprovementYieldChangeNoFreshWater(ImprovementTypes eImprovement, YieldTypes eYield) const
{
	CvAssertMsg(eImprovement < GC.getNumImprovementInfos(), "Invalid eImprovement parameter in call to CvPlayerTraits::GetImprovementYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetImprovementYieldChange()");

	if (eImprovement == NO_IMPROVEMENT)
	{
		return 0;
	}

	return m_ppaaiImprovementYieldChangeNoFreshWater[(int)eImprovement][(int)eYield];
}

/// Extra yield from this specialist
int CvPlayerTraits::GetSpecialistYieldChange(SpecialistTypes eSpecialist, YieldTypes eYield) const
{
	CvAssertMsg(eSpecialist < GC.getNumSpecialistInfos(),  "Invalid eSpecialist parameter in call to CvPlayerTraits::GetSpecialistYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES,  "Invalid eYield parameter in call to CvPlayerTraits::GetSpecialistYieldChange()");

	if(eSpecialist == NO_SPECIALIST)
	{
		return 0;
	}

	return m_ppaaiSpecialistYieldChange[(int)eSpecialist][(int)eYield];
}

#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
/// Extra yield from a building class
int CvPlayerTraits::GetBuildingClassYieldChange(BuildingClassTypes eBuildingClass, YieldTypes eYield) const
{
	CvAssertMsg(eBuildingClass < GC.getNumBuildingClassInfos(), "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetBuildingClassYieldChange()");

	if(eBuildingClass == NO_BUILDINGCLASS)
	{
		return 0;
	}

	return m_ppaaiBuildingClassYieldChange[(int)eBuildingClass][(int)eYield];
}
#endif

#ifdef SKIRM_TRAIT_ENHANCED_IMPROVEMENT_YIELD_CHANGES
/// Extra improvement yield after the trait's enhanced-improvement tech is researched
int CvPlayerTraits::GetEnhancedImprovementYieldChange(ImprovementTypes eImprovement, YieldTypes eYield) const
{
	CvAssertMsg(eImprovement < GC.getNumImprovementInfos(), "Invalid eImprovement parameter in call to CvPlayerTraits::GetEnhancedImprovementYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetEnhancedImprovementYieldChange()");

	if(eImprovement == NO_IMPROVEMENT || eYield == NO_YIELD || m_pPlayer == NULL)
	{
		return 0;
	}

	CvTeam& kTeam = GET_TEAM(m_pPlayer->getTeam());

	int iTotal = 0;
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		const TraitTypes eTrait = m_vPotentiallyActiveLeaderTraits[iI];
		if(!HasTrait(eTrait))
		{
			continue;
		}

		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(eTrait);
		if(pkTraitInfo == NULL)
		{
			continue;
		}

		const TechTypes eTech = pkTraitInfo->GetEnhancedImprovementYieldTech();
		if(eTech == NO_TECH || !kTeam.GetTeamTechs()->HasTech(eTech))
		{
			continue;
		}

		iTotal += pkTraitInfo->GetEnhancedImprovementYieldChange(eImprovement, eYield);
	}

	return iTotal;
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
/// Extra happiness from a building class
int CvPlayerTraits::GetBuildingClassHappiness(BuildingClassTypes eBuildingClass) const
{
	CvAssertMsg(eBuildingClass < GC.getNumBuildingClassInfos(), "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassHappiness()");
	CvAssertMsg(eBuildingClass > -1, "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassHappiness()");

	if(eBuildingClass == NO_BUILDINGCLASS)
	{
		return 0;
	}

	return m_paiBuildingClassHappiness[(int)eBuildingClass];
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
/// Production modifier for a building class from traits
int CvPlayerTraits::GetBuildingClassProductionModifier(BuildingClassTypes eBuildingClass) const
{
	CvAssertMsg(eBuildingClass < GC.getNumBuildingClassInfos(), "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassProductionModifier()");
	CvAssertMsg(eBuildingClass > -1, "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassProductionModifier()");

	if(eBuildingClass == NO_BUILDINGCLASS)
	{
		return 0;
	}

	return m_paiBuildingClassProductionModifiers[(int)eBuildingClass];
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
/// Can this building class be purchased with faith via traits?
bool CvPlayerTraits::IsBuildingClassFaithPurchaseEnabled(BuildingClassTypes eBuildingClass) const
{
	CvAssertMsg(eBuildingClass < GC.getNumBuildingClassInfos(), "Invalid eBuildingClass parameter in call to CvPlayerTraits::IsBuildingClassFaithPurchaseEnabled()");
	CvAssertMsg(eBuildingClass > -1, "Invalid eBuildingClass parameter in call to CvPlayerTraits::IsBuildingClassFaithPurchaseEnabled()");

	if(eBuildingClass == NO_BUILDINGCLASS)
	{
		return false;
	}

	return m_pbBuildingClassFaithPurchaseEnabled[(int)eBuildingClass];
}
#endif

#ifdef SKIRM_TRAIT_MOORS
int CvPlayerTraits::GetMoorsBuildingProductionModifier() const
{
	if(!m_bMoors || m_pPlayer == NULL)
	{
		return 0;
	}

	const EraTypes eEra = m_pPlayer->GetCurrentEra();
	if(eEra == (EraTypes)GC.getInfoTypeForString("ERA_MEDIEVAL", true))
	{
		return 30;
	}
	if(eEra == (EraTypes)GC.getInfoTypeForString("ERA_RENAISSANCE", true))
	{
		return 15;
	}

	return 0;
}
#endif

#ifdef SKIRM_GERMANY
/// Completion yield burst percent for a building class and yield from traits
int CvPlayerTraits::GetBuildingClassCompletionYieldBurstPercent(BuildingClassTypes eBuildingClass, YieldTypes eYield) const
{
	CvAssertMsg(eBuildingClass < GC.getNumBuildingClassInfos(), "Invalid eBuildingClass parameter in call to CvPlayerTraits::GetBuildingClassCompletionYieldBurstPercent()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetBuildingClassCompletionYieldBurstPercent()");

	if(eBuildingClass == NO_BUILDINGCLASS || eYield == NO_YIELD)
	{
		return 0;
	}

	return m_ppaaiBuildingClassCompletionYieldBurstPercent[(int)eBuildingClass][(int)eYield];
}

#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
namespace
{
bool IsBuildingUnlockedByTech(const CvBuildingEntry& kBuilding, TechTypes eTech)
{
	if((TechTypes)kBuilding.GetPrereqAndTech() == eTech)
	{
		return true;
	}

	for(int iTech = 0; iTech < GC.getNumTechInfos(); iTech++)
	{
		if((TechTypes)kBuilding.GetPrereqAndTechs(iTech) == eTech)
		{
			return true;
		}
	}

	return false;
}
}

/// Free national-wonder prereq building classes in the capital when the NW's tech is researched (Korea UA).
void CvPlayerTraits::DoFreeNationalWonderPrereqBuildingsOnTech(TechTypes eTech)
{
	if(eTech == NO_TECH || !IsFreeNationalWonderPrereqBuildingsOnTech() || m_pPlayer == NULL || !m_pPlayer->isAlive())
	{
		return;
	}

	CvCity* pCapital = m_pPlayer->getCapitalCity();
	if(pCapital == NULL)
	{
		return;
	}

	const CvCivilizationInfo& kCiv = m_pPlayer->getCivilizationInfo();

	for(int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
	{
		const BuildingTypes eNWBuilding = (BuildingTypes)iBuilding;
		CvBuildingEntry* pkNWBuilding = GC.getBuildingInfo(eNWBuilding);
		if(pkNWBuilding == NULL || !IsBuildingUnlockedByTech(*pkNWBuilding, eTech))
		{
			continue;
		}

		const CvBuildingClassInfo& kNWBuildingClass = pkNWBuilding->GetBuildingClassInfo();
		if(!isNationalWonderClass(kNWBuildingClass))
		{
			continue;
		}

		for(int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
		{
			if(!pkNWBuilding->IsNationalWonderPrereqGrantOnTech(iBuildingClass))
			{
				continue;
			}

			if(pkNWBuilding->GetPrereqNumOfBuildingClass(iBuildingClass) == 0)
			{
				continue;
			}

			const BuildingTypes ePrereqBuilding = (BuildingTypes)kCiv.getCivilizationBuildings((BuildingClassTypes)iBuildingClass);
			if(ePrereqBuilding == NO_BUILDING || !pCapital->isValidBuildingLocation(ePrereqBuilding))
			{
				continue;
			}

			pCapital->GetCityBuildings()->SetNumRealBuilding(ePrereqBuilding, 1);
		}
	}
}
#endif

#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
static void SkirmSendGameplayAlertMessage(PlayerTypes ePlayer, const char* szMessage)
{
	if(ePlayer != GC.getGame().getActivePlayer() || szMessage == NULL || szMessage[0] == '\0')
	{
		return;
	}

	CvPlayer* pPlayer = &GET_PLAYER(ePlayer);
	if(pPlayer != NULL)
	{
		pPlayer->SetSkirmPendingGameplayAlert(szMessage);
	}
}

void CvPlayerTraits::DoCityFoundBuildingProductionBurst(CvCity* pCity)
{
	if(pCity == NULL || m_pPlayer == NULL)
	{
		return;
	}

	const int iProduction = GetCityFoundBuildingProductionBurst();
	if(iProduction <= 0)
	{
		return;
	}

	FStaticVector<BuildingTypes, 64, true, c_eCiv5GameplayDLL, 0> vCandidates;
	for(int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
	{
		const BuildingTypes eBuilding = (BuildingTypes)iBuilding;
		CvBuildingEntry* pkBuildingInfo = GC.getBuildingInfo(eBuilding);
		if(pkBuildingInfo == NULL)
		{
			continue;
		}

		const CvBuildingClassInfo& kBuildingClassInfo = pkBuildingInfo->GetBuildingClassInfo();
		if(isWorldWonderClass(kBuildingClassInfo) || isTeamWonderClass(kBuildingClassInfo) || isNationalWonderClass(kBuildingClassInfo))
		{
			continue;
		}

		if(pCity->getFirstBuildingOrder(eBuilding) != -1 || pCity->canConstruct(eBuilding, true, false, false))
		{
			vCandidates.push_back(eBuilding);
		}
	}

	if(vCandidates.size() == 0)
	{
		return;
	}

	const int iIndex = GC.getGame().getJonRandNum(vCandidates.size(), "CityFoundBuildingProductionBurst");
	const BuildingTypes eBuilding = vCandidates[iIndex];

	pCity->GetCityBuildings()->ChangeBuildingProduction(eBuilding, iProduction);
	pCity->GetCityBuildings()->SetCityFoundBuildingProductionBurst(eBuilding, true);

	CvBuildingEntry* pkBuildingInfo = GC.getBuildingInfo(eBuilding);
	if(pkBuildingInfo != NULL)
	{
		CvString strMessage = GetLocalizedText("TXT_KEY_SKIRM_CITY_FOUND_BUILDING_PRODUCTION_BURST",
			iProduction,
			pkBuildingInfo->GetTextKey(),
			pCity->getNameKey());
		SkirmSendGameplayAlertMessage(m_pPlayer->GetID(), strMessage.c_str());
	}

	if((m_pPlayer->getTeam() == GC.getGame().getActiveTeam()) || GC.getGame().isDebugMode())
	{
		auto_ptr<ICvCity1> pDllCity = GC.WrapCityPointer(pCity);
		DLLUI->SetSpecificCityInfoDirty(pDllCity.get(), CITY_UPDATE_TYPE_PRODUCTION);
	}
}
#endif

/// Grant instant yield bursts in the completing city when a building class is finished
void CvPlayerTraits::DoBuildingClassCompletionYieldBursts(CvCity* pCity, BuildingClassTypes eBuildingClass, int iProductionCost)
{
	if(pCity == NULL || m_pPlayer == NULL || eBuildingClass == NO_BUILDINGCLASS || iProductionCost <= 0)
	{
		return;
	}

	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		const YieldTypes eYield = (YieldTypes)iYield;
		const int iPercent = GetBuildingClassCompletionYieldBurstPercent(eBuildingClass, eYield);
		if(iPercent <= 0)
		{
			continue;
		}

		const int iAmount = (iProductionCost * iPercent) / 100;
		if(iAmount <= 0)
		{
			continue;
		}

		switch(eYield)
		{
		case YIELD_FOOD:
			pCity->changeFood(iAmount);
			break;
		case YIELD_PRODUCTION:
			pCity->changeProduction(iAmount);
			break;
		case YIELD_GOLD:
			if(m_pPlayer->GetTreasury() != NULL)
			{
				m_pPlayer->GetTreasury()->ChangeGold(iAmount);
			}
			break;
		case YIELD_CULTURE:
			pCity->ChangeJONSCultureStored(iAmount);
			break;
		case YIELD_FAITH:
			m_pPlayer->ChangeFaith(iAmount);
			break;
		case YIELD_SCIENCE:
		{
			CvPlayerTechs* pPlayerTechs = m_pPlayer->GetPlayerTechs();
			if(pPlayerTechs != NULL)
			{
				const TechTypes eCurrentTech = pPlayerTechs->GetCurrentResearch();
				if(eCurrentTech == NO_TECH)
				{
					m_pPlayer->changeOverflowResearch(iAmount);
				}
				else
				{
					GET_TEAM(m_pPlayer->getTeam()).GetTeamTechs()->ChangeResearchProgress(eCurrentTech, iAmount, m_pPlayer->GetID());
				}
			}
			break;
		}
		default:
			break;
		}
	}
}
#endif

/// Extra yield from a feature without improvement
int CvPlayerTraits::GetUnimprovedFeatureYieldChange(FeatureTypes eFeature, YieldTypes eYield) const
{
	CvAssertMsg(eFeature < GC.getNumFeatureInfos(),  "Invalid eImprovement parameter in call to CvPlayerTraits::GetUnimprovedFeatureYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES,  "Invalid eYield parameter in call to CvPlayerTraits::GetUnimprovedFeatureYieldChange()");

	if(eFeature == NO_FEATURE)
	{
		return 0;
	}

	return m_ppaaiUnimprovedFeatureYieldChange[(int)eFeature][(int)eYield];
}

/// Do all new units get a specific promotion?
bool CvPlayerTraits::HasFreePromotionUnitCombat(const int promotionID, const int unitCombatID) const
{
	CvAssertMsg((promotionID >= 0), "promotionID is less than zero");
#ifdef AUI_WARNING_FIXES
	for (uint iI = 0; iI < GC.getNumTraitInfos(); iI++)
#else
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
#endif
	{
		const TraitTypes eTrait = static_cast<TraitTypes>(iI);
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(eTrait);
		if(pkTraitInfo)
		{
			if(HasTrait(eTrait))
			{
				if(pkTraitInfo->IsFreePromotionUnitCombat(promotionID, unitCombatID))
				{
					return true;
				}
			}
		}
	}

	return false;
}

/// Does each city get a free building?
BuildingTypes CvPlayerTraits::GetFreeBuilding() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if(pkTraitInfo->GetFreeBuilding()!=NO_BUILDING)
			{
				return pkTraitInfo->GetFreeBuilding();
			}
		}
	}


	return NO_BUILDING;
}

#ifdef SKIRM_TRAIT_CAPITAL_BUILDING
BuildingTypes CvPlayerTraits::GetFreeBuildingCapital() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if(pkTraitInfo->GetFreeBuildingCapital() != NO_BUILDING)
			{
				return pkTraitInfo->GetFreeBuildingCapital();
			}
		}
	}

	return NO_BUILDING;
}
#endif

/// Does each conquered city get a free building?
BuildingTypes CvPlayerTraits::GetFreeCapitalBuilding() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if(pkTraitInfo->GetFreeCapitalBuilding()!=NO_BUILDING)
			{
				return pkTraitInfo->GetFreeCapitalBuilding();
			}
		}
	}

	return NO_BUILDING;
}

#if defined(LEKMOD_CITY_YIELDS_TRAITS)
// Optional Unit Defined by Trait to settle cities with extra yields
UnitTypes CvPlayerTraits::GetYieldSettleUnit() const
{
	for (size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if (pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if (pkTraitInfo->GetYieldSettleUnit() != NO_UNIT)
			{
				return pkTraitInfo->GetYieldSettleUnit();
			}
		}
	}

	return NO_UNIT;
}
int CvPlayerTraits::GetCapitalYieldChange(YieldTypes eYieldType)
{
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetCapitalYieldChange()");
	if (eYieldType == NO_YIELD)
	{
		return 0;
	}
	return m_aiCapitalYieldChange[(int)eYieldType];
}
// Yields from Eras - Capital
int CvPlayerTraits::GetCapitalEraYieldChange(EraTypes eEra, YieldTypes eYield)
{
	CvAssertMsg(eEra < GC.getNumEraInfos(), "Invalid eEra parameter in call to CvPlayerTraits::GetCapitalEraYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetCapitalEraYieldChange()");
	if (eEra == NO_ERA)
	{
		return 0;
	}

	return m_ppaaiCapitalEraYieldChange[(int)eEra][(int)eYield];
}
// Yield From Tech - Capital
int CvPlayerTraits::GetCapitalTechYieldChange(TechTypes eTech, YieldTypes eYield)
{
	CvAssertMsg(eTech < GC.getNumTechInfos(), "Invalid eTech parameter in call to CvPlayerTraits::GetCapitalTechYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetCapitalTechYieldChange()");
	if (eTech == NO_TECH)
	{
		return 0;
	}
	return m_ppaaiCapitalTechYieldChange[(int)eTech][(int)eYield];
}
int CvPlayerTraits::GetCityYieldChange(YieldTypes eYieldType)
{
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetCityYieldChange()");
	if (eYieldType == NO_YIELD)
	{
		return 0;
	}
	return m_aiCityYieldChange[(int)eYieldType];
}
// Yield From Tech - All Cities
int CvPlayerTraits::GetCityTechYieldChange(TechTypes eTech, YieldTypes eYield)
{
	CvAssertMsg(eTech < GC.getNumTechInfos(), "Invalid eTech parameter in call to CvPlayerTraits::GetCityTechYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetCityTechYieldChange()");
	if (eTech == NO_TECH)
	{
		return 0;
	}
	return m_ppaaiCityTechYieldChange[(int)eTech][(int)eYield];
}
// Yields from Eras - All Cities
int CvPlayerTraits::GetCityEraYieldChange(EraTypes eEra, YieldTypes eYield)
{
	CvAssertMsg(eEra < GC.getNumEraInfos(), "Invalid eEra parameter in call to CvPlayerTraits::GetCityEraYieldChange()");
	CvAssertMsg(eYield < NUM_YIELD_TYPES, "Invalid eYield parameter in call to CvPlayerTraits::GetCityEraYieldChange()");
	if (eEra == NO_ERA)
	{
		return 0;
	}
	return m_ppaaiCityEraYieldChange[(int)eEra][(int)eYield];
}
#endif

/// Does each conquered city get a free building?
BuildingTypes CvPlayerTraits::GetFreeBuildingOnConquest() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if(pkTraitInfo->GetFreeBuildingOnConquest()!=NO_BUILDING)
			{
				return pkTraitInfo->GetFreeBuildingOnConquest();
			}
		}
	}

	return NO_BUILDING;
}

#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
//	--------------------------------------------------------------------------------
PromotionTypes CvPlayerTraits::GetLowestTeamMilitaryPromotion() const
{
	return m_eLowestTeamMilitaryPromotion;
}

//	--------------------------------------------------------------------------------
bool CvPlayerTraits::IsLowestTeamMilitaryMight() const
{
	if(m_pPlayer == NULL || !m_pPlayer->isAlive() || !m_pPlayer->isMajorCiv())
	{
		return false;
	}

	TeamTypes eTeam = m_pPlayer->getTeam();
	if(eTeam == NO_TEAM)
	{
		return false;
	}

	int iLowestMight = MAX_INT;
#ifdef SKIRM_MILITARY_MIGHT
	const int iMyMight = m_pPlayer->GetMilitaryMightRight();
#else
	const int iMyMight = m_pPlayer->GetMilitaryMight();
#endif

	for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
	{
		const PlayerTypes eLoopPlayer = (PlayerTypes)iI;
		const CvPlayer& kLoopPlayer = GET_PLAYER(eLoopPlayer);
		if(!kLoopPlayer.isAlive() || !kLoopPlayer.isMajorCiv())
		{
			continue;
		}
		if(kLoopPlayer.getTeam() != eTeam)
		{
			continue;
		}

#ifdef SKIRM_MILITARY_MIGHT
		const int iMight = kLoopPlayer.GetMilitaryMightRight();
#else
		const int iMight = kLoopPlayer.GetMilitaryMight();
#endif
		if(iMight < iLowestMight)
		{
			iLowestMight = iMight;
		}
	}

	return (iLowestMight != MAX_INT && iMyMight == iLowestMight);
}

//	--------------------------------------------------------------------------------
bool CvPlayerTraits::IsValidLowestTeamMilitaryPromotionUnit(UnitTypes eUnit) const
{
	const PromotionTypes ePromotion = GetLowestTeamMilitaryPromotion();
	if(ePromotion == NO_PROMOTION)
	{
		return false;
	}

	if(::IsPromotionValidForUnitCombatType(ePromotion, eUnit) ||
		::IsPromotionValidForCivilianUnitType(ePromotion, eUnit))
	{
		return true;
	}

	CvUnitEntry* pkUnitInfo = GC.getUnitInfo(eUnit);
	return (pkUnitInfo != NULL && pkUnitInfo->GetUnitCombatType() != NO_UNITCOMBAT);
}

//	--------------------------------------------------------------------------------
void CvPlayerTraits::SyncLowestTeamMilitaryPromotionOnUnits(PromotionTypes ePromotion, bool bGive)
{
	if(m_pPlayer == NULL || ePromotion == NO_PROMOTION)
	{
		return;
	}

	CvUnit* pLoopUnit;
	int iLoop;
	for(pLoopUnit = m_pPlayer->firstUnit(&iLoop); pLoopUnit != NULL; pLoopUnit = m_pPlayer->nextUnit(&iLoop))
	{
		if(!IsValidLowestTeamMilitaryPromotionUnit(pLoopUnit->getUnitType()))
		{
			continue;
		}

		if(bGive != pLoopUnit->isHasPromotion(ePromotion))
		{
			pLoopUnit->setHasPromotion(ePromotion, bGive);
		}
	}
}

//	--------------------------------------------------------------------------------
void CvPlayerTraits::UpdateLowestTeamMilitaryPromotion()
{
	if(m_pPlayer == NULL || !m_pPlayer->isAlive())
	{
		return;
	}

	const PromotionTypes ePromotion = GetLowestTeamMilitaryPromotion();
	if(ePromotion == NO_PROMOTION)
	{
		return;
	}

	const bool bShouldHave = IsLowestTeamMilitaryMight();
	const bool bHas = m_pPlayer->IsFreePromotion(ePromotion);
	if(bShouldHave == bHas)
	{
		return;
	}

	if(bShouldHave)
	{
		m_pPlayer->ChangeFreePromotionCount(ePromotion, 1);
		SyncLowestTeamMilitaryPromotionOnUnits(ePromotion, true);
	}
	else
	{
		m_pPlayer->ChangeFreePromotionCount(ePromotion, -1);
		SyncLowestTeamMilitaryPromotionOnUnits(ePromotion, false);
	}
}

//	--------------------------------------------------------------------------------
void CvPlayerTraits::UpdateTeamLowestTeamMilitaryPromotions(TeamTypes eTeam)
{
	if(eTeam == NO_TEAM)
	{
		return;
	}

	for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
	{
		const PlayerTypes eLoopPlayer = (PlayerTypes)iI;
		CvPlayer& kLoopPlayer = GET_PLAYER(eLoopPlayer);
		if(!kLoopPlayer.isAlive() || !kLoopPlayer.isMajorCiv() || kLoopPlayer.getTeam() != eTeam)
		{
			continue;
		}

		if(kLoopPlayer.GetPlayerTraits()->GetLowestTeamMilitaryPromotion() != NO_PROMOTION)
		{
			kLoopPlayer.GetPlayerTraits()->UpdateLowestTeamMilitaryPromotion();
		}
	}
}
#endif

#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
//	--------------------------------------------------------------------------------
void CvPlayerTraits::UpdateNonTeamTrebuchetVisibilityForAllTraitPlayers()
{
	for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
	{
		const PlayerTypes eLoopPlayer = (PlayerTypes)iI;
		CvPlayer& kLoopPlayer = GET_PLAYER(eLoopPlayer);
		if(!kLoopPlayer.isAlive() || !kLoopPlayer.isMajorCiv())
		{
			continue;
		}

		CvPlayerTraits* pTraits = kLoopPlayer.GetPlayerTraits();
		if(pTraits != NULL && pTraits->IsRevealNonTeamTrebuchets())
		{
			kLoopPlayer.doUpdateNonTeamTrebuchetVisibility();
		}
	}
}
#endif

// Skirm ResourceYieldChanges
// Get the Yield change from Trait for a Specific Resource type
int CvPlayerTraits::GetResourceYieldChange(ResourceTypes eResource, YieldTypes eYieldType)
{
	CvAssertMsg(eResource < GC.getNumResourceInfos(), "Invalid eResource parameter in call to CvPlayerTraits::GetResourceYieldChange()");
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetResourceYieldChange()");

	if (eResource == NO_RESOURCE)
	{
		return 0;
	}


	return m_ppaaiResourceYieldChange[(int)eResource][(int)eYieldType];
}

#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
int CvPlayerTraits::GetTerrainYieldChange(TerrainTypes eTerrain, YieldTypes eYieldType)
{
	CvAssertMsg(eTerrain < GC.getNumTerrainInfos(), "Invalid eTerrain parameter in call to CvPlayerTraits::GetTerrainYieldChange()");
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetTerrainYieldChange()");

	if (eTerrain == NO_TERRAIN)
	{
		return 0;
	}

	return m_ppaaiTerrainYieldChange[(int)eTerrain][(int)eYieldType];
}
#endif

#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
int CvPlayerTraits::GetFeatureYieldChange(FeatureTypes eFeature, YieldTypes eYieldType)
{
	CvAssertMsg(eFeature < GC.getNumFeatureInfos(), "Invalid eFeature parameter in call to CvPlayerTraits::GetFeatureYieldChange()");
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetFeatureYieldChange()");

	if (eFeature == NO_FEATURE)
	{
		return 0;
	}

	return m_ppaaiFeatureYieldChange[(int)eFeature][(int)eYieldType];
}
#endif
#ifdef LEKMOD_GEORGIA
// Building Cost Override (Gold Faith and Production)
int CvPlayerTraits::GetBuildingCostOverride(BuildingTypes eBuilding, YieldTypes eYieldType)
{
	CvAssertMsg(eBuilding < GC.getNumBuildingInfos(), "Invalid eBuilding parameter in call to CvPlayerTraits::GetBuildingCostOverride()");
	CvAssertMsg(eYieldType < NUM_YIELD_TYPES, "Invalid eYieldType parameter in call to CvPlayerTraits::GetBuildingCostOverride()");

	if (eBuilding == NO_BUILDING)
	{
		return 0;
	}

	return m_ppaaiBuildingCostOverride[(int)eBuilding][(int)eYieldType];
}
#endif

#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
bool CvPlayerTraits::IsBuildingConstructionAllowed(BuildingTypes eBuilding) const
{
	CvAssertMsg(eBuilding < GC.getNumBuildingInfos(), "Invalid eBuilding parameter in call to CvPlayerTraits::IsBuildingConstructionAllowed()");
	CvAssertMsg(eBuilding > -1, "Invalid eBuilding parameter in call to CvPlayerTraits::IsBuildingConstructionAllowed()");

	if (eBuilding == NO_BUILDING)
	{
		return false;
	}

	if ((int)eBuilding >= (int)m_pbBuildingConstructionAllowed.size())
	{
		return false;
	}

	return m_pbBuildingConstructionAllowed[(int)eBuilding];
}
#endif
/// Should unique luxuries appear beneath this tile?
void CvPlayerTraits::AddUniqueLuxuries(CvCity *pCity)
{
	// Still have more of these cities to award?
	if (m_iUniqueLuxuryCities > m_iUniqueLuxuryCitiesPlaced)
	{
		// NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area BEGIN
		if (m_pPlayer->GetNumCitiesFounded() == 1)
		{
			return;
		}
		// NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area END

		// NQMP GJS - Spice Islanders must be coastal BEGIN
		if (!pCity->isCoastal())
		{
			return;
		}
		// NQMP GJS - Spice Islanders must be coastal END

		int iArea = pCity->getArea();

		// If we have to be in a new area, check to see if this area is okay
		if (m_bUniqueLuxuryRequiresNewArea)
		{
			/* NQMP GJS - Spice Islanders changed it so this ability will NEVER trigger in the capital, even if it's not requiring a new area
			// Can't be the capital itself of the area where the capital was founded
			if (m_pPlayer->GetNumCitiesFounded() == 1)
			{
				return;
			}
			*/

			CvPlot *pOriginalCapitalPlot = GC.getMap().plot(m_pPlayer->GetOriginalCapitalX(), m_pPlayer->GetOriginalCapitalY());
			if (pOriginalCapitalPlot)
			{
				if (pOriginalCapitalPlot->getArea() == iArea)
				{
					return;
				}
			}

			// Already in the list?
			if (std::find (m_aUniqueLuxuryAreas.begin(), m_aUniqueLuxuryAreas.end(), iArea) != m_aUniqueLuxuryAreas.end())
			{
				return;
			}
		}

		m_aUniqueLuxuryAreas.push_back(iArea);  		// Store area
		int iNumUniqueResourcesGiven = m_aUniqueLuxuryAreas.size();
		m_iUniqueLuxuryCitiesPlaced++;   // One less to give out

		// Loop through all resources and see if we can find this many unique ones
		ResourceTypes eResourceToGive = NO_RESOURCE;
		int iNumUniquesFound = 0;
#ifdef AUI_WARNING_FIXES
		for (uint iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
#else
		for(int iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
#endif
		{
			ResourceTypes eResource = (ResourceTypes) iResourceLoop;
			CvResourceInfo* pkResource = GC.getResourceInfo(eResource);
			if (pkResource != NULL && pkResource->GetRequiredCivilization() == m_pPlayer->getCivilizationType())
			{
				iNumUniquesFound++;
				if (iNumUniquesFound == iNumUniqueResourcesGiven)
				{
					eResourceToGive = eResource;
					break;
				}
			}
		}

		if (eResourceToGive != NO_RESOURCE)
		{
			pCity->plot()->setResourceType(NO_RESOURCE, 0, true);
			pCity->plot()->setResourceType(eResourceToGive, m_iUniqueLuxuryQuantity, true);
		}
	}
}

/// Does a unit entering this tile cause a barbarian to convert to the player?
bool CvPlayerTraits::CheckForBarbarianConversion(CvPlot* pPlot)
{
	// Loop through all adjacent plots
	CvPlot* pAdjacentPlot;
	int iI;
	bool bRtnValue = false;

	if(pPlot->isWater() && GetSeaBarbarianConversionPercent() > 0)
	{
		for(iI = 0; iI < NUM_DIRECTION_TYPES; ++iI)
		{
			pAdjacentPlot = plotDirection(pPlot->getX(), pPlot->getY(), ((DirectionTypes)iI));

			if(pAdjacentPlot != NULL)
			{
				if(pAdjacentPlot->isWater())
				{
					UnitHandle pNavalUnit = pAdjacentPlot->getBestDefender(BARBARIAN_PLAYER);
					if(pNavalUnit)
					{
						if(ConvertBarbarianNavalUnit(pNavalUnit))
						{
							bRtnValue = true;
						}
					}
				}
			}
		}
	}

	else if(GetLandBarbarianConversionPercent() > 0 && pPlot->getImprovementType() == GC.getBARBARIAN_CAMP_IMPROVEMENT() &&
	        m_eCampGuardType != NO_UNIT)
	{
		bRtnValue = ConvertBarbarianCamp(pPlot);
	}

	return bRtnValue;
}

/// Discounted cost if building already present in capital
int CvPlayerTraits::GetCapitalBuildingDiscount(BuildingTypes eBuilding)
{
	if(m_iCapitalBuildingModifier > 0)
	{
		// Find this player's capital
		CvCity* pCapital = m_pPlayer->getCapitalCity();
		if(pCapital)
		{
			if(pCapital->GetCityBuildings()->GetNumBuilding(eBuilding) > 0)
			{
				return m_iCapitalBuildingModifier;
			}
		}
	}
	return 0;
}

/// Table Entries from CMP DLL ~EAP

TechTypes CvPlayerTraits::GetFreeBuildingPrereqTech() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->GetFreeBuildingPrereqTech())
			return pkTraitInfo->GetFreeBuildingPrereqTech();
	}

	return NO_TECH;
}

TechTypes CvPlayerTraits::GetCapitalFreeBuildingPrereqTech() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->GetCapitalFreeBuildingPrereqTech())
			return pkTraitInfo->GetCapitalFreeBuildingPrereqTech();
	}

	return NO_TECH;
}


/// First free unit received through traits
int CvPlayerTraits::GetFirstFreeUnit(TechTypes eTech)
{
	m_uiFreeUnitIndex = 0;
	m_eFreeUnitPrereqTech = eTech;

	while(m_uiFreeUnitIndex < m_aFreeTraitUnits.size())
	{
		if(eTech == m_aFreeTraitUnits[m_uiFreeUnitIndex].m_ePrereqTech)
		{
			return m_aFreeTraitUnits[m_uiFreeUnitIndex].m_iFreeUnit;
		}

		m_uiFreeUnitIndex++;
	}

	return NO_UNITCLASS;
}

/// Next free unit received through traits
int CvPlayerTraits::GetNextFreeUnit()
{
	m_uiFreeUnitIndex++;

	while(m_uiFreeUnitIndex < m_aFreeTraitUnits.size())
	{
		if(m_eFreeUnitPrereqTech == m_aFreeTraitUnits[m_uiFreeUnitIndex].m_ePrereqTech)
		{
			return m_aFreeTraitUnits[m_uiFreeUnitIndex].m_iFreeUnit;
		}

		m_uiFreeUnitIndex++;
	}

	return NO_UNITCLASS;
}

/// Does this trait provide free resources in the first X cities?
FreeResourceXCities CvPlayerTraits::GetFreeResourceXCities(ResourceTypes eResource) const
{
	return m_aFreeResourceXCities[(int)eResource];
}

#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
const std::vector<TraitTechResourceSpawn>& CvPlayerTraits::GetTechResourceSpawns() const
{
	return m_vTechResourceSpawns;
}
#endif

/// Is this civ currently able to cross mountains with combat units?
bool CvPlayerTraits::IsAbleToCrossMountains() const
{
	return (m_bCrossesMountainsAfterGreatGeneral /*&& m_pPlayer->getGreatGeneralsCreated() > 0*/); // NQMP GJS - new Carthage UA no longer needs Great General
}

bool CvPlayerTraits::NoTrain(UnitClassTypes eUnitClassType)
{
	if (eUnitClassType != NO_UNITCLASS)
	{
		return m_abNoTrain[eUnitClassType];
	}
	else
	{
		return false;
	}
}

//Skirm_LekmodNoBuild
bool CvPlayerTraits::NoBuild(ImprovementTypes eImprovement)
{
	if (eImprovement != NO_IMPROVEMENT)
	{
		return m_abNoBuild[eImprovement];
	}
	else
	{
		return false;
	}
}

// MAYA TRAIT SPECIAL METHODS

const float CALENDAR_START = -3112.3973f;  // Actual date is August 11, 3114 BCE.  This float is reversed engineered to come out to Dec 21, 2012 as 13.0.0.0.0
const float DAYS_IN_BAKTUN = 144000.0f;
const float DAYS_IN_KATUN = 7200.0f;
const float DAYS_IN_TUN = 360.0f;
const float DAYS_IN_WINAL = 20.0f;
const float DAYS_IN_YEAR = 365.242199f;

/// Is the Maya calendar active for this player?
bool CvPlayerTraits::IsUsingMayaCalendar() const
{
	int iNumTraits = GC.getNumTraitInfos();
	for(int iI = 0; iI < iNumTraits; iI++)
	{
		const TraitTypes eTrait = static_cast<TraitTypes>(iI);
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(eTrait);
		if(pkTraitInfo)
		{
			if(pkTraitInfo->IsMayaCalendarBonuses())
			{
				if(HasTrait(eTrait))
				{
					return true;
				}
				else
				{
					return false;
				}
			}
		}
	}
	return false;
}

/// Is this the first turn at the end of a baktun (cycle) of the Maya Long Count calendar?
bool CvPlayerTraits::IsEndOfMayaLongCount()
{
	bool bRtnValue = false;

	if (!IsUsingMayaCalendar())
	{
		return bRtnValue;
	}

	ComputeMayaDate();

	if(m_iBaktunPreviousTurn + 1 == m_iBaktun)
	{
		bRtnValue = true;
	}

	m_iBaktunPreviousTurn = m_iBaktun;

	return bRtnValue;
}

/// Return a string with the Maya calendar date
CvString CvPlayerTraits::GetMayaCalendarString()
{
	CvString szRtnValue;
	ComputeMayaDate();
	szRtnValue.Format("%d.%d.%d.%d.%d", m_iBaktun, m_iKatun, m_iTun, m_iWinal, m_iKin);
	return szRtnValue;
}

/// Return a string with the Maya calendar date
CvString CvPlayerTraits::GetMayaCalendarLongString()
{
	CvString szRtnValue;
	ComputeMayaDate();
	szRtnValue = GetLocalizedText("TXT_KEY_MAYA_CALENDAR_LONG_STRING", m_iBaktun, m_iKatun, m_iTun, m_iWinal, m_iKin);
	return szRtnValue;
}

/// AI routine to pick a Maya bonus for an AI civ
void CvPlayerTraits::ChooseMayaBoost()
{
	UnitTypes eDesiredGreatPerson = NO_UNIT;
	UnitTypes ePossibleGreatPerson;

	// Go for a prophet?
	ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_PROPHET", true);
	if(GetUnitBaktun(ePossibleGreatPerson) == 0)
	{
		CvGameReligions* pReligions = GC.getGame().GetGameReligions();
		ReligionTypes eReligion = pReligions->GetReligionCreatedByPlayer(m_pPlayer->GetID());

		// Have a religion that isn't enhanced yet?
		if(eReligion != NO_RELIGION)
		{
			const CvReligion* pMyReligion = pReligions->GetReligion(eReligion, m_pPlayer->GetID());
			if(!pMyReligion->m_bEnhanced)
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}

		// Don't have a religion and they can still be founded?
		else
		{
			if(pReligions->GetNumReligionsStillToFound() > 0)
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}

	// Highly wonder competitive and still early in game?
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_ENGINEER");
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			if(m_pPlayer->GetDiplomacyAI()->GetWonderCompetitiveness() >= 8 && GC.getGame().getGameTurn() <= (GC.getGame().getEstimateEndTurn() / 2))
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}

	// Does our grand strategy match one that is available?
	AIGrandStrategyTypes eVictoryStrategy = m_pPlayer->GetGrandStrategyAI()->GetActiveGrandStrategy();
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_SCIENTIST");
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			if(eVictoryStrategy == (AIGrandStrategyTypes) GC.getInfoTypeForString("AIGRANDSTRATEGY_SPACESHIP"))
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_ARTIST");
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			if(eVictoryStrategy == (AIGrandStrategyTypes) GC.getInfoTypeForString("AIGRANDSTRATEGY_CULTURE"))
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_MERCHANT");
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			if(eVictoryStrategy == (AIGrandStrategyTypes) GC.getInfoTypeForString("AIGRANDSTRATEGY_UNITED_NATIONS"))
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_GREAT_GENERAL");
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			if(eVictoryStrategy == (AIGrandStrategyTypes) GC.getInfoTypeForString("AIGRANDSTRATEGY_CONQUEST"))
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
		}
	}

	// No obvious strategic choice, just go for first one available in a reasonable order
	if(eDesiredGreatPerson == NO_UNIT)
	{
		ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_PROPHET", true);
		if(GetUnitBaktun(ePossibleGreatPerson) == 0)
		{
			eDesiredGreatPerson = ePossibleGreatPerson;
		}
		else
		{
			ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_ENGINEER");
			if(GetUnitBaktun(ePossibleGreatPerson) == 0)
			{
				eDesiredGreatPerson = ePossibleGreatPerson;
			}
			else
			{
				ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_WRITER");
				if(GetUnitBaktun(ePossibleGreatPerson) == 0)
				{
					eDesiredGreatPerson = ePossibleGreatPerson;
				}
				else
				{
					ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_MERCHANT");
					if(GetUnitBaktun(ePossibleGreatPerson) == 0)
					{
						eDesiredGreatPerson = ePossibleGreatPerson;
					}
					else
					{
						ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_SCIENTIST");
						if(GetUnitBaktun(ePossibleGreatPerson) == 0)
						{
							eDesiredGreatPerson = ePossibleGreatPerson;
						}
						else
						{
							ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_ARTIST");
							if(GetUnitBaktun(ePossibleGreatPerson) == 0)
							{
								eDesiredGreatPerson = ePossibleGreatPerson;
							}
							else
							{
								ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_MUSICIAN");
								if(GetUnitBaktun(ePossibleGreatPerson) == 0)
								{
									eDesiredGreatPerson = ePossibleGreatPerson;
								}
								else
								{
									ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_GREAT_GENERAL");
									if(GetUnitBaktun(ePossibleGreatPerson) == 0)
									{
										eDesiredGreatPerson = ePossibleGreatPerson;
									}
									else
									{
										ePossibleGreatPerson = (UnitTypes)GC.getInfoTypeForString("UNIT_GREAT_ADMIRAL");
										if(GetUnitBaktun(ePossibleGreatPerson) == 0)
										{
											eDesiredGreatPerson = ePossibleGreatPerson;
										}
									}
								}
							}
						}
					}
				}
			}
		}
	}

	// Actually get the great person
	if(eDesiredGreatPerson != NO_UNIT)
	{
		CvCity* pCity = m_pPlayer->GetGreatPersonSpawnCity(eDesiredGreatPerson);
		if(pCity)
		{
			pCity->GetCityCitizens()->DoSpawnGreatPerson(eDesiredGreatPerson, true, false);
			SetUnitBaktun(eDesiredGreatPerson);
		}
		m_pPlayer->ChangeNumMayaBoosts(-1);
	}
}

/// Converts current game year to Maya date information for use by other functions
void CvPlayerTraits::ComputeMayaDate()
{
	float fCalendarStart = CALENDAR_START;
	int iYear = GC.getGame().getGameTurnYear();
	float fYear = (float)iYear;

	if(fYear >= fCalendarStart)
	{
		// Days since calendar start
		float fDays = (fYear - fCalendarStart) * DAYS_IN_YEAR;
		m_iBaktun = (int)(fDays / DAYS_IN_BAKTUN);
		fDays = fDays - ((float)m_iBaktun * DAYS_IN_BAKTUN);
		m_iKatun = (int)(fDays / DAYS_IN_KATUN);
		fDays = fDays - ((float)m_iKatun * DAYS_IN_KATUN);
		m_iTun = (int)(fDays / DAYS_IN_TUN);
		fDays = fDays - ((float)m_iTun * DAYS_IN_TUN);
		m_iWinal = (int)(fDays / DAYS_IN_WINAL);
		fDays = fDays - ((float)m_iWinal * DAYS_IN_WINAL);
		m_iKin = (int)fDays;
	}
}

/// At the end of which calendar cycle was this unit chosen as a special bonus (0 if none)?
int CvPlayerTraits::GetUnitBaktun(UnitTypes eUnit) const
{
	std::vector<MayaBonusChoice>::const_iterator it;

	// Loop through all units available to tactical AI this turn
#ifdef AUI_ITERATOR_POSTFIX_INCREMENT_OPTIMIZATIONS
	for (it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); ++it)
#else
	for(it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); it++)
#endif
	{
		if(it->m_eUnitType == eUnit)
		{
			return it->m_iBaktunJustFinished;
		}
	}

	return 0;
}

/// Set calendar cycle when this unit was chosen as a special bonus
void CvPlayerTraits::SetUnitBaktun(UnitTypes eUnit)
{
	MayaBonusChoice choice;
	choice.m_eUnitType = eUnit;
	choice.m_iBaktunJustFinished = m_iBaktun;
	m_aMayaBonusChoices.push_back(choice);
}

/// Have Maya unlocked free choice of Great People?
bool CvPlayerTraits::IsFreeMayaGreatPersonChoice() const
{
	// True if have already selected each GP type once
	int iNumGreatPeopleTypes = 0;
	SpecialUnitTypes eSpecialUnitGreatPerson = (SpecialUnitTypes) GC.getInfoTypeForString("SPECIALUNIT_PEOPLE");

	// Loop through adding the available units
#ifdef AUI_WARNING_FIXES
	for (uint iI = 0; iI < GC.getNumUnitClassInfos(); iI++)
#else
	for(int iI = 0; iI < GC.getNumUnitClassInfos(); iI++)
#endif
	{
		const UnitClassTypes eUnitClass = static_cast<UnitClassTypes>(iI);
		CvUnitClassInfo* pkUnitClassInfo = GC.getUnitClassInfo(eUnitClass);
		if(pkUnitClassInfo)
		{
			const UnitTypes eUnit = (UnitTypes)m_pPlayer->getCivilizationInfo().getCivilizationUnits(eUnitClass);
			if (eUnit != NO_UNIT)
			{
				CvUnitEntry* pUnitEntry = GC.getUnitInfo(eUnit);
				if (pUnitEntry)
				{
					if (pUnitEntry->GetSpecialUnitType() == eSpecialUnitGreatPerson)
					{
						iNumGreatPeopleTypes++;
					}
				}
			}	
		}
	}

	return ((int)m_aMayaBonusChoices.size() >= iNumGreatPeopleTypes);
}

// Rebuild the XML-derived trait data that Read/Write leave out, on initialization and after loading the player's traits.
// Without the call in Read these stayed empty after every load until the team's next tech (CvTeam calls Reset and
// InitPlayerTraits then). tests/check_trait_save.py fails on a member that is neither saved nor rebuilt.
void CvPlayerTraits::RefreshTraitDataNotInSave()
{
#ifdef SKIRM_TRAIT_EXPAND_MINING
	m_bExpandMining = false;
#endif
#ifdef SKIRM_TRAIT_MOORS
	m_bMoors = false;
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
	m_bRevealNonTeamTrebuchets = false;
#endif
#ifdef SKIRM_BOLIVIA_UA
	m_bGreatPersonMineYield = false;
#endif
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
	m_eLowestTeamMilitaryPromotion = NO_PROMOTION;
#endif
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
	m_vTechResourceSpawns.clear();
#endif
	m_aFreeResourceXCities.clear();
	m_aFreeResourceXCities.resize(GC.getNumResourceInfos());

	for (std::vector<TraitTypes>::const_iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
	{
		CvTraitEntry* pTrait = GC.getTraitInfo(*it);
		if (pTrait == NULL || !HasTrait(*it))
		{
			continue;
		}

#ifdef SKIRM_TRAIT_EXPAND_MINING
		if (pTrait->IsExpandMining())
		{
			m_bExpandMining = true;
		}
#endif
#ifdef SKIRM_TRAIT_MOORS
		if (pTrait->IsMoors())
		{
			m_bMoors = true;
		}
#endif
#ifdef SKIRM_TRAIT_REVEAL_NON_TEAM_TREBUCHETS
		if (pTrait->IsRevealNonTeamTrebuchets())
		{
			m_bRevealNonTeamTrebuchets = true;
		}
#endif
#ifdef SKIRM_BOLIVIA_UA
		if (pTrait->IsGreatPersonMineYield())
		{
			m_bGreatPersonMineYield = true;
		}
#endif
#ifdef SKIRM_TRAIT_LOWEST_TEAM_MILITARY_PROMOTION
		if (pTrait->GetLowestTeamMilitaryPromotion() != NO_PROMOTION)
		{
			m_eLowestTeamMilitaryPromotion = pTrait->GetLowestTeamMilitaryPromotion();
		}
#endif
#ifdef SKIRM_TRAIT_TECH_RESOURCE_SPAWN
		const std::vector<TraitTechResourceSpawn>& vTechResourceSpawns = pTrait->GetTechResourceSpawns();
		m_vTechResourceSpawns.insert(m_vTechResourceSpawns.end(), vTechResourceSpawns.begin(), vTechResourceSpawns.end());
#endif
		for (int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
		{
			const FreeResourceXCities kFreeResource = pTrait->GetFreeResourceXCities((ResourceTypes)iResource);
			if (kFreeResource.m_iResourceQuantity > 0)
			{
				m_aFreeResourceXCities[iResource] = kFreeResource;
			}
		}
	}
}

#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
// Rebuild this XML-derived array on initialization and after loading the player's traits.
void CvPlayerTraits::RefreshCityYieldChangesPerForeignTradeRoute()
{
	for (int iYield = 0; iYield < NUM_YIELD_TYPES; ++iYield)
	{
		m_aiCityYieldChangePerForeignTradeRoute[iYield] = 0;
	}

	for (std::vector<TraitTypes>::const_iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
	{
		const CvTraitEntry* pTrait = GC.getTraitInfo(*it);
		if (pTrait == NULL || !HasTrait(*it))
		{
			continue;
		}

		for (int iYield = 0; iYield < NUM_YIELD_TYPES; ++iYield)
		{
			m_aiCityYieldChangePerForeignTradeRoute[iYield] += pTrait->GetCityYieldChangePerForeignTradeRoute(iYield);
		}
	}
}
#endif

#if defined(SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS) || defined(SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS) || defined(SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE) || defined(SKIRM_GERMANY) || defined(SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED)
void CvPlayerTraits::RefreshDerivedBuildingClassTraitData()
{
#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
	m_paiBuildingClassHappiness.clear();
	m_paiBuildingClassHappiness.resize(GC.getNumBuildingClassInfos(), 0);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
	m_paiBuildingClassProductionModifiers.clear();
	m_paiBuildingClassProductionModifiers.resize(GC.getNumBuildingClassInfos(), 0);
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
	m_pbBuildingClassFaithPurchaseEnabled.clear();
	m_pbBuildingClassFaithPurchaseEnabled.resize(GC.getNumBuildingClassInfos(), false);
#endif
#ifdef SKIRM_GERMANY
	m_ppaaiBuildingClassCompletionYieldBurstPercent.clear();
	m_ppaaiBuildingClassCompletionYieldBurstPercent.resize(GC.getNumBuildingClassInfos());
	Firaxis::Array<int, NUM_YIELD_TYPES> yield;
	for(unsigned int j = 0; j < NUM_YIELD_TYPES; ++j)
	{
		yield[j] = 0;
	}
	for(int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
	{
		m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClass] = yield;
	}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
	m_pbBuildingConstructionAllowed.clear();
	m_pbBuildingConstructionAllowed.resize(GC.getNumBuildingInfos(), false);
#endif

	for(std::vector<TraitTypes>::iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
	{
		if(!HasTrait(*it))
		{
			continue;
		}

		CvTraitEntry* trait = GC.getTraitInfo(*it);
		if(trait == NULL)
		{
			continue;
		}

#ifdef SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS
		for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
		{
			const int iChange = trait->GetBuildingClassHappiness((BuildingClassTypes)iBuildingClassLoop);
			if(iChange != 0)
			{
				m_paiBuildingClassHappiness[iBuildingClassLoop] += iChange;
			}
		}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS
		for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
		{
			const int iChange = trait->GetBuildingClassProductionModifier((BuildingClassTypes)iBuildingClassLoop);
			if(iChange != 0)
			{
				m_paiBuildingClassProductionModifiers[iBuildingClassLoop] += iChange;
			}
		}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE
		for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
		{
			if(trait->IsBuildingClassFaithPurchaseEnabled((BuildingClassTypes)iBuildingClassLoop))
			{
				m_pbBuildingClassFaithPurchaseEnabled[iBuildingClassLoop] = true;
			}
		}
#endif
#ifdef SKIRM_GERMANY
		for(int iBuildingClassLoop = 0; iBuildingClassLoop < GC.getNumBuildingClassInfos(); iBuildingClassLoop++)
		{
			for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				const int iChange = trait->GetBuildingClassCompletionYieldBurstPercent((BuildingClassTypes)iBuildingClassLoop, (YieldTypes)iYield);
				if(iChange != 0)
				{
					Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop];
					yields[iYield] = (m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop][iYield] + iChange);
					m_ppaaiBuildingClassCompletionYieldBurstPercent[iBuildingClassLoop] = yields;
				}
			}
		}
#endif
#ifdef SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED
		for (int iBuildingLoop = 0; iBuildingLoop < GC.getNumBuildingInfos(); iBuildingLoop++)
		{
			if (trait->IsBuildingConstructionAllowed((BuildingTypes)iBuildingLoop))
			{
				m_pbBuildingConstructionAllowed[iBuildingLoop] = true;
			}
		}
#endif
	}
}
#endif

// SERIALIZATION METHODS

/// Serialization read
void CvPlayerTraits::Read(FDataStream& kStream)
{
	int iNumEntries;

	// Version number to maintain backwards compatibility
	uint uiVersion;
	kStream >> uiVersion;

	// precompute the traits our leader has
	m_vPotentiallyActiveLeaderTraits.clear();
	for (int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		m_vLeaderHasTrait[iI] = false;
		if (m_pPlayer && m_pPlayer->isMajorCiv() && m_pPlayer->isAlive() && m_pPlayer->getLeaderInfo().hasTrait((TraitTypes)iI))
		{
			m_vLeaderHasTrait[iI] = true;
			m_vPotentiallyActiveLeaderTraits.push_back((TraitTypes)iI);
		}
	}

	kStream >> m_iGreatPeopleRateModifier;
	kStream >> m_iGreatScientistRateModifier;
	kStream >> m_iGreatGeneralRateModifier;
	kStream >> m_iGreatGeneralExtraBonus;

	kStream >> m_iGreatPersonGiftInfluence;

	kStream >> m_iLevelExperienceModifier;
	kStream >> m_iMaxGlobalBuildingProductionModifier;
	kStream >> m_iMaxTeamBuildingProductionModifier;
	kStream >> m_iMaxPlayerBuildingProductionModifier;
	kStream >> m_iCityUnhappinessModifier;
	kStream >> m_iPopulationUnhappinessModifier;
	kStream >> m_iCityStateBonusModifier;
	kStream >> m_iCityStateFriendshipModifier;
	kStream >> m_iCityStateCombatModifier;
	kStream >> m_iLandBarbarianConversionPercent;
	kStream >> m_iLandBarbarianConversionExtraUnits;
	kStream >> m_iSeaBarbarianConversionPercent;
	kStream >> m_iCapitalBuildingModifier;
	kStream >> m_iPlotBuyCostModifier;
	kStream >> m_iPlotCultureCostModifier;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	kStream >> m_iSciencePerGreatPersonBorn;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	kStream >> m_iNumTurnsBeforeMinorAlliesRefuseBribes;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	kStream >> m_iGoldenAgeTileBonusFaith;
#endif
	kStream >> m_iCultureFromKills;

	if (uiVersion >= 19)
	{
		kStream >> m_iFaithFromKills;
	}
	else
	{
		m_iFaithFromKills = 0;
	}
	kStream >> m_iCityCultureBonus;

	if (uiVersion >= 17)
	{
		kStream >> m_iCapitalThemingBonusModifier;
	}
	else
	{
		m_iCapitalThemingBonusModifier = 0;
	}

	kStream >> m_iPolicyCostModifier;
	kStream >> m_iCityConnectionTradeRouteChange;
	kStream >> m_iWonderProductionModifier;
	kStream >> m_iPlunderModifier;

	kStream >> m_iImprovementMaintenanceModifier;

	kStream >> m_iGoldenAgeDurationModifier;
	kStream >> m_iGoldenAgeMoveChange;
	kStream >> m_iGoldenAgeCombatModifier;

	if (uiVersion >= 2)
	{
		kStream >> m_iGoldenAgeTourismModifier;
		kStream >> m_iGoldenAgeGreatArtistRateModifier;
		kStream >> m_iGoldenAgeGreatMusicianRateModifier;
		kStream >> m_iGoldenAgeGreatWriterRateModifier;
	}
	else
	{
		m_iGoldenAgeTourismModifier = 0;
		m_iGoldenAgeGreatArtistRateModifier = 0;
		m_iGoldenAgeGreatMusicianRateModifier = 0;
		m_iGoldenAgeGreatWriterRateModifier = 0;
	}

	//Skirm TraitReformation
	kStream >> m_bReligionEnhanceReformation;
#ifdef SKIRM_AKSUM
	kStream >> m_bSpreadFoundedReligionFully;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	kStream >> m_bGrowthExpansion;
#endif
#ifdef SKIRM_NEBRASKA
	if(uiVersion >= 29)
	{
		kStream >> m_bNebraskaFarms;
	}
	else
	{
		m_bNebraskaFarms = false;
	}
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	kStream >> m_bCityAdjacentFreshWater;
#endif
#ifdef SKIRM_NOFOODLOSS
	kStream >> m_bNoFoodLoss;
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	kStream >> m_bFriendlyForestDoubleMove;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	kStream >> m_bAdjacentFriendlyFormationBonus;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	kStream >> m_bDoubleSpecialistUnhappiness;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	kStream >> m_bCityCaptureProdRedistribution;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	kStream >> m_bFirstCaptureGoldenAge;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	kStream >> m_bFreeNationalWonderPrereqBuildingsOnTech;
#endif

	kStream >> m_iExtraEmbarkMoves;

	kStream >> m_iNaturalWonderFirstFinderGold;

	kStream >> m_iNaturalWonderSubsequentFinderGold;

	kStream >> m_iNaturalWonderYieldModifier;
	kStream >> m_iNaturalWonderHappinessModifier;

	kStream >> m_iNearbyImprovementCombatBonus;
	kStream >> m_iNearbyImprovementBonusRange;

	kStream >> m_iCultureBuildingYieldChange;

	kStream >> m_iCombatBonusVsHigherTech;

	kStream >> m_iCombatBonusVsLargerCiv;

	kStream >> m_iLandUnitMaintenanceModifier;

	kStream >> m_iNavalUnitMaintenanceModifier;

	kStream >> m_iRazeSpeedModifier;

	kStream >> m_iDOFGreatPersonModifier;

	kStream >> m_iLuxuryHappinessRetention;

	kStream >> m_iExtraHappinessPerLuxury; // NQMP GJS - New Netherlands UA

	kStream >> m_iExtraSpies;

	kStream >> m_iHappinessPerReligion; // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	kStream >> m_fTrainedUnitXPPerFaithPerTurn;
#endif

	kStream >> m_iUnresearchedTechBonusFromKills;

	if (uiVersion >= 4)
	{
		kStream >> m_iExtraFoundedCityTerritoryClaimRange;
	}
	else
	{
		m_iExtraFoundedCityTerritoryClaimRange = 0;
	}

	if (uiVersion >= 5)
	{
		kStream >> m_iFreeSocialPoliciesPerEra;
	}
	else
	{
		m_iFreeSocialPoliciesPerEra = 0;
	}

	if (uiVersion >= 6)
	{
		kStream >> m_iNumTradeRoutesModifier;
	}
	else
	{
		m_iNumTradeRoutesModifier = 0;
	}

	if (uiVersion >= 8)
	{
		kStream >> m_iTradeRouteResourceModifier;
	}
	else
	{
		m_iTradeRouteResourceModifier = 0;
	}

	if (uiVersion >= 9)
	{
		kStream >> m_iUniqueLuxuryCities;
		kStream >> m_iUniqueLuxuryQuantity;
	}
	else
	{
		m_iUniqueLuxuryCities = 0;
		m_iUniqueLuxuryQuantity = 0;
	}

	if (uiVersion >= 11)
	{
		kStream >> m_iUniqueLuxuryCitiesPlaced;
	}
	else
	{
		m_iUniqueLuxuryCitiesPlaced = 0;
	}

	if (uiVersion >= 13)
	{
		kStream >> m_iWorkerSpeedModifier;
	}
	else
	{
		m_iWorkerSpeedModifier = 0;
	}

	if (uiVersion >= 14)
	{
		kStream >> m_iAfraidMinorPerTurnInfluence;
	}
	else
	{
		m_iAfraidMinorPerTurnInfluence = 0;
	}

	if (uiVersion >= 15)
	{
		kStream >> m_iLandTradeRouteRangeBonus;
		kStream >> m_iTradeReligionModifier;
	}
	else
	{
		m_iLandTradeRouteRangeBonus = 0;
		m_iTradeReligionModifier = 0;
	}

	if (uiVersion >= 16)
	{
		kStream >> m_iTradeBuildingModifier;
	}
	else
	{
		m_iTradeBuildingModifier = 0;
	}
#ifdef SKIRM_ICELAND_UA
	kStream >> m_iSameTypeProductionModifier;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	kStream >> m_iTrainedUnitExtraMoves;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	kStream >> m_iEarlyGameExtraMoves;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	kStream >> m_iEnemyForestAttrition;
#endif
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	kStream >> m_iGoldenAgeCultureModifier;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	kStream >> m_iProphetFaithCostModifier;
#endif
#ifdef SKIRM_ENGLAND
	kStream >> m_iCivilianExtraMoves;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	kStream >> m_iCivilianOwnBorderExtraMoves;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	kStream >> m_iCombatModifierPerAdjacentDifferentType;
#endif
#ifdef SKIRM_BAVARIA_UA
	kStream >> m_iWonderCompletionCulturePercent;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	kStream >> m_iCulturePerRevealedCapitalCulture;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	kStream >> m_iGoldPerCapitalPassingTradeRoute;
	kStream >> m_iGoldPerNonCapitalPassingTradeRoute;
#endif
	kStream >> m_iFoodFromChops;
	kStream >> m_iProdFromChops;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	kStream >> m_iWLTKDProductionModifier;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	kStream >> m_iWLTKDCulture;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	kStream >> m_iLuxuryPlotProductionPopulation;
#endif
#ifdef SKIRM_MISSOURI
	kStream >> m_iStarvingProductionModifier;
#endif
#ifdef SKIRM_FORTIFICATION
	kStream >> m_iFortificationModifier;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	kStream >> m_iCityFoundBuildingProductionBurst;
#endif
	kStream >> m_bFightWellDamaged;
	kStream >> m_bMoveFriendlyWoodsAsRoad;
	kStream >> m_bFasterAlongRiver;

	kStream >> m_bFasterInHills;

	kStream >> m_bEmbarkedAllWater;

	kStream >> m_bEmbarkedToLandFlatCost;

	kStream >> m_bNoHillsImprovementMaintenance;

	kStream >> m_bTechBoostFromCapitalScienceBuildings;
	kStream >> m_bStaysAliveZeroCities;

	kStream >> m_bFaithFromUnimprovedForest;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	kStream >> m_bSeaTradeRoutesArePlunderImmune;
#endif

	// NQMP GJS - New France UA begin
	kStream >> m_bEarnsGreatPersonOnSlotOrGuild;
	kStream >> m_bHasBuiltWritersGuild;
	kStream >> m_bHasBuiltArtistsGuild;
	kStream >> m_bHasBuiltMusiciansGuild;
	// NQMP GJS - New France UA end


	kStream >> m_bBonusReligiousBelief;

	kStream >> m_bAbleToAnnexCityStates;

	kStream >> m_bCrossesMountainsAfterGreatGeneral;

	kStream >> m_bMayaCalendarBonuses;
	kStream >> m_iBaktunPreviousTurn;

	kStream >> iNumEntries;
	m_aMayaBonusChoices.clear();
	MayaBonusChoice choice;
	for (int iI = 0; iI < iNumEntries; iI++)
	{
		kStream >> choice.m_eUnitType;
		kStream >> choice.m_iBaktunJustFinished;
		m_aMayaBonusChoices.push_back(choice);
	}

	kStream >> m_bNoAnnexing;
	if (uiVersion >= 3)
	{
		kStream >> m_bTechFromCityConquer;
	}
	else
	{
		m_bTechFromCityConquer = false;
	}

	if (uiVersion >= 9)
	{
		kStream >> m_bUniqueLuxuryRequiresNewArea;
	}
	else
	{
		m_bUniqueLuxuryRequiresNewArea = false;
	}

	if (uiVersion >= 12)
	{
		kStream >> m_bRiverTradeRoad;
	}
	else
	{
		m_bRiverTradeRoad = false;
	}

	if (uiVersion >= 18)
	{
		kStream >> m_bAngerFreeIntrusionOfCityStates;
	}
	else
	{
		m_bAngerFreeIntrusionOfCityStates = false;
	}

	kStream >> m_eCampGuardType;

	kStream >> m_eCombatBonusImprovement;

	ArrayWrapper<int> kExtraYieldThreshold(NUM_YIELD_TYPES, m_iExtraYieldThreshold);
	kStream >> kExtraYieldThreshold;

	ArrayWrapper<int> kFreeCityYield(NUM_YIELD_TYPES, m_iFreeCityYield);
	kStream >> kFreeCityYield;

	ArrayWrapper<int> kYieldChangeResourcesWrapper(NUM_YIELD_TYPES, m_iYieldChangeStrategicResources);
	kStream >> kYieldChangeResourcesWrapper;

	ArrayWrapper<int> kYieldChangeLuxuryResourcesWrapper(NUM_YIELD_TYPES, m_iYieldChangeLuxuryResources); // NQMP GJS - New Netherlands UA
	kStream >> kYieldChangeLuxuryResourcesWrapper; // NQMP GJS - New Netherlands UA

	ArrayWrapper<int> kYieldRateModifierWrapper(NUM_YIELD_TYPES, m_iYieldRateModifier);
	kStream >> kYieldRateModifierWrapper;

	ArrayWrapper<int> kYieldChangeNaturalWonderWrapper(NUM_YIELD_TYPES, m_iYieldChangeNaturalWonder);
	kStream >> kYieldChangeNaturalWonderWrapper;

	ArrayWrapper<int> kRouteMovementChangeWrapper(NUM_ROUTE_TYPES, m_iRouteMovementChange);
	kStream >> kRouteMovementChangeWrapper; // Skirm TraitRoad

	if (uiVersion >= 7)
	{
		ArrayWrapper<int> kYieldChangePerTradePartnerWrapper(NUM_YIELD_TYPES, m_iYieldChangePerTradePartner);
		kStream >> kYieldChangePerTradePartnerWrapper;

		ArrayWrapper<int> kYieldChangeIncomingTradeRouteWrapper(NUM_YIELD_TYPES, m_iYieldChangeIncomingTradeRoute);
		kStream >> kYieldChangeIncomingTradeRouteWrapper;

#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
		if (uiVersion >= 20)
		{
			ArrayWrapper<int> kInternalTradeRouteYieldChangeWrapper(NUM_YIELD_TYPES, m_iInternalTradeRouteYieldChange);
			kStream >> kInternalTradeRouteYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iInternalTradeRouteYieldChange[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
		if (uiVersion >= 21)
		{
			ArrayWrapper<int> kRiverCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iRiverCityYieldChange);
			kStream >> kRiverCityYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iRiverCityYieldChange[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
		if (uiVersion >= 31)
		{
			ArrayWrapper<int> kBorderCivCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iBorderCivCityYieldChange);
			kStream >> kBorderCivCityYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iBorderCivCityYieldChange[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
		if (uiVersion >= 28)
		{
			ArrayWrapper<int> kGreatWorkYieldChangeWrapper(NUM_YIELD_TYPES, m_iGreatWorkYieldChange);
			kStream >> kGreatWorkYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iGreatWorkYieldChange[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
		if (uiVersion >= 30)
		{
			ArrayWrapper<int> kGoldSpentYieldChangeWrapper(NUM_YIELD_TYPES, m_iGoldSpentYieldChange);
			kStream >> kGoldSpentYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iGoldSpentYieldChange[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
		if (uiVersion >= 26)
		{
			ArrayWrapper<int> kMajorityReligionYieldModifierWrapper(NUM_YIELD_TYPES, m_iMajorityReligionYieldModifier);
			kStream >> kMajorityReligionYieldModifierWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iMajorityReligionYieldModifier[iYield] = 0;
			}
		}
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
		if (uiVersion >= 27)
		{
			kStream >> m_iMajorityReligionPopulationLoss;
		}
		else
		{
			m_iMajorityReligionPopulationLoss = 0;
		}
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
		if (uiVersion >= 32)
		{
			kStream >> m_iForeignConversionHolyCityPopulation;
		}
		else
		{
			m_iForeignConversionHolyCityPopulation = 0;
		}
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
		if (uiVersion >= 33)
		{
			kStream >> m_iFirstTwoExpandCitiesPopulation;
		}
		else
		{
			m_iFirstTwoExpandCitiesPopulation = 0;
		}
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
		if (uiVersion >= 34)
		{
			ArrayWrapper<int> kOwnBorderCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iOwnBorderCityYieldChange);
			kStream >> kOwnBorderCityYieldChangeWrapper;
		}
		else
		{
			for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				m_iOwnBorderCityYieldChange[iYield] = 0;
			}
		}
#endif

		ArrayWrapper<int> kYieldChangePerImportedLuxuryWrapper(NUM_YIELD_TYPES, m_iYieldChangePerImportedLuxury);
		kStream >> kYieldChangePerImportedLuxuryWrapper;

		ArrayWrapper<int> kYieldChangePerExportedLuxuryWrapper(NUM_YIELD_TYPES, m_iYieldChangePerExportedLuxury);
		kStream >> kYieldChangePerExportedLuxuryWrapper;
	}
	else
	{
		for (int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
		{
			m_iYieldChangePerTradePartner[iYield] = 0;
			m_iYieldChangeIncomingTradeRoute[iYield] = 0;
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
			m_iInternalTradeRouteYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
			m_iRiverCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
			m_iBorderCivCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
			m_iOwnBorderCityYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
			m_iGreatWorkYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
			m_iGoldSpentYieldChange[iYield] = 0;
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
			m_iMajorityReligionYieldModifier[iYield] = 0;
#endif
			m_iYieldChangePerImportedLuxury[iYield] = 0;
			m_iYieldChangePerExportedLuxury[iYield] = 0;
		}
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
		m_iMajorityReligionPopulationLoss = 0;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
		m_iForeignConversionHolyCityPopulation = 0;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
		m_iFirstTwoExpandCitiesPopulation = 0;
#endif
	}

	CvAssert(GC.getNumTerrainInfos() == NUM_TERRAIN_TYPES);	// If this is not true, m_iStrategicResourceQuantityModifier must be resized dynamically
	CvInfosSerializationHelper::ReadHashedDataArray(kStream, &m_iStrategicResourceQuantityModifier[0], GC.getNumTerrainInfos());

	CvInfosSerializationHelper::ReadHashedDataArray(kStream, m_aiResourceQuantityModifier);

	kStream >> iNumEntries;
	m_abNoTrain.clear();
	for (int i = 0; i < iNumEntries; i++)
	{
		bool bValue;
		kStream >> bValue;
		m_abNoTrain.push_back(bValue);
	}

	//Skirm_LekmodNoBuild
	kStream >> iNumEntries;
	m_abNoBuild.clear();
	for (int i = 0; i < iNumEntries; i++)
	{
		bool bValue;
		kStream >> bValue;
		m_abNoBuild.push_back(bValue);
	}

	kStream >> iNumEntries;
	m_aFreeTraitUnits.clear();
	for (int iI = 0; iI < iNumEntries; iI++)
	{
		FreeTraitUnit trait;
		kStream >> trait.m_iFreeUnit;
		kStream >> trait.m_ePrereqTech;
		m_aFreeTraitUnits.push_back(trait);
	}

	kStream >> iNumEntries;
	for (int iI = 0; iI < iNumEntries; iI++)
	{
		kStream >> m_paiMovesChangeUnitCombat[iI];
	}
	if (uiVersion >= 10)
	{
		for (int iI = 0; iI < iNumEntries; iI++)
		{
			kStream >> m_paiMaintenanceModifierUnitCombat[iI];
		}
	}
	else
	{
		int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
		m_paiMaintenanceModifierUnitCombat.resize(iNumUnitCombatClassInfos);
		for (int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
		{
			m_paiMaintenanceModifierUnitCombat[iI] = 0;
		}
	}

	kStream >> m_ppaaiImprovementYieldChange;
	//Skirm TraitNoFreshWater
	kStream >> m_ppaaiImprovementYieldChangeNoFreshWater;
	kStream >> m_ppaaiSpecialistYieldChange;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	if(uiVersion >= 25)
	{
		kStream >> m_ppaaiBuildingClassYieldChange;
	}
	else
	{
		m_ppaaiBuildingClassYieldChange.clear();
		m_ppaaiBuildingClassYieldChange.resize(GC.getNumBuildingClassInfos());
		Firaxis::Array<int, NUM_YIELD_TYPES> yield;
		for(unsigned int j = 0; j < NUM_YIELD_TYPES; ++j)
		{
			yield[j] = 0;
		}
		for(int iBuildingClass = 0; iBuildingClass < GC.getNumBuildingClassInfos(); iBuildingClass++)
		{
			m_ppaaiBuildingClassYieldChange[iBuildingClass] = yield;
		}
	}
#endif
	kStream >> m_ppaaiUnimprovedFeatureYieldChange;
#ifdef LEKMOD_GEORGIA
	kStream >> m_ppaaiBuildingCostOverride;
#endif
	// Skirm ResourceYieldChanges
	kStream >> m_ppaaiResourceYieldChange;
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	kStream >> m_ppaaiTerrainYieldChange;
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	kStream >> m_ppaaiFeatureYieldChange;
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	ArrayWrapper<int> kCapitalYieldChangeWrapper(NUM_YIELD_TYPES, m_aiCapitalYieldChange);
	kStream >> kCapitalYieldChangeWrapper;
	kStream >> m_ppaaiCapitalEraYieldChange;
	kStream >> m_ppaaiCapitalTechYieldChange;
	ArrayWrapper<int> kCityYieldChangeWrapper(NUM_YIELD_TYPES, m_aiCityYieldChange);
	kStream >> kCityYieldChangeWrapper;
	kStream >> m_ppaaiCityEraYieldChange;
	kStream >> m_ppaaiCityTechYieldChange;
#endif
	if (uiVersion >= 11)
	{
		kStream >> iNumEntries;
		m_aUniqueLuxuryAreas.clear();
		for (int iI = 0; iI < iNumEntries; iI++)
		{
			int iAreaID;
			kStream >> iAreaID;
			m_aUniqueLuxuryAreas.push_back(iAreaID);
		}
	}
	else if (uiVersion >= 9)
	{
		kStream >> m_aUniqueLuxuryAreas;
	}
	else
	{
		m_aUniqueLuxuryAreas.clear();
	}

#ifdef SKIRM_RANDOM_UA
	if(uiVersion >= 22)
	{
		int iRandomGrantedTrait = NO_TRAIT;
		kStream >> iRandomGrantedTrait;
		m_eRandomGrantedTrait = (TraitTypes)iRandomGrantedTrait;

		if(m_eRandomGrantedTrait != NO_TRAIT && m_eRandomGrantedTrait < (int)m_vLeaderHasTrait.size())
		{
			m_vLeaderHasTrait[m_eRandomGrantedTrait] = true;

			bool bAlreadyInList = false;
			for(std::vector<TraitTypes>::const_iterator it = m_vPotentiallyActiveLeaderTraits.begin(); it != m_vPotentiallyActiveLeaderTraits.end(); ++it)
			{
				if(*it == m_eRandomGrantedTrait)
				{
					bAlreadyInList = true;
					break;
				}
			}

			if(!bAlreadyInList)
			{
				m_vPotentiallyActiveLeaderTraits.push_back(m_eRandomGrantedTrait);
			}
		}
	}
	else
	{
		m_eRandomGrantedTrait = NO_TRAIT;
	}

	if(uiVersion >= 23)
	{
		int iRandomUUClass = NO_UNITCLASS;
		int iRandomUUType = NO_UNIT;
		int iRandomUBClass = NO_BUILDINGCLASS;
		int iRandomUBType = NO_BUILDING;
		kStream >> iRandomUUClass;
		kStream >> iRandomUUType;
		kStream >> iRandomUBClass;
		kStream >> iRandomUBType;
		m_eRandomGrantedUUClass = (UnitClassTypes)iRandomUUClass;
		m_eRandomGrantedUUType = (UnitTypes)iRandomUUType;
		m_eRandomGrantedUBClass = (BuildingClassTypes)iRandomUBClass;
		m_eRandomGrantedUBType = (BuildingTypes)iRandomUBType;
	}
	else
	{
		m_eRandomGrantedUUClass = NO_UNITCLASS;
		m_eRandomGrantedUUType = NO_UNIT;
		m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
		m_eRandomGrantedUBType = NO_BUILDING;
	}

	m_bRandomUAStartStateProcessed = (m_pPlayer != NULL && m_pPlayer->getNumCities() > 0);

	DeleteRandomUACivilizationInfo();
	RefreshRandomUACivilizationInfo();
#endif

	RefreshTraitDataNotInSave();
#if defined(SKIRM_TRAIT_BUILDING_CLASS_HAPPINESS) || defined(SKIRM_TRAIT_BUILDING_CLASS_PRODUCTION_MODIFIERS) || defined(SKIRM_TRAIT_BUILDING_CLASS_FAITH_PURCHASE) || defined(SKIRM_GERMANY) || defined(SKIRM_TRAIT_BUILDING_CONSTRUCTION_ALLOWED)
	RefreshDerivedBuildingClassTraitData();
#endif
#ifdef SKIRM_TRAIT_CITY_YIELD_CHANGES_PER_FOREIGN_TRADE_ROUTE
	RefreshCityYieldChangesPerForeignTradeRoute();
#endif

	if (uiVersion >= 35)
	{
		kStream >> m_iGreatWriterCultureModifier;
		kStream >> m_iStartingDefenseUnitChange;
		ArrayWrapper<int> kRoadConnectedCityYieldChange(NUM_YIELD_TYPES, m_iRoadConnectedCityYieldChange);
		kStream >> kRoadConnectedCityYieldChange;
		ArrayWrapper<int> kRailroadConnectedCityYieldChange(NUM_YIELD_TYPES, m_iRailroadConnectedCityYieldChange);
		kStream >> kRailroadConnectedCityYieldChange;
		ArrayWrapper<int> kYieldFromKillsNearBorders(NUM_YIELD_TYPES, m_iYieldFromKillsNearBorders);
		kStream >> kYieldFromKillsNearBorders;
	}
	else
	{
		m_iGreatWriterCultureModifier = 0;
		m_iStartingDefenseUnitChange = 0;
		for (int iYield = 0; iYield < NUM_YIELD_TYPES; ++iYield)
		{
			m_iRoadConnectedCityYieldChange[iYield] = 0;
			m_iRailroadConnectedCityYieldChange[iYield] = 0;
			m_iYieldFromKillsNearBorders[iYield] = 0;
		}
	}
}

/// Serialization write
void CvPlayerTraits::Write(FDataStream& kStream)
{
	// Current version number
	const uint uiVersion = 35;
	kStream << uiVersion;

	kStream << m_iGreatPeopleRateModifier;
	kStream << m_iGreatScientistRateModifier;
	kStream << m_iGreatGeneralRateModifier;
	kStream << m_iGreatGeneralExtraBonus;
	kStream << m_iGreatPersonGiftInfluence;
	kStream << m_iLevelExperienceModifier;
	kStream << m_iMaxGlobalBuildingProductionModifier;
	kStream << m_iMaxTeamBuildingProductionModifier;
	kStream << m_iMaxPlayerBuildingProductionModifier;
	kStream << m_iCityUnhappinessModifier;
	kStream << m_iPopulationUnhappinessModifier;
	kStream << m_iCityStateBonusModifier;
	kStream << m_iCityStateFriendshipModifier;
	kStream << m_iCityStateCombatModifier;
	kStream << m_iLandBarbarianConversionPercent;
	kStream << m_iLandBarbarianConversionExtraUnits;
	kStream << m_iSeaBarbarianConversionPercent;
	kStream << m_iCapitalBuildingModifier;
	kStream << m_iPlotBuyCostModifier;
	kStream << m_iPlotCultureCostModifier;
#ifdef NQ_SCIENCE_PER_GREAT_PERSON_BORN
	kStream << m_iSciencePerGreatPersonBorn;
#endif
#ifdef NQ_NUM_TURNS_BEFORE_MINOR_ALLIES_REFUSE_BRIBES_FROM_TRAIT
	kStream << m_iNumTurnsBeforeMinorAlliesRefuseBribes;
#endif
#ifdef NQ_GOLDEN_PILGRIMAGE
	kStream << m_iGoldenAgeTileBonusFaith;
#endif
	kStream << m_iCultureFromKills;
	kStream << m_iFaithFromKills;
	kStream << m_iCityCultureBonus;
	kStream << m_iCapitalThemingBonusModifier;
	kStream << m_iPolicyCostModifier;
	kStream << m_iCityConnectionTradeRouteChange;
	kStream << m_iWonderProductionModifier;
	kStream << m_iPlunderModifier;
	kStream << m_iImprovementMaintenanceModifier;
	kStream << m_iGoldenAgeDurationModifier;
	kStream << m_iGoldenAgeMoveChange;
	kStream << m_iGoldenAgeCombatModifier;
	kStream << m_iGoldenAgeTourismModifier;
	kStream << m_iGoldenAgeGreatArtistRateModifier;
	kStream << m_iGoldenAgeGreatMusicianRateModifier;
	kStream << m_iGoldenAgeGreatWriterRateModifier;

	// Skirm TraitReformation
	kStream << m_bReligionEnhanceReformation;
#ifdef SKIRM_AKSUM
	kStream << m_bSpreadFoundedReligionFully;
#endif
#ifdef SKIRM_GROWTHEXPANSION
	kStream << m_bGrowthExpansion;
#endif
#ifdef SKIRM_NEBRASKA
	kStream << m_bNebraskaFarms;
#endif
#ifdef SKIRM_TRAIT_CITY_ADJACENT_FRESH_WATER
	kStream << m_bCityAdjacentFreshWater;
#endif
#ifdef SKIRM_NOFOODLOSS
	kStream << m_bNoFoodLoss;
#endif
#ifdef SKIRM_TRAIT_FRIENDLY_FOREST_DOUBLE_MOVE
	kStream << m_bFriendlyForestDoubleMove;
#endif
#ifdef SKIRM_TRAIT_ADJACENT_FRIENDLY_FORMATION_BONUS
	kStream << m_bAdjacentFriendlyFormationBonus;
#endif
#ifdef SKIRM_TRAIT_DOUBLE_SPECIALIST_UNHAPPINESS
	kStream << m_bDoubleSpecialistUnhappiness;
#endif
#ifdef SKIRM_SOVIET_TRAIT
	kStream << m_bCityCaptureProdRedistribution;
#endif
#ifdef SKIRM_TRAIT_FIRST_CAPTURE_GOLDEN_AGE
	kStream << m_bFirstCaptureGoldenAge;
#endif
#ifdef SKIRM_TRAIT_NATIONAL_WONDER_PREREQ_BUILDING_ON_TECH
	kStream << m_bFreeNationalWonderPrereqBuildingsOnTech;
#endif
	kStream << m_iExtraEmbarkMoves;
	kStream << m_iNaturalWonderFirstFinderGold;
	kStream << m_iNaturalWonderSubsequentFinderGold;
	kStream << m_iNaturalWonderYieldModifier;
	kStream << m_iNaturalWonderHappinessModifier;
	kStream << m_iNearbyImprovementCombatBonus;
	kStream << m_iNearbyImprovementBonusRange;
	kStream << m_iCultureBuildingYieldChange;
	kStream << m_iCombatBonusVsHigherTech;
	kStream << m_iCombatBonusVsLargerCiv;
	kStream << m_iLandUnitMaintenanceModifier;
	kStream << m_iNavalUnitMaintenanceModifier;
	kStream << m_iRazeSpeedModifier;
	kStream << m_iDOFGreatPersonModifier;
	kStream << m_iLuxuryHappinessRetention;
	kStream << m_iExtraHappinessPerLuxury; // NQMP GJS - New Netherlands UA
	kStream << m_iExtraSpies;
	kStream << m_iHappinessPerReligion; // NQMP GJS - New Ottoman UA
#ifdef SKIRM_OTTOMAN_UA
	kStream << m_fTrainedUnitXPPerFaithPerTurn;
#endif
	kStream << m_iUnresearchedTechBonusFromKills;
	kStream << m_iExtraFoundedCityTerritoryClaimRange;
	kStream << m_iFreeSocialPoliciesPerEra;
	kStream << m_iNumTradeRoutesModifier;
	kStream << m_iTradeRouteResourceModifier;
	kStream << m_iUniqueLuxuryCities;
	kStream << m_iUniqueLuxuryQuantity;
	kStream << m_iUniqueLuxuryCitiesPlaced;
	kStream << m_iWorkerSpeedModifier;
	kStream << m_iAfraidMinorPerTurnInfluence;
	kStream << m_iLandTradeRouteRangeBonus;
	kStream << m_iTradeReligionModifier;
	kStream << m_iTradeBuildingModifier;
#ifdef SKIRM_ICELAND_UA
	kStream << m_iSameTypeProductionModifier;
#endif
#ifdef SKIRM_TRAIT_TRAINED_UNIT_EXTRA_MOVES
	kStream << m_iTrainedUnitExtraMoves;
#endif
#ifdef SKIRM_TRAIT_EARLY_GAME_EXTRA_MOVES
	kStream << m_iEarlyGameExtraMoves;
#endif
#ifdef SKIRM_TRAIT_ENEMY_FOREST_ATTRITION
	kStream << m_iEnemyForestAttrition;
#endif
#ifdef SKIRM_TRAIT_GOLDEN_AGE_CULTURE_MODIFIER
	kStream << m_iGoldenAgeCultureModifier;
#endif
#ifdef SKIRM_TRAIT_PROPHET_FAITH_COST_MODIFIER
	kStream << m_iProphetFaithCostModifier;
#endif
#ifdef SKIRM_ENGLAND
	kStream << m_iCivilianExtraMoves;
#endif
#ifdef SKIRM_TRAIT_CIVILIAN_OWN_BORDER_EXTRA_MOVES
	kStream << m_iCivilianOwnBorderExtraMoves;
#endif
#ifdef SKIRM_TRAIT_COMBAT_MODIFIER_PER_ADJACENT_DIFFERENT_TYPE
	kStream << m_iCombatModifierPerAdjacentDifferentType;
#endif
#ifdef SKIRM_BAVARIA_UA
	kStream << m_iWonderCompletionCulturePercent;
#endif
#ifdef SKIRM_TRAIT_CULTURE_FROM_REVEALED_CAPITALS
	kStream << m_iCulturePerRevealedCapitalCulture;
#endif
#ifdef SKIRM_TRAIT_GOLD_PER_CAPITAL_PASSING_TRADE_ROUTE
	kStream << m_iGoldPerCapitalPassingTradeRoute;
	kStream << m_iGoldPerNonCapitalPassingTradeRoute;
#endif
	kStream << m_iFoodFromChops;
	kStream << m_iProdFromChops;
#ifdef SKIRM_TRAIT_WLTKD_PRODUCTION
	kStream << m_iWLTKDProductionModifier;
#endif
#ifdef SKIRM_TRAIT_WLTKD_CULTURE
	kStream << m_iWLTKDCulture;
#endif
#ifdef SKIRM_TRAIT_LUXURY_PLOT_PRODUCTION_POPULATION
	kStream << m_iLuxuryPlotProductionPopulation;
#endif
#ifdef SKIRM_MISSOURI
	kStream << m_iStarvingProductionModifier;
#endif
#ifdef SKIRM_FORTIFICATION
	kStream << m_iFortificationModifier;
#endif
#ifdef SKIRM_TRAIT_CITY_FOUND_BUILDING_PRODUCTION_BURST
	kStream << m_iCityFoundBuildingProductionBurst;
#endif

	kStream << m_bFightWellDamaged;
	kStream << m_bMoveFriendlyWoodsAsRoad;
	kStream << m_bFasterAlongRiver;
	kStream << m_bFasterInHills;
	kStream << m_bEmbarkedAllWater;
	kStream << m_bEmbarkedToLandFlatCost;
	kStream << m_bNoHillsImprovementMaintenance;
	kStream << m_bTechBoostFromCapitalScienceBuildings;
	kStream << m_bStaysAliveZeroCities;
	kStream << m_bFaithFromUnimprovedForest;
#ifdef NQ_UNIT_IMMUNE_TO_PLUNDER_FROM_TRAIT
	kStream << m_bSeaTradeRoutesArePlunderImmune;
#endif

	// NQMP GJS - New France UA begin
	kStream << m_bEarnsGreatPersonOnSlotOrGuild;
	kStream << m_bHasBuiltWritersGuild;
	kStream << m_bHasBuiltArtistsGuild;
	kStream << m_bHasBuiltMusiciansGuild;
	// NQMP GJS - New France UA end

	kStream << m_bBonusReligiousBelief;
	kStream << m_bAbleToAnnexCityStates;
	kStream << m_bCrossesMountainsAfterGreatGeneral;
	kStream << m_bMayaCalendarBonuses;

	kStream << m_iBaktunPreviousTurn;

	std::vector<MayaBonusChoice>::const_iterator it;
	kStream << m_aMayaBonusChoices.size();
#ifdef AUI_ITERATOR_POSTFIX_INCREMENT_OPTIMIZATIONS
	for (it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); ++it)
#else
	for (it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); it++)
#endif
	{
		kStream << it->m_eUnitType;
		kStream << it->m_iBaktunJustFinished;
	}

	kStream << m_bNoAnnexing;
	kStream << m_bTechFromCityConquer;
	kStream << m_bUniqueLuxuryRequiresNewArea;
	kStream << m_bRiverTradeRoad;
	kStream << m_bAngerFreeIntrusionOfCityStates;

	kStream << m_eCampGuardType;
	kStream << m_eCombatBonusImprovement;

	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iExtraYieldThreshold);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iFreeCityYield);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeStrategicResources);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeLuxuryResources); // NQMP GJS - New Netherlands UA
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldRateModifier);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeNaturalWonder);
	kStream << ArrayWrapper<int>(NUM_ROUTE_TYPES, m_iRouteMovementChange); // Skirm TraitRoad
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerTradePartner);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeIncomingTradeRoute);
#ifdef SKIRM_TRAIT_INTERNAL_TRADE_ROUTE_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iInternalTradeRouteYieldChange);
#endif
#ifdef SKIRM_TRAIT_RIVER_CITY_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iRiverCityYieldChange);
#endif
#ifdef SKIRM_TRAIT_BORDER_CIV_CITY_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iBorderCivCityYieldChange);
#endif
#ifdef SKIRM_TRAIT_GREAT_WORK_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iGreatWorkYieldChange);
#endif
#ifdef SKIRM_TRAIT_GOLD_SPENT_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iGoldSpentYieldChange);
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_YIELD_MODIFIERS
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iMajorityReligionYieldModifier);
#endif
#ifdef SKIRM_TRAIT_MAJORITY_RELIGION_POPULATION_LOSS
	kStream << m_iMajorityReligionPopulationLoss;
#endif
#ifdef SKIRM_TRAIT_FOREIGN_CONVERSION_HOLY_CITY_POPULATION
	kStream << m_iForeignConversionHolyCityPopulation;
#endif
#ifdef SKIRM_TRAIT_FIRST_TWO_EXPAND_CITIES_POPULATION
	kStream << m_iFirstTwoExpandCitiesPopulation;
#endif
#ifdef SKIRM_TRAIT_OWN_BORDER_CITY_YIELD_CHANGES
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iOwnBorderCityYieldChange);
#endif
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerImportedLuxury);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerExportedLuxury);

	CvInfosSerializationHelper::WriteHashedDataArray<TerrainTypes>(kStream, &m_iStrategicResourceQuantityModifier[0], GC.getNumTerrainInfos());
	CvInfosSerializationHelper::WriteHashedDataArray<ResourceTypes>(kStream, m_aiResourceQuantityModifier);

	kStream << m_abNoTrain.size();
	for (uint ui = 0; ui < m_abNoTrain.size(); ui++)
	{
		kStream << m_abNoTrain[ui];
	}

	//Skirm_LekmodNoBuild
	kStream << m_abNoBuild.size();
	for (uint ui = 0; ui < m_abNoBuild.size(); ui++)
	{
		kStream << m_abNoBuild[ui];
	}

	kStream << m_aFreeTraitUnits.size();
	for (uint ui = 0; ui < m_aFreeTraitUnits.size(); ui++)
	{
		kStream << m_aFreeTraitUnits[ui].m_iFreeUnit;
		kStream << m_aFreeTraitUnits[ui].m_ePrereqTech;
	}

	int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
	kStream << iNumUnitCombatClassInfos;
	for (int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
	{
		kStream << m_paiMovesChangeUnitCombat[iI];
	}
	for (int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
	{
		kStream << m_paiMaintenanceModifierUnitCombat[iI];
	}

	kStream << m_ppaaiImprovementYieldChange;
	//Skirm TraitNoFreshWater
	kStream << m_ppaaiImprovementYieldChangeNoFreshWater;
	kStream << m_ppaaiSpecialistYieldChange;
#ifdef SKIRM_TRAIT_BUILDING_CLASS_YIELD_CHANGES
	kStream << m_ppaaiBuildingClassYieldChange;
#endif
	kStream << m_ppaaiUnimprovedFeatureYieldChange;
#ifdef LEKMOD_GEORGIA
	kStream << m_ppaaiBuildingCostOverride;
#endif
	// Skirm ResourceYieldChanges
	kStream << m_ppaaiResourceYieldChange;
#ifdef SKIRM_TRAIT_TERRAIN_YIELD_CHANGES
	kStream << m_ppaaiTerrainYieldChange;
#endif
#ifdef SKIRM_TRAIT_FEATURE_YIELD_CHANGES
	kStream << m_ppaaiFeatureYieldChange;
#endif
#if defined(LEKMOD_CITY_YIELDS_TRAITS)
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_aiCapitalYieldChange);
	kStream << m_ppaaiCapitalEraYieldChange;
	kStream << m_ppaaiCapitalTechYieldChange;
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_aiCityYieldChange);
	kStream << m_ppaaiCityEraYieldChange;
	kStream << m_ppaaiCityTechYieldChange;
#endif

	kStream << (int)m_aUniqueLuxuryAreas.size();
	for (unsigned int iI = 0; iI < m_aUniqueLuxuryAreas.size(); iI++)
	{
		kStream << m_aUniqueLuxuryAreas[iI];
	}

#ifdef SKIRM_RANDOM_UA
	kStream << (int)m_eRandomGrantedTrait;
	kStream << (int)m_eRandomGrantedUUClass;
	kStream << (int)m_eRandomGrantedUUType;
	kStream << (int)m_eRandomGrantedUBClass;
	kStream << (int)m_eRandomGrantedUBType;
#endif

	kStream << m_iGreatWriterCultureModifier;
	kStream << m_iStartingDefenseUnitChange;
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iRoadConnectedCityYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iRailroadConnectedCityYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldFromKillsNearBorders);
}

// PRIVATE METHODS

/// Is there an adjacent barbarian camp that could be converted?
bool CvPlayerTraits::ConvertBarbarianCamp(CvPlot* pPlot)
{
	UnitHandle pGiftUnit;

	// Has this camp already decided not to convert?
	if(pPlot->IsBarbarianCampNotConverting())
	{
		return false;
	}

	// Roll die to see if it converts
	if(GC.getGame().getJonRandNum(100, "Barbarian Camp Conversion") < m_iLandBarbarianConversionPercent)
	{
		pPlot->setImprovementType(NO_IMPROVEMENT);

		int iNumGold = /*25*/ GC.getGOLD_FROM_BARBARIAN_CONVERSION();
		m_pPlayer->GetTreasury()->ChangeGold(iNumGold);

		// Set who last cleared the camp here
		pPlot->SetPlayerThatClearedBarbCampHere(m_pPlayer->GetID());

		// Convert the barbarian into our unit
		FAssertMsg(m_eCampGuardType < GC.getNumUnitInfos(), "Illegal camp guard unit type");
		pGiftUnit = m_pPlayer->initUnit(m_eCampGuardType, pPlot->getX(), pPlot->getY(), NO_UNITAI, NO_DIRECTION, true /*bNoMove*/);
		if (!pGiftUnit->jumpToNearestValidPlot())
			pGiftUnit->kill(false);
		else
			pGiftUnit->finishMoves();

		// Convert any extra units
		for(int iI = 0; iI < m_iLandBarbarianConversionExtraUnits; iI++)
		{
			pGiftUnit = m_pPlayer->initUnit(m_eCampGuardType, pPlot->getX(), pPlot->getY(), NO_UNITAI, NO_DIRECTION, true /*bNoMove*/);
			if (!pGiftUnit->jumpToNearestValidPlot())
				pGiftUnit->kill(false);
			else
				pGiftUnit->finishMoves();
		}

		if(GC.getLogging() && GC.getAILogging())
		{
			CvString logMsg;
			logMsg.Format("Converted barbarian camp, X: %d, Y: %d", pPlot->getX(), pPlot->getY());
			m_pPlayer->GetHomelandAI()->LogHomelandMessage(logMsg);
		}

		CvString strBuffer = GetLocalizedText("TXT_KEY_NOTIFICATION_BARB_CAMP_CONVERTS");
		CvString strSummary = GetLocalizedText("TXT_KEY_NOTIFICATION_SUMMARY_BARB_CAMP_CONVERTS");
		m_pPlayer->GetNotifications()->Add(NOTIFICATION_GENERIC, strBuffer, strSummary, pPlot->getX(), pPlot->getY(), -1);
		//Increase Stat
#ifdef STEAM_REPORTING
		if(m_pPlayer->isHuman() &&!GC.getGame().isGameMultiPlayer())
		{
			gDLL->IncrementSteamStatAndUnlock(ESTEAMSTAT_BARBSCONVERTED, 10, ACHIEVEMENT_SPECIAL_BARBARIANWARLORD);
		}
#endif
	}

	// Decided not to
	else
	{
		pPlot->SetBarbarianCampNotConverting(true);
		return false;
	}

	return true;
}

/// Is there an adjacent barbarian naval unit that could be converted?
bool CvPlayerTraits::ConvertBarbarianNavalUnit(UnitHandle pUnit)
{
	UnitHandle pGiftUnit;

	// Has this unit already decided not to convert?
	if(pUnit->IsNotConverting())
	{
		return false;
	}

	// Roll die to see if it converts
	if(GC.getGame().getJonRandNum(100, "Barbarian Naval Unit Conversion") < m_iSeaBarbarianConversionPercent)
	{
		int iNumGold = /*25*/ GC.getGOLD_FROM_BARBARIAN_CONVERSION();
		m_pPlayer->GetTreasury()->ChangeGold(iNumGold);

		// Convert the barbarian into our unit
#ifdef AUI_UNIT_FIX_GIFTED_UNITS_ARE_GIFTED_NOT_CLONED
		pGiftUnit = m_pPlayer->initUnit(pUnit->getUnitType(), pUnit->getX(), pUnit->getY(), pUnit->AI_getUnitAIType(), NO_DIRECTION, true /*bNoMove*/, false, DEFAULT_UNIT_MAP_LAYER, 0, true);
#else
		pGiftUnit = m_pPlayer->initUnit(pUnit->getUnitType(), pUnit->getX(), pUnit->getY(), pUnit->AI_getUnitAIType(), NO_DIRECTION, true /*bNoMove*/, false);
#endif
		CvAssertMsg(pGiftUnit, "GiftUnit is not assigned a valid value");
		pGiftUnit->convert(pUnit.pointer(), false);
		pGiftUnit->setupGraphical();
		pGiftUnit->finishMoves(); // No move first turn

		// Validate that the achievement is reached by a live human and active player at the same time
#ifdef STEAM_REPORTING
		if(m_pPlayer->isHuman() && !GC.getGame().isGameMultiPlayer() && m_pPlayer->getLeaderInfo().GetType() && _stricmp(m_pPlayer->getLeaderInfo().GetType(), "LEADER_SULEIMAN") == 0)
		{
			gDLL->IncrementSteamStatAndUnlock(ESTEAMSTAT_BARBSNAVALCONVERTED, 10, ACHIEVEMENT_SPECIAL_BARBARYPIRATE);
		}
#endif

		if(GC.getLogging() && GC.getAILogging())
		{
			CvString logMsg;
			logMsg.Format("Converted barbarian naval unit, X: %d, Y: %d", pUnit->getX(), pUnit->getY());
			m_pPlayer->GetHomelandAI()->LogHomelandMessage(logMsg);
		}

		CvString strBuffer = GetLocalizedText("TXT_KEY_NOTIFICATION_BARB_NAVAL_UNIT_CONVERTS");
		CvString strSummary = GetLocalizedText("TXT_KEY_NOTIFICATION_SUMMARY_BARB_NAVAL_UNIT_CONVERTS");
		m_pPlayer->GetNotifications()->Add(NOTIFICATION_GENERIC, strBuffer, strSummary, pUnit->getX(), pUnit->getY(), -1);
		return true;
	}

	// Decided not to
	else
	{
		pUnit->SetNotConverting(true);
		return false;
	}
}
