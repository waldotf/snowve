-- Skirm promotion rules. Runs inside the game core's promotion checks on every client, so it must stay deterministic.
-- Zielstrebigkeit (Prussia) gives an extra attack, so it cannot be combined with Logistics or Blitz.

local iZielst = GameInfoTypes.PROMOTION_ZIELST;
local iLogistics = GameInfoTypes.PROMOTION_LOGISTICS;
local iBlitz = GameInfoTypes.PROMOTION_BLITZ;

-- Promotion -> promotions that rule it out.
local tExcludedBy = {
	[iZielst] = { iLogistics, iBlitz },
	[iLogistics] = { iZielst },
	[iBlitz] = { iZielst },
};

function SkirmCanHavePromotion( iPlayer, iUnit, iPromotion )
	local tExcluders = tExcludedBy[iPromotion];
	if tExcluders == nil then
		return true;
	end

	local pPlayer = Players[iPlayer];
	if pPlayer == nil then
		return true;
	end

	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit == nil then
		return true;
	end

	for _, iExcluder in ipairs( tExcluders ) do
		if pUnit:IsHasPromotion( iExcluder ) then
			return false;
		end
	end

	return true;
end
GameEvents.CanHavePromotion.Add( SkirmCanHavePromotion );
