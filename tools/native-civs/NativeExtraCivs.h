#ifndef SKIRM_NATIVE_EXTRA_CIVS_H
#define SKIRM_NATIVE_EXTRA_CIVS_H
#include "NativeCivs.h"
#include "CvTreasury.h"
#include "CvCityCitizens.h"
#include "CvImprovementClasses.h"
#include "CvInfos.h"
#include "CvNotifications.h"
#include "NativeCivState.h"

namespace NativeCivs
{
inline int Pillaged(const CvCity* city)
{
    if (!Civ(city->getOwner(), "CIVILIZATION_WALLACHIA")) return 0;
    int count = 0;
    for (int i = 0; i < NUM_CITY_PLOTS; ++i)
    {
        const CvPlot* plot = plotCity(city->getX(), city->getY(), i);
        if (plot && plot->getOwner() == city->getOwner() && !plot->isCity() &&
            (plot->IsImprovementPillaged() || plot->IsRoutePillaged())) ++count;
    }
    return count;
}
inline void WallachiaTurn(CvPlayer& player)
{
    if (!Civ(player.GetID(), "CIVILIZATION_WALLACHIA")) return;
    int loop;
    for (CvCity* city = player.firstCity(&loop); city; city = player.nextCity(&loop))
    {
        const int count = Pillaged(city);
        if (!count) continue;
        city->ChangeResistanceTurns(-std::min(count, city->GetResistanceTurns()));
        if (city->GetRazingTurns() > 1) city->ChangeRazingTurns(-std::min(count, city->GetRazingTurns() - 1));
        if (city->getProductionUnit() != NO_UNIT) city->changeProduction(count * 2);
    }
}
inline void Gym(CvCity* city, BuildingTypes building)
{
    if (building != Id("BUILDING_POKEMON_GYM")) return;
    const int marker = Id("BUILDING_POKEMON_GYM_USED");
    if (marker < 0 || city->GetCityBuildings()->GetNumRealBuilding((BuildingTypes)marker) > 0) return;
    // Retain the existing saved once-per-city marker, including capture behavior.
    city->GetCityBuildings()->SetNumRealBuilding((BuildingTypes)marker, 1);
    const int kinds[] = { Id("UNITCOMBAT_MELEE"), Id("UNITCOMBAT_ARCHER"), Id("UNITCOMBAT_SIEGE") };
    UnitTypes best[] = { NO_UNIT, NO_UNIT, NO_UNIT };
    int costs[] = { -1, -1, -1 };
    CvPlayer& player = GET_PLAYER(city->getOwner());
    for (int i = 0; i < GC.getNumUnitInfos(); ++i)
    {
        CvUnitEntry* info = GC.getUnitInfo((UnitTypes)i);
        if (!info || info->GetCombat() <= 0 || info->IsFound() || info->IsFoundAbroad()) continue;
        for (int k = 0; k < 3; ++k)
            if (kinds[k] >= 0 && info->GetUnitCombatType() == kinds[k] && info->GetProductionCost() > costs[k] &&
                player.canTrain((UnitTypes)i, false, true, false, false))
            { best[k] = (UnitTypes)i; costs[k] = info->GetProductionCost(); }
    }
    std::vector<UnitTypes> choices;
    for (int k = 0; k < 3; ++k) if (best[k] != NO_UNIT) choices.push_back(best[k]);
    if (!choices.empty())
    {
        CvUnit* unit = player.initUnit(choices[GC.getGame().getJonRandNum((int)choices.size(), "Pokemon Gym unit")], city->getX(), city->getY());
        if (unit) unit->jumpToNearestValidPlot();
    }
}

// Creative Mode state lives in the player's existing synchronized, saved script
// data instead of copied dummy buildings. Preserve other bytes in that field.
inline const char* CreativeKey(int option)
{
    const char* names[] = { "FOOD", "PRODUCTION", "GOLD", "CULTURE", "FAITH", "GOLDEN_AGE", "ENGINEER", "TILES", "UNIT" };
    return names[option];
}
inline CvCity* CreativeCapital(CvPlayer& player)
{
    int loop;
    for (CvCity* city = player.firstCity(&loop); city; city = player.nextCity(&loop))
        if (city->IsOriginalCapital() && city->getOriginalOwner() == player.GetID()) return city;
    return NULL;
}
inline NotificationTypes CreativeNotificationType()
{
    return (NotificationTypes)FString::Hash("NOTIFICATION_SKIRM_CREATIVE_MODE");
}
inline bool CreativePending(CvPlayer& player)
{
    return Civ(player.GetID(), "CIVILIZATION_MINECRAFT") && player.isHuman() &&
        ReadCreative(player).pending == GC.getGame().getGameTurn() + 1 && CreativeCapital(player) != NULL;
}
inline UnitTypes CreativeUnit(CvPlayer& player, int tech)
{
    UnitTypes best = NO_UNIT;
    int combat = INT_MAX, cost = INT_MAX;
    for (int i = 0; i < GC.getNumUnitInfos(); ++i)
    {
        CvUnitEntry* info = GC.getUnitInfo((UnitTypes)i);
        if (!info || info->GetDomainType() != DOMAIN_LAND || info->GetCombat() <= 0 || info->GetProductionCost() <= 0 ||
            info->GetPrereqAndTech() != tech || info->GetPolicyType() != NO_POLICY ||
            player.getCivilizationInfo().getCivilizationUnits((UnitClassTypes)info->GetUnitClassType()) != i) continue;
        if (info->GetCombat() < combat || (info->GetCombat() == combat && info->GetProductionCost() < cost))
        { best = (UnitTypes)i; combat = info->GetCombat(); cost = info->GetProductionCost(); }
    }
    return best;
}
inline void CreativeApply(CvPlayer& player, CvCity* city, CreativeState& state, int option)
{
    const int amount = CreativeAmount(state, option);
    switch (option)
    {
    case 0: city->changeFood(amount); break;
    case 1: city->changeProduction(amount); break;
    case 2: player.GetTreasury()->ChangeGold(amount); break;
    case 3: player.changeJONSCulture(amount); city->ChangeJONSCultureStored(amount); break;
    case 4: player.ChangeFaith(amount); break;
    case 5: player.ChangeGoldenAgeProgressMeter(amount); break;
    case 6:
        if (Id("SPECIALIST_ENGINEER") >= 0) city->GetCityCitizens()->ChangeSpecialistGreatPersonProgressTimes100((SpecialistTypes)Id("SPECIALIST_ENGINEER"), amount * 100);
        break;
    case 7:
        for (int i = 0; i < amount; ++i)
        { CvPlot* plot = city->GetNextBuyablePlot(); if (plot) plot->setOwner(player.GetID(), city->GetID(), true, true); }
        break;
    case 8:
        {
            UnitTypes type = CreativeUnit(player, state.tech - 1);
            if (type == NO_UNIT) type = CreativeUnit(player, NO_TECH);
            if (type != NO_UNIT)
            { CvUnit* unit = player.initUnit(type, city->getX(), city->getY()); if (unit) unit->jumpToNearestValidPlot(); }
        }
        break;
    }
    CreativeFinishChoice(state, option);
    SaveCreative(player, state);
}
inline int RandomCreative(const CreativeState& state)
{
    std::vector<int> allowed;
    for (int i = 0; i < 9; ++i) if (CreativeAllowed(state, i)) allowed.push_back(i);
    return allowed.empty() ? -1 : allowed[GC.getGame().getJonRandNum((int)allowed.size(), "Skirm Minecraft Creative Mode")];
}
inline void CreativeTurn(CvPlayer& player)
{
    if (!Civ(player.GetID(), "CIVILIZATION_MINECRAFT")) return;
    CreativeState state = ReadCreative(player);
    const int turn = GC.getGame().getGameTurn() + 1;
    if (state.turn == turn) return;
    state.turn = turn;
    const bool missed = state.pending > 0;
    state.pending = 0;
    CvCity* city = CreativeCapital(player);
    if (!city)
    {
        state.waited = 0;
        SaveCreative(player, state);
        return;
    }
    SaveCreative(player, state);
    if (city->getGameTurnFounded() >= GC.getGame().getGameTurn()) return;
    if (!player.isHuman()) { const int option = RandomCreative(state); if (option >= 0) CreativeApply(player, city, state, option); return; }
    if (missed)
    {
        if (!state.waited) { state.waited = 1; SaveCreative(player, state); }
        else { const int option = RandomCreative(state); if (option >= 0) CreativeApply(player, city, state, option); }
    }
    state.pending = turn;
    SaveCreative(player, state);
    // Dedicated calendar notice, with native Maya-style blocking/activation.
    // The payload is never passed to a unit-portrait lookup.
    if (player.GetNotifications()) player.GetNotifications()->Add(CreativeNotificationType(),
        GetLocalizedText("TXT_KEY_SKIRM_MINECRAFT_NOTIFICATION"), GetLocalizedText("TXT_KEY_TRAIT_MINECRAFT_SHORT"),
        city->getX(), city->getY(), -1, turn - 1);
}
inline bool CreativeChoice(PlayerTypes owner, UnitTypes type)
{
    // Reserved signed payload in the existing synchronized choice packet.
    // Sender identity is supplied by the engine. No dummy unit or GP counter.
    const int packet = (int)type;
    if (packet > -1000000000) return false;
    int option, turn;
    if (!DecodeCreative(packet, turn, option)) return true;
    {
        if (owner < 0 || owner >= MAX_PLAYERS || !Civ(owner, "CIVILIZATION_MINECRAFT")) return true;
        CvPlayer& player = GET_PLAYER(owner);
        CreativeState state = ReadCreative(player);
        CvCity* city = CreativeCapital(player);
        if (city && player.isHuman() && player.isTurnActive() && turn == GC.getGame().getGameTurn() &&
            state.pending == turn + 1 && CreativeAllowed(state, option))
        {
            state.pending = 0;
            CreativeApply(player, city, state, option);
        }
        return true; // Ignore stale, duplicate or malformed reserved packets.
    }
}
inline int CreativeStateValue(PlayerTypes owner, int building)
{
    if (owner < 0 || owner >= MAX_PLAYERS) return 0;
    CreativeState state = ReadCreative(GET_PLAYER(owner));
    if (building == Id("BUILDING_MINECRAFT_BONUS")) return state.bonus;
    if (building == Id("BUILDING_MINECRAFT_WAITED")) return state.waited;
    if (building == Id("BUILDING_MINECRAFT_PENDING")) return state.pending;
    if (building == Id("BUILDING_MINECRAFT_LAST_TECH")) return state.tech;
    if (building == Id("BUILDING_MINECRAFT_TURN")) return state.turn;
    for (int i = 0; i < 9; ++i)
    { std::string name = std::string("BUILDING_MINECRAFT_PICKED_") + CreativeKey(i); if (building == Id(name.c_str())) return (state.picked >> i) & 1; }
    return 0;
}
inline void CreativeTech(TeamTypes team, TechTypes tech, int change)
{
    if (change <= 0) return;
    for (int i = 0; i < MAX_MAJOR_CIVS; ++i)
    {
        CvPlayer& player = GET_PLAYER((PlayerTypes)i);
        if (player.isAlive() && player.getTeam() == team && Civ((PlayerTypes)i, "CIVILIZATION_MINECRAFT") && CreativeUnit(player, tech) != NO_UNIT)
        { CreativeState state = ReadCreative(player); state.tech = tech + 1; SaveCreative(player, state); }
    }
}
inline void SteveCreated(CvUnit* unit)
{
    const int promotion = Id("PROMOTION_MINECRAFT_STEVE");
    if (promotion >= 0 && unit->getUnitType() == Id("UNIT_MINECRAFT_STEVE") && Civ(unit->getOwner(), "CIVILIZATION_MINECRAFT"))
        unit->setHasPromotion((PromotionTypes)promotion, true);
}
inline void SteveOwner(CvUnit* unit)
{
    const int promotion = Id("PROMOTION_MINECRAFT_STEVE");
    if (promotion >= 0 && Promo(unit, "PROMOTION_MINECRAFT_STEVE") &&
        (!Civ(unit->getOwner(), "CIVILIZATION_MINECRAFT") || unit->GetOriginalOwner() != unit->getOwner()))
        unit->setHasPromotion((PromotionTypes)promotion, false);
}
inline BuildTypes SteveResourceBuild(const CvUnit* unit, const CvPlot* plot)
{
    if (!plot || !Civ(unit->getOwner(), "CIVILIZATION_MINECRAFT") || !Promo(unit, "PROMOTION_MINECRAFT_STEVE") || plot->getOwner() != unit->getOwner()) return NO_BUILD;
    const ResourceTypes resource = plot->getResourceType(unit->getTeam());
    const int used = Id("UNIT_MINECRAFT_STEVE_USED");
    if (resource == NO_RESOURCE || used < 0) return NO_BUILD;
    CvUnitEntry* info = GC.getUnitInfo((UnitTypes)used);
    for (int i = 0; i < GC.getNumBuildInfos(); ++i)
    {
        CvBuildInfo* build = GC.getBuildInfo((BuildTypes)i);
        if (!build || !info->GetBuilds(i) || build->getImprovement() == NO_IMPROVEMENT) continue;
        CvImprovementEntry* improvement = GC.getImprovementInfo((ImprovementTypes)build->getImprovement());
        if (improvement && improvement->IsImprovementResourceTrade(resource) && unit->canBuild(plot, (BuildTypes)i, false, true)) return (BuildTypes)i;
    }
    return NO_BUILD;
}
inline bool SteveBuild(CvUnit* unit)
{
    if (unit->getUnitType() != Id("UNIT_MINECRAFT_STEVE") || unit->isDelayedDeath() ||
        unit->isEmbarked() || unit->movesLeft() <= 0) return false;
    CvPlot* plot = unit->plot();
    const BuildTypes type = SteveResourceBuild(unit, plot);
    if (type == NO_BUILD) return false;
    CvBuildInfo* build = GC.getBuildInfo(type);
    if (plot->getFeatureType() != NO_FEATURE && build->isFeatureRemove(plot->getFeatureType())) plot->setFeatureType(NO_FEATURE);
    plot->setImprovementType((ImprovementTypes)build->getImprovement(), unit->getOwner());
    unit->setHasPromotion((PromotionTypes)Id("PROMOTION_MINECRAFT_STEVE"), false);
    unit->finishMoves();
    return true;
}
}
#endif
