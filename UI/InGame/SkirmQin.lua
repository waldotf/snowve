-- Skirm Qin. Runs inside the game core's events on every client, so it must stay deterministic.
-- Legalist Statecraft: when another player kills a unit of a Qin player, the Qin player gains Culture equal to the
-- unit's base Combat Strength (Units.Combat). UnitPrekill names the killer only for real losses: units that die in
-- combat or are captured. Upgraded, disbanded and expended units (missiles, settlers, Great People) die without a
-- killer, and so does the second UnitPrekill call when a unit killed in combat is finally removed (doDelayedDeath).

include( "FLuaVector" );

local TRAIT = "TRAIT_QIN";

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = TRAIT } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

local tCombat = {};
for row in GameInfo.Units() do
	tCombat[ row.ID ] = row.Combat;
end

function SkirmQinUnitPrekill( iPlayer, iUnit, iUnitType, iX, iY, bDelay, iByPlayer )
	if iByPlayer == nil or iByPlayer < 0 or iByPlayer == iPlayer then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil or not pPlayer:IsAlive() or tLeaders[ pPlayer:GetLeaderType() ] ~= true then
		return;
	end
	local iCulture = tCombat[ iUnitType ] or 0;
	if iCulture <= 0 then
		return;
	end
	if not (Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1) then pPlayer:ChangeJONSCulture( iCulture ); end

	-- Floating text for the Qin player only. UI, no game state.
	if iPlayer == Game.GetActivePlayer() and iX >= 0 and iY >= 0 then
		Events.AddPopupTextEvent( HexToWorld( ToHexFromGrid( Vector2( iX, iY ) ) ), Locale.ConvertTextKey( "TXT_KEY_QIN_LEGALIST_POPUP", iCulture ), 1 );
	end
end
GameEvents.UnitPrekill.Add( SkirmQinUnitPrekill );
