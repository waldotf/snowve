// Included in CvUnitMovement.cpp after the original includes.
// Preparation prototype: no new serialized fields, and no Lua fallback gate yet.
namespace
{
int ParaguayMovementCost(const CvUnit* pUnit, const CvPlot* pFromPlot,
    const CvPlot* pToPlot, int iCost)
{
    // Use the hypothetical path endpoints, not the unit's current embark state:
    // path searches can evaluate land steps after a future disembarkation.
    if (pUnit->getDomainType() != DOMAIN_LAND || pFromPlot->isWater() ||
        pToPlot->isWater() || plotDistance(pFromPlot->getX(), pFromPlot->getY(),
            pToPlot->getX(), pToPlot->getY()) != 1)
        return iCost;

    const PlayerTypes eOwner = pToPlot->getOwner();
    if (eOwner == NO_PLAYER ||
        !GET_TEAM(pUnit->getTeam()).isAtWar(GET_PLAYER(eOwner).getTeam()))
        return iCost;

    // Do not cache database IDs across database reloads; missing trait is inert.
    const TraitTypes eTrait = (TraitTypes)GC.getInfoTypeForString("TRAIT_PARAGUAY", true);
    if (eTrait == NO_TRAIT)
        return iCost;

    int iExtra = 0;
    if (GET_PLAYER(pUnit->getOwner()).GetPlayerTraits()->HasTrait(eTrait))
        iExtra += iCost / 2;
    if (GET_PLAYER(eOwner).GetPlayerTraits()->HasTrait(eTrait))
        iExtra += GC.getMOVE_DENOMINATOR();

    // INT_MAX means a full-turn terrain cost; never overflow that sentinel.
    return iCost > INT_MAX - iExtra ? INT_MAX : iCost + iExtra;
}
}
