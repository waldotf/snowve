/*	-------------------------------------------------------------------------------------------------------
	© 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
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
#include "CvDatabaseUtility.h"

// Las Vegas (Traits.RandomUA): drop a civ table's own unique units and buildings, except the rows
// marked ExcludeFromRandomUA, so only the rolled ones are left.
static void SnowveClearRandomUAOverrides(CvCivilizationInfo& kCiv)
{
	const int iNumUnitClasses = GC.getNumUnitClassInfos();
	for(int iClass = 0; iClass < iNumUnitClasses; iClass++)
	{
		if(kCiv.isCivilizationUnitOverridden(iClass) && !kCiv.isCivilizationUnitExcludedFromRandomUA(iClass))
		{
			CvUnitClassInfo* pkUnitClass = GC.getUnitClassInfo((UnitClassTypes)iClass);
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
			CvBuildingClassInfo* pkBuildingClass = GC.getBuildingClassInfo((BuildingClassTypes)iClass);
			if(pkBuildingClass)
			{
				kCiv.setCivilizationBuildingOverride(iClass, pkBuildingClass->getDefaultBuildingIndex(), false);
			}
		}
	}
}

// A fresh CvCivilizationInfo for eCiv, read from the game database the way
// CvDllDatabaseUtility::PrefetchCollection fills the global table. The caller owns it.
static CvCivilizationInfo* SnowveLoadPrivateCivilizationInfo(CivilizationTypes eCiv)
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
	m_iSciencePerGreatPersonBorn(0),
	m_iNumTurnsBeforeMinorAlliesRefuseBribes(0),
	m_iGoldenAgeTileBonusFaith(0),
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
	m_iHappinessPerReligion(0), // NQMP GJS - New Ottoman UA
	m_iGreatWriterCultureModifier(0),
	m_iUnresearchedTechBonusFromKills(0),
	m_iExtraFoundedCityTerritoryClaimRange(0),
	m_iFreeSocialPoliciesPerEra(0),
	m_iNumTradeRoutesModifier(0),
	m_iTradeRouteResourceModifier(0),
	m_iUniqueLuxuryCities(0),
	m_iUniqueLuxuryQuantity(0),
	m_iSameTypeProductionModifier(0),
	m_iFoodFromChops(0),
	m_iProdFromChops(0),
	m_iCivilianParadropRange(0),
	m_iGreatWriterCultureBoost(0),
	m_iGreatWriterCultureBoostTurns(0),
	m_iStartingDefenseUnitChange(0),
	m_iStartingExploreUnitChange(0),
	m_iFriendlyTerritoryMoveChange(0),

	m_eFreeUnitPrereqTech(NO_TECH),
	m_eSequenceUnitBuildingClass(NO_BUILDINGCLASS),
	m_eSequenceUnitMarkBuilding(NO_BUILDING),
	m_eCivilianParadropPrereqTech(NO_TECH),
	m_eArchaeologicalSitesTech(NO_TECH),
	m_eFreeBuilding(NO_BUILDING),

	m_eFreeCapitalBuilding(NO_BUILDING),
	m_eConnectedCityBuilding(NO_BUILDING),
	m_eConnectedCityBuildingPrereqTech(NO_TECH),
	m_eFreeBuildingPrereqTech(NO_TECH),
	m_eCapitalFreeBuildingPrereqTech(NO_TECH),

	m_eFreeBuildingOnConquest(NO_BUILDING),
	m_eFreeCapitalBuildingOnReligion(NO_BUILDING),
	m_bFightWellDamaged(false),
	m_bMoveFriendlyWoodsAsRoad(false),
	m_bFasterAlongRiver(false),
	m_bFasterInHills(false),
	m_bEmbarkedAllWater(false),
	m_bEmbarkedToLandFlatCost(false),
	m_bNoHillsImprovementMaintenance(false),
	m_bTechBoostFromCapitalScienceBuildings(false),
	m_bStaysAliveZeroCities(false),
	m_bFoodFromForest(false),
	m_bSeaTradeRoutesArePlunderImmune(false),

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
	m_bRandomUA(false),
	m_bExcludeFromRandomUA(false),
	m_bTechFromCityConquer(false),
	m_bUniqueLuxuryRequiresNewArea(false),

	m_paiExtraYieldThreshold(NULL),
	m_paiYieldChange(NULL),
	m_paiYieldChangeStrategicResources(NULL),
	m_paiGoldSpentYieldChange(NULL),
	m_paiForeignBorderCityYieldChange(NULL),
	m_paiDomesticBorderCityYieldChange(NULL),
	m_paiRoadConnectedCityYieldChange(NULL),
	m_paiRailroadConnectedCityYieldChange(NULL),
	m_paiYieldFromKillsNearBorders(NULL),
	m_paiYieldChangeInCitiesWithReligion(NULL),
	m_paiCapitalBuildingYieldModifier(NULL),
	m_paiYieldChangeLuxuryResources(NULL), // NQMP GJS - New Netherlands UA
	m_paiYieldChangeNaturalWonder(NULL),
	m_paiYieldChangePerTradePartner(NULL),
	m_paiYieldChangeIncomingTradeRoute(NULL),
	m_paiYieldModifier(NULL),
	m_piStrategicResourceQuantityModifier(NULL),
	m_piResourceQuantityModifiers(NULL),
	m_piResourceProductionCostModifiers(NULL),
	m_pbResourceRevealInBorders(NULL),
	m_paiYieldChangePerImportedLuxury(NULL),
	m_paiYieldChangePerExportedLuxury(NULL),
	m_ppiImprovementYieldChanges(NULL),
	m_ppiSpecialistYieldChanges(NULL),
	m_ppiUnimprovedFeatureYieldChanges(NULL)
{
}

/// Destructor
CvTraitEntry::~CvTraitEntry()
{
	CvDatabaseUtility::SafeDelete2DArray(m_ppiImprovementYieldChanges);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiSpecialistYieldChanges);
	CvDatabaseUtility::SafeDelete2DArray(m_ppiUnimprovedFeatureYieldChanges);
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

/// Accessor:: science from great person spawning
int CvTraitEntry::GetSciencePerGreatPersonBorn() const
{
	return m_iSciencePerGreatPersonBorn;
}

/// Accessor:: num turns before minor allies refuse bribes
int CvTraitEntry::GetNumTurnsBeforeMinorAlliesRefuseBribes() const
{
	return m_iNumTurnsBeforeMinorAlliesRefuseBribes;
}

/// Accessor:: during golden ages, tiles that get bonus gold also get this much bonus faith
int CvTraitEntry::GetGoldenAgeTileBonusFaith() const
{
	return m_iGoldenAgeTileBonusFaith;
}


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
int CvTraitEntry::GetHappinessPerReligion() const
{
	return m_iHappinessPerReligion;
}
// NQMP GJS - New Ottoman UA end

/// Accessor: percent bonus to the Culture from a Great Writer's Political Treatise (Anglican England)
int CvTraitEntry::GetGreatWriterCultureModifier() const
{
	return m_iGreatWriterCultureModifier;
}

/// Accessor: range at which this civ's civilian units can be dropped onto coastal land, 0 if they cannot (Tonga)
int CvTraitEntry::GetCivilianParadropRange() const
{
	return m_iCivilianParadropRange;
}

/// Accessor: tech the civilian drop waits for, NO_TECH if it needs none (Tonga)
TechTypes CvTraitEntry::GetCivilianParadropPrereqTech() const
{
	return m_eCivilianParadropPrereqTech;
}

/// Accessor: tech that places the world's antiquity sites when this player's team gets it, NO_TECH if none (Japan)
TechTypes CvTraitEntry::GetArchaeologicalSitesTech() const
{
	return m_eArchaeologicalSitesTech;
}

/// Accessor: percent Culture the empire gains for a few turns when a Great Writer writes a Political Treatise (Anglican England)
int CvTraitEntry::GetGreatWriterCultureBoost() const
{
	return m_iGreatWriterCultureBoost;
}

/// Accessor: how long one of those boosts lasts, in turns at Quick speed (Anglican England)
int CvTraitEntry::GetGreatWriterCultureBoostTurns() const
{
	return m_iGreatWriterCultureBoostTurns;
}

/// Accessor: starting defensive units on top of the era's, which may be negative (Quebec)
int CvTraitEntry::GetStartingDefenseUnitChange() const
{
	return m_iStartingDefenseUnitChange;
}

/// Accessor: starting exploring units on top of the era's, which may be negative (Quebec)
int CvTraitEntry::GetStartingExploreUnitChange() const
{
	return m_iStartingExploreUnitChange;
}

/// Accessor: extra movement civilian and naval units get inside our own borders (Philippines)
int CvTraitEntry::GetFriendlyTerritoryMoveChange() const
{
	return m_iFriendlyTerritoryMoveChange;
}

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

// Kill yield cap for XML editing so no one has to yell at me to get it changed - Ashwin

int CvTraitEntry::GetKillYieldCap() const
{
	return m_iKillYieldCap;
}

int CvTraitEntry::GetSameTypeProductionModifier() const
{
	return m_iSameTypeProductionModifier;
}

int CvTraitEntry::GetFoodFromChops() const
{
	return m_iFoodFromChops;
}

int CvTraitEntry::GetProdFromChops() const
{
	return m_iProdFromChops;
}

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

/// Building kept in the Capital and every city connected to it (Zulu)
BuildingTypes CvTraitEntry::GetConnectedCityBuilding() const
{
	return m_eConnectedCityBuilding;
}

/// Tech the team needs before ConnectedCityBuilding is placed, or NO_TECH
TechTypes CvTraitEntry::GetConnectedCityBuildingPrereqTech() const
{
	return m_eConnectedCityBuildingPrereqTech;
}

/// Accessor: free building in each city conquered
BuildingTypes CvTraitEntry::GetFreeBuildingOnConquest() const
{
	return m_eFreeBuildingOnConquest;
}

/// Accessor: building the capital gets free once it comes to follow a religion (Croatia)
BuildingTypes CvTraitEntry::GetFreeCapitalBuildingOnReligion() const
{
	return m_eFreeCapitalBuildingOnReligion;
}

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
bool CvTraitEntry::IsFoodFromForest() const
{
	return m_bFoodFromForest;
}

/// Accessor: does this civ have naval trade units that are immune to plundering?
bool CvTraitEntry::IsSeaTradeRoutesArePlunderImmune() const
{
	return m_bSeaTradeRoutesArePlunderImmune;
}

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

/// Accessor: the policies this trait's holder gets (Trait_FreePolicies)
const std::vector<PolicyTypes>& CvTraitEntry::GetFreePolicies() const
{
	return m_aeFreePolicies;
}

/// Accessor: completing a building of this class in a city its owner founded brings the next sequence unit
BuildingClassTypes CvTraitEntry::GetSequenceUnitBuildingClass() const
{
	return m_eSequenceUnitBuildingClass;
}

/// Accessor: hidden building that marks a city as having given its sequence unit
BuildingTypes CvTraitEntry::GetSequenceUnitMarkBuilding() const
{
	return m_eSequenceUnitMarkBuilding;
}

/// Accessor: the unit classes of Trait_SequenceUnits, in Sequence order
const std::vector<UnitClassTypes>& CvTraitEntry::GetSequenceUnits() const
{
	return m_aeSequenceUnits;
}

/// Accessor: does this trait roll another civ's trait, unique unit and unique building at game start (Las Vegas)?
bool CvTraitEntry::IsRandomUA() const
{
	return m_bRandomUA;
}

/// Accessor: is this trait never rolled for a RandomUA civ?
bool CvTraitEntry::IsExcludeFromRandomUA() const
{
	return m_bExcludeFromRandomUA;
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

/// Accessor:: Extra yield from strategic resources
/// Accessor: yield every city gets each time the player spends a batch of Gold (Quebec)
int CvTraitEntry::GetGoldSpentYieldChange(int i) const
{
	return m_paiGoldSpentYieldChange ? m_paiGoldSpentYieldChange[i] : 0;
}

/// Accessor: yield a city gets while its territory touches another major civ's (Quebec)
int CvTraitEntry::GetForeignBorderCityYieldChange(int i) const
{
	return m_paiForeignBorderCityYieldChange ? m_paiForeignBorderCityYieldChange[i] : 0;
}

/// Accessor: yield a city gets while its territory touches one of the player's other cities (Quebec)
int CvTraitEntry::GetDomesticBorderCityYieldChange(int i) const
{
	return m_paiDomesticBorderCityYieldChange ? m_paiDomesticBorderCityYieldChange[i] : 0;
}

/// Accessor: yield a city gets for each other city a road or railroad links it to directly, until the team can
/// build railroads (Han)
int CvTraitEntry::GetRoadConnectedCityYieldChange(int i) const
{
	return m_paiRoadConnectedCityYieldChange ? m_paiRoadConnectedCityYieldChange[i] : 0;
}

/// Accessor: yield a city gets for each other city an all-railroad route links it to directly, once the team can
/// build railroads (Han)
int CvTraitEntry::GetRailroadConnectedCityYieldChange(int i) const
{
	return m_paiRailroadConnectedCityYieldChange ? m_paiRailroadConnectedCityYieldChange[i] : 0;
}

/// Accessor: flat yield for each enemy killed on or next to our territory (Han)
int CvTraitEntry::GetYieldFromKillsNearBorders(int i) const
{
	return m_paiYieldFromKillsNearBorders ? m_paiYieldFromKillsNearBorders[i] : 0;
}

int CvTraitEntry::GetYieldChangeInCitiesWithReligion(int i) const
{
	return m_paiYieldChangeInCitiesWithReligion ? m_paiYieldChangeInCitiesWithReligion[i] : 0;
}

/// Accessor: percent added to the capital's yield for each building in it (Iran)
int CvTraitEntry::GetCapitalBuildingYieldModifier(int i) const
{
	return m_paiCapitalBuildingYieldModifier ? m_paiCapitalBuildingYieldModifier[i] : 0;
}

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

/// Accessor: percent added to the Production cost of units and buildings that need this resource (Iran: Uranium)
int CvTraitEntry::GetResourceProductionCostModifier(int i) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_piResourceProductionCostModifiers ? m_piResourceProductionCostModifiers[i] : 0;
}

/// Accessor: does the player see this resource in its own territory before the tech or policy that reveals it? (Japan: antiquity sites)
bool CvTraitEntry::IsResourceRevealedInBorders(int i) const
{
	CvAssertMsg(i < GC.getNumResourceInfos(), "Index out of bounds");
	CvAssertMsg(i > -1, "Index out of bounds");
	return m_pbResourceRevealInBorders ? m_pbResourceRevealInBorders[i] : false;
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

/// Accessor:: Extra yield from an improvement
int CvTraitEntry::GetImprovementYieldChanges(ImprovementTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumImprovementInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
	return m_ppiImprovementYieldChanges ? m_ppiImprovementYieldChanges[eIndex1][eIndex2] : 0;
}

/// Accessor:: Extra yield from an improvement for each era past a given one (Trait_ImprovementYieldChangesPerEra)
const std::vector<TraitImprovementYieldPerEra>& CvTraitEntry::GetImprovementYieldChangesPerEra() const
{
	return m_aImprovementYieldChangesPerEra;
}

/// Accessor:: Extra yield from an improvement
int CvTraitEntry::GetSpecialistYieldChanges(SpecialistTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumSpecialistInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
	return m_ppiSpecialistYieldChanges ? m_ppiSpecialistYieldChanges[eIndex1][eIndex2] : 0;
}

/// Accessor:: Extra yield from an unimproved feature
int CvTraitEntry::GetUnimprovedFeatureYieldChanges(FeatureTypes eIndex1, YieldTypes eIndex2) const
{
	CvAssertMsg(eIndex1 < GC.getNumFeatureInfos(), "Index out of bounds");
	CvAssertMsg(eIndex1 > -1, "Index out of bounds");
	CvAssertMsg(eIndex2 < NUM_YIELD_TYPES, "Index out of bounds");
	CvAssertMsg(eIndex2 > -1, "Index out of bounds");
	return m_ppiUnimprovedFeatureYieldChanges ? m_ppiUnimprovedFeatureYieldChanges[eIndex1][eIndex2] : 0;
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
bool CvTraitEntry::IsObsoleteByTech(TeamTypes eTeam)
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
bool CvTraitEntry::IsEnabledByTech(TeamTypes eTeam)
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
	m_iSciencePerGreatPersonBorn			= kResults.GetInt("SciencePerGreatPersonBorn");
	m_iNumTurnsBeforeMinorAlliesRefuseBribes = kResults.GetInt("NumTurnsBeforeMinorAlliesRefuseBribes");
	m_iGoldenAgeTileBonusFaith              = kResults.GetInt("GoldenAgeTileBonusFaith");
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
	m_iExtraEmbarkMoves						= kResults.GetInt("ExtraEmbarkMoves");
	m_iNaturalWonderFirstFinderGold         = kResults.GetInt("NaturalWonderFirstFinderGold");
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
	m_iHappinessPerReligion					= kResults.GetInt("HappinessPerReligion"); // NQMP GJS - New Ottoman UA
	m_iGreatWriterCultureModifier			= kResults.GetInt("GreatWriterCultureModifier");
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
	// Ashwin: getting kill yield cap
	m_iKillYieldCap							= kResults.GetInt("KillYieldCap");
	m_iSameTypeProductionModifier			= kResults.GetInt("SameTypeProductionModifier");
	m_iFoodFromChops						= kResults.GetInt("FoodFromChops");
	m_iProdFromChops						= kResults.GetInt("ProdFromChops");
	m_iCivilianParadropRange				= kResults.GetInt("CivilianParadropRange");
	m_iGreatWriterCultureBoost				= kResults.GetInt("GreatWriterCultureBoost");
	m_iGreatWriterCultureBoostTurns			= kResults.GetInt("GreatWriterCultureBoostTurns");
	m_iStartingDefenseUnitChange			= kResults.GetInt("StartingDefenseUnitChange");
	m_iStartingExploreUnitChange			= kResults.GetInt("StartingExploreUnitChange");
	m_iFriendlyTerritoryMoveChange			= kResults.GetInt("FriendlyTerritoryMoveChange");

	const char* szTextVal = NULL;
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

	szTextVal = kResults.GetText("CivilianParadropPrereqTech");
	if(szTextVal)
	{
		m_eCivilianParadropPrereqTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("ArchaeologicalSitesTech");
	if(szTextVal)
	{
		m_eArchaeologicalSitesTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}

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

	szTextVal = kResults.GetText("ConnectedCityBuilding");
	if(szTextVal)
	{
		m_eConnectedCityBuilding = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("ConnectedCityBuildingPrereqTech");
	if(szTextVal)
	{
		m_eConnectedCityBuildingPrereqTech = (TechTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("FreeBuildingOnConquest");
	if(szTextVal)
	{
		m_eFreeBuildingOnConquest = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	szTextVal = kResults.GetText("FreeCapitalBuildingOnReligion");
	if(szTextVal)
	{
		m_eFreeCapitalBuildingOnReligion = (BuildingTypes)GC.getInfoTypeForString(szTextVal, true);
	}

	m_bFightWellDamaged = kResults.GetBool("FightWellDamaged");
	m_bMoveFriendlyWoodsAsRoad = kResults.GetBool("MoveFriendlyWoodsAsRoad");
	m_bFasterAlongRiver = kResults.GetBool("FasterAlongRiver");
	m_bFasterInHills = kResults.GetBool("FasterInHills");
	m_bEmbarkedAllWater = kResults.GetBool("EmbarkedAllWater");
	m_bEmbarkedToLandFlatCost = kResults.GetBool("EmbarkedToLandFlatCost");
	m_bNoHillsImprovementMaintenance = kResults.GetBool("NoHillsImprovementMaintenance");
	m_bTechBoostFromCapitalScienceBuildings = kResults.GetBool("TechBoostFromCapitalScienceBuildings");
	m_bStaysAliveZeroCities = kResults.GetBool("StaysAliveZeroCities");
	m_bFoodFromForest = kResults.GetBool("FoodFromForest");
	m_bSeaTradeRoutesArePlunderImmune = kResults.GetBool("SeaTradeRoutesArePlunderImmune");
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
	m_bRandomUA = kResults.GetBool("RandomUA");
	m_bExcludeFromRandomUA = kResults.GetBool("ExcludeFromRandomUA");

	//Arrays
	const char* szTraitType = GetType();
	kUtility.SetYields(m_paiExtraYieldThreshold, "Trait_ExtraYieldThresholds", "TraitType", szTraitType);

	kUtility.SetYields(m_paiYieldChange, "Trait_YieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeStrategicResources, "Trait_YieldChangesStrategicResources", "TraitType", szTraitType);
	kUtility.SetYields(m_paiGoldSpentYieldChange, "Trait_GoldSpentYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiForeignBorderCityYieldChange, "Trait_ForeignBorderCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiDomesticBorderCityYieldChange, "Trait_DomesticBorderCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiRoadConnectedCityYieldChange, "Trait_RoadConnectedCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiRailroadConnectedCityYieldChange, "Trait_RailroadConnectedCityYieldChanges", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldFromKillsNearBorders, "Trait_YieldFromKillsNearBorders", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeInCitiesWithReligion, "Trait_YieldChangesInCitiesWithReligion", "TraitType", szTraitType);
	kUtility.SetYields(m_paiCapitalBuildingYieldModifier, "Trait_CapitalBuildingYieldModifiers", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeLuxuryResources, "Trait_YieldChangesLuxuryResources", "TraitType", szTraitType); // NQMP GJS - New Netherlands UA
	kUtility.SetYields(m_paiYieldChangeNaturalWonder, "Trait_YieldChangesNaturalWonder", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangePerTradePartner, "Trait_YieldChangesPerTradePartner", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangeIncomingTradeRoute, "Trait_YieldChangesIncomingTradeRoute", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldModifier, "Trait_YieldModifiers", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangePerImportedLuxury, "Trait_YieldChangesPerImportedLuxury", "TraitType", szTraitType);
	kUtility.SetYields(m_paiYieldChangePerExportedLuxury, "Trait_YieldChangesPerExportedLuxury", "TraitType", szTraitType);

	const int iNumTerrains = GC.getNumTerrainInfos();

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
		kUtility.PopulateArrayByValue(m_piResourceProductionCostModifiers, "Resources", "Trait_ResourceProductionCostModifiers", "ResourceType", "TraitType", szTraitType, "Modifier");
		kUtility.PopulateArrayByExistence(m_pbResourceRevealInBorders, "Resources", "Trait_ResourceRevealInBorders", "ResourceType", "TraitType", szTraitType);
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
		kUtility.Initialize2DArray(m_ppiImprovementYieldChanges, "Improvements", "Yields");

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

			m_ppiImprovementYieldChanges[ImprovementID][YieldID] = yield;
		}
	}

	// Snowve: ImprovementYieldChangesPerEra (Japan's Bunkazai), read per player in CvPlayerTraits::GetImprovementYieldChange
	{
		m_aImprovementYieldChangesPerEra.clear();

		std::string strKey("Trait_ImprovementYieldChangesPerEra");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if(pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "select Improvements.ID, Yields.ID, Yield, Eras.ID from Trait_ImprovementYieldChangesPerEra inner join Improvements on Improvements.Type = ImprovementType inner join Yields on Yields.Type = YieldType inner join Eras on Eras.Type = EraType where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while(pResults->Step())
		{
			TraitImprovementYieldPerEra kEntry;
			kEntry.m_eImprovement = (ImprovementTypes)pResults->GetInt(0);
			kEntry.m_eYield = (YieldTypes)pResults->GetInt(1);
			kEntry.m_iYield = pResults->GetInt(2);
			kEntry.m_eEra = (EraTypes)pResults->GetInt(3);
			m_aImprovementYieldChangesPerEra.push_back(kEntry);
		}

		pResults->Reset();
	}

	//SpecialistYieldChanges
	{
		kUtility.Initialize2DArray(m_ppiSpecialistYieldChanges, "Specialists", "Yields");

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

			m_ppiSpecialistYieldChanges[SpecialistID][YieldID] = yield;
		}
	}

	//UnimprovedFeatureYieldChanges
	{
		kUtility.Initialize2DArray(m_ppiUnimprovedFeatureYieldChanges, "Features", "Yields");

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

			m_ppiUnimprovedFeatureYieldChanges[FeatureID][YieldID] = yield;
		}
	}

	// NoTrain
	{
		int iUnitClassLoop;
		for (iUnitClassLoop = 0; iUnitClassLoop < GC.getNumUnitClassInfos(); iUnitClassLoop++)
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

	// Trait_FreePolicies
	{
		m_aeFreePolicies.clear();

		std::string strKey("Trait_FreePolicies");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "SELECT Policies.ID FROM Trait_FreePolicies inner join Policies on Trait_FreePolicies.PolicyType = Policies.Type where TraitType = ?");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			m_aeFreePolicies.push_back((PolicyTypes)pResults->GetInt(0));
		}
	}

	// Trait_SequenceUnits, in Sequence order
	{
		m_aeSequenceUnits.clear();

		std::string strKey("Trait_SequenceUnits");
		Database::Results* pResults = kUtility.GetResults(strKey);
		if (pResults == NULL)
		{
			pResults = kUtility.PrepareResults(strKey, "SELECT UnitClasses.ID FROM Trait_SequenceUnits inner join UnitClasses on Trait_SequenceUnits.UnitClassType = UnitClasses.Type where TraitType = ? ORDER BY Trait_SequenceUnits.Sequence");
		}

		pResults->Bind(1, szTraitType);

		while (pResults->Step())
		{
			m_aeSequenceUnits.push_back((UnitClassTypes)pResults->GetInt(0));
		}
	}

	// FreeResourceXCities
	{
		// Init vector
		int iResourceLoop;
		for(iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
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
	: m_pkRandomUACivilizationInfo(NULL)
	, m_eRandomGrantedTrait(NO_TRAIT)
	, m_eRandomGrantedUUClass(NO_UNITCLASS)
	, m_eRandomGrantedUUType(NO_UNIT)
	, m_eRandomGrantedUBClass(NO_BUILDINGCLASS)
	, m_eRandomGrantedUBType(NO_BUILDING)
	, m_eRandomGrantedUICiv(NO_CIVILIZATION)
	, m_bRandomUAStartStateProcessed(false)
	, m_pTraits(NULL)
	, m_pPlayer(NULL)
{
}

/// Destructor
CvPlayerTraits::~CvPlayerTraits(void)
{
	Uninit();
	DeleteRandomUACivilizationInfo();
}

/// Initialize
void CvPlayerTraits::Init(CvTraitXMLEntries* pTraits, CvPlayer* pPlayer)
{
	// Store off the pointers to objects we'll need later
	m_pTraits = pTraits;
	m_pPlayer = pPlayer;

	// Las Vegas: forget the previous game's roll. Init() runs only from CvPlayer::reset (new game),
	// not when a tech refreshes the traits (Reset + InitPlayerTraits), which must keep the roll.
	DeleteRandomUACivilizationInfo();
	m_eRandomGrantedTrait = NO_TRAIT;
	m_eRandomGrantedUUClass = NO_UNITCLASS;
	m_eRandomGrantedUUType = NO_UNIT;
	m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
	m_eRandomGrantedUBType = NO_BUILDING;
	m_eRandomGrantedUICiv = NO_CIVILIZATION;
	m_bRandomUAStartStateProcessed = false;

	Reset();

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

	// Las Vegas: roll (or copy) the random trait, UU and UB, and count the trait as the leader's
	ApplyRandomUATrait();

	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)

	{
		if(HasTrait((TraitTypes)iI))
		{
			CvTraitEntry* trait = GC.getTraitInfo((TraitTypes)iI);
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
			m_iSciencePerGreatPersonBorn += trait->GetSciencePerGreatPersonBorn();
			m_iNumTurnsBeforeMinorAlliesRefuseBribes += trait->GetNumTurnsBeforeMinorAlliesRefuseBribes();
			m_iGoldenAgeTileBonusFaith += trait->GetGoldenAgeTileBonusFaith();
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
			m_iHappinessPerReligion += trait->GetHappinessPerReligion(); // NQMP GJS - New Ottoman UA
			m_iGreatWriterCultureModifier += trait->GetGreatWriterCultureModifier();
			m_iCivilianParadropRange += trait->GetCivilianParadropRange();
			m_iGreatWriterCultureBoost += trait->GetGreatWriterCultureBoost();
			if(trait->GetGreatWriterCultureBoostTurns() > m_iGreatWriterCultureBoostTurns)
			{
				m_iGreatWriterCultureBoostTurns = trait->GetGreatWriterCultureBoostTurns();
			}
			m_iStartingDefenseUnitChange += trait->GetStartingDefenseUnitChange();
			m_iStartingExploreUnitChange += trait->GetStartingExploreUnitChange();
			m_iFriendlyTerritoryMoveChange += trait->GetFriendlyTerritoryMoveChange();
			if(trait->GetCivilianParadropPrereqTech() != NO_TECH)
			{
				m_eCivilianParadropPrereqTech = trait->GetCivilianParadropPrereqTech();
			}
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
			m_iKillYieldCap += trait->GetKillYieldCap();
			m_iSameTypeProductionModifier += trait->GetSameTypeProductionModifier();
			m_iFoodFromChops += trait->GetFoodFromChops();
			m_iProdFromChops += trait->GetProdFromChops();

			if(trait->IsFightWellDamaged())
			{
				m_bFightWellDamaged = true;
				// JON: Changing the way this works. Above line can/should probably be removed at some point
				int iWoundedUnitDamageMod = /*-50*/ GC.getTRAIT_WOUNDED_DAMAGE_MOD();
				m_pPlayer->ChangeWoundedUnitDamageMod(iWoundedUnitDamageMod);
			}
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
			if(trait->IsFoodFromForest())
			{
				m_bFoodFromForest = true;
			}
			if(trait->IsSeaTradeRoutesArePlunderImmune())
			{
				m_bSeaTradeRoutesArePlunderImmune = true;
			}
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
				m_iYieldChangeStrategicResources[iYield] = trait->GetYieldChangeStrategicResources(iYield);
				m_iGoldSpentYieldChange[iYield] = trait->GetGoldSpentYieldChange(iYield);
				m_iForeignBorderCityYieldChange[iYield] = trait->GetForeignBorderCityYieldChange(iYield);
				m_iDomesticBorderCityYieldChange[iYield] = trait->GetDomesticBorderCityYieldChange(iYield);
				m_iRoadConnectedCityYieldChange[iYield] = trait->GetRoadConnectedCityYieldChange(iYield);
				m_iRailroadConnectedCityYieldChange[iYield] = trait->GetRailroadConnectedCityYieldChange(iYield);
				m_iYieldFromKillsNearBorders[iYield] = trait->GetYieldFromKillsNearBorders(iYield);
				m_iYieldChangeInCitiesWithReligion[iYield] = trait->GetYieldChangeInCitiesWithReligion(iYield);
				m_iCapitalBuildingYieldModifier[iYield] = trait->GetCapitalBuildingYieldModifier(iYield);
				m_iYieldChangeLuxuryResources[iYield] = trait->GetYieldChangeLuxuryResources(iYield); // NQMP GJS - New Netherlands UA
				m_iYieldChangeNaturalWonder[iYield] = trait->GetYieldChangeNaturalWonder(iYield);
				m_iYieldChangePerTradePartner[iYield] = trait->GetYieldChangePerTradePartner(iYield);
				m_iYieldChangeIncomingTradeRoute[iYield] = trait->GetYieldChangeIncomingTradeRoute(iYield);
				m_iYieldRateModifier[iYield] = trait->GetYieldModifier(iYield);
				m_iYieldChangePerImportedLuxury[iYield] = trait->GetYieldChangePerImportedLuxury(iYield);
				m_iYieldChangePerExportedLuxury[iYield] = trait->GetYieldChangePerExportedLuxury(iYield);

				for(int iFeatureLoop = 0; iFeatureLoop < GC.getNumFeatureInfos(); iFeatureLoop++)
				{
					int iChange = trait->GetUnimprovedFeatureYieldChanges((FeatureTypes)iFeatureLoop, (YieldTypes)iYield);
					if(iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop];
						yields[iYield] = (m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop][iYield] + iChange);
						m_ppaaiUnimprovedFeatureYieldChange[iFeatureLoop] = yields;
					}
				}

				for(int iImprovementLoop = 0; iImprovementLoop < GC.getNumImprovementInfos(); iImprovementLoop++)
				{
					int iChange = trait->GetImprovementYieldChanges((ImprovementTypes)iImprovementLoop, (YieldTypes)iYield);
					if(iChange > 0)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiImprovementYieldChange[iImprovementLoop];
						yields[iYield] = (m_ppaaiImprovementYieldChange[iImprovementLoop][iYield] + iChange);
						m_ppaaiImprovementYieldChange[iImprovementLoop] = yields;
					}
				}

				for(int iSpecialistLoop = 0; iSpecialistLoop < GC.getNumSpecialistInfos(); iSpecialistLoop++)
				{
					int iChange = trait->GetSpecialistYieldChanges((SpecialistTypes)iSpecialistLoop, (YieldTypes)iYield);
					if(iChange > 0)
					if(true)
					{
						Firaxis::Array<int, NUM_YIELD_TYPES> yields = m_ppaaiSpecialistYieldChange[iSpecialistLoop];
						yields[iYield] = (m_ppaaiSpecialistYieldChange[iSpecialistLoop][iYield] + iChange);
						m_ppaaiSpecialistYieldChange[iSpecialistLoop] = yields;
					} 
				}
			}
			CvAssert(GC.getNumTerrainInfos() <= NUM_TERRAIN_TYPES);
			for(int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
			{
				m_iStrategicResourceQuantityModifier[iTerrain] = trait->GetStrategicResourceQuantityModifier(iTerrain);
			}

			for(int iResource = 0; iResource < GC.getNumResourceInfos(); iResource++)
			{
				m_aiResourceQuantityModifier[iResource] = trait->GetResourceQuantityModifier(iResource);
			}

			for (int iUnitClass = 0; iUnitClass < GC.getNumUnitClassInfos(); iUnitClass++)
			{
				m_abNoTrain[iUnitClass] = trait->NoTrain((UnitClassTypes)iUnitClass);
			}

			FreeTraitUnit traitUnit;
			traitUnit.m_iFreeUnit = (UnitTypes)trait->GetFreeUnitClassType();
			if(traitUnit.m_iFreeUnit != NO_UNITCLASS)
			{
				traitUnit.m_ePrereqTech = trait->GetFreeUnitPrereqTech();
				m_aFreeTraitUnits.push_back(traitUnit);
			}

			m_eCombatBonusImprovement = trait->GetCombatBonusImprovement();

			int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
			for(int jJ= 0; jJ < iNumUnitCombatClassInfos; jJ++)
			{
				m_paiMovesChangeUnitCombat[jJ] += trait->GetMovesChangeUnitCombat(jJ);
				m_paiMaintenanceModifierUnitCombat[jJ] += trait->GetMaintenanceModifierUnitCombat(jJ);
			}

			for(int iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
			{
				FreeResourceXCities temp = trait->GetFreeResourceXCities((ResourceTypes)iResourceLoop);
				if(temp.m_iResourceQuantity > 0)
				{
					m_aFreeResourceXCities[iResourceLoop] = temp;
				}
			}
		}
	}
}

