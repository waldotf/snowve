/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#pragma once

#ifndef CIV5_BELIEF_CLASSES_H
#define CIV5_BELIEF_CLASSES_H

class CvReligion;

#define SAFE_ESTIMATE_NUM_BELIEFS 100

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvBeliefEntry
//!  \brief		A single entry in the Belief XML file
//
//!  Key Attributes:
//!  - Used to be called CvBeliefInfo
//!  - Populated from XML\Civilizations\CIV5Beliefs.xml
//!  - Array of these contained in CvBeliefXMLEntries class
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvBeliefEntry: public CvBaseInfo
{
public:
	CvBeliefEntry(void);
	~CvBeliefEntry(void);

	int GetMinPopulation() const;
	int GetMinFollowers() const;
	int GetMaxDistance() const;
	int GetCityGrowthModifier() const;
	int GetFaithFromKills() const;
	int GetFaithFromDyingUnits() const;
	int GetRiverHappiness() const;
	int GetHappinessPerCity() const;
#ifdef SKIRM_BELIEFSTRENGTH
	int GetCityStrength() const;
#endif
	int GetHappinessPerXPeacefulForeignFollowers() const;
	int GetPlotCultureCostModifier() const;
#ifdef SKIRM_BELIEF_NATURAL_WONDER_PLOT_GOLD_COST_MODIFIER
	int GetNaturalWonderPlotGoldCostModifier() const;
#endif
	int GetCityRangeStrikeModifier() const;
	int GetCombatModifierEnemyCities() const;
	int GetCombatModifierFriendlyCities() const;
	int GetFriendlyHealChange() const;
	int GetCityStateFriendshipModifier() const;
	int GetLandBarbarianConversionPercent() const;
	int GetWonderProductionModifier() const;
	int GetPlayerHappiness() const;
	int GetPlayerCultureModifier() const;
	float GetHappinessPerFollowingCity() const;
	int GetGoldPerFollowingCity() const;
	int GetGoldPerXFollowers() const;
	int GetGoldWhenCityAdopts() const;
#ifdef SKIRM_BELIEF_GOLD_PER_POP_FIRST_CITY_CONVERSION
	int GetGoldPerPopWhenCityAdopts() const;
#endif
	int GetSciencePerOtherReligionFollower() const;
	int GetSpreadDistanceModifier() const;
	int GetSpreadStrengthModifier() const;
	int GetProphetStrengthModifier() const;
	int GetProphetCostModifier() const;
	int GetMissionaryStrengthModifier() const;
#ifdef NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS
	int GetFlatFaithPerCitizenBorn() const;
#endif
#ifdef NQ_BELIEF_EXTRA_MISSIONARY_SPREADS
	int GetMissionaryExtraSpreads() const;
#endif
#ifdef NQ_SPREAD_MODIFIER_OWNED_CITIES
	int GetSpreadModifierOwnedCities() const;
	int GetSpreadModifierUnownedCities() const;
#endif
#ifdef NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF
	int GetExtraTradeRoutes() const;
#endif
#ifdef NQ_FAITH_PER_CITY_STATE_THIS_RELIGION
	int GetFaithPerCityStateThisReligion() const;
#endif
#ifdef NQ_FAITH_PER_FOREIGN_TRADE_ROUTE
	int GetFaithPerForeignTradeRoute() const;
#endif
#ifdef SKIRM_BELIEF_FAITH_PER_INCOMING_TRADE_ROUTE
	int GetFaithPerIncomingTradeRoute() const;
#endif
#ifdef NQ_GOLDEN_AGE_TURNS_FROM_BELIEF
	int GetGoldenAgeTurns() const;
#endif
	int GetMissionaryCostModifier() const;
	int GetFriendlyCityStateSpreadModifier() const;
	int GetGreatPersonExpendedFaith() const;
	int GetCityStateMinimumInfluence() const;
	int GetCityStateInfluenceModifier() const;
	int GetOtherReligionPressureErosion() const;
	int GetSpyPressure() const;
	int GetInquisitorPressureRetention() const;
	int GetFaithBuildingTourism() const;
#ifdef NQ_FREE_SETTLERS_FROM_BELIEF
	int GetNumFreeSettlers() const;
#endif

	bool IsPantheonBelief() const;
#ifdef SKIRM_POLICY_ENHANCED_PANTHEONS
	bool IsEnhanced() const;
#endif
	bool IsFounderBelief() const;
	bool IsFollowerBelief() const;
	bool IsEnhancerBelief() const;
	bool IsReformationBelief() const;
	bool RequiresPeace() const;
	bool ConvertsBarbarians() const;
#ifdef NQ_DEUS_VULT
	bool DeusVult() const;
#endif
	bool FaithPurchaseAllGreatPeople() const;
#ifdef NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS
	bool AllowsFaithGiftsToMinors() const;
#endif

	EraTypes GetObsoleteEra() const;
	ResourceTypes GetResourceRevealed() const;
	TechTypes GetSpreadModifierDoublingTech() const;

	const char* getShortDescription() const;
	void setShortDescription(const char* szVal);

	// Arrays
	int GetCityYieldChange(int i) const;
	int GetHolyCityYieldChange(int i) const;
	int GetYieldChangePerForeignCity(int i) const;
	int GetYieldChangePerXForeignFollowers(int i) const;
	int GetYieldChangePerXFollowers(int i) const;
	int GetYieldChangePerXPop(int i) const;
	int GetResourceQuantityModifier(int i) const;
	int GetImprovementYieldChange(ImprovementTypes eIndex1, YieldTypes eIndex2) const;
	int GetBuildingClassYieldChange(int i, int j) const;
	int GetFaithBuildingYieldChange(int i, int j) const;
#ifdef AUI_BELIEF_BUILDING_CLASS_FLAVOR_MODIFIERS
	int GetBuildingClassFlavorChange(int i, int j) const;
#endif
	int GetBuildingClassHappiness(int i) const;
	int GetBuildingClassTourism(int i) const;
	int GetFeatureYieldChange(int i, int j) const;
	int GetResourceYieldChange(int i, int j) const;
	int GetTerrainYieldChange(int i, int j) const;
	int GetResourceHappiness(int i) const;
	int GetYieldChangeAnySpecialist(int i) const;
	int GetYieldChangeTradeRoute(int i) const;
	int GetYieldChangeNaturalWonder(int i) const;
	int GetYieldChangeWorldWonder(int i) const;
	int GetYieldModifierNaturalWonder(int i) const;
	int GetMaxYieldModifierPerFollower(int i) const;
#ifdef SKIRM_BELIEF_LAKE_PLOT_YIELD_CHANGES
	int GetLakePlotYieldChange(int i) const;
#endif
	bool IsFaithUnitPurchaseEra(int i) const;
	bool IsBuildingClassEnabled(int i) const;
#ifdef SKIRM_BELIEF_BUILDING_CLASS_FAITH_PURCHASE_COST
	int GetBuildingClassFaithPurchaseCost(int i) const;
	int GetBuildingClassFaithPurchaseCostPerCity(int i) const;
#endif

	virtual bool CacheResults(Database::Results& kResults, CvDatabaseUtility& kUtility);

protected:
	int m_iMinPopulation;
	int m_iMinFollowers;
	int m_iMaxDistance;
	int m_iCityGrowthModifier;
	int m_iFaithFromKills;
	int m_iFaithFromDyingUnits;
	int m_iRiverHappiness;
	int m_iHappinessPerCity;
#ifdef SKIRM_BELIEFSTRENGTH
	int m_iCityStrength;
#endif
	int m_iHappinessPerXPeacefulForeignFollowers;
	int m_iPlotCultureCostModifier;
#ifdef SKIRM_BELIEF_NATURAL_WONDER_PLOT_GOLD_COST_MODIFIER
	int m_iNaturalWonderPlotGoldCostModifier;
#endif
	int m_iCityRangeStrikeModifier;
	int m_iCombatModifierEnemyCities;
	int m_iCombatModifierFriendlyCities;
	int m_iFriendlyHealChange;
	int m_iCityStateFriendshipModifier;
	int m_iLandBarbarianConversionPercent;
	int m_iWonderProductionModifier;
	int m_iPlayerHappiness;
	int m_iPlayerCultureModifier;

	float m_fHappinessPerFollowingCity;

	int m_iGoldPerFollowingCity;
	int m_iGoldPerXFollowers;
	int m_iGoldWhenCityAdopts;
#ifdef SKIRM_BELIEF_GOLD_PER_POP_FIRST_CITY_CONVERSION
	int m_iGoldPerPopWhenCityAdopts;
#endif
	int m_iSciencePerOtherReligionFollower;
	int m_iSpreadDistanceModifier;
	int m_iSpreadStrengthModifier;
	int m_iProphetStrengthModifier;
	int m_iProphetCostModifier;
	int m_iMissionaryStrengthModifier;
#ifdef NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS
	int m_iFlatFaithPerCitizenBorn;
#endif
#ifdef NQ_BELIEF_EXTRA_MISSIONARY_SPREADS
	int m_iMissionaryExtraSpreads;
#endif
#ifdef NQ_SPREAD_MODIFIER_OWNED_CITIES
	int m_iSpreadModifierOwnedCities;
	int m_iSpreadModifierUnownedCities;
#endif
#ifdef NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF
	int m_iExtraTradeRoutes;
#endif
#ifdef NQ_FAITH_PER_CITY_STATE_THIS_RELIGION
	int m_iFaithPerCityStateThisReligion;
#endif
#ifdef NQ_FAITH_PER_FOREIGN_TRADE_ROUTE
	int m_iFaithPerForeignTradeRoute;
#endif
#ifdef SKIRM_BELIEF_FAITH_PER_INCOMING_TRADE_ROUTE
	int m_iFaithPerIncomingTradeRoute;
#endif
#ifdef NQ_GOLDEN_AGE_TURNS_FROM_BELIEF
	int m_iGoldenAgeTurns;
#endif
	int m_iMissionaryCostModifier;
	int m_iFriendlyCityStateSpreadModifier;
	int m_iGreatPersonExpendedFaith;
	int m_iCityStateMinimumInfluence;
	int m_iCityStateInfluenceModifier;
	int m_iOtherReligionPressureErosion;
	int m_iSpyPressure;
	int m_iInquisitorPressureRetention;
	int m_iFaithBuildingTourism;
#ifdef NQ_FREE_SETTLERS_FROM_BELIEF
	int m_iNumFreeSettlers;
#endif

	bool m_bPantheon;
#ifdef SKIRM_POLICY_ENHANCED_PANTHEONS
	bool m_bIsEnhanced;
#endif
	bool m_bFounder;
	bool m_bFollower;
	bool m_bEnhancer;
	bool m_bReformer;
	bool m_bRequiresPeace;
	bool m_bConvertsBarbarians;
#ifdef NQ_DEUS_VULT
	bool m_bDeusVult;
#endif
	bool m_bFaithPurchaseAllGreatPeople;
#ifdef NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS
	bool m_bAllowsFaithGiftsToMinors;
#endif

	EraTypes m_eObsoleteEra;
	ResourceTypes m_eResourceRevealed;
	TechTypes m_eSpreadModifierDoublingTech;

	CvString m_strShortDescription;

	// Arrays
	int* m_paiCityYieldChange;
	int* m_paiHolyCityYieldChange;
	int* m_paiYieldChangePerForeignCity;
	int* m_paiYieldChangePerXForeignFollowers;
	int* m_paiYieldChangePerXFollowers;
	int* m_paiYieldChangePerXPop;
	int* m_piResourceQuantityModifiers;
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	std::pair<int**, size_t> m_ppiImprovementYieldChanges;
	std::pair<int**, size_t> m_ppiBuildingClassYieldChanges;
	std::pair<int**, size_t> m_ppiFaithBuildingYieldChanges;
#ifdef AUI_BELIEF_BUILDING_CLASS_FLAVOR_MODIFIERS
	std::pair<int**, size_t> m_ppiBuildingClassFlavorChanges;
#endif
#else
	int** m_ppiImprovementYieldChanges;
	int** m_ppiBuildingClassYieldChanges;
	int** m_ppiFaithBuildingYieldChanges;
#ifdef AUI_BELIEF_BUILDING_CLASS_FLAVOR_MODIFIERS
	int** m_ppiBuildingClassFlavorChanges;
#endif
#endif
	int* m_paiBuildingClassHappiness;
	int* m_paiBuildingClassTourism;
#ifdef AUI_DATABASE_UTILITY_PROPER_2D_ALLOCATION_AND_DESTRUCTION
	std::pair<int**, size_t> m_ppaiFeatureYieldChange;
	std::pair<int**, size_t> m_ppaiResourceYieldChange;
	std::pair<int**, size_t> m_ppaiTerrainYieldChange;
#else
	int** m_ppaiFeatureYieldChange;
	int** m_ppaiResourceYieldChange;
	int** m_ppaiTerrainYieldChange;
#endif
	int* m_piResourceHappiness;
	int* m_piYieldChangeAnySpecialist;
	int* m_piYieldChangeTradeRoute;
	int* m_piYieldChangeNaturalWonder;
	int* m_piYieldChangeWorldWonder;
	int* m_piYieldModifierNaturalWonder;
	int* m_piMaxYieldModifierPerFollower;
#ifdef SKIRM_BELIEF_LAKE_PLOT_YIELD_CHANGES
	int* m_piLakePlotYieldChange;
#endif
	bool* m_pbFaithPurchaseUnitEraEnabled;
    bool* m_pbBuildingClassEnabled;
#ifdef SKIRM_BELIEF_BUILDING_CLASS_FAITH_PURCHASE_COST
	int* m_piBuildingClassFaithPurchaseCost;
	int* m_piBuildingClassFaithPurchaseCostPerCity;
#endif

private:
	CvBeliefEntry(const CvBeliefEntry&);
	CvBeliefEntry& operator=(const CvBeliefEntry&);
};

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvBeliefXMLEntries
//!  \brief		Game-wide information about religious beliefs
//
//! Key Attributes:
//! - Plan is it will be contained in CvGameRules object within CvGame class
//! - Populated from XML\GameInfo\CIV5Beliefs.xml
//! - Contains an array of CvBeliefEntry from the above XML file
//! - One instance for the entire game
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvBeliefXMLEntries
{
public:
	CvBeliefXMLEntries(void);
	~CvBeliefXMLEntries(void);

	// Accessor functions
	std::vector<CvBeliefEntry*>& GetBeliefEntries();
	int GetNumBeliefs();
	CvBeliefEntry* GetEntry(int index);

	void DeleteArray();

private:
	std::vector<CvBeliefEntry*> m_paBeliefEntries;
};

