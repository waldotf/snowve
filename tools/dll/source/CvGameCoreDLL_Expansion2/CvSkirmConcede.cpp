#include "CvGameCoreDLLPCH.h"

#ifdef SKIRM_CONCEDE

#include "CvSkirmConcede.h"
#include "CvGame.h"
#include "CvPlayer.h"
#include "CvTeam.h"
#ifdef SKIRM_GAME_SNAPSHOT_UPLOAD
#include "CvSkirmGameSnapshot.h"
#endif

namespace
{
static const int SKIRM_CONCEDE_GIFT_UNIT_ID = -9;
static const int SKIRM_FORCE_CONCEDE_GIFT_UNIT_ID = -10;
static const int SKIRM_CHOOSE_WINNER_TEAM0_GIFT_UNIT_ID = -11;
static const int SKIRM_CHOOSE_WINNER_TEAM1_GIFT_UNIT_ID = -12;
static const int SKIRM_SCRAP_GAME_GIFT_UNIT_ID = -13;
#ifdef SKIRM_GAME_SNAPSHOT_UPLOAD
static const char* SKIRM_CONCEDE_SNAPSHOT_URL = "https://skirmstats.netlify.app/.netlify/functions/snapshots";
#endif

void FireSkirmConcedeStateChangedLuaHook()
{
	ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
	if (pkScriptSystem != NULL)
	{
		CvLuaArgsHandle args;
		bool bResult = false;
		LuaSupport::CallHook(pkScriptSystem, "SkirmConcedeStateChanged", args.get(), bResult);
	}
}

int CountAliveHumanPlayersOnTeam(TeamTypes eTeam)
{
	int iCount = 0;
	for (int i = 0; i < MAX_MAJOR_CIVS; ++i)
	{
		const PlayerTypes ePlayer = (PlayerTypes)i;
		CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
		if (kPlayer.isAlive() && kPlayer.isHuman() && kPlayer.getTeam() == eTeam)
		{
			++iCount;
		}
	}
	return iCount;
}

int CountReadyToConcedeOnTeam(TeamTypes eTeam)
{
	int iCount = 0;
	for (int i = 0; i < MAX_MAJOR_CIVS; ++i)
	{
		const PlayerTypes ePlayer = (PlayerTypes)i;
		CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
		if (kPlayer.isAlive() && kPlayer.isHuman() && kPlayer.getTeam() == eTeam && kPlayer.isReadyToConcede())
		{
			++iCount;
		}
	}
	return iCount;
}

int GetConcedeVotesRequired(int iAliveHumanCount)
{
	if (iAliveHumanCount <= 0)
	{
		return 0;
	}
	return (iAliveHumanCount + 1) / 2;
}

TeamTypes FindOtherAliveCivTeam(TeamTypes eConcedingTeam)
{
	for (int i = 0; i < MAX_CIV_TEAMS; ++i)
	{
		const TeamTypes eTeam = (TeamTypes)i;
		if (eTeam == eConcedingTeam)
		{
			continue;
		}

		CvTeam& kTeam = GET_TEAM(eTeam);
		if (kTeam.isAlive() && !kTeam.isMinorCiv())
		{
			return eTeam;
		}
	}
	return NO_TEAM;
}

int CollectAliveCivTeams(TeamTypes* aeTeams, int iMaxTeams)
{
	bool abSeen[MAX_CIV_TEAMS];
	for (int iTeam = 0; iTeam < MAX_CIV_TEAMS; ++iTeam)
	{
		abSeen[iTeam] = false;
	}

	int iCount = 0;
	for (int i = 0; i < MAX_MAJOR_CIVS; ++i)
	{
		const PlayerTypes ePlayer = (PlayerTypes)i;
		CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
		if (!kPlayer.isAlive() || kPlayer.isBarbarian() || kPlayer.isMinorCiv())
		{
			continue;
		}

		const TeamTypes eTeam = kPlayer.getTeam();
		if (eTeam < 0 || eTeam >= MAX_CIV_TEAMS || abSeen[eTeam])
		{
			continue;
		}

		abSeen[eTeam] = true;
		if (iCount < iMaxTeams)
		{
			aeTeams[iCount] = eTeam;
			++iCount;
		}
	}

	for (int iOuter = 0; iOuter < iCount - 1; ++iOuter)
	{
		for (int iInner = iOuter + 1; iInner < iCount; ++iInner)
		{
			if ((int)aeTeams[iOuter] > (int)aeTeams[iInner])
			{
				const TeamTypes eTemp = aeTeams[iOuter];
				aeTeams[iOuter] = aeTeams[iInner];
				aeTeams[iInner] = eTemp;
			}
		}
	}

	return iCount;
}

TeamTypes GetAliveCivTeamByIndex(int iTeamIndex)
{
	TeamTypes aeTeams[MAX_CIV_TEAMS];
	const int iCount = CollectAliveCivTeams(aeTeams, MAX_CIV_TEAMS);
	if (iTeamIndex < 0 || iTeamIndex >= iCount)
	{
		return NO_TEAM;
	}
	return aeTeams[iTeamIndex];
}

void UploadConcedeSnapshot()
{
#ifdef SKIRM_GAME_SNAPSHOT_UPLOAD
	if (!GC.getGame().isNetworkMultiPlayer() || gDLL->IsHost())
	{
		std::string strViewUrl;
		std::string strError;
		CvSkirmGameSnapshot::UploadSnapshot(SKIRM_CONCEDE_SNAPSHOT_URL, strViewUrl, strError);
	}
#endif
}
}

bool CvSkirmConcede::CanShowConcede(PlayerTypes ePlayer)
{
	if (ePlayer < 0 || ePlayer >= MAX_MAJOR_CIVS)
	{
		return false;
	}

	CvGame& kGame = GC.getGame();
	if (kGame.getGameState() != GAMESTATE_ON)
	{
		return false;
	}

	if (kGame.countCivTeamsAlive() != 2)
	{
		return false;
	}

	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if (!kPlayer.isAlive() || !kPlayer.isHuman())
	{
		return false;
	}

	return true;
}

bool CvSkirmConcede::RequestConcede(PlayerTypes ePlayer)
{
	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if (kPlayer.isReadyToConcede())
	{
		return false;
	}

	if (GC.getGame().isNetworkMultiPlayer())
	{
		gDLL->sendGiftUnit(NO_PLAYER, SKIRM_CONCEDE_GIFT_UNIT_ID);
		return true;
	}

	return DoConcede(ePlayer);
}

bool CvSkirmConcede::DoConcede(PlayerTypes ePlayer)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if (ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return false;
	}
#endif

	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if (kPlayer.isReadyToConcede())
	{
		return true;
	}

	kPlayer.setReadyToConcede(true);
	FireSkirmConcedeStateChangedLuaHook();

	const TeamTypes eConcedingTeam = kPlayer.getTeam();
	const int iRequired = GetConcedeVotesRequired(CountAliveHumanPlayersOnTeam(eConcedingTeam));
	const int iReady = CountReadyToConcedeOnTeam(eConcedingTeam);
	if (iReady < iRequired)
	{
		return true;
	}

	ExecuteTeamConcede(eConcedingTeam);
	return true;
}

bool CvSkirmConcede::RequestForceConcede(PlayerTypes ePlayer)
{
	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	if (GC.getGame().isNetworkMultiPlayer())
	{
		gDLL->sendGiftUnit(NO_PLAYER, SKIRM_FORCE_CONCEDE_GIFT_UNIT_ID);
		return true;
	}

	return DoForceConcede(ePlayer);
}

bool CvSkirmConcede::DoForceConcede(PlayerTypes ePlayer)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if (ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return false;
	}
#endif

	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if (!kPlayer.isReadyToConcede())
	{
		kPlayer.setReadyToConcede(true);
		FireSkirmConcedeStateChangedLuaHook();
	}

	ExecuteTeamConcede(kPlayer.getTeam());
	return true;
}

bool CvSkirmConcede::RequestChooseWinner(PlayerTypes ePlayer, int iTeamIndex)
{
	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	if (GetAliveCivTeamByIndex(iTeamIndex) == NO_TEAM)
	{
		return false;
	}

	if (GC.getGame().isNetworkMultiPlayer())
	{
		const int iGiftUnitId = (iTeamIndex == 0) ? SKIRM_CHOOSE_WINNER_TEAM0_GIFT_UNIT_ID : SKIRM_CHOOSE_WINNER_TEAM1_GIFT_UNIT_ID;
		gDLL->sendGiftUnit(NO_PLAYER, iGiftUnitId);
		return true;
	}

	return DoChooseWinner(ePlayer, iTeamIndex);
}

bool CvSkirmConcede::DoChooseWinner(PlayerTypes ePlayer, int iTeamIndex)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if (ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return false;
	}
#endif

	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	const TeamTypes eWinningTeam = GetAliveCivTeamByIndex(iTeamIndex);
	if (eWinningTeam == NO_TEAM)
	{
		return false;
	}

	ExecuteChosenWinner(eWinningTeam);
	return true;
}

bool CvSkirmConcede::RequestScrapGame(PlayerTypes ePlayer)
{
	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	if (GC.getGame().isNetworkMultiPlayer())
	{
		gDLL->sendGiftUnit(NO_PLAYER, SKIRM_SCRAP_GAME_GIFT_UNIT_ID);
		return true;
	}

	return DoScrapGame(ePlayer);
}

bool CvSkirmConcede::DoScrapGame(PlayerTypes ePlayer)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if (ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return false;
	}
#endif

	if (!CanShowConcede(ePlayer))
	{
		return false;
	}

	ExecuteScrapGame();
	return true;
}

void CvSkirmConcede::ExecuteTeamConcede(TeamTypes eConcedingTeam)
{
	if (GC.getGame().getGameState() != GAMESTATE_ON)
	{
		return;
	}

	const TeamTypes eWinningTeam = FindOtherAliveCivTeam(eConcedingTeam);
	if (eWinningTeam == NO_TEAM)
	{
		return;
	}

	const VictoryTypes eVictoryDomination = (VictoryTypes)GC.getInfoTypeForString("VICTORY_DOMINATION");
	GC.getGame().setWinner(eWinningTeam, eVictoryDomination);
	UploadConcedeSnapshot();
}

void CvSkirmConcede::ExecuteChosenWinner(TeamTypes eWinningTeam)
{
	if (GC.getGame().getGameState() != GAMESTATE_ON)
	{
		return;
	}

	if (eWinningTeam == NO_TEAM)
	{
		return;
	}

	CvTeam& kTeam = GET_TEAM(eWinningTeam);
	if (!kTeam.isAlive() || kTeam.isMinorCiv())
	{
		return;
	}

	const VictoryTypes eVictoryDomination = (VictoryTypes)GC.getInfoTypeForString("VICTORY_DOMINATION");
	GC.getGame().setWinner(eWinningTeam, eVictoryDomination);
	UploadConcedeSnapshot();
}

void CvSkirmConcede::ExecuteScrapGame()
{
	if (GC.getGame().getGameState() != GAMESTATE_ON)
	{
		return;
	}

	UploadConcedeSnapshot();

	if ((GC.getGame().getAIAutoPlay() > 0) || gDLL->GetAutorun())
	{
		GC.getGame().setGameState(GAMESTATE_EXTENDED);
	}
	else
	{
		GC.getGame().setGameState(GAMESTATE_OVER);
	}
}

#endif // SKIRM_CONCEDE