/// Deallocate memory created in initialize
void CvPlayerTraits::Uninit()
{
	m_aiResourceQuantityModifier.clear();
	m_abNoTrain.clear();
	m_paiMovesChangeUnitCombat.clear();
	m_paiMaintenanceModifierUnitCombat.clear();
	m_ppaaiImprovementYieldChange.clear();
	m_ppaaiSpecialistYieldChange.clear();
	m_ppaaiUnimprovedFeatureYieldChange.clear();
	m_aFreeResourceXCities.clear();
}

/// Does any of this player's traits pay out yields for Gold spent?
bool CvPlayerTraits::IsAnyGoldSpentYieldChange() const
{
	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		if(m_iGoldSpentYieldChange[iYield] != 0)
		{
			return true;
		}
	}

	return false;
}

/// Does any of this player's traits change yields in cities that touch a border?
bool CvPlayerTraits::IsAnyBorderCityYieldChange() const
{
	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		if(m_iForeignBorderCityYieldChange[iYield] != 0 || m_iDomesticBorderCityYieldChange[iYield] != 0)
		{
			return true;
		}
	}

	return false;
}

/// Does any of this player's traits pay cities for a road or railroad to another city?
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

/// Does any of this player's traits pay cities for an all-railroad route to another city?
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
	m_iSciencePerGreatPersonBorn = 0;
	m_iNumTurnsBeforeMinorAlliesRefuseBribes = 0;
	m_iGoldenAgeTileBonusFaith = 0;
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
	m_iHappinessPerReligion = 0; // NQMP GJS - New Ottoman UA
	m_iGreatWriterCultureModifier = 0;
	m_iCivilianParadropRange = 0;
	m_eCivilianParadropPrereqTech = NO_TECH;
	m_iGreatWriterCultureBoost = 0;
	m_iGreatWriterCultureBoostTurns = 0;
	m_iStartingDefenseUnitChange = 0;
	m_iStartingExploreUnitChange = 0;
	m_iFriendlyTerritoryMoveChange = 0;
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
	m_iKillYieldCap = 0;
	m_iSameTypeProductionModifier = 0;
	m_iFoodFromChops = 0;
	m_iProdFromChops = 0;

	m_bFightWellDamaged = false;
	m_bMoveFriendlyWoodsAsRoad = false;
	m_bFasterAlongRiver = false;
	m_bFasterInHills = false;
	m_bEmbarkedAllWater = false;
	m_bEmbarkedToLandFlatCost = false;
	m_bNoHillsImprovementMaintenance = false;
	m_bTechBoostFromCapitalScienceBuildings = false;
	m_bStaysAliveZeroCities = false;
	m_bFoodFromForest = false;
	m_bSeaTradeRoutesArePlunderImmune = false;
	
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
	m_ppaaiSpecialistYieldChange.clear();
	m_ppaaiSpecialistYieldChange.resize(GC.getNumSpecialistInfos());
	m_ppaaiUnimprovedFeatureYieldChange.clear();
	m_ppaaiUnimprovedFeatureYieldChange.resize(GC.getNumFeatureInfos());

	Firaxis::Array< int, NUM_YIELD_TYPES > yield;
	for(unsigned int j = 0; j < NUM_YIELD_TYPES; ++j)
	{
		yield[j] = 0;
	}

	for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
	{
		m_iExtraYieldThreshold[iYield] = 0;
		m_iFreeCityYield[iYield] = 0;
		m_iYieldChangeStrategicResources[iYield] = 0;
		m_iGoldSpentYieldChange[iYield] = 0;
		m_iForeignBorderCityYieldChange[iYield] = 0;
		m_iDomesticBorderCityYieldChange[iYield] = 0;
		m_iRoadConnectedCityYieldChange[iYield] = 0;
		m_iRailroadConnectedCityYieldChange[iYield] = 0;
		m_iYieldFromKillsNearBorders[iYield] = 0;
		m_iYieldChangeInCitiesWithReligion[iYield] = 0;
		m_iCapitalBuildingYieldModifier[iYield] = 0;
		m_iYieldChangeLuxuryResources[iYield] = 0; // NQMP GJS - New Netherlands UA
		m_iYieldChangeNaturalWonder[iYield] = 0;
		m_iYieldChangePerTradePartner[iYield] = 0;
		m_iYieldChangeIncomingTradeRoute[iYield] = 0;
		m_iYieldRateModifier[iYield] = 0;
		m_iYieldChangePerImportedLuxury[iYield] = 0;
		m_iYieldChangePerExportedLuxury[iYield] = 0;

		for(int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
		{
			m_ppaaiImprovementYieldChange[iImprovement] = yield;
		}
		for(int iSpecialist = 0; iSpecialist < GC.getNumSpecialistInfos(); iSpecialist++)
		{
			m_ppaaiSpecialistYieldChange[iSpecialist] = yield;
		}
		for(int iFeature = 0; iFeature < GC.getNumFeatureInfos(); iFeature++)
		{
			m_ppaaiUnimprovedFeatureYieldChange[iFeature] = yield;
		}
	}

	for(int iTerrain = 0; iTerrain < GC.getNumTerrainInfos(); iTerrain++)
	{
		m_iStrategicResourceQuantityModifier[iTerrain] = 0;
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

	m_aFreeTraitUnits.clear();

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
bool CvPlayerTraits::HasTrait(TraitTypes eTrait) const
{
	CvAssert(m_pPlayer);

	if(m_pPlayer != NULL)
	{
		CvAssertMsg((m_pPlayer->getLeaderType() >= 0), "getLeaderType() is less than zero");
		CvAssertMsg((eTrait >= 0), "eTrait is less than zero");
		const bool bLeaderHasTrait = m_pPlayer->getLeaderInfo().hasTrait(eTrait) || (eTrait == m_eRandomGrantedTrait && m_eRandomGrantedTrait != NO_TRAIT);
		return bLeaderHasTrait && !m_pTraits->GetEntry(eTrait)->IsObsoleteByTech(m_pPlayer->getTeam()) && m_pTraits->GetEntry(eTrait)->IsEnabledByTech(m_pPlayer->getTeam());
	}
	else
	{
		return false;
	}
}

/// Give the player the policies of its traits (Trait_FreePolicies) that it does not have yet. These are
/// the hidden "dummy" policies that carry part of a civ's UA. Keyed on the trait, so Las Vegas gets them
/// with a rolled trait. Called once the game is set up (CvPlayer::initFreeState) and after a tech refreshes
/// the traits (CvTeam), for a trait with a PrereqTech; never taken away. Like the Lua GiveDummyPolicy it
/// replaced, a granted policy counts as a free one, so it does not raise the cost of the next policy.
void CvPlayerTraits::GrantFreePolicies()
{
	if(m_pPlayer == NULL || m_pTraits == NULL || m_pPlayer->GetPlayerPolicies() == NULL)
	{
		return;
	}

	bool bGranted = false;
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		const TraitTypes eTrait = (TraitTypes)iI;
		CvTraitEntry* pkTrait = m_pTraits->GetEntry(eTrait);
		if(pkTrait == NULL || pkTrait->GetFreePolicies().empty() || !HasTrait(eTrait))
		{
			continue;
		}

		const std::vector<PolicyTypes>& aePolicies = pkTrait->GetFreePolicies();
		for(size_t i = 0; i < aePolicies.size(); ++i)
		{
			const PolicyTypes ePolicy = aePolicies[i];
			if(ePolicy != NO_POLICY && !m_pPlayer->GetPlayerPolicies()->HasPolicy(ePolicy))
			{
				m_pPlayer->ChangeNumFreePoliciesEver(1);
				m_pPlayer->setHasPolicy(ePolicy, true);
				bGranted = true;
			}
		}
	}

	if(bGranted)
	{
		m_pPlayer->DoUpdateNextPolicyCost();
	}
}

/// Knights of the Round Table: the sequence units of the first of the player's traits whose SequenceUnitBuildingClass
/// is eBuildingClass (HasTrait, so Las Vegas' rolled trait counts); false when none has it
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

// LAS VEGAS (Traits.RandomUA)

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

CivilizationTypes CvPlayerTraits::GetRandomGrantedUICivilization() const
{
	return m_eRandomGrantedUICiv;
}

/// Has this player's random trait, UU and UB been settled for this game?
bool CvPlayerTraits::IsRandomUARolled() const
{
	return m_bRandomUAStartStateProcessed;
}

CvCivilizationInfo* CvPlayerTraits::GetRandomUACivilizationInfo() const
{
	return m_pkRandomUACivilizationInfo;
}

/// Has this player a civ table to read? An empty slot (NO_CIVILIZATION) has none, and
/// CvPlayer::getCivilizationInfo() then dereferences NULL. Lua reaches empty slots through
/// pairs(Players): 9.3.5 crashed every client at turn 0 that way (CaliforniaSiliconYieldsTech).
bool CvPlayerTraits::HasCivilizationInfo() const
{
	return m_pkRandomUACivilizationInfo != NULL || GC.getCivilizationInfo(m_pPlayer->getCivilizationType()) != NULL;
}

/// The unit this player builds for eClass (its civ table, with the random UU written into it)
UnitTypes CvPlayerTraits::GetEffectiveCivilizationUnit(UnitClassTypes eClass) const
{
	if(m_pPlayer == NULL || eClass == NO_UNITCLASS || !HasCivilizationInfo())
	{
		return NO_UNIT;
	}
	return (UnitTypes)m_pPlayer->getCivilizationInfo().getCivilizationUnits(eClass);
}

/// The building this player builds for eClass (its civ table, with the random UB written into it)
BuildingTypes CvPlayerTraits::GetEffectiveCivilizationBuilding(BuildingClassTypes eClass) const
{
	if(m_pPlayer == NULL || eClass == NO_BUILDINGCLASS || !HasCivilizationInfo())
	{
		return NO_BUILDING;
	}
	return (BuildingTypes)m_pPlayer->getCivilizationInfo().getCivilizationBuildings(eClass);
}

/// May this player build eImprovement? Every improvement that is not civ-unique, its own civ's unique ones,
/// and for Las Vegas the unique ones of the civ it rolled, except those marked ExcludeFromRandomUA.
bool CvPlayerTraits::IsCivImprovementAllowed(ImprovementTypes eImprovement) const
{
	if(eImprovement == NO_IMPROVEMENT)
	{
		return true;
	}
	CvImprovementEntry* pkEntry = GC.getImprovementInfo(eImprovement);
	if(pkEntry == NULL || !pkEntry->IsSpecificCivRequired())
	{
		return true;
	}
	const CivilizationTypes eCiv = pkEntry->GetRequiredCivilization();
	if(m_pPlayer != NULL && eCiv == m_pPlayer->getCivilizationType())
	{
		return true;
	}
	return m_eRandomGrantedUICiv != NO_CIVILIZATION && eCiv == m_eRandomGrantedUICiv && !pkEntry->IsExcludeFromRandomUA();
}

void CvPlayerTraits::DeleteRandomUACivilizationInfo()
{
	if(m_pkRandomUACivilizationInfo != NULL)
	{
		delete m_pkRandomUACivilizationInfo;
		m_pkRandomUACivilizationInfo = NULL;
	}
}

/// Build (once) this player's own copy of its civ table and write the random UU and UB into it.
/// With the picks in the shared GC table, two players of one civ would get each other's units
/// through every path that reads getCivilizationInfo() (upgrades, free units, great people...).
void CvPlayerTraits::RefreshRandomUACivilizationInfo()
{
	if(m_pPlayer == NULL)
	{
		return;
	}

	if(m_eRandomGrantedTrait == NO_TRAIT && m_eRandomGrantedUUType == NO_UNIT && m_eRandomGrantedUBType == NO_BUILDING && m_pkRandomUACivilizationInfo == NULL)
	{
		return;
	}

	if(m_pkRandomUACivilizationInfo == NULL)
	{
		m_pkRandomUACivilizationInfo = SnowveLoadPrivateCivilizationInfo(m_pPlayer->getCivilizationType());
		if(m_pkRandomUACivilizationInfo == NULL)
		{
			CvAssertMsg(false, "Las Vegas: could not load the player's own civilization info");
			return;
		}
	}

	CvCivilizationInfo& kCiv = *m_pkRandomUACivilizationInfo;
	SnowveClearRandomUAOverrides(kCiv);

	if(m_eRandomGrantedUUClass != NO_UNITCLASS && m_eRandomGrantedUUType != NO_UNIT)
	{
		kCiv.setCivilizationUnitOverride(m_eRandomGrantedUUClass, m_eRandomGrantedUUType, true);
	}

	if(m_eRandomGrantedUBClass != NO_BUILDINGCLASS && m_eRandomGrantedUBType != NO_BUILDING)
	{
		kCiv.setCivilizationBuildingOverride(m_eRandomGrantedUBClass, m_eRandomGrantedUBType, true);
	}

	// The rolled trait's civ: its free buildings (often the hidden building carrying the UA), free techs and
	// free units, not its unit swaps. Adding them twice changes nothing, so this may run on every refresh.
	if(m_eRandomGrantedTrait != NO_TRAIT)
	{
		for(int iCiv = 0; iCiv < GC.getNumCivilizationInfos(); iCiv++)
		{
			const CvCivilizationInfo* pkSourceCiv = GC.getCivilizationInfo((CivilizationTypes)iCiv);
			if(pkSourceCiv == NULL || !pkSourceCiv->isPlayable() || iCiv == (int)m_pPlayer->getCivilizationType())
			{
				continue;
			}

			for(int iLeader = 0; iLeader < GC.getNumLeaderHeadInfos(); iLeader++)
			{
				CvLeaderHeadInfo* pkLeader = GC.getLeaderHeadInfo((LeaderHeadTypes)iLeader);
				if(pkSourceCiv->isLeaders(iLeader) && pkLeader != NULL && pkLeader->hasTrait(m_eRandomGrantedTrait))
				{
					kCiv.AddFreeItemsFrom(*pkSourceCiv);
					break;
				}
			}
		}
	}
}

/// Count the random trait as one of the leader's (m_vLeaderHasTrait, m_vPotentiallyActiveLeaderTraits)
void CvPlayerTraits::AddRandomGrantedTraitToLeaderTraits()
{
	if(m_eRandomGrantedTrait == NO_TRAIT || m_eRandomGrantedTrait >= (int)m_vLeaderHasTrait.size())
	{
		return;
	}

	m_vLeaderHasTrait[m_eRandomGrantedTrait] = true;
	if(std::find(m_vPotentiallyActiveLeaderTraits.begin(), m_vPotentiallyActiveLeaderTraits.end(), m_eRandomGrantedTrait) == m_vPotentiallyActiveLeaderTraits.end())
	{
		m_vPotentiallyActiveLeaderTraits.push_back(m_eRandomGrantedTrait);
	}
}

/// Is eTrait the trait of a leader of a playable civilization?
bool CvPlayerTraits::IsTraitOfPlayableCiv(TraitTypes eTrait)
{
	if(eTrait == NO_TRAIT)
	{
		return false;
	}

	for(int iCiv = 0; iCiv < GC.getNumCivilizationInfos(); iCiv++)
	{
		const CvCivilizationInfo* pkCiv = GC.getCivilizationInfo((CivilizationTypes)iCiv);
		if(pkCiv == NULL || !pkCiv->isPlayable())
		{
			continue;
		}

		for(int iLeader = 0; iLeader < GC.getNumLeaderHeadInfos(); iLeader++)
		{
			if(!pkCiv->isLeaders(iLeader))
			{
				continue;
			}
			CvLeaderHeadInfo* pkLeader = GC.getLeaderHeadInfo((LeaderHeadTypes)iLeader);
			if(pkLeader != NULL && pkLeader->hasTrait(eTrait))
			{
				return true;
			}
		}
	}

	return false;
}

/// Las Vegas' mirror partner of a player: the other player of its slot pair (0 and 1, 2 and 3, ...), the
/// lobby's default teams' pairs (slots 1, 3, 5... in one team, 2, 4, 6... in the other). Only major civ IDs.
PlayerTypes CvPlayerTraits::GetRandomUAMirrorPartner(PlayerTypes ePlayer)
{
	if(ePlayer < 0 || ePlayer >= MAX_MAJOR_CIVS)
	{
		return NO_PLAYER;
	}
	const int iPartner = ((int)ePlayer) ^ 1;
	return (iPartner < MAX_MAJOR_CIVS) ? (PlayerTypes)iPartner : NO_PLAYER;
}

/// Las Vegas: at game start roll another civ's trait, then two of the three kinds of unique (unit,
/// building, one civ's improvements; which two is rolled too), from the playable civs, leaving out
/// RandomUA traits and rows marked ExcludeFromRandomUA. Mirrored by slot pair (players 0 and 1, 2 and 3,
/// ...): a Las Vegas player whose partner (GetRandomUAMirrorPartner) is also Las Vegas and has a lower ID
/// copies the partner's roll instead; every other Las Vegas player rolls its own, so different pairs can
/// get different rolls. Players are initialised in ID order (CvGame::InitPlayers), so a lower ID has
/// already rolled for this game, and a higher ID may still hold the previous game's roll: only a
/// lower-ID partner is copied from.
/// Runs from every InitPlayerTraits (each tech refreshes the traits); after the first it only reapplies.
void CvPlayerTraits::ApplyRandomUATrait()
{
	if(m_pPlayer == NULL || m_pTraits == NULL || !m_pPlayer->isMajorCiv() || !m_pPlayer->isAlive())
	{
		return;
	}

	bool bRandomUA = false;
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		if(m_pPlayer->getLeaderInfo().hasTrait(iI))
		{
			const CvTraitEntry* pkTrait = m_pTraits->GetEntry(iI);
			if(pkTrait != NULL && pkTrait->IsRandomUA())
			{
				bRandomUA = true;
				break;
			}
		}
	}

	if(!bRandomUA || GC.getCivilizationInfo(m_pPlayer->getCivilizationType()) == NULL)
	{
		return;
	}

	if(!m_bRandomUAStartStateProcessed)
	{
		m_bRandomUAStartStateProcessed = true;

		DeleteRandomUACivilizationInfo();
		m_eRandomGrantedTrait = NO_TRAIT;
		m_eRandomGrantedUUClass = NO_UNITCLASS;
		m_eRandomGrantedUUType = NO_UNIT;
		m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
		m_eRandomGrantedUBType = NO_BUILDING;
		m_eRandomGrantedUICiv = NO_CIVILIZATION;

		// Mirror: take the roll of the slot partner (0 and 1, 2 and 3, ...) if it is a Las Vegas that has
		// already rolled, i.e. has the lower ID. Otherwise roll, and a higher-ID partner copies this one.
		bool bCopied = false;
		const PlayerTypes ePartner = GetRandomUAMirrorPartner(m_pPlayer->GetID());
		if(ePartner != NO_PLAYER && ePartner < m_pPlayer->GetID())
		{
			CvPlayer& kOther = GET_PLAYER(ePartner);
			const CvPlayerTraits* pkOtherTraits = kOther.GetPlayerTraits();
			if(!kOther.isAlive() || !kOther.isMajorCiv() || kOther.getCivilizationType() != m_pPlayer->getCivilizationType() ||
				pkOtherTraits == NULL || !pkOtherTraits->IsRandomUARolled())
			{
				pkOtherTraits = NULL;
			}
			if(pkOtherTraits != NULL)
			{
				m_eRandomGrantedTrait = pkOtherTraits->GetRandomGrantedTrait();
				m_eRandomGrantedUUClass = pkOtherTraits->GetRandomGrantedUUClass();
				m_eRandomGrantedUUType = pkOtherTraits->GetRandomGrantedUUType();
				m_eRandomGrantedUBClass = pkOtherTraits->GetRandomGrantedUBClass();
				m_eRandomGrantedUBType = pkOtherTraits->GetRandomGrantedUBType();
				m_eRandomGrantedUICiv = pkOtherTraits->GetRandomGrantedUICivilization();
				bCopied = true;
			}
		}

		if(!bCopied)
		{
			// Trait
			std::vector<TraitTypes> vTraitCandidates;
			for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
			{
				const TraitTypes eTrait = (TraitTypes)iI;
				const CvTraitEntry* pkTrait = m_pTraits->GetEntry(eTrait);
				if(pkTrait == NULL || pkTrait->IsRandomUA() || pkTrait->IsExcludeFromRandomUA() || m_pPlayer->getLeaderInfo().hasTrait(eTrait))
				{
					continue;
				}
				if(IsTraitOfPlayableCiv(eTrait))
				{
					vTraitCandidates.push_back(eTrait);
				}
			}
			if(!vTraitCandidates.empty())
			{
				m_eRandomGrantedTrait = vTraitCandidates[GC.getGame().getJonRandNum((int)vTraitCandidates.size(), "Las Vegas trait pick")];
			}

			// Two of the three kinds of unique: 0 = unit and building, 1 = improvement and unit,
			// 2 = improvement and building
			const int iKinds = GC.getGame().getJonRandNum(3, "Las Vegas unique kinds");
			const bool bRollUnit = (iKinds != 2);
			const bool bRollBuilding = (iKinds != 1);
			const bool bRollImprovement = (iKinds != 0);

			// Unique unit and unique building, each counted once even when two civs share it
			std::vector< std::pair<UnitClassTypes, UnitTypes> > vUnitCandidates;
			std::vector< std::pair<BuildingClassTypes, BuildingTypes> > vBuildingCandidates;
			for(int iCiv = 0; iCiv < GC.getNumCivilizationInfos(); iCiv++)
			{
				const CvCivilizationInfo* pkLoopCiv = GC.getCivilizationInfo((CivilizationTypes)iCiv);
				if(pkLoopCiv == NULL || !pkLoopCiv->isPlayable() || iCiv == (int)m_pPlayer->getCivilizationType())
				{
					continue;
				}

				for(int iClass = 0; iClass < GC.getNumUnitClassInfos(); iClass++)
				{
					if(!pkLoopCiv->isCivilizationUnitOverridden(iClass) || pkLoopCiv->isCivilizationUnitExcludedFromRandomUA(iClass))
					{
						continue;
					}
					const UnitTypes eUnit = (UnitTypes)pkLoopCiv->getCivilizationUnits(iClass);
					const std::pair<UnitClassTypes, UnitTypes> kPick((UnitClassTypes)iClass, eUnit);
					if(eUnit != NO_UNIT && std::find(vUnitCandidates.begin(), vUnitCandidates.end(), kPick) == vUnitCandidates.end())
					{
						vUnitCandidates.push_back(kPick);
					}
				}

				for(int iClass = 0; iClass < GC.getNumBuildingClassInfos(); iClass++)
				{
					if(!pkLoopCiv->isCivilizationBuildingOverridden(iClass) || pkLoopCiv->isCivilizationBuildingExcludedFromRandomUA(iClass))
					{
						continue;
					}
					const BuildingTypes eBuilding = (BuildingTypes)pkLoopCiv->getCivilizationBuildings(iClass);
					const std::pair<BuildingClassTypes, BuildingTypes> kPick((BuildingClassTypes)iClass, eBuilding);
					if(eBuilding != NO_BUILDING && std::find(vBuildingCandidates.begin(), vBuildingCandidates.end(), kPick) == vBuildingCandidates.end())
					{
						vBuildingCandidates.push_back(kPick);
					}
				}
			}
			if(bRollUnit && !vUnitCandidates.empty())
			{
				const int iUU = GC.getGame().getJonRandNum((int)vUnitCandidates.size(), "Las Vegas unique unit pick");
				m_eRandomGrantedUUClass = vUnitCandidates[iUU].first;
				m_eRandomGrantedUUType = vUnitCandidates[iUU].second;
			}
			if(bRollBuilding && !vBuildingCandidates.empty())
			{
				const int iUB = GC.getGame().getJonRandNum((int)vBuildingCandidates.size(), "Las Vegas unique building pick");
				m_eRandomGrantedUBClass = vBuildingCandidates[iUB].first;
				m_eRandomGrantedUBType = vBuildingCandidates[iUB].second;
			}

			// Unique improvements: a playable civ with at least one not marked ExcludeFromRandomUA. The roll
			// gives all of that civ's (the Netherlands' Polder and its water Polder come together).
			if(bRollImprovement)
			{
				std::vector<CivilizationTypes> vImprovementCivCandidates;
				for(int iImprovement = 0; iImprovement < GC.getNumImprovementInfos(); iImprovement++)
				{
					const CvImprovementEntry* pkImprovement = GC.getImprovementInfo((ImprovementTypes)iImprovement);
					if(pkImprovement == NULL || !pkImprovement->IsSpecificCivRequired() || pkImprovement->IsExcludeFromRandomUA())
					{
						continue;
					}
					const CivilizationTypes eImprovementCiv = pkImprovement->GetRequiredCivilization();
					if(eImprovementCiv == NO_CIVILIZATION || eImprovementCiv == m_pPlayer->getCivilizationType())
					{
						continue;
					}
					const CvCivilizationInfo* pkImprovementCiv = GC.getCivilizationInfo(eImprovementCiv);
					if(pkImprovementCiv != NULL && pkImprovementCiv->isPlayable() &&
						std::find(vImprovementCivCandidates.begin(), vImprovementCivCandidates.end(), eImprovementCiv) == vImprovementCivCandidates.end())
					{
						vImprovementCivCandidates.push_back(eImprovementCiv);
					}
				}
				if(!vImprovementCivCandidates.empty())
				{
					m_eRandomGrantedUICiv = vImprovementCivCandidates[GC.getGame().getJonRandNum((int)vImprovementCivCandidates.size(), "Las Vegas unique improvement pick")];
				}
			}
		}
	}

	RefreshRandomUACivilizationInfo();
	if(m_pPlayer->GetPlayerTechs() != NULL)
	{
		m_pPlayer->GetPlayerTechs()->RefreshCivTechUniqueCaches();
	}
	AddRandomGrantedTraitToLeaderTraits();
}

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

	int iYield = m_ppaaiImprovementYieldChange[(int)eImprovement][(int)eYield];

	// Snowve: Trait_ImprovementYieldChangesPerEra, read from the traits each time (nothing saved); the plots are
	// refreshed when the era changes (CvTeam::SetCurrentEra).
	const int iEra = (int)m_pPlayer->GetCurrentEra();
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo == NULL || !HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			continue;
		}
		const std::vector<TraitImprovementYieldPerEra>& aPerEra = pkTraitInfo->GetImprovementYieldChangesPerEra();
		for(size_t iJ = 0; iJ < aPerEra.size(); iJ++)
		{
			const TraitImprovementYieldPerEra& kEntry = aPerEra[iJ];
			if(kEntry.m_eImprovement == eImprovement && kEntry.m_eYield == eYield && iEra > (int)kEntry.m_eEra)
			{
				iYield += (iEra - (int)kEntry.m_eEra) * kEntry.m_iYield;
			}
		}
	}

	return iYield;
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
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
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

