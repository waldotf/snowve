#include "CvGameCoreDLLPCH.h"
#include "CvSkirmMpDiagnostics.h"

#if defined(SKIRM_MP_DIAGNOSTICS) || defined(SKIRM_OPTIMIZATIONS_9)

#include "CvGame.h"
#include "CvPlayer.h"
#include "CvPlayerAI.h"
#include "CvGlobals.h"
#ifdef SKIRM_MP_DIAGNOSTICS
#include "ICvDLLUtility.h"
#include "ICvDLLUserInterface.h"
#include "CvStringUtils.h"
#endif

extern int s_unitMoveTurnSlice;

#ifdef SKIRM_MP_DIAGNOSTICS
namespace
{
	static const char* SKIRM_MP_DIAG_MOD_VERSION = "vDEV3-diag2";
	static const char* SKIRM_MP_DIAG_LOG_FILE = "SkirmMpDiagnostics.log";
	static const char* SKIRM_MP_CRASH_CONTEXT_FILE = "skirm_crash_context.txt";
}
#endif

//	--------------------------------------------------------------------------------
CvSkirmMpDiagnostics::CvSkirmMpDiagnostics()
	:
#ifdef SKIRM_MP_DIAGNOSTICS
	m_iRingWriteIndex(0)
	, m_iRingCount(0)
	, m_bSessionHeaderWritten(false)
	, m_bOosDebugEnabled(false)
	, m_bResyncPending(false)
	, m_bStallLogged(false)
	, m_iLastStallCheckSlice(-1)
	, m_uiStallStartMs(0)
	, m_iOrderSummaryTurn(-1)
	, m_iDedupeRejectSlice(0)
	, m_iDedupeRejectWindow(0)
	, m_iLastAutoEndSkipLogSlice(-1)
	, m_iLastAutoEndSkipReason(-1)
#endif
#ifdef SKIRM_OPTIMIZATIONS_9
#ifdef SKIRM_MP_DIAGNOSTICS
	,
#endif
	m_iLastMissionTurnSlice(0)
#endif
{
#ifdef SKIRM_MP_DIAGNOSTICS
	for(int i = 0; i < RING_BUFFER_SIZE; ++i)
	{
		m_aRingBuffer[i].iTurn = 0;
		m_aRingBuffer[i].iTurnSlice = 0;
		m_aRingBuffer[i].iActivePlayer = NO_PLAYER;
		m_aRingBuffer[i].eCategory = SKIRM_MP_DIAG_TURN_TIMER;
		m_aRingBuffer[i].szMessage[0] = '\0';
		m_aRingBuffer[i].iData0 = -1;
		m_aRingBuffer[i].iData1 = -1;
		m_aRingBuffer[i].iData2 = -1;
	}

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		m_aIncomingOrdersThisTurn[iI] = 0;
	}
#endif
}

//	--------------------------------------------------------------------------------
CvSkirmMpDiagnostics& CvSkirmMpDiagnostics::GetInstance()
{
	static CvSkirmMpDiagnostics s_kInstance;
	return s_kInstance;
}

#ifdef SKIRM_OPTIMIZATIONS_9

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::AreAllHumansTurnComplete()
{
	for(uint i = 0; i < MAX_CIV_PLAYERS; ++i)
	{
		const CvPlayerAI& kPlayer = GET_PLAYER((PlayerTypes)i);
		if(kPlayer.isHuman() && kPlayer.isAlive())
		{
			if(!gDLL->HasReceivedTurnComplete((PlayerTypes)i))
			{
				return false;
			}
		}
	}
	return true;
}

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::ShouldRejectTurnLoadingOrder()
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return false;
	}
	return AreAllHumansTurnComplete();
}

//	--------------------------------------------------------------------------------
int CvSkirmMpDiagnostics::GetTurnTimerGraceSlices()
{
#ifdef SKIRM_MP_TURN_TIMER_GRACE_SLICES_MP
	if(GC.getGame().isNetworkMultiPlayer())
	{
		return SKIRM_MP_TURN_TIMER_GRACE_SLICES_MP;
	}
	return SKIRM_MP_TURN_TIMER_GRACE_SLICES_SP;
#else
	return GC.getGame().isNetworkMultiPlayer() ? 10 : 10;
#endif
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::NotifyMissionReceived(int iTurnSlice)
{
	m_iLastMissionTurnSlice = iTurnSlice;
}

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::IsMissionGraceExpired(int iCurrentTurnSlice) const
{
	if(m_iLastMissionTurnSlice <= 0)
	{
		return true;
	}
	return m_iLastMissionTurnSlice + GetTurnTimerGraceSlices() < iCurrentTurnSlice;
}

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::IsMoveGraceExpired(int iCurrentTurnSlice) const
{
	if(s_unitMoveTurnSlice == 0)
	{
		return true;
	}
	return s_unitMoveTurnSlice + GetTurnTimerGraceSlices() < iCurrentTurnSlice;
}

#endif // SKIRM_OPTIMIZATIONS_9

#ifdef SKIRM_MP_DIAGNOSTICS

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::CanCaptureDiagnostics()
{
	if(gDLL == NULL)
	{
		return false;
	}

	CvGame& kGame = GC.getGame();
	if(!kGame.isNetworkMultiPlayer() || kGame.getGameState() != GAMESTATE_ON)
	{
		return false;
	}

	return CvPlayerAI::IsValid(kGame.getActivePlayer());
}

//	--------------------------------------------------------------------------------
const char* CvSkirmMpDiagnostics::GetLogFileName() const
{
	return SKIRM_MP_DIAG_LOG_FILE;
}

//	--------------------------------------------------------------------------------
const char* CvSkirmMpDiagnostics::CategoryToString(SkirmMpDiagCategory eCategory)
{
	switch(eCategory)
	{
	case SKIRM_MP_DIAG_TURN_TIMER: return "TurnTimer";
	case SKIRM_MP_DIAG_TURN_BOUNDARY: return "TurnBoundary";
	case SKIRM_MP_DIAG_UNIT_ORDER: return "UnitOrder";
	case SKIRM_MP_DIAG_NET_RESPONSE: return "NetResponse";
	case SKIRM_MP_DIAG_SYNC_CHECK: return "SyncCheck";
	case SKIRM_MP_DIAG_RESYNC: return "Resync";
	case SKIRM_MP_DIAG_DISCONNECT: return "Disconnect";
	case SKIRM_MP_DIAG_STALL: return "Stall";
	default: return "Unknown";
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::SetResyncPending(bool bPending)
{
	m_bResyncPending = bPending;
}

//	--------------------------------------------------------------------------------
bool CvSkirmMpDiagnostics::IsResyncPending() const
{
	return m_bResyncPending;
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::PushEntry(const SkirmMpDiagEntry& kEntry)
{
	m_aRingBuffer[m_iRingWriteIndex] = kEntry;
	m_iRingWriteIndex = (m_iRingWriteIndex + 1) % RING_BUFFER_SIZE;
	if(m_iRingCount < RING_BUFFER_SIZE)
	{
		++m_iRingCount;
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::Log(SkirmMpDiagCategory eCategory, const char* szMessage, int iData0, int iData1, int iData2)
{
	if(!CanCaptureDiagnostics())
	{
		return;
	}

	SkirmMpDiagEntry kEntry;
	kEntry.iTurn = GC.getGame().getGameTurn();
	kEntry.iTurnSlice = GC.getGame().getTurnSlice();
	kEntry.iActivePlayer = GC.getGame().getActivePlayer();
	kEntry.eCategory = eCategory;
	kEntry.iData0 = iData0;
	kEntry.iData1 = iData1;
	kEntry.iData2 = iData2;

	if(szMessage != NULL)
	{
		strncpy_s(kEntry.szMessage, szMessage, _TRUNCATE);
	}
	else
	{
		kEntry.szMessage[0] = '\0';
	}

	PushEntry(kEntry);
}

//	--------------------------------------------------------------------------------
void SkirmMpDiagLog(SkirmMpDiagCategory eCategory, const char* szMessage, int iData0, int iData1, int iData2)
{
	CvSkirmMpDiagnostics::GetInstance().Log(eCategory, szMessage, iData0, iData1, iData2);
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::CountIncomingOrder(PlayerTypes ePlayer)
{
	if(!GC.getGame().isNetworkMultiPlayer() || ePlayer < 0 || ePlayer >= MAX_MAJOR_CIVS)
	{
		return;
	}

	const CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if(!kPlayer.isHuman())
	{
		return;
	}

	++m_aIncomingOrdersThisTurn[ePlayer];
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::CountDedupeReject(const char* szKind)
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return;
	}

	if(szKind != NULL && strcmp(szKind, "REJECTED_DUPLICATE_SLICE") == 0)
	{
		++m_iDedupeRejectSlice;
	}
	else
	{
		++m_iDedupeRejectWindow;
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnMoveSliceMarked(PlayerTypes ePlayer, int iTurnSlice)
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return;
	}

	Log(SKIRM_MP_DIAG_TURN_TIMER, "MARK_MOVE_SLICE", (int)ePlayer, iTurnSlice, s_unitMoveTurnSlice);
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::LogForceTurnCompleteBlocked(int iReason)
{
	Log(SKIRM_MP_DIAG_TURN_TIMER, "FORCE_TC_BLOCKED", iReason, GC.getGame().getTurnSlice(), s_unitMoveTurnSlice);
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::LogAutoEndSkip(int iReason)
{
	const int iSlice = GC.getGame().getTurnSlice();
	if(iReason == m_iLastAutoEndSkipReason && (iSlice - m_iLastAutoEndSkipLogSlice) < AUTO_END_SKIP_LOG_INTERVAL_SLICES)
	{
		return;
	}

	m_iLastAutoEndSkipReason = iReason;
	m_iLastAutoEndSkipLogSlice = iSlice;
	Log(SKIRM_MP_DIAG_TURN_TIMER, "AUTO_END_SKIP", iReason, iSlice, s_unitMoveTurnSlice);
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::WriteSessionHeaderIfNeeded()
{
	if(m_bSessionHeaderWritten || !CanCaptureDiagnostics())
	{
		return;
	}

	m_bSessionHeaderWritten = true;

	FILogFile* pLog = LOGFILEMGR.GetLog(SKIRM_MP_DIAG_LOG_FILE, FILogFile::kDontTimeStamp);
	if(pLog == NULL)
	{
		return;
	}

	CvGame& kGame = GC.getGame();
	int iOpt5 = 0;
	int iDedupe = 0;
	int iForceTC = 0;
#ifdef SKIRM_OPTIMIZATION_5
	iOpt5 = 1;
#endif
#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
	iDedupe = 1;
#endif
#ifdef SKIRM_OPTIMIZATION_5_FORCE_TURN_COMPLETE_ON_TIMER
	iForceTC = 1;
#endif

	CvString strHeader;
	strHeader.Format(
		"=== SkirmMpDiagnostics session mod=%s host=%d localP=%d turnTimer=%d simult=%d dynamic=%d graceSlices=%d opt5=%d dedupe=%d forceTC=%d ===",
		SKIRM_MP_DIAG_MOD_VERSION,
		gDLL->IsHost() ? 1 : 0,
		(int)kGame.getActivePlayer(),
		kGame.isOption(GAMEOPTION_END_TURN_TIMER_ENABLED) ? 1 : 0,
		kGame.isOption(GAMEOPTION_SIMULTANEOUS_TURNS) ? 1 : 0,
		kGame.isOption(GAMEOPTION_DYNAMIC_TURNS) ? 1 : 0,
#ifdef SKIRM_OPTIMIZATIONS_9
		GetTurnTimerGraceSlices(),
#else
		(kGame.isNetworkMultiPlayer() ? 10 : 10),
#endif
		iOpt5,
		iDedupe,
		iForceTC);
	pLog->Msg(strHeader);

	if(!m_bOosDebugEnabled)
	{
		GC.setOutOfSyncDebuggingEnabled(true);
		m_bOosDebugEnabled = true;
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::AppendPlayerMoveSlices(std::string& strSnapshot) const
{
#ifdef SKIRM_OPTIMIZATION_5
	CvGame& kGame = GC.getGame();
	if(!kGame.skirmMpIsSimultaneousMpTurns())
	{
		return;
	}

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		const CvPlayer& kPlayer = GET_PLAYER((PlayerTypes)iI);
		if(!kPlayer.isEverAlive() || !kPlayer.isHuman())
		{
			continue;
		}

		CvString strMove;
		strMove.Format(" moveSliceP%d=%d", iI, kGame.skirmGetHumanMoveTurnSlice((PlayerTypes)iI));
		strSnapshot += strMove;
	}
#endif
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::WriteRingBufferToLog(FILogFile* pLog) const
{
	if(pLog == NULL || m_iRingCount <= 0)
	{
		return;
	}

	const int iStart = (m_iRingCount < RING_BUFFER_SIZE) ? 0 : m_iRingWriteIndex;
	for(int i = 0; i < m_iRingCount; ++i)
	{
		const int iIndex = (iStart + i) % RING_BUFFER_SIZE;
		const SkirmMpDiagEntry& kEntry = m_aRingBuffer[iIndex];

		CvString strLine;
		strLine.Format(
			"t=%d s=%d ap=%d cat=%s msg=%s d0=%d d1=%d d2=%d",
			kEntry.iTurn,
			kEntry.iTurnSlice,
			kEntry.iActivePlayer,
			CategoryToString(kEntry.eCategory),
			kEntry.szMessage,
			kEntry.iData0,
			kEntry.iData1,
			kEntry.iData2);
		pLog->Msg(strLine);
	}
}

//	--------------------------------------------------------------------------------
std::string CvSkirmMpDiagnostics::BuildTurnStateSnapshot()
{
	if(!CanCaptureDiagnostics())
	{
		return std::string("=== TurnStateSnapshot unavailable (game not ready) ===");
	}

	CvGame& kGame = GC.getGame();
	const PlayerTypes eActivePlayer = kGame.getActivePlayer();
	CvPlayer& kActivePlayer = GET_PLAYER(eActivePlayer);

	int iHumansRecvTC = 0;
	int iHumansSentTC = 0;
	int iHumansRecvTAC = 0;
	int iHumansAlive = 0;
	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		const CvPlayer& kPlayer = GET_PLAYER((PlayerTypes)iI);
		if(!kPlayer.isEverAlive() || !kPlayer.isHuman())
		{
			continue;
		}
		++iHumansAlive;
		if(gDLL->HasReceivedTurnComplete((PlayerTypes)iI))
		{
			++iHumansRecvTC;
		}
		if(gDLL->HasReceivedTurnAllComplete((PlayerTypes)iI))
		{
			++iHumansRecvTAC;
		}
		if((PlayerTypes)iI == eActivePlayer && gDLL->HasSentTurnComplete())
		{
			++iHumansSentTC;
		}
	}

	ICvUserInterface2* pkIface = GC.GetEngineUserInterface();
	const bool bMpAutoEnd = (pkIface != NULL && pkIface->IsMPAutoEndTurnEnabled());
	const bool bCanEndTurn = (pkIface != NULL && pkIface->canEndTurn());
	const bool bWaitingRemote = (pkIface != NULL && pkIface->waitingForRemotePlayers());
	const bool bHasMovedUnit = (pkIface != NULL && pkIface->isHasMovedUnit());
#ifdef SKIRM_OPTIMIZATIONS_9
	const bool bAllHumansTC = AreAllHumansTurnComplete();
#else
	bool bAllHumansTC = true;
	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		const CvPlayer& kPlayer = GET_PLAYER((PlayerTypes)iI);
		if(kPlayer.isEverAlive() && kPlayer.isHuman() && !gDLL->HasReceivedTurnComplete((PlayerTypes)iI))
		{
			bAllHumansTC = false;
			break;
		}
	}
#endif

#ifdef SKIRM_OPTIMIZATIONS_9
	const int iLastMissionSlice = m_iLastMissionTurnSlice;
	const bool bMoveGraceExpired = IsMoveGraceExpired(kGame.getTurnSlice());
	const bool bMissionGraceExpired = IsMissionGraceExpired(kGame.getTurnSlice());
#else
	const int iLastMissionSlice = 0;
	const bool bMoveGraceExpired = (s_unitMoveTurnSlice == 0 || s_unitMoveTurnSlice + 10 < kGame.getTurnSlice());
	const bool bMissionGraceExpired = true;
#endif

#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
	CvString strSnapshot;
	strSnapshot.Format(
		"=== TurnStateSnapshot turn=%d slice=%d activePlayer=%d checksum=%d numActive=%d canAdvance=%d unitMoveSlice=%d lastMissionSlice=%d moveGraceExpired=%d missionGraceExpired=%d resyncPending=%d firstMission=%d mpTurnLoading=%d allHumansTC=%d humansRecvTC=%d/%d recvTAC=%d localSentTC=%d busy=%d ready=%d mpAutoEnd=%d canEndTurn=%d waitingRemote=%d hasMovedUnit=%d dedupeRejSlice=%d dedupeRejWin=%d",
		kGame.getGameTurn(),
		kGame.getTurnSlice(),
		eActivePlayer,
		kGame.calculateSyncChecksum(),
		kGame.getNumGameTurnActive(),
		gDLL->CanAdvanceTurn() ? 1 : 0,
		s_unitMoveTurnSlice,
		iLastMissionSlice,
		bMoveGraceExpired ? 1 : 0,
		bMissionGraceExpired ? 1 : 0,
		m_bResyncPending ? 1 : 0,
		kGame.getHasReceivedFirstMission() ? 1 : 0,
		kGame.isMPOrderedMoveOnTurnLoading() ? 1 : 0,
		bAllHumansTC ? 1 : 0,
		iHumansRecvTC,
		iHumansAlive,
		iHumansRecvTAC,
		gDLL->HasSentTurnComplete() ? 1 : 0,
		kActivePlayer.hasBusyUnitOrCity() ? 1 : 0,
		kActivePlayer.hasReadyUnit() ? 1 : 0,
		bMpAutoEnd ? 1 : 0,
		bCanEndTurn ? 1 : 0,
		bWaitingRemote ? 1 : 0,
		bHasMovedUnit ? 1 : 0,
		m_iDedupeRejectSlice,
		m_iDedupeRejectWindow);
#else
	CvString strSnapshot;
	strSnapshot.Format(
		"=== TurnStateSnapshot turn=%d slice=%d activePlayer=%d checksum=%d numActive=%d canAdvance=%d unitMoveSlice=%d lastMissionSlice=%d moveGraceExpired=%d missionGraceExpired=%d resyncPending=%d allHumansTC=%d humansRecvTC=%d/%d recvTAC=%d localSentTC=%d busy=%d ready=%d mpAutoEnd=%d canEndTurn=%d waitingRemote=%d hasMovedUnit=%d dedupeRejSlice=%d dedupeRejWin=%d",
		kGame.getGameTurn(),
		kGame.getTurnSlice(),
		eActivePlayer,
		kGame.calculateSyncChecksum(),
		kGame.getNumGameTurnActive(),
		gDLL->CanAdvanceTurn() ? 1 : 0,
		s_unitMoveTurnSlice,
		iLastMissionSlice,
		bMoveGraceExpired ? 1 : 0,
		bMissionGraceExpired ? 1 : 0,
		m_bResyncPending ? 1 : 0,
		bAllHumansTC ? 1 : 0,
		iHumansRecvTC,
		iHumansAlive,
		iHumansRecvTAC,
		gDLL->HasSentTurnComplete() ? 1 : 0,
		kActivePlayer.hasBusyUnitOrCity() ? 1 : 0,
		kActivePlayer.hasReadyUnit() ? 1 : 0,
		bMpAutoEnd ? 1 : 0,
		bCanEndTurn ? 1 : 0,
		bWaitingRemote ? 1 : 0,
		bHasMovedUnit ? 1 : 0,
		m_iDedupeRejectSlice,
		m_iDedupeRejectWindow);
#endif

	if(pkIface != NULL)
	{
		CvString strWaiting;
		strWaiting.Format(" waitingRemote=%d", bWaitingRemote ? 1 : 0);
		strSnapshot += strWaiting;
	}

	AppendPlayerMoveSlices(strSnapshot);

	strSnapshot += " ===";

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		const CvPlayer& kPlayer = GET_PLAYER((PlayerTypes)iI);
		if(!kPlayer.isEverAlive() || !kPlayer.isHuman())
		{
			continue;
		}

		const bool bIsLocalPlayer = ((PlayerTypes)iI == eActivePlayer);
		CvString strPlayer;
		strPlayer.Format(
			"\nP%d alive=%d turnActive=%d endTurn=%d autoMoves=%d orders=%d sentTC=%d recvTC=%d sentTAC=%d recvTAC=%d",
			iI,
			kPlayer.isAlive() ? 1 : 0,
			kPlayer.isTurnActive() ? 1 : 0,
			kPlayer.isEndTurn() ? 1 : 0,
			kPlayer.hasProcessedAutoMoves() ? 1 : 0,
			m_aIncomingOrdersThisTurn[iI],
			bIsLocalPlayer && gDLL->HasSentTurnComplete() ? 1 : 0,
			gDLL->HasReceivedTurnComplete((PlayerTypes)iI) ? 1 : 0,
			bIsLocalPlayer && gDLL->HasSentTurnAllComplete() ? 1 : 0,
			gDLL->HasReceivedTurnAllComplete((PlayerTypes)iI) ? 1 : 0);
		strSnapshot += strPlayer;
	}

	return std::string(strSnapshot.GetCString());
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::WriteOrderSummary(const char* szTag)
{
	FILogFile* pLog = LOGFILEMGR.GetLog(SKIRM_MP_DIAG_LOG_FILE, FILogFile::kDontTimeStamp);
	if(pLog == NULL)
	{
		return;
	}

	CvString strSummary;
	strSummary.Format(
		"--- ORDER_SUMMARY tag=%s turn=%d slice=%d dedupeRejSlice=%d dedupeRejWin=%d",
		szTag != NULL ? szTag : "?",
		GC.getGame().getGameTurn(),
		GC.getGame().getTurnSlice(),
		m_iDedupeRejectSlice,
		m_iDedupeRejectWindow);
	pLog->Msg(strSummary);

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		if(m_aIncomingOrdersThisTurn[iI] > 0)
		{
			CvString strPlayer;
			strPlayer.Format("  P%d incomingOrders=%d", iI, m_aIncomingOrdersThisTurn[iI]);
			pLog->Msg(strPlayer);
		}
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::WriteSnapshot(const char* szTag)
{
	if(!CanCaptureDiagnostics())
	{
		return;
	}

	WriteSessionHeaderIfNeeded();

	FILogFile* pLog = LOGFILEMGR.GetLog(SKIRM_MP_DIAG_LOG_FILE, FILogFile::kDontTimeStamp);
	if(pLog == NULL)
	{
		return;
	}

	if(szTag != NULL)
	{
		CvString strTag;
		strTag.Format("--- SNAPSHOT tag=%s ---", szTag);
		pLog->Msg(strTag);
	}

	pLog->Msg(BuildTurnStateSnapshot().c_str());
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::FlushToFile(const char* szReason)
{
	FILogFile* pLog = LOGFILEMGR.GetLog(SKIRM_MP_DIAG_LOG_FILE, FILogFile::kDontTimeStamp);
	if(pLog == NULL)
	{
		return;
	}

	CvString strFlush;
	strFlush.Format("--- FLUSH reason=%s ---", szReason != NULL ? szReason : "unknown");
	pLog->Msg(strFlush);

	WriteRingBufferToLog(pLog);

	if(!CanCaptureDiagnostics())
	{
		return;
	}

	WriteSessionHeaderIfNeeded();
	WriteOrderSummary(szReason);
	pLog->Msg(BuildTurnStateSnapshot().c_str());
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::FlushCrashContext()
{
	FILogFile* pLog = LOGFILEMGR.GetLog(SKIRM_MP_CRASH_CONTEXT_FILE, FILogFile::kDontTimeStamp);
	if(pLog == NULL)
	{
		return;
	}

	pLog->Msg("=== SkirmMp crash/resync context ===");
	WriteRingBufferToLog(pLog);

	if(CanCaptureDiagnostics())
	{
		pLog->Msg(BuildTurnStateSnapshot().c_str());
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::GetRecentEvents(std::vector<SkirmMpDiagEntry>& outEvents, int iMaxCount) const
{
	outEvents.clear();
	if(iMaxCount <= 0 || m_iRingCount == 0)
	{
		return;
	}

	const int iCount = (iMaxCount < m_iRingCount) ? iMaxCount : m_iRingCount;
	const int iSkip = m_iRingCount - iCount;

	for(int i = iSkip; i < m_iRingCount; ++i)
	{
		int iIndex = i;
		if(m_iRingCount >= RING_BUFFER_SIZE)
		{
			iIndex = (m_iRingWriteIndex + i) % RING_BUFFER_SIZE;
		}
		outEvents.push_back(m_aRingBuffer[iIndex]);
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnDoTurn()
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return;
	}

	WriteOrderSummary("DO_TURN_END");

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		m_aIncomingOrdersThisTurn[iI] = 0;
	}
	m_iDedupeRejectSlice = 0;
	m_iDedupeRejectWindow = 0;
	m_iOrderSummaryTurn = GC.getGame().getGameTurn();
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnTimerExpired(PlayerTypes ePlayerID)
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return;
	}

	const int iSlice = GC.getGame().getTurnSlice();
#ifdef SKIRM_OPTIMIZATIONS_9
	const bool bMoveGraceExpired = IsMoveGraceExpired(iSlice);
#else
	const bool bMoveGraceExpired = (s_unitMoveTurnSlice == 0 || s_unitMoveTurnSlice + 10 < iSlice);
#endif

	Log(
		SKIRM_MP_DIAG_TURN_TIMER,
		"TIMER_EXPIRED",
		s_unitMoveTurnSlice,
		iSlice,
		(int)ePlayerID);

	WriteSnapshot(bMoveGraceExpired ? "TIMER_EXPIRED_ADVANCE" : "TIMER_EXPIRED_WAIT_MOVE");

	if(bMoveGraceExpired)
	{
		FlushToFile("TIMER_EXPIRED");
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnPlayerSyncDelta(PlayerTypes eAuthoritativePlayerID)
{
	if(!GC.getGame().isNetworkMultiPlayer())
	{
		return;
	}

	Log(
		SKIRM_MP_DIAG_SYNC_CHECK,
		"PLAYER_SYNC_DELTA",
		(int)eAuthoritativePlayerID,
		GC.getGame().calculateSyncChecksum(),
		GC.getGame().getTurnSlice());
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::CheckStall()
{
	if(!CanCaptureDiagnostics())
	{
		return;
	}

	const int iCurrentSlice = GC.getGame().getTurnSlice();
	const unsigned int uiNow = timeGetTime();

	if(iCurrentSlice != m_iLastStallCheckSlice)
	{
		m_iLastStallCheckSlice = iCurrentSlice;
		m_uiStallStartMs = uiNow;
		m_bStallLogged = false;
		return;
	}

	if(m_bStallLogged || (uiNow - m_uiStallStartMs) < STALL_THRESHOLD_MS)
	{
		return;
	}

	m_bStallLogged = true;
	const char* szStallType = m_bResyncPending ? "RESYNC_STALL" : "STALL";
	Log(SKIRM_MP_DIAG_STALL, szStallType, iCurrentSlice, (int)(uiNow - m_uiStallStartMs), -1);
	FlushToFile(szStallType);
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnGameUpdateEnd()
{
	if(!CanCaptureDiagnostics())
	{
		return;
	}

	WriteSessionHeaderIfNeeded();
	CheckStall();
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::ResetSessionForLoad()
{
	m_iRingWriteIndex = 0;
	m_iRingCount = 0;
	m_bSessionHeaderWritten = false;
	m_bOosDebugEnabled = false;
	m_bResyncPending = false;
	m_bStallLogged = false;
	m_iLastStallCheckSlice = -1;
	m_uiStallStartMs = 0;
	m_iOrderSummaryTurn = -1;
	m_iDedupeRejectSlice = 0;
	m_iDedupeRejectWindow = 0;
	m_iLastAutoEndSkipLogSlice = -1;
	m_iLastAutoEndSkipReason = -1;

	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		m_aIncomingOrdersThisTurn[iI] = 0;
	}

	for(int i = 0; i < RING_BUFFER_SIZE; ++i)
	{
		m_aRingBuffer[i].iTurn = 0;
		m_aRingBuffer[i].iTurnSlice = 0;
		m_aRingBuffer[i].iActivePlayer = NO_PLAYER;
		m_aRingBuffer[i].eCategory = SKIRM_MP_DIAG_TURN_TIMER;
		m_aRingBuffer[i].szMessage[0] = '\0';
		m_aRingBuffer[i].iData0 = -1;
		m_aRingBuffer[i].iData1 = -1;
		m_aRingBuffer[i].iData2 = -1;
	}
}

//	--------------------------------------------------------------------------------
void CvSkirmMpDiagnostics::OnResyncBegin()
{
	m_bResyncPending = true;
	m_bStallLogged = false;
	m_uiStallStartMs = timeGetTime();

	if(!CanCaptureDiagnostics())
	{
		return;
	}

	Log(SKIRM_MP_DIAG_RESYNC, "RESYNC_BEGIN", GC.getGame().getGameTurn(), GC.getGame().getTurnSlice(), -1);
	FlushToFile("RESYNC_BEGIN");
	FlushCrashContext();
}

#endif // SKIRM_MP_DIAGNOSTICS

#endif // SKIRM_MP_DIAGNOSTICS || SKIRM_OPTIMIZATIONS_9