typedef FStaticVector<int, 5, false, c_eCiv5GameplayDLL >BeliefList;

//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//  CLASS:      CvReligionBeliefs
//!  \brief		Information about the beliefs of a religion
//
//!  Key Attributes:
//!  - One instance for each religion (or pantheon)
//!  - Accessed by any class that needs to check belief info
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
class CvReligionBeliefs
{
public:
	CvReligionBeliefs(void);
	~CvReligionBeliefs(void);
	CvReligionBeliefs(const CvReligionBeliefs& source);
	void Uninit();
	void Reset();
	void AddBelief(BeliefTypes eBelief);

	// Accessor functions
	bool HasBelief(BeliefTypes eBelief) const;
	BeliefTypes GetBelief(int iIndex) const;
	int GetNumBeliefs() const;

	int GetFaithFromDyingUnits() const
	{
		return m_iFaithFromDyingUnits;
	};
	int GetRiverHappiness() const
	{
		return m_iRiverHappiness;
	};
	int GetPlotCultureCostModifier() const
	{
		return m_iPlotCultureCostModifier;
	};
#ifdef SKIRM_BELIEF_NATURAL_WONDER_PLOT_GOLD_COST_MODIFIER
	int GetNaturalWonderPlotGoldCostModifier() const
	{
		return m_iNaturalWonderPlotGoldCostModifier;
	};
#endif
	int GetCityRangeStrikeModifier() const
	{
		return m_iCityRangeStrikeModifier;
	};
	int GetCombatModifierEnemyCities() const
	{
		return m_iCombatModifierEnemyCities;
	};
	int GetCombatModifierFriendlyCities() const
	{
		return m_iCombatModifierFriendlyCities;
	};
	int GetFriendlyHealChange() const
	{
		return m_iFriendlyHealChange;
	};
	int GetCityStateFriendshipModifier() const
	{
		return m_iCityStateFriendshipModifier;
	};
	int GetLandBarbarianConversionPercent() const
	{
		return m_iLandBarbarianConversionPercent;
	};
	int GetSpreadDistanceModifier() const
	{
		return m_iSpreadDistanceModifier;
	};
	int GetSpreadStrengthModifier() const
	{
		return m_iSpreadStrengthModifier;
	};
	int GetProphetStrengthModifier() const
	{
		return m_iProphetStrengthModifier;
	};
	int GetProphetCostModifier() const
	{
		return m_iProphetCostModifier;
	};
	int GetMissionaryStrengthModifier() const
	{
		return m_iMissionaryStrengthModifier;
	};
#ifdef NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS
	int GetFlatFaithPerCitizenBorn() const
	{
		return m_iFlatFaithPerCitizenBorn;
	};
#endif
#ifdef NQ_BELIEF_EXTRA_MISSIONARY_SPREADS
	int GetMissionaryExtraSpreads() const
	{
		return m_iMissionaryExtraSpreads;
	};
#endif
#ifdef NQ_SPREAD_MODIFIER_OWNED_CITIES
	int GetSpreadModifierOwnedCities() const
	{
		return m_iSpreadModifierOwnedCities;
	};
	int GetSpreadModifierUnownedCities() const
	{
		return m_iSpreadModifierUnownedCities;
	};
#endif
#ifdef NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF
	int GetExtraTradeRoutes() const
	{
		return m_iExtraTradeRoutes;
	};
#endif
#ifdef NQ_FAITH_PER_CITY_STATE_THIS_RELIGION
	int GetFaithPerCityStateThisReligion() const
	{
		return m_iFaithPerCityStateThisReligion;
	};
#endif
#ifdef NQ_FAITH_PER_FOREIGN_TRADE_ROUTE
	int GetFaithPerForeignTradeRoute() const
	{
		return m_iFaithPerForeignTradeRoute;
	};
#endif
#ifdef SKIRM_BELIEF_FAITH_PER_INCOMING_TRADE_ROUTE
	int GetFaithPerIncomingTradeRoute() const
	{
		return m_iFaithPerIncomingTradeRoute;
	};
#endif
#ifdef NQ_GOLDEN_AGE_TURNS_FROM_BELIEF
	int GetGoldenAgeTurns() const
	{
		return m_iGoldenAgeTurns;
	};
#endif
	int GetMissionaryCostModifier() const
	{
		return m_iMissionaryCostModifier;
	};
	int GetFriendlyCityStateSpreadModifier() const
	{
		return m_iFriendlyCityStateSpreadModifier;
	};
	int GetGreatPersonExpendedFaith() const
	{
		return m_iGreatPersonExpendedFaith;
	};
	int GetCityStateMinimumInfluence() const
	{
		return m_iCityStateMinimumInfluence;
	}
	int GetCityStateInfluenceModifier() const
	{
		return m_iCityStateInfluenceModifier;
	}
	int GetOtherReligionPressureErosion() const
	{
		return m_iOtherReligionPressureErosion;
	}
	int GetSpyPressure() const
	{
		return m_iSpyPressure;
	}
	int GetInquisitorPressureRetention() const
	{
		return m_iInquisitorPressureRetention;
	}
	int GetFaithBuildingTourism() const
	{
		return m_iFaithBuildingTourism;
	}

