-- Skirm building rules. Runs inside the game core's construction checks on every client, so it must stay deterministic.
-- Georgia (Ecclesiastical Architecture) builds religious buildings with Production instead of Faith (Trait_BuildingCostOverride),
-- but only those whose belief the city's majority religion has, the same rule as buying them with Faith.
-- Other traits with cost overrides keep their own rules, e.g. Rashidun builds Mosques without any belief.

local TRAIT = "TRAIT_ECCLESIASTICAL_ARCHITECTURE";
local iPantheon = GameInfoTypes.RELIGION_PANTHEON;

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = TRAIT } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

-- Building ID -> set of belief IDs that unlock its building class.
local tUnlockingBeliefs = {};
for row in GameInfo.Trait_BuildingCostOverride{ TraitType = TRAIT, YieldType = "YIELD_PRODUCTION" } do
	local building = GameInfo.Buildings[ row.BuildingType ];
	if building ~= nil and tUnlockingBeliefs[ building.ID ] == nil then
		local beliefs = {};
		for unlock in GameInfo.Belief_BuildingClassFaithPurchase{ BuildingClassType = building.BuildingClass } do
			beliefs[ GameInfoTypes[ unlock.BeliefType ] ] = true;
		end
		tUnlockingBeliefs[ building.ID ] = beliefs;
	end
end

function SkirmCityCanConstruct( iPlayer, iCity, iBuilding )
	local tBeliefs = tUnlockingBeliefs[ iBuilding ];
	if tBeliefs == nil then
		return true;
	end

	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil or not tLeaders[ pPlayer:GetLeaderType() ] then
		return true;
	end

	local pCity = pPlayer:GetCityByID( iCity );
	if pCity == nil then
		return true;
	end

	local iReligion = pCity:GetReligiousMajority();
	if iReligion == nil or iReligion <= iPantheon then
		return false;
	end

	for _, iBelief in ipairs( Game.GetBeliefsInReligion( iReligion ) ) do
		if tBeliefs[ iBelief ] then
			return true;
		end
	end
	return false;
end
GameEvents.CityCanConstruct.Add( SkirmCityCanConstruct );