/// Building the capital gets free once it comes to follow a religion (Croatia)
BuildingTypes CvPlayerTraits::GetFreeCapitalBuildingOnReligion() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			if(pkTraitInfo->GetFreeCapitalBuildingOnReligion() != NO_BUILDING)
			{
				return pkTraitInfo->GetFreeCapitalBuildingOnReligion();
			}
		}
	}

	return NO_BUILDING;
}

/// Percent added to the Production cost of a unit or building that needs eResource (Iran: Uranium, +100%,
/// so nukes, the Nuclear Plant and the Mech take twice as long). Read from the traits each time, not saved.
int CvPlayerTraits::GetResourceProductionCostModifier(ResourceTypes eResource) const
{
	int iModifier = 0;
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]))
		{
			iModifier += pkTraitInfo->GetResourceProductionCostModifier(eResource);
		}
	}

	return iModifier;
}

/// Does a trait show us eResource in our own territory before the tech or policy that reveals it? (Japan's Bunkazai:
/// antiquity sites, hidden ones included; Trait_ResourceRevealInBorders, see CvPlot::UpdateResourceRevealInBorders).
/// Read from the traits each time, not saved.
bool CvPlayerTraits::IsResourceRevealedInBorders(ResourceTypes eResource) const
{
	if(eResource == NO_RESOURCE)
	{
		return false;
	}

	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->IsResourceRevealedInBorders(eResource))
		{
			return true;
		}
	}

	return false;
}

