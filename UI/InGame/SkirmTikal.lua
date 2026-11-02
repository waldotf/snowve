-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Tikal. Runs inside the game core's events on every client, so it must stay deterministic.
-- Ajaw: Ranged Combat Strength by era. The DLL scales only Combat by era (Units.CombatMedieval .. CombatModern, read
-- live in CvUnit::GetBaseCombatStrength), RangedCombat is fixed, and Lua cannot set it. So the Ajaw keeps
-- RangedCombat 12 and holds exactly one PROMOTION_TIKAL_AJAW_ERA_<n> (RangedAttackModifier) for its owner's current
-- era: 19, 25, 32, 43, 75, 120, 200 in the Classical to Information eras. Set when an Ajaw is created, when its
-- owner's team enters a new era, and at the start of each turn of its owner.

local iAjaw = GameInfoTypes.UNIT_TIKAL_AJAW;

local tEraPromotions = {};
for i = 1, 7 do
	tEraPromotions[ i ] = GameInfoTypes[ "PROMOTION_TIKAL_AJAW_ERA_" .. i ];
end

local function UpdateAjaw( pUnit, iEra )
	for i, iPromotion in ipairs( tEraPromotions ) do
		local bWanted = ( i == iEra );
		if pUnit:IsHasPromotion( iPromotion ) ~= bWanted then
			pUnit:SetHasPromotion( iPromotion, bWanted );
		end
	end
end

local function UpdatePlayer( pPlayer )
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	local iEra = pPlayer:GetCurrentEra();
	for pUnit in pPlayer:Units() do
		if pUnit:GetUnitType() == iAjaw then
			UpdateAjaw( pUnit, iEra );
		end
	end
end

function SkirmTikalUnitCreated( iPlayer, iUnit )
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil and pUnit:GetUnitType() == iAjaw then
		UpdateAjaw( pUnit, pPlayer:GetCurrentEra() );
	end
end
GameEvents.UnitCreated.Add( SkirmTikalUnitCreated );

function SkirmTikalTeamSetEra( iTeam, iEra )
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:GetTeam() == iTeam then
			UpdatePlayer( pPlayer );
		end
	end
end
GameEvents.TeamSetEra.Add( SkirmTikalTeamSetEra );

function SkirmTikalDoTurn( iPlayer )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmTikalDoTurn );
