-- Skirm Atlantis, trade. Shared by SkirmAtlantis.lua (the game rule) and ChooseInternationalTradeRoutePopup.lua (display).
-- The Atlantean Cargo Ship is a land unit, so its Trade Routes are land routes. The shipped DLL computes an internal route
-- like this (read from its machine code; the C++ source on the snowve branch differs):
--   Food:       (350 + era TradeRouteFoodBonusTimes100) * start era GrowthPercent / 100
--   Production:  300 + era TradeRouteProductionBonusTimes100
-- (era = the destination owner's current era), then times (100 + domain modifier + policy modifiers) / 100, where the
-- domain modifier is 100 for sea routes and 0 for land routes. So a sea route brings that base value once more than a
-- land route, whatever the policies. Example: 3.5 Food for a Caravan, 7 for a Cargo Ship.

SkirmAtlantisTrade = {};

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = "TRAIT_ATLANTIS" } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

function SkirmAtlantisTrade.IsAtlantis( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and tLeaders[ pPlayer:GetLeaderType() ] == true;
end

-- What a sea route would bring on top of a land route, in hundredths, for an internal route into a city of pPlayer.
function SkirmAtlantisTrade.GetSeaBonusTimes100( pPlayer, iYield )
	local era = GameInfo.Eras[ pPlayer:GetCurrentEra() ];
	if iYield == YieldTypes.YIELD_FOOD then
		local iGrowth = GameInfo.Eras[ Game.GetStartEra() ].GrowthPercent;
		return math.floor( ( 350 + era.TradeRouteFoodBonusTimes100 ) * iGrowth / 100 );
	elseif iYield == YieldTypes.YIELD_PRODUCTION then
		return 300 + era.TradeRouteProductionBonusTimes100;
	end
	return 0;
end
