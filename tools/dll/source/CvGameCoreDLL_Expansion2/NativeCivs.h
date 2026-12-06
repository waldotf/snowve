#ifndef SKIRM_NATIVE_CIVS_H
#define SKIRM_NATIVE_CIVS_H

#include "CvPlayerAI.h"
#include "CvTraitClasses.h"
#include "CvUnit.h"
#include "CvCity.h"
#include "CvBuildingClasses.h"
#include "CvPlot.h"
#include "CvTeam.h"
#include "CvTradeClasses.h"
#include "CvTechClasses.h"
#include "CvGameCoreUtils.h"
#include "CvNotifications.h"

// Native Civs pre-release 1. No new serialized fields or database table IDs.
// Names are resolved against the current database; no cross-game ID cache.
namespace NativeCivs
{
inline int Id(const char* name) { return GC.getInfoTypeForString(name, true); }
inline bool Trait(PlayerTypes owner, const char* name)
{
    const int id = Id(name);
    return owner != NO_PLAYER && id >= 0 && GET_PLAYER(owner).GetPlayerTraits()->HasTrait((TraitTypes)id);
}
inline bool Civ(PlayerTypes owner, const char* name)
{
    const int id = Id(name);
    return owner != NO_PLAYER && id >= 0 && GET_PLAYER(owner).getCivilizationType() == id;
}
inline bool Promo(const CvUnit* unit, const char* name)
{
    const int id = Id(name);
    return id >= 0 && unit->isHasPromotion((PromotionTypes)id);
}
// A church affects adjacent enemies only; multiple churches do not multiply the penalty.
inline int ChurchCombatPenalty(const CvUnit* unit)
{
    const int church = Id("IMPROVEMENT_WALLACHIA_IMPALED_FOREST");
    if (church < 0 || !unit->plot()) return 0;
    for (int direction = 0; direction < NUM_DIRECTION_TYPES; ++direction)
    {
        const CvPlot* adjacent = plotDirection(unit->getX(), unit->getY(), (DirectionTypes)direction);
        if (adjacent && adjacent->getImprovementType() == church && !adjacent->IsImprovementPillaged() &&
            adjacent->getTeam() != NO_TEAM && GET_TEAM(unit->getTeam()).isAtWar(adjacent->getTeam())) return -10;
    }
    return 0;
}
// House of Dracul: Culture (percent of the killed unit's strength) for kills on or next to team territory.
inline int WallachiaKillCulture(PlayerTypes owner, int x, int y)
{
    if (!Trait(owner, "TRAIT_WALLACHIA")) return 0;
    const TeamTypes team = GET_PLAYER(owner).getTeam();
    const CvPlot* plot = GC.getMap().plot(x, y);
    if (!plot) return 0;
    if (plot->getTeam() == team) return 100;
    for (int direction = 0; direction < NUM_DIRECTION_TYPES; ++direction)
    {
        const CvPlot* adjacent = plotDirection(x, y, (DirectionTypes)direction);
        if (adjacent && adjacent->getTeam() == team) return 100;
    }
    return 0;
}
inline bool RiverGuardianKeepsMovement(const CvUnit* unit)
{
    return Promo(unit, "PROMOTION_ATLANTIS_RIVER_GUARDIAN");
}
inline bool Building(const CvCity* city, const char* name)
{
    const int id = Id(name);
    return id >= 0 && city->GetCityBuildings()->GetNumBuilding((BuildingTypes)id) > 0;
}
inline bool BuildingClass(const CvCity* city, const char* name)
{
    const int id = Id(name);
    if (id < 0) return false;
    for (int i = 0; i < GC.getNumBuildingInfos(); ++i)
    {
        CvBuildingEntry* info = GC.getBuildingInfo((BuildingTypes)i);
        if (info && info->GetBuildingClassType() == id && city->GetCityBuildings()->GetNumBuilding((BuildingTypes)i) > 0)
            return true;
    }
    return false;
}
inline int SigmarBuildingFaith(const CvCity* city)
{
    const PlayerTypes owner = city->getOwner();
    if (!Trait(owner, "TRAIT_SIGMARSHEIRS") || !GET_PLAYER(owner).isGoldenAge()) return 0;

    const CvCityBuildings* buildings = city->GetCityBuildings();
    int faith = 0;
    for (int i = 0; i < GC.getNumBuildingInfos(); ++i)
    {
        const BuildingTypes building = (BuildingTypes)i;
        const CvBuildingEntry* info = GC.getBuildingInfo(building);
        if (info && info->GetProductionCost() > 0)
            faith += buildings->GetNumRealBuilding(building);
    }
    return faith;
}
inline int CityYield(const CvCity* city, YieldTypes yield)
{
    int bonus = 0;
    if (yield == YIELD_FAITH)
        bonus += SigmarBuildingFaith(city);
    if ((yield == YIELD_FOOD || yield == YIELD_PRODUCTION) &&
        Building(city, "BUILDING_BINGUS_COLOSSEUM") && !BuildingClass(city, "BUILDINGCLASS_GRANARY"))
        bonus += yield == YIELD_FOOD ? 1 : 2;
    if (yield == YIELD_SCIENCE && Building(city, "BUILDING_RLYEH_BLOOD_SHRINE"))
        bonus += std::min(2, city->getPopulation() / 3);
    if (yield == YIELD_GOLD && city->GetGarrisonedUnit() && Trait(city->getOwner(), "TRAIT_TRIUMVIRATE"))
        bonus += 2;
    return bonus;
}
inline int RiverGold(const CvCity* city, YieldTypes yield)
{
    const int tech = Id("TECH_CIVIL_SERVICE");
    return yield == YIELD_GOLD && tech >= 0 && Trait(city->getOwner(), "TRAIT_ATLANTIS") &&
        GET_TEAM(city->getTeam()).GetTeamTechs()->HasTech((TechTypes)tech) ? 1 : 0;
}
inline bool IsInternalLandGoodsRoute(const TradeConnection& route)
{
    return route.m_eDomain == DOMAIN_LAND &&
        (route.m_eConnectionType == TRADE_CONNECTION_FOOD ||
         route.m_eConnectionType == TRADE_CONNECTION_PRODUCTION);
}
inline DomainTypes InternalTradeYieldDomain(const TradeConnection& route)
{
    return IsInternalLandGoodsRoute(route) && Civ(route.m_eOriginOwner, "CIVILIZATION_ATLANTIS") ?
        DOMAIN_SEA : route.m_eDomain;
}
inline int InternalTradeFoodBonusTimes100(const TradeConnection& route, YieldTypes yield)
{
    if (yield != YIELD_FOOD || !IsInternalLandGoodsRoute(route) ||
        !Civ(route.m_eOriginOwner, "CIVILIZATION_OREGON")) return 0;

    const CvCity* destination = CvGameTrade::GetDestCity(route);
    return destination && destination->getPopulation() <= 5 ? 200 : 0;
}
inline int LandMoves(const CvUnit* unit)
{
    if (unit->getDomainType() != DOMAIN_LAND) return 0;
    if (Civ(unit->getOwner(), "CIVILIZATION_OREGON") && unit->getUnitClassType() == Id("UNITCLASS_SETTLER"))
        return 1;
    const CvPlot* plot = unit->plot();
    return plot && plot->getOwner() == unit->getOwner() && Civ(unit->getOwner(), "CIVILIZATION_OLMEC") &&
        Promo(unit, "PROMOTION_OLMEC_DINOSAUR") ? 1 : 0;
}
inline int RiverCombat(const CvUnit* unit, const CvPlot* plot)
{
    return plot && plot->isRiver() && Promo(unit, "PROMOTION_ATLANTIS_RIVER_GUARDIAN") ? 20 : 0;
}
// Anthropic: the Death Bot attacks units without the Mechanized flag at +100%.
inline int DeathBotAttack(const CvUnit* unit, const CvUnit* defender)
{
    return defender && !defender->getUnitInfo().IsMechUnit() && Promo(unit, "PROMOTION_ANTHROPIC_DEATH_BOT") ? 100 : 0;
}
// Anthropic: while the player owns a Slop Machine, +1 Science / Culture per 5 of the teammates' own.
// The guard keeps an Anthropic teammate's Slop out of the sum (and stops the recursion).
inline bool& SlopGuard() { static bool guard = false; return guard; }
inline int SlopTimes100(const CvPlayer& player, YieldTypes yield)
{
    if (SlopGuard() || !Civ(player.GetID(), "CIVILIZATION_ANTHROPIC")) return 0;
    const int building = Id("BUILDING_ANTHROPIC_SLOP_MACHINE");
    if (building < 0 || player.countNumBuildings((BuildingTypes)building) <= 0) return 0;
    SlopGuard() = true;
    int total = 0;
    for (int i = 0; i < MAX_MAJOR_CIVS; ++i)
    {
        const CvPlayer& other = GET_PLAYER((PlayerTypes)i);
        if (i == player.GetID() || !other.isAlive() || other.getTeam() != player.getTeam()) continue;
        total += yield == YIELD_SCIENCE ? other.GetScienceTimes100() : other.GetTotalJONSCulturePerTurnTimes100();
    }
    SlopGuard() = false;
    return total / 500 * 100;
}
inline int PackAttack(const CvUnit* unit, const CvPlot* from)
{
    if (!from || !Promo(unit, "PROMOTION_OLMEC_PACK_HUNTER")) return 0;
    for (int dir = 0; dir < NUM_DIRECTION_TYPES; ++dir)
    {
        const CvPlot* adjacent = plotDirection(from->getX(), from->getY(), (DirectionTypes)dir);
        if (!adjacent) continue;
        for (int i = 0; i < adjacent->getNumUnits(); ++i)
        {
            const CvUnit* other = adjacent->getUnitByIndex(i);
            if (other && other != unit && other->getOwner() == unit->getOwner() && !other->isDelayedDeath() &&
                Promo(other, "PROMOTION_OLMEC_DINOSAUR")) return 10;
        }
    }
    return 0;
}
inline bool CanPromote(const CvUnit* unit, PromotionTypes promotion)
{
    if ((promotion == Id("PROMOTION_COVER_1") || promotion == Id("PROMOTION_COVER_2")) &&
        Promo(unit, "PROMOTION_RLYEH_AMORPHOUS")) return false;
    if (promotion == Id("PROMOTION_OLMEC_PACK_HUNTER") || promotion == Id("PROMOTION_OLMEC_THICK_HIDE") ||
        promotion == Id("PROMOTION_OLMEC_APEX_PREDATOR"))
    {
        if (!Promo(unit, "PROMOTION_OLMEC_DINOSAUR")) return false;
        if (promotion != Id("PROMOTION_OLMEC_PACK_HUNTER") && !Promo(unit, "PROMOTION_OLMEC_PACK_HUNTER")) return false;
        if (promotion == Id("PROMOTION_OLMEC_APEX_PREDATOR") && !Promo(unit, "PROMOTION_OLMEC_THICK_HIDE")) return false;
    }
    return true;
}
inline void Converted(CvUnit* unit)
{
    if (!Promo(unit, "PROMOTION_RLYEH_AMORPHOUS")) return;
    int removed = 0;
    const char* covers[] = { "PROMOTION_COVER_2", "PROMOTION_COVER_1" };
    for (int i = 0; i < 2; ++i)
    {
        const int id = Id(covers[i]);
        if (id >= 0 && unit->isHasPromotion((PromotionTypes)id))
        {
            unit->setHasPromotion((PromotionTypes)id, false);
            ++removed;
        }
    }
    if (removed)
    {
        unit->setLevel(std::max(1, unit->getLevel() - removed));
        unit->setPromotionReady(unit->getExperience() >= unit->experienceNeeded() && unit->canAcquirePromotionAny());
    }
}
inline void Trained(const CvCity* city, CvUnit* unit)
{
    if (!Promo(unit, "PROMOTION_OLMEC_DINOSAUR") || !Building(city, "BUILDING_OLMEC_OBSIDIAN_ALTAR")) return;
    const int promotion = Id("PROMOTION_OLMEC_PACK_HUNTER");
    if (promotion >= 0)
        unit->setHasPromotion((PromotionTypes)promotion, true);
    const int blessing = Id("PROMOTION_OLMEC_ALTAR_BLESSING");
    if (blessing >= 0)
        unit->setHasPromotion((PromotionTypes)blessing, true);
}
inline int AjawRanged(const CvUnit* unit, int fallback)
{
    const int id = Id("UNIT_TIKAL_AJAW");
    if (id < 0 || unit->getUnitType() != id) return fallback;
    const int strengths[] = {12, 19, 25, 32, 43, 75, 120, 200};
    const int era = (int)GET_PLAYER(unit->getOwner()).GetCurrentEra();
    return strengths[std::max(0, std::min(7, era))];
}
inline void Lost(const CvUnit* unit, PlayerTypes killer)
{
    if (killer != NO_PLAYER && killer != unit->getOwner() && !unit->isDelayedDeath() &&
        Trait(unit->getOwner(), "TRAIT_QIN"))
        GET_PLAYER(unit->getOwner()).changeJONSCulture(std::max(0, unit->getUnitInfo().GetCombat()));
    // Sovngarde: units trained in its city return half their base strength as Faith.
    if (killer != NO_PLAYER && killer != unit->getOwner() && !unit->isDelayedDeath() &&
        Promo(unit, "PROMOTION_SKYRIM_SOVNGARDE"))
        GET_PLAYER(unit->getOwner()).ChangeFaith(std::max(0, unit->getUnitInfo().GetCombat()) / 2);
}
// Fus Ro Dah: the positive terrain part of CvPlot::defenseModifier (Hills/Mountain or feature).
// Flat-land penalties, improvements and the defender's own promotions are unchanged.
inline int FusRoDahTerrain(const CvUnit* attacker, const CvPlot* plot)
{
    if (!attacker || !plot || !Promo(attacker, "PROMOTION_SKYRIM_FUS_RO_DAH")) return 0;
    int terrain = 0;
    if (plot->isHills() || plot->isMountain()) terrain = GC.getHILLS_EXTRA_DEFENSE();
    else if (plot->getFeatureType() != NO_FEATURE) terrain = GC.getFeatureInfo(plot->getFeatureType())->getDefenseModifier();
    return std::max(0, terrain);
}
// Combat runs on every client; only the owner's client (the host for AI players) sends the line.
inline void SkyrimChat(PlayerTypes owner, const CvString& text)
{
    CvGame& game = GC.getGame();
    if (!game.isNetworkMultiPlayer())
    {
        if (game.getActivePlayer() != NO_PLAYER)
            DLLUI->AddMessage(0, game.getActivePlayer(), false, GC.getEVENT_MESSAGE_TIME(), text.c_str());
        return;
    }
    if (owner == game.getActivePlayer() || (gDLL->IsHost() && !GET_PLAYER(owner).isHuman()))
        gDLL->sendChat(text, CHATTARGET_ALL, NO_PLAYER);
}
inline void ArrowToTheKnee(const CvUnit* victim, const CvUnit* killer)
{
    if (!victim || !killer || !victim->isDelayedDeath() || killer->getOwner() == victim->getOwner() ||
        !Civ(victim->getOwner(), "CIVILIZATION_SKYRIM")) return;
    const int unitClass = killer->getUnitClassType();
    if (unitClass != Id("UNITCLASS_ARCHER") && unitClass != Id("UNITCLASS_COMPOSITE_BOWMAN") &&
        unitClass != Id("UNITCLASS_CROSSBOWMAN")) return;
    const CvString name = GetLocalizedText(victim->getUnitInfo().GetDescriptionKey());
    const char first = name.empty() ? 'x' : (char)tolower(name[0]);
    const CvString unit = CvString(strchr("aeiou", first) ? "an " : "a ") + name;
    SkyrimChat(victim->getOwner(), GetLocalizedText("TXT_KEY_SKIRM_SKYRIM_ARROW", unit.c_str()));
}
inline void CombatDeaths(const CvUnit* attacker, const CvUnit* defender)
{
    ArrowToTheKnee(defender, attacker);
    ArrowToTheKnee(attacker, defender);
}
// Fus Ro Dah: the enemy is pushed back whenever it survives, not only when the attacker did more damage.
inline bool AlwaysPushBack(const CvUnit* attacker)
{
    return Promo(attacker, "PROMOTION_SKYRIM_FUS_RO_DAH");
}
inline void FellBack(const CvUnit* attacker)
{
    if (Promo(attacker, "PROMOTION_SKYRIM_FUS_RO_DAH"))
        SkyrimChat(attacker->getOwner(), GetLocalizedText("TXT_KEY_SKIRM_SKYRIM_FUS_RO_DAH"));
}
// Dragonborn: +1 Faith for each city whose current production is a unit.
inline void SkyrimTurn(CvPlayer& player)
{
    if (!Civ(player.GetID(), "CIVILIZATION_SKYRIM")) return;
    int faith = 0, loop = 0;
    for (const CvCity* city = player.firstCity(&loop); city; city = player.nextCity(&loop))
        if (city->isProductionUnit()) ++faith;
    if (faith) player.ChangeFaith(faith);
}
// Assassin: +33% damage dealt to Ancient and Classical Era units (Era of the PrereqTech; no tech counts as Ancient).
inline bool AncientOrClassical(const CvUnit* unit)
{
    const TechTypes tech = (TechTypes)unit->getUnitInfo().GetPrereqAndTech();
    if (tech == NO_TECH) return true;
    const CvTechEntry* info = GC.getTechInfo(tech);
    const int classical = Id("ERA_CLASSICAL");
    return info && classical >= 0 && info->GetEra() <= classical;
}
inline int AssassinDamage(const CvUnit* dealer, const CvUnit* target, int damage)
{
    const int assassin = Id("UNIT_ASSASSIN_ASSASSIN");
    return assassin >= 0 && dealer && target && dealer->getUnitType() == assassin && AncientOrClassical(target) ?
        damage * 133 / 100 : damage;
}
// Behind Enemy Lines: on every turn divisible by 5 from turn 10, spy surveillance sight of one random city of a
// civ at war with the Assassin player, until the start of its next turn. The revealed city plot is kept as
// X+1/Y+1 copies of two hidden buildings in the Capital, so the sight is removed correctly after loading.
inline int StoredCoordinate(CvPlayer& player, int building)
{
    int count = 0, loop = 0;
    for (const CvCity* city = player.firstCity(&loop); city; city = player.nextCity(&loop))
        count += city->GetCityBuildings()->GetNumRealBuilding((BuildingTypes)building);
    return count - 1;
}
inline void StoreCoordinate(CvPlayer& player, int building, int value)
{
    const CvCity* capital = player.getCapitalCity();
    int loop = 0;
    for (CvCity* city = player.firstCity(&loop); city; city = player.nextCity(&loop))
    {
        const int wanted = capital && city->GetID() == capital->GetID() ? value + 1 : 0;
        if (city->GetCityBuildings()->GetNumRealBuilding((BuildingTypes)building) != wanted)
            city->GetCityBuildings()->SetNumRealBuilding((BuildingTypes)building, wanted);
    }
}
// The spy notification type gives the spy icon in the stock UI and EUI; a custom type could only show the generic icon
// without replacing NotificationPanel. The marker in its extra data keeps real spy notifications untouched.
inline bool IsAssassinNotification(NotificationTypes type, int extraData)
{
    return type == NOTIFICATION_SPY_REPLACEMENT && extraData == 1096979265;
}
inline void AssassinTurn(CvPlayer& player)
{
    const int storeX = Id("BUILDING_ASSASSIN_TARGET_X"), storeY = Id("BUILDING_ASSASSIN_TARGET_Y");
    if (storeX < 0 || storeY < 0 || !Civ(player.GetID(), "CIVILIZATION_ASSASSIN") || !player.getCapitalCity()) return;
    const int range = GC.getESPIONAGE_SURVEILLANCE_SIGHT_RANGE();
    CvPlot* previous = GC.getMap().plot(StoredCoordinate(player, storeX), StoredCoordinate(player, storeY));
    if (previous) previous->changeAdjacentSight(player.getTeam(), range, false, NO_INVISIBLE, NO_DIRECTION, false);
    int x = -1, y = -1;
    const int turn = GC.getGame().getGameTurn();
    if (turn >= 10 && turn % 5 == 0)
    {
        std::vector<CvCity*> targets;
        for (int other = 0; other < MAX_CIV_PLAYERS; ++other)
        {
            CvPlayer& enemy = GET_PLAYER((PlayerTypes)other);
            if (!enemy.isAlive() || enemy.getTeam() == player.getTeam() || !GET_TEAM(player.getTeam()).isAtWar(enemy.getTeam())) continue;
            int loop = 0;
            for (CvCity* city = enemy.firstCity(&loop); city; city = enemy.nextCity(&loop)) targets.push_back(city);
        }
        if (!targets.empty())
        {
            CvPlot* plot = targets[GC.getGame().getJonRandNum(targets.size(), "Assassin Behind Enemy Lines")]->plot();
            plot->changeAdjacentSight(player.getTeam(), range, true, NO_INVISIBLE, NO_DIRECTION, false);
            x = plot->getX();
            y = plot->getY();
        }
    }
    StoreCoordinate(player, storeX, x);
StoreCoordinate(player, storeY, y);
    // A notification of its own, so it works with any interface. Clicking it opens the city, see CvNotifications::Activate.
    CvPlot* revealed = GC.getMap().plot(x, y);
    if (revealed && revealed->getPlotCity() && player.isHuman() && player.GetNotifications())
        player.GetNotifications()->Add(NOTIFICATION_SPY_REPLACEMENT,
            GetLocalizedText("TXT_KEY_SKIRM_ASSASSIN_NOTIFICATION", revealed->getPlotCity()->getNameKey()),
            GetLocalizedText("TXT_KEY_SKIRM_ASSASSIN_NOTIFICATION_SHORT"), x, y, -1, 1096979265);
}
// Behind Enemy Lines: like a spy in the city, the revealed city's screen can be opened while the sight lasts.
inline bool AssassinNotificationExpired(PlayerTypes owner, int x, int y)
{
    const int storeX = Id("BUILDING_ASSASSIN_TARGET_X"), storeY = Id("BUILDING_ASSASSIN_TARGET_Y");
    if (storeX < 0 || storeY < 0 || owner < 0 || owner >= MAX_MAJOR_CIVS) return true;
    CvPlayer& player = GET_PLAYER(owner);
    if (x != StoredCoordinate(player, storeX) || y != StoredCoordinate(player, storeY)) return true;
    const CvPlot* plot = GC.getMap().plot(x, y);
    return !plot || !plot->getPlotCity();
}
inline bool AssassinCanOpenCity(PlayerTypes opener, const CvCity* city)
{
    const int storeX = Id("BUILDING_ASSASSIN_TARGET_X"), storeY = Id("BUILDING_ASSASSIN_TARGET_Y");
    if (storeX < 0 || storeY < 0 || !city || opener < 0 || opener >= MAX_MAJOR_CIVS || !Civ(opener, "CIVILIZATION_ASSASSIN")) return false;
    CvPlayer& player = GET_PLAYER(opener);
    return city->getX() == StoredCoordinate(player, storeX) && city->getY() == StoredCoordinate(player, storeY);
}
// Stonemason's Temple: units trained there carry the marker promotion (TrainedFreePromotion). At the start of the
// owner's turn they get the +5% promotion if they stand next to an own Assassin, otherwise lose it.
inline void StonemasonTurn(CvPlayer& player)
{
    const int marker = Id("PROMOTION_ASSASSIN_STONEMASON"), active = Id("PROMOTION_ASSASSIN_STONEMASON_ACTIVE");
    const int assassin = Id("UNIT_ASSASSIN_ASSASSIN");
    if (marker < 0 || active < 0 || assassin < 0) return;
    int loop = 0;
    for (CvUnit* unit = player.firstUnit(&loop); unit; unit = player.nextUnit(&loop))
    {
        bool nextToAssassin = false;
        if (unit->isHasPromotion((PromotionTypes)marker) && unit->plot())
            for (int direction = 0; direction < NUM_DIRECTION_TYPES && !nextToAssassin; ++direction)
            {
                const CvPlot* adjacent = plotDirection(unit->getX(), unit->getY(), (DirectionTypes)direction);
                for (int i = 0; adjacent && i < adjacent->getNumUnits() && !nextToAssassin; ++i)
                {
                    const CvUnit* other = adjacent->getUnitByIndex(i);
                    nextToAssassin = other && other->getOwner() == player.GetID() && other->getUnitType() == assassin && !other->isDelayedDeath();
                }
            }
        if (unit->isHasPromotion((PromotionTypes)active) != nextToAssassin) unit->setHasPromotion((PromotionTypes)active, nextToAssassin);
    }
}
// Simming to Space: +100% Food/Production while the team is at war with no civilization or
// city-state (barbarians do not count). Rocket Scientists: +15% Science for the Sim City player.
inline int SimCityModifier(const CvCity* city, YieldTypes yield, CvString* tip)
{
    if (!Civ(city->getOwner(), "CIVILIZATION_SIMCITY")) return 0;
    int modifier = 0;
    if ((yield == YIELD_FOOD || yield == YIELD_PRODUCTION) && GET_TEAM(city->getTeam()).getAtWarCount(false) == 0)
    {
        modifier += 100;
        if (tip) GC.getGame().BuildProdModHelpText(tip, "TXT_KEY_PRODMOD_SIMCITY_PEACE", 100);
    }
    const int rocket = Id("PROJECT_SIMCITY_ROCKET_SCIENTISTS");
    if (yield == YIELD_SCIENCE && rocket >= 0 && GET_TEAM(city->getTeam()).getProjectCount((ProjectTypes)rocket) > 0)
    {
        modifier += 15;
        if (tip) GC.getGame().BuildProdModHelpText(tip, "TXT_KEY_PRODMOD_SIMCITY_ROCKET", 15);
    }
    return modifier;
}
// +1 Science per constructed building; wonders (world, team, national) and hidden helper buildings (Cost -1) do not count.
inline int SimCityBuildingScience(const CvCity* city, YieldTypes yield)
{
    if (yield != YIELD_SCIENCE || !Civ(city->getOwner(), "CIVILIZATION_SIMCITY")) return 0;
    int count = 0;
    for (int i = 0; i < GC.getNumBuildingInfos(); ++i)
    {
        CvBuildingEntry* info = GC.getBuildingInfo((BuildingTypes)i);
        if (!info || info->GetProductionCost() <= 0 || city->GetCityBuildings()->GetNumBuilding((BuildingTypes)i) <= 0) continue;
        const CvBuildingClassInfo* cls = GC.getBuildingClassInfo((BuildingClassTypes)info->GetBuildingClassType());
        if (cls && (cls->getMaxGlobalInstances() > 0 || cls->getMaxTeamInstances() > 0 || cls->getMaxPlayerInstances() > 0)) continue;
        ++count;
    }
    return count;
}
// City Founder: +10 Gold and +10 Golden Age points once its city exists.
inline void SimCityFounded(const CvUnit* unit, const CvPlot* plot)
{
    if (unit->getUnitType() != Id("UNIT_SIMCITY_CITY_FOUNDER") || !plot->isCity() || plot->getOwner() != unit->getOwner()) return;
    CvPlayer& player = GET_PLAYER(unit->getOwner());
    player.GetTreasury()->ChangeGold(10);
    player.ChangeGoldenAgeProgressMeter(10);
}
// Rocket Scientists replaces the Apollo Program for Sim City: Sim City cannot build Apollo and only
// Sim City can build Rocket Scientists. A team gets one of the two, with the same limits as one project
// (MaxTeamInstances 1): hidden once the other is complete, unavailable while a teammate is making the other.
inline bool SimCityCanCreate(PlayerTypes owner, ProjectTypes project, bool bContinue, bool bTestVisible)
{
    const int apollo = Id("PROJECT_APOLLO_PROGRAM"), rocket = Id("PROJECT_SIMCITY_ROCKET_SCIENTISTS");
    if (rocket < 0 || owner == NO_PLAYER || (project != apollo && project != rocket)) return true;
    if (Civ(owner, "CIVILIZATION_SIMCITY") != (project == rocket)) return false;
    const CvTeam& team = GET_TEAM(GET_PLAYER(owner).getTeam());
    const ProjectTypes other = (ProjectTypes)(project == rocket ? apollo : rocket);
    if (team.getProjectCount(other) > 0) return false;
    return bTestVisible || bContinue || team.getProjectMaking(other) == 0;
}
// Project count for rules that need "the space race has started" (spaceship parts, AI, capital art,
// victory screen): Rocket Scientists counts as the Apollo Program there, without changing the Apollo count.
inline int SpaceRaceProjectCount(const CvTeam& team, ProjectTypes project)
{
    const int count = team.getProjectCount(project);
    if (count > 0 || project != (ProjectTypes)Id("PROJECT_APOLLO_PROGRAM")) return count;
    const int rocket = Id("PROJECT_SIMCITY_ROCKET_SCIENTISTS");
    return rocket >= 0 && team.getProjectCount((ProjectTypes)rocket) > 0 ? 1 : 0;
}
inline bool IsRocketScientists(ProjectTypes project)
{
    const int rocket = Id("PROJECT_SIMCITY_ROCKET_SCIENTISTS");
    return rocket >= 0 && project == (ProjectTypes)rocket;
}
inline UnitTypes TradeUnit(UnitTypes fallback, PlayerTypes owner)
{
    if (fallback == NO_UNIT || owner == NO_PLAYER ||
        !(Civ(owner, "CIVILIZATION_ATLANTIS") || Civ(owner, "CIVILIZATION_OREGON"))) return fallback;
    return (UnitTypes)GET_PLAYER(owner).getCivilizationInfo().getCivilizationUnits(
        (UnitClassTypes)GC.getUnitInfo(fallback)->GetUnitClassType());
}
}
#endif
