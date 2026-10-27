-------------------------------------------------
-- Score / demographics visibility
--
-- GAMEOPTION_HIDE_ENEMY_SCORES (lobby checkbox) hides the score and
-- demographics of players on OTHER teams until turn GAMEOPTION_SCORE_REVEAL_TURN
-- (the number box next to the checkbox, default 30). Your own team (you and
-- your teammates) is always visible. With the checkbox off nothing is hidden.
-- Used by UI/UI/MPList.lua (scoreboard), UI/Demographics.lua and the Score Details
-- screen of Victory Progress (Mods/No Quitters Mod (v 11)/ui/CultureT100_Compatibility/VictoryProgress.lua).
-------------------------------------------------
local DEFAULT_SCORE_REVEAL_TURN = 30;

local g_bHideEnemyScores = Game.IsOption("GAMEOPTION_HIDE_ENEMY_SCORES");
local g_iScoreRevealTurn = Game.GetCustomOption("GAMEOPTION_SCORE_REVEAL_TURN");
if (g_iScoreRevealTurn == nil or g_iScoreRevealTurn <= 0) then
	g_iScoreRevealTurn = DEFAULT_SCORE_REVEAL_TURN;
end

-- hidden before the reveal turn, visible from the reveal turn on
function AreEnemyScoresHidden()
	return g_bHideEnemyScores and Game.GetGameTurn() < g_iScoreRevealTurn;
end

function CanSeeTeamScore( iTeam )
	return (not AreEnemyScoresHidden()) or iTeam == Game.GetActiveTeam();
end

function CanSeePlayerScore( iPlayer )
	if (not AreEnemyScoresHidden()) then
		return true;
	end
	local pPlayer = Players[ iPlayer ];
	return pPlayer ~= nil and pPlayer:GetTeam() == Game.GetActiveTeam();
end