	EraTypes GetObsoleteEra() const
	{
		return m_eObsoleteEra;
	};
	ResourceTypes GetResourceRevealed() const
	{
		return m_eResourceRevealed;
	};
	TechTypes GetSpreadModifierDoublingTech() const
	{
		return m_eSpreadModifierDoublingTech;
	};

	int GetFaithFromKills(int iDistance) const;
	int GetHappinessPerCity(int iPopulation) const;
#ifdef SKIRM_BELIEFSTRENGTH
	int GetCityStrength() const;
#endif
	int GetHappinessPerXPeacefulForeignFollowers() const;
	int GetWonderProductionModifier(EraTypes eWonderEra) const;
	int GetPlayerHappiness(bool bAtPeace) const;
	int GetPlayerCultureModifier(bool bAtPeace) const;
	float GetHappinessPerFollowingCity() const;
	int GetGoldPerFollowingCity() const;
	int GetGoldPerXFollowers() const;
	int GetGoldWhenCityAdopts() const;
#ifdef SKIRM_BELIEF_GOLD_PER_POP_FIRST_CITY_CONVERSION
	int GetGoldPerPopWhenCityAdopts() const;
#endif
	int GetSciencePerOtherReligionFollower() const;
	int GetCityGrowthModifier(bool bAtPeace) const;

