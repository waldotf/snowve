-- Free Mind (Freedom tier 3), 2026-11 rework.
-- The policy tables give the Science, Gold, Production and Faith parts (CIV5Policies.xml).
-- They can't give Culture %, unit XP or local Happiness % from a building, so this file keeps hidden dummy buildings in step:
--   +25% Culture in the National Epic city and in the Hermitage city
--   +30 XP for units trained in the Heroic Epic city
--   +25% local Happiness in the Circus Maximus city (Buildings.LocalHappinessModifier)
-- Only GameEvents are used, so every PC runs the same changes in the same order (MP safe).

local iFreeMind = GameInfoTypes["POLICY_FREE_MIND"]

local tFreeMindDummies = {
	{ sClass = "BUILDINGCLASS_NATIONAL_EPIC", sDummy = "BUILDING_FREE_MIND_NATIONAL_EPIC" },
	{ sClass = "BUILDINGCLASS_HERMITAGE",     sDummy = "BUILDING_FREE_MIND_HERMITAGE" },
	{ sClass = "BUILDINGCLASS_HEROIC_EPIC",   sDummy = "BUILDING_FREE_MIND_HEROIC_EPIC" },
	{ sClass = "BUILDINGCLASS_CIRCUS_MAXIMUS", sDummy = "BUILDING_FREE_MIND_CIRCUS_MAXIMUS" },
}

-- Every building of the wonder's class counts, in case a civ ever gets a unique version.
for _, t in ipairs(tFreeMindDummies) do
	t.iDummy = GameInfoTypes[t.sDummy]
	t.tWonders = {}
	for row in GameInfo.Buildings{ BuildingClass = t.sClass } do
		table.insert(t.tWonders, row.ID)
	end
end

local function FreeMind_CityHasAny(pCity, tBuildings)
	for _, iBuilding in ipairs(tBuildings) do
		if pCity:IsHasBuilding(iBuilding) then
			return true
		end
	end
	return false
end

local function FreeMind_Sync(iPlayer)
	local pPlayer = Players[iPlayer]
	if pPlayer == nil or not pPlayer:IsAlive() or pPlayer:IsMinorCiv() or pPlayer:IsBarbarian() then
		return
	end
	local bHasPolicy = pPlayer:HasPolicy(iFreeMind)
	for pCity in pPlayer:Cities() do
		for _, t in ipairs(tFreeMindDummies) do
			local iWant = 0
			if bHasPolicy and FreeMind_CityHasAny(pCity, t.tWonders) then
				iWant = 1
			end
			if pCity:GetNumRealBuilding(t.iDummy) ~= iWant then
				pCity:SetNumRealBuilding(t.iDummy, iWant)
			end
		end
	end
end

-- Taking Free Mind
function FreeMind_OnPolicyAdopted(iPlayer, iPolicy)
	if iPolicy == iFreeMind then
		FreeMind_Sync(iPlayer)
	end
end

-- Building one of the wonders while holding Free Mind
function FreeMind_OnCityConstructed(iPlayer, iCity, iBuilding)
	local pPlayer = Players[iPlayer]
	if pPlayer ~= nil and pPlayer:HasPolicy(iFreeMind) then
		FreeMind_Sync(iPlayer)
	end
end

-- Turn start catches everything else: losing Freedom on an ideology switch, captured or razed cities, IGE changes.
function FreeMind_OnPlayerDoTurn(iPlayer)
	FreeMind_Sync(iPlayer)
end

GameEvents.PlayerAdoptPolicy.Add(FreeMind_OnPolicyAdopted)
GameEvents.CityConstructed.Add(FreeMind_OnCityConstructed)
GameEvents.PlayerDoTurn.Add(FreeMind_OnPlayerDoTurn)
