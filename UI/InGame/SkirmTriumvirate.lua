-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Triumvirate. Runs inside the game core's events on every client, so it must stay deterministic.
-- Amicitia et Clientela: units purchased with Gold cost 20% less. Only policies change the purchase cost of units
-- (Policies.UnitPurchaseCostModifier), so each Triumvirate player gets the hidden POLICY_TRIUMVIRATE_CLIENTELA. It has no
-- branch, so nobody can adopt it and the policy screen does not show it. Every policy a player has counts towards the
-- cost of the next one, minus the free policies the player ever got (CvPlayerPolicies::GetNextPolicyCost). So the count
-- of free policies is raised by one and set back right away: that counts one more free policy ever and leaves the cost
-- as it was. SetNumFreePolicies, unlike ChangeNumFreePolicies, adds no "free policy" notification.
-- The 15 XP and the Gold from garrisons are on the hidden BUILDING_TRIUMVIRATE_CLIENTELA (Traits.FreeBuilding).

local TRAIT = "TRAIT_TRIUMVIRATE";
local iPolicy = GameInfoTypes.POLICY_TRIUMVIRATE_CLIENTELA;

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = TRAIT } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

local function GrantClientela( pPlayer )
	if pPlayer == nil or not pPlayer:IsAlive() or tLeaders[ pPlayer:GetLeaderType() ] ~= true or pPlayer:HasPolicy( iPolicy ) then
		return;
	end
	pPlayer:SetHasPolicy( iPolicy, true );
	local iFree = pPlayer:GetNumFreePolicies();
	pPlayer:SetNumFreePolicies( iFree + 1 );
	pPlayer:SetNumFreePolicies( iFree );
end

-- Nothing can be bought before the first city, so the policy comes with it. Turn start catches games that started
-- before this file existed.
function SkirmTriumvirateCityFounded( iPlayer, iX, iY )
	GrantClientela( Players[ iPlayer ] );
end
GameEvents.PlayerCityFounded.Add( SkirmTriumvirateCityFounded );

function SkirmTriumvirateDoTurn( iPlayer )
	GrantClientela( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmTriumvirateDoTurn );
