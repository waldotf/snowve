#pragma once

#ifdef SKIRM_CONCEDE

class CvSkirmConcede
{
public:
	static bool CanShowConcede(PlayerTypes ePlayer);
	static bool RequestConcede(PlayerTypes ePlayer);
	static bool DoConcede(PlayerTypes ePlayer);
	static bool RequestForceConcede(PlayerTypes ePlayer);
	static bool DoForceConcede(PlayerTypes ePlayer);
	static bool RequestChooseWinner(PlayerTypes ePlayer, int iTeamIndex);
	static bool DoChooseWinner(PlayerTypes ePlayer, int iTeamIndex);
	static bool RequestScrapGame(PlayerTypes ePlayer);
	static bool DoScrapGame(PlayerTypes ePlayer);
	static void ExecuteTeamConcede(TeamTypes eConcedingTeam);
	static void ExecuteChosenWinner(TeamTypes eWinningTeam);
	static void ExecuteScrapGame();
};

#endif // SKIRM_CONCEDE