/// Does a trait place the world's antiquity sites when our team gets eTech? (Japan's Bunkazai: Education, so its
/// Archaeologist has sites to dig before anyone has Archaeology; Traits.ArchaeologicalSitesTech). Read from the traits each time.
bool CvPlayerTraits::IsArchaeologicalSitesTech(TechTypes eTech) const
{
	if(eTech == NO_TECH)
	{
		return false;
	}

	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->GetArchaeologicalSitesTech() == eTech)
		{
			return true;
		}
	}

	return false;
}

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
		for(int iResourceLoop = 0; iResourceLoop < GC.getNumResourceInfos(); iResourceLoop++)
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

/// The building of the player's trait with a ConnectedCityBuilding (Zulu), or NO_BUILDING
BuildingTypes CvPlayerTraits::GetConnectedCityBuilding() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->GetConnectedCityBuilding() != NO_BUILDING)
		{
			return pkTraitInfo->GetConnectedCityBuilding();
		}
	}

	return NO_BUILDING;
}

/// The tech that trait needs before its ConnectedCityBuilding is placed, or NO_TECH
TechTypes CvPlayerTraits::GetConnectedCityBuildingPrereqTech() const
{
	for(size_t iI = 0; iI < m_vPotentiallyActiveLeaderTraits.size(); iI++)
	{
		CvTraitEntry* pkTraitInfo = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[iI]);
		if(pkTraitInfo && HasTrait(m_vPotentiallyActiveLeaderTraits[iI]) && pkTraitInfo->GetConnectedCityBuilding() != NO_BUILDING)
		{
			return pkTraitInfo->GetConnectedCityBuildingPrereqTech();
		}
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
			if(pReligions->GetNumReligionsStillToFound(m_pPlayer->GetID()) > 0)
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
	for(it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); it++)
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
	for(int iI = 0; iI < GC.getNumUnitClassInfos(); iI++)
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
	for(int iI = 0; iI < GC.getNumTraitInfos(); iI++)
	{
		m_vLeaderHasTrait[iI] = false;
		if (m_pPlayer && m_pPlayer->isMajorCiv() && m_pPlayer->isAlive() && m_pPlayer->getLeaderInfo().hasTrait( (TraitTypes)iI ))
		{
			m_vLeaderHasTrait[iI] = true;
			m_vPotentiallyActiveLeaderTraits.push_back( (TraitTypes)iI );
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
	kStream >> m_iSciencePerGreatPersonBorn;
	kStream >> m_iNumTurnsBeforeMinorAlliesRefuseBribes;
	kStream >> m_iGoldenAgeTileBonusFaith;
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

	kStream >> m_iGreatWriterCultureModifier;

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

	kStream >> m_iKillYieldCap;
	kStream >> m_iSameTypeProductionModifier;
	kStream >> m_iFoodFromChops;
	kStream >> m_iProdFromChops;

	kStream >> m_bFightWellDamaged;
	kStream >> m_bMoveFriendlyWoodsAsRoad;
	kStream >> m_bFasterAlongRiver;

	kStream >> m_bFasterInHills;

	kStream >> m_bEmbarkedAllWater;

	kStream >> m_bEmbarkedToLandFlatCost;

	kStream >> m_bNoHillsImprovementMaintenance;

	kStream >> m_bTechBoostFromCapitalScienceBuildings;
	kStream >> m_bStaysAliveZeroCities;

	kStream >> m_bFoodFromForest;
	kStream >> m_bSeaTradeRoutesArePlunderImmune;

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
	for(int iI = 0; iI < iNumEntries; iI++)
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

	if (uiVersion >= 7)
	{
		ArrayWrapper<int> kYieldChangePerTradePartnerWrapper(NUM_YIELD_TYPES, m_iYieldChangePerTradePartner);
		kStream >> kYieldChangePerTradePartnerWrapper;

		ArrayWrapper<int> kYieldChangeIncomingTradeRouteWrapper(NUM_YIELD_TYPES, m_iYieldChangeIncomingTradeRoute);
		kStream >> kYieldChangeIncomingTradeRouteWrapper;

		ArrayWrapper<int> kYieldChangePerImportedLuxuryWrapper(NUM_YIELD_TYPES, m_iYieldChangePerImportedLuxury);
		kStream >> kYieldChangePerImportedLuxuryWrapper;

		ArrayWrapper<int> kYieldChangePerExportedLuxuryWrapper(NUM_YIELD_TYPES, m_iYieldChangePerExportedLuxury);
		kStream >> kYieldChangePerExportedLuxuryWrapper;		
	}
	else
	{
		for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
		{
			m_iYieldChangePerTradePartner[iYield] = 0;
			m_iYieldChangeIncomingTradeRoute[iYield] = 0;
			m_iYieldChangePerImportedLuxury[iYield] = 0;
			m_iYieldChangePerExportedLuxury[iYield] = 0;
		}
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

	kStream >> iNumEntries;
	m_aFreeTraitUnits.clear();
	for(int iI = 0; iI < iNumEntries; iI++)
	{
		FreeTraitUnit trait;
		kStream >> trait.m_iFreeUnit;
		kStream >> trait.m_ePrereqTech;
		m_aFreeTraitUnits.push_back(trait);
	}

	kStream >> iNumEntries;
	for(int iI = 0; iI < iNumEntries; iI++)
	{
		kStream >> m_paiMovesChangeUnitCombat[iI];
	}
	if (uiVersion >= 10)
	{
		for(int iI = 0; iI < iNumEntries; iI++)
		{
			kStream >> m_paiMaintenanceModifierUnitCombat[iI];
		}
	}
	else
	{
		int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
		m_paiMaintenanceModifierUnitCombat.resize(iNumUnitCombatClassInfos);
		for(int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
		{
			m_paiMaintenanceModifierUnitCombat[iI] = 0;
		}
	}

	kStream >> m_ppaaiImprovementYieldChange;
	kStream >> m_ppaaiSpecialistYieldChange;

	kStream >> m_ppaaiUnimprovedFeatureYieldChange;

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

	if (uiVersion >= 20)
	{
		kStream >> m_iCivilianParadropRange;
		kStream >> m_eCivilianParadropPrereqTech;
	}

	if (uiVersion >= 21)
	{
		kStream >> m_iGreatWriterCultureBoost;
		kStream >> m_iGreatWriterCultureBoostTurns;
	}

	if (uiVersion >= 23)
	{
		kStream >> m_iStartingDefenseUnitChange;
		kStream >> m_iStartingExploreUnitChange;
	}

	if (uiVersion >= 24)
	{
		kStream >> m_iFriendlyTerritoryMoveChange;
	}

	if (uiVersion >= 22)
	{
		ArrayWrapper<int> kGoldSpentYieldChangeWrapper(NUM_YIELD_TYPES, m_iGoldSpentYieldChange);
		kStream >> kGoldSpentYieldChangeWrapper;

		ArrayWrapper<int> kForeignBorderCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iForeignBorderCityYieldChange);
		kStream >> kForeignBorderCityYieldChangeWrapper;

		ArrayWrapper<int> kDomesticBorderCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iDomesticBorderCityYieldChange);
		kStream >> kDomesticBorderCityYieldChangeWrapper;
	}

	if (uiVersion >= 25)
	{
		ArrayWrapper<int> kRoadConnectedCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iRoadConnectedCityYieldChange);
		kStream >> kRoadConnectedCityYieldChangeWrapper;

		ArrayWrapper<int> kYieldFromKillsNearBordersWrapper(NUM_YIELD_TYPES, m_iYieldFromKillsNearBorders);
		kStream >> kYieldFromKillsNearBordersWrapper;
	}

	if (uiVersion >= 26)
	{
		ArrayWrapper<int> kYieldChangeInCitiesWithReligionWrapper(NUM_YIELD_TYPES, m_iYieldChangeInCitiesWithReligion);
		kStream >> kYieldChangeInCitiesWithReligionWrapper;
	}

	if (uiVersion >= 27)
	{
		ArrayWrapper<int> kCapitalBuildingYieldModifierWrapper(NUM_YIELD_TYPES, m_iCapitalBuildingYieldModifier);
		kStream >> kCapitalBuildingYieldModifierWrapper;
	}

	if (uiVersion >= 28)
	{
		ArrayWrapper<int> kRailroadConnectedCityYieldChangeWrapper(NUM_YIELD_TYPES, m_iRailroadConnectedCityYieldChange);
		kStream >> kRailroadConnectedCityYieldChangeWrapper;
	}
	else
	{
		// A save from before Han's railroad yields: take them from the leader's traits, as InitPlayerTraits does
		for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
		{
			m_iRailroadConnectedCityYieldChange[iYield] = 0;
		}
		for(size_t uTrait = 0; uTrait < m_vPotentiallyActiveLeaderTraits.size(); uTrait++)
		{
			CvTraitEntry* pkTrait = GC.getTraitInfo(m_vPotentiallyActiveLeaderTraits[uTrait]);
			if(pkTrait == NULL)
			{
				continue;
			}
			for(int iYield = 0; iYield < NUM_YIELD_TYPES; iYield++)
			{
				if(pkTrait->GetRailroadConnectedCityYieldChange(iYield) != 0)
				{
					m_iRailroadConnectedCityYieldChange[iYield] = pkTrait->GetRailroadConnectedCityYieldChange(iYield);
				}
			}
		}
	}

	// Las Vegas: the roll is settled for a loaded game, so InitPlayerTraits never rolls again
	DeleteRandomUACivilizationInfo();
	if (uiVersion >= 29)
	{
		m_eRandomGrantedTrait = (TraitTypes)CvInfosSerializationHelper::ReadHashed(kStream);
		m_eRandomGrantedUUClass = (UnitClassTypes)CvInfosSerializationHelper::ReadHashed(kStream);
		m_eRandomGrantedUUType = (UnitTypes)CvInfosSerializationHelper::ReadHashed(kStream);
		m_eRandomGrantedUBClass = (BuildingClassTypes)CvInfosSerializationHelper::ReadHashed(kStream);
		m_eRandomGrantedUBType = (BuildingTypes)CvInfosSerializationHelper::ReadHashed(kStream);
		m_eRandomGrantedUICiv = (CivilizationTypes)CvInfosSerializationHelper::ReadHashed(kStream);
	}
	else
	{
		m_eRandomGrantedTrait = NO_TRAIT;
		m_eRandomGrantedUUClass = NO_UNITCLASS;
		m_eRandomGrantedUUType = NO_UNIT;
		m_eRandomGrantedUBClass = NO_BUILDINGCLASS;
		m_eRandomGrantedUBType = NO_BUILDING;
		m_eRandomGrantedUICiv = NO_CIVILIZATION;
	}
	m_bRandomUAStartStateProcessed = true;
	RefreshRandomUACivilizationInfo();
	AddRandomGrantedTraitToLeaderTraits();
}

