include("snowveutilities.lua")

-- Italy (Rinascimento): finishing a policy tree starts a Golden Age. Each tree has a
-- BUILDING_ITALY_TRAIT_* (GoldenAge = true) that is put in the capital once the tree is
-- finished; the building's Golden Age fires when it is added.
--
-- Snowve: the tree must really be finished. The old checks listed a few of each tree's
-- policies by hand (Aesthetics, Exploration and Rationalism only 2 of 5; Tradition missed
-- Legalism, Liberty Citizenship and Republic, Honor Warrior Code and Professional Army, Piety
-- Organized Religion, Patronage Cultural Diplomacy and Merchant Confederacy, Commerce
-- Mercantilism and Caravans), so the Golden Age came before the tree was done. Now the
-- adopted policy's branch is asked with IsPolicyBranchFinished, which the engine sets when
-- every policy of the branch is held (CvPlayerPolicies::SetPolicy), before this hook runs.
-- Ideology branches have no building and never trigger.

local iCiv = GameInfoTypes["CIVILIZATION_ITALY"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

local tBranchBuildings = {
	POLICY_BRANCH_TRADITION   = "BUILDING_ITALY_TRAIT_TRADITION",
	POLICY_BRANCH_LIBERTY     = "BUILDING_ITALY_TRAIT_LIBERTY",
	POLICY_BRANCH_HONOR       = "BUILDING_ITALY_TRAIT_HONOR",
	POLICY_BRANCH_PIETY       = "BUILDING_ITALY_TRAIT_PIETY",
	POLICY_BRANCH_PATRONAGE   = "BUILDING_ITALY_TRAIT_PATRONAGE",
	POLICY_BRANCH_AESTHETICS  = "BUILDING_ITALY_TRAIT_AESTHETICS",
	POLICY_BRANCH_COMMERCE    = "BUILDING_ITALY_TRAIT_COMMERCE",
	POLICY_BRANCH_EXPLORATION = "BUILDING_ITALY_TRAIT_EXPLORATION",
	POLICY_BRANCH_RATIONALISM = "BUILDING_ITALY_TRAIT_RATIONALISM",
}

function Italy_OnPolicyAdopted(playerID, policyID)
	local player = Players[playerID]
	if player == nil or player:GetCivilizationType() ~= iCiv then
		return
	end
	local policy = GameInfo.Policies[policyID]
	if policy == nil or policy.PolicyBranchType == nil then
		return
	end
	local buildingType = tBranchBuildings[policy.PolicyBranchType]
	local branch = GameInfo.PolicyBranchTypes[policy.PolicyBranchType]
	if buildingType == nil or branch == nil or not player:IsPolicyBranchFinished(branch.ID) then
		return
	end
	local iBuilding = GameInfoTypes[buildingType]
	-- Once per tree: the building stays where it was put, even if the capital moves.
	if iBuilding == nil or player:CountNumBuildings(iBuilding) > 0 then
		return
	end
	local pCity = player:GetCapitalCity()
	if pCity ~= nil then
		pCity:SetNumRealBuilding(iBuilding, 1)
	end
end

if bIsActive then
	GameEvents.PlayerAdoptPolicy.Add(Italy_OnPolicyAdopted)
end