	int GetCityYieldChange(int iPopulation, YieldTypes eYield) const;
	int GetHolyCityYieldChange(YieldTypes eYield) const;
	int GetYieldChangePerForeignCity(YieldTypes eYield) const;
	int GetYieldChangePerXForeignFollowers(YieldTypes eYield) const;
	int GetYieldChangePerXFollowers(YieldTypes eYield) const;
	int GetYieldChangePerXPop(YieldTypes eYield) const;
	int GetResourceQuantityModifier(ResourceTypes eResource) const;
	int GetImprovementYieldChange(ImprovementTypes eImprovement, YieldTypes eYield) const;
	int GetBuildingClassYieldChange(BuildingClassTypes eBuildingClass, YieldTypes eYieldType, int iFollowers) const;
	int GetFaithBuildingYieldChange(int iCount, YieldTypes eYieldType, int iFollowers) const;
#ifdef AUI_BELIEF_BUILDING_CLASS_FLAVOR_MODIFIERS
	int GetBuildingClassFlavorChange(BuildingClassTypes eBuildingClass, FlavorTypes eFlavorType) const;
#endif
	int GetBuildingClassHappiness(BuildingClassTypes eBuildingClass, int iFollowers) const;
	int GetBuildingClassTourism(BuildingClassTypes eBuildingClass) const;
	int GetFeatureYieldChange(FeatureTypes eFeature, YieldTypes eYieldType) const;
	int GetResourceYieldChange(ResourceTypes eResource, YieldTypes eYieldType) const;
	int GetTerrainYieldChange(TerrainTypes eTerrain, YieldTypes eYieldType) const;
	int GetResourceHappiness(ResourceTypes eResource) const;
	int GetYieldChangeAnySpecialist(YieldTypes eYieldType) const;
	int GetYieldChangeTradeRoute(YieldTypes eYieldType) const;
	int GetYieldChangeNaturalWonder(YieldTypes eYieldType) const;
	int GetYieldChangeWorldWonder(YieldTypes eYieldType) const;
	int GetYieldModifierNaturalWonder(YieldTypes eYieldType) const;
	int GetMaxYieldModifierPerFollower(YieldTypes eYieldType) const;
#ifdef SKIRM_BELIEF_LAKE_PLOT_YIELD_CHANGES
	int GetLakePlotYieldChange(int iPopulation, YieldTypes eYieldType) const;
#endif
#ifdef NQ_FREE_SETTLERS_FROM_BELIEF
	int GetNumFreeSettlers() const;
#endif