/// Serialization write
void CvPlayerTraits::Write(FDataStream& kStream)
{
	// Current version number
	uint uiVersion = 29;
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
	kStream << m_iSciencePerGreatPersonBorn;
	kStream << m_iNumTurnsBeforeMinorAlliesRefuseBribes;
	kStream << m_iGoldenAgeTileBonusFaith;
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
	kStream << m_iGreatWriterCultureModifier;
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
	kStream << m_iKillYieldCap;
	kStream << m_iSameTypeProductionModifier;
	kStream << m_iFoodFromChops;
	kStream << m_iProdFromChops;

	kStream << m_bFightWellDamaged;
	kStream << m_bMoveFriendlyWoodsAsRoad;
	kStream << m_bFasterAlongRiver;
	kStream << m_bFasterInHills;
	kStream << m_bEmbarkedAllWater;
	kStream << m_bEmbarkedToLandFlatCost;
	kStream << m_bNoHillsImprovementMaintenance;
	kStream << m_bTechBoostFromCapitalScienceBuildings;
	kStream << m_bStaysAliveZeroCities;
	kStream << m_bFoodFromForest;
	kStream << m_bSeaTradeRoutesArePlunderImmune;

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
	for(it = m_aMayaBonusChoices.begin(); it != m_aMayaBonusChoices.end(); it++)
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
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerTradePartner);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeIncomingTradeRoute);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerImportedLuxury);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangePerExportedLuxury);
	
	CvInfosSerializationHelper::WriteHashedDataArray<TerrainTypes>(kStream, &m_iStrategicResourceQuantityModifier[0], GC.getNumTerrainInfos());
	CvInfosSerializationHelper::WriteHashedDataArray<ResourceTypes>(kStream, m_aiResourceQuantityModifier);

	kStream << m_abNoTrain.size();
	for (uint ui = 0; ui < m_abNoTrain.size(); ui++)
	{
		kStream << m_abNoTrain[ui];
	}

	kStream << m_aFreeTraitUnits.size();
	for(uint ui = 0; ui < m_aFreeTraitUnits.size(); ui++)
	{
		kStream << m_aFreeTraitUnits[ui].m_iFreeUnit;
		kStream << m_aFreeTraitUnits[ui].m_ePrereqTech;
	}

	int iNumUnitCombatClassInfos = GC.getNumUnitCombatClassInfos();
	kStream << 	iNumUnitCombatClassInfos;
	for(int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
	{
		kStream << m_paiMovesChangeUnitCombat[iI];
	}
	for(int iI = 0; iI < iNumUnitCombatClassInfos; iI++)
	{
		kStream << m_paiMaintenanceModifierUnitCombat[iI];
	}

	kStream << m_ppaaiImprovementYieldChange;
	kStream << m_ppaaiSpecialistYieldChange;
	kStream << m_ppaaiUnimprovedFeatureYieldChange;

	kStream << (int)m_aUniqueLuxuryAreas.size();
	for (unsigned int iI = 0; iI < m_aUniqueLuxuryAreas.size(); iI++)
	{
		kStream << m_aUniqueLuxuryAreas[iI];
	}

	kStream << m_iCivilianParadropRange;
	kStream << m_eCivilianParadropPrereqTech;

	kStream << m_iGreatWriterCultureBoost;
	kStream << m_iGreatWriterCultureBoostTurns;

	kStream << m_iStartingDefenseUnitChange;
	kStream << m_iStartingExploreUnitChange;

	kStream << m_iFriendlyTerritoryMoveChange;

	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iGoldSpentYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iForeignBorderCityYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iDomesticBorderCityYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iRoadConnectedCityYieldChange);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldFromKillsNearBorders);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iYieldChangeInCitiesWithReligion);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iCapitalBuildingYieldModifier);
	kStream << ArrayWrapper<int>(NUM_YIELD_TYPES, m_iRailroadConnectedCityYieldChange);

	// Las Vegas (version 29), by hash so a save survives a database change; 0 for none
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedTrait != NO_TRAIT) ? (const CvBaseInfo*)GC.getTraitInfo(m_eRandomGrantedTrait) : NULL);
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedUUClass != NO_UNITCLASS) ? (const CvBaseInfo*)GC.getUnitClassInfo(m_eRandomGrantedUUClass) : NULL);
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedUUType != NO_UNIT) ? (const CvBaseInfo*)GC.getUnitInfo(m_eRandomGrantedUUType) : NULL);
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedUBClass != NO_BUILDINGCLASS) ? (const CvBaseInfo*)GC.getBuildingClassInfo(m_eRandomGrantedUBClass) : NULL);
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedUBType != NO_BUILDING) ? (const CvBaseInfo*)GC.getBuildingInfo(m_eRandomGrantedUBType) : NULL);
	CvInfosSerializationHelper::WriteHashed(kStream, (m_eRandomGrantedUICiv != NO_CIVILIZATION) ? (const CvBaseInfo*)GC.getCivilizationInfo(m_eRandomGrantedUICiv) : NULL);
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
		pGiftUnit = m_pPlayer->initUnit(pUnit->getUnitType(), pUnit->getX(), pUnit->getY(), pUnit->AI_getUnitAIType(), NO_DIRECTION, true /*bNoMove*/, false);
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