	bool IsBuildingClassEnabled(BuildingClassTypes eType) const;
#ifdef SKIRM_BELIEF_BUILDING_CLASS_FAITH_PURCHASE_COST
	int GetBuildingClassFaithPurchaseCost(BuildingClassTypes eType, int iNumCities) const;
#endif
	bool IsFaithBuyingEnabled(EraTypes eEra) const;
	bool IsConvertsBarbarians() const;
#ifdef NQ_DEUS_VULT
	bool IsDeusVult() const;
#endif
	bool IsFaithPurchaseAllGreatPeople() const;
#ifdef NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS
	bool IsAllowsFaithGiftsToMinors() const;
#endif
#ifdef ALLOW_SAMETURN_BELIEFS
	int* m_paiBeliefAdoptionTurn;
#endif

	// Serialization
	void Read(FDataStream& kStream);
	void Write(FDataStream& kStream) const;

private:
	// Cached data about this religion's beliefs
	int m_iFaithFromDyingUnits;
	int m_iRiverHappiness;
	int m_iPlotCultureCostModifier;
#ifdef SKIRM_BELIEF_NATURAL_WONDER_PLOT_GOLD_COST_MODIFIER
	int m_iNaturalWonderPlotGoldCostModifier;
#endif
	int m_iCityRangeStrikeModifier;
	int m_iCombatModifierEnemyCities;
	int m_iCombatModifierFriendlyCities;
	int m_iFriendlyHealChange;
	int m_iCityStateFriendshipModifier;
	int m_iLandBarbarianConversionPercent;
	int m_iSpreadDistanceModifier;
	int m_iSpreadStrengthModifier;
	int m_iProphetStrengthModifier;
	int m_iProphetCostModifier;
	int m_iMissionaryStrengthModifier;
#ifdef NQ_FLAT_FAITH_PER_CITIZEN_BORN_FROM_BELIEFS
	int m_iFlatFaithPerCitizenBorn;
#endif
#ifdef NQ_BELIEF_EXTRA_MISSIONARY_SPREADS
	int m_iMissionaryExtraSpreads;
#endif
#ifdef NQ_SPREAD_MODIFIER_OWNED_CITIES
	int m_iSpreadModifierOwnedCities;
	int m_iSpreadModifierUnownedCities;
#endif
#ifdef NQ_EXTRA_TRADE_ROUTES_FROM_BELIEF
	int m_iExtraTradeRoutes;
#endif
#ifdef NQ_FAITH_PER_CITY_STATE_THIS_RELIGION
	int m_iFaithPerCityStateThisReligion;
#endif
#ifdef NQ_FAITH_PER_FOREIGN_TRADE_ROUTE
	int m_iFaithPerForeignTradeRoute;
#endif
#ifdef SKIRM_BELIEF_FAITH_PER_INCOMING_TRADE_ROUTE
	int m_iFaithPerIncomingTradeRoute;
#endif
#ifdef NQ_GOLDEN_AGE_TURNS_FROM_BELIEF
	int m_iGoldenAgeTurns;
#endif
	int m_iMissionaryCostModifier;
	int m_iFriendlyCityStateSpreadModifier;
	int m_iGreatPersonExpendedFaith;
	int m_iCityStateMinimumInfluence;
	int m_iCityStateInfluenceModifier;
	int m_iOtherReligionPressureErosion;
	int m_iSpyPressure;
	int m_iInquisitorPressureRetention;
	int m_iFaithBuildingTourism;

	EraTypes m_eObsoleteEra;
	ResourceTypes m_eResourceRevealed;
	TechTypes m_eSpreadModifierDoublingTech;

	BeliefList m_ReligionBeliefs;

	// Arrays
	int* m_paiBuildingClassEnabled;
};

namespace CvBeliefHelpers
{
	bool ConvertBarbarianUnit(CvPlayer *pPlayer, UnitHandle pUnit);
}

#endif //CIV5_BELIEF_CLASSES_H