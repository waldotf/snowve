#pragma once

#if defined(SKIRM_MP_DIAGNOSTICS) || defined(SKIRM_OPTIMIZATIONS_9)

#ifdef SKIRM_MP_DIAGNOSTICS
#include <vector>
#include <string>

enum SkirmMpDiagCategory
{
	SKIRM_MP_DIAG_TURN_TIMER,
	SKIRM_MP_DIAG_TURN_BOUNDARY,
	SKIRM_MP_DIAG_UNIT_ORDER,
	SKIRM_MP_DIAG_NET_RESPONSE,
	SKIRM_MP_DIAG_SYNC_CHECK,
	SKIRM_MP_DIAG_RESYNC,
	SKIRM_MP_DIAG_DISCONNECT,
	SKIRM_MP_DIAG_STALL,
};

struct SkirmMpDiagEntry
{
	int iTurn;
	int iTurnSlice;
	int iActivePlayer;
	SkirmMpDiagCategory eCategory;
	char szMessage[96];
	int iData0;
	int iData1;
	int iData2;
};
#endif

class CvSkirmMpDiagnostics
{
public:
	static CvSkirmMpDiagnostics& GetInstance();

#ifdef SKIRM_OPTIMIZATIONS_9
	void NotifyMissionReceived(int iTurnSlice);
	bool IsMissionGraceExpired(int iCurrentTurnSlice) const;
	bool IsMoveGraceExpired(int iCurrentTurnSlice) const;

	static bool AreAllHumansTurnComplete();
	static bool ShouldRejectTurnLoadingOrder();
	static int GetTurnTimerGraceSlices();
#endif

#ifdef SKIRM_MP_DIAGNOSTICS
	void Log(SkirmMpDiagCategory eCategory, const char* szMessage, int iData0 = -1, int iData1 = -1, int iData2 = -1);
	void OnGameUpdateEnd();
	void OnResyncBegin();
	void ResetSessionForLoad();
	void OnDoTurn();
	void OnTimerExpired(PlayerTypes ePlayerID);
	void OnPlayerSyncDelta(PlayerTypes eAuthoritativePlayerID);
	void CountIncomingOrder(PlayerTypes ePlayer);
	void CountDedupeReject(const char* szKind);
	void OnMoveSliceMarked(PlayerTypes ePlayer, int iTurnSlice);
	void LogForceTurnCompleteBlocked(int iReason);
	void LogAutoEndSkip(int iReason);
	void FlushToFile(const char* szReason);
	void WriteSnapshot(const char* szTag);
	void FlushCrashContext();
	std::string BuildTurnStateSnapshot();
	const char* GetLogFileName() const;

	void SetResyncPending(bool bPending);
	bool IsResyncPending() const;

	void GetRecentEvents(std::vector<SkirmMpDiagEntry>& outEvents, int iMaxCount) const;
#endif

private:
	CvSkirmMpDiagnostics();

#ifdef SKIRM_MP_DIAGNOSTICS
	void WriteSessionHeaderIfNeeded();
	void PushEntry(const SkirmMpDiagEntry& kEntry);
	void CheckStall();
	void WriteOrderSummary(const char* szTag);
	void WriteRingBufferToLog(FILogFile* pLog) const;
	void AppendPlayerMoveSlices(std::string& strSnapshot) const;

	static bool CanCaptureDiagnostics();
	static const char* CategoryToString(SkirmMpDiagCategory eCategory);

	enum
	{
		RING_BUFFER_SIZE = 512,
		STALL_THRESHOLD_MS = 5000,
		AUTO_END_SKIP_LOG_INTERVAL_SLICES = 50,
	};

	SkirmMpDiagEntry m_aRingBuffer[RING_BUFFER_SIZE];
	int m_iRingWriteIndex;
	int m_iRingCount;

	bool m_bSessionHeaderWritten;
	bool m_bOosDebugEnabled;
	bool m_bResyncPending;
	bool m_bStallLogged;
	int m_iLastStallCheckSlice;
	unsigned int m_uiStallStartMs;

	int m_iOrderSummaryTurn;
	int m_aIncomingOrdersThisTurn[MAX_MAJOR_CIVS];
	int m_iDedupeRejectSlice;
	int m_iDedupeRejectWindow;
	int m_iLastAutoEndSkipLogSlice;
	int m_iLastAutoEndSkipReason;
#endif

#ifdef SKIRM_OPTIMIZATIONS_9
	int m_iLastMissionTurnSlice;
#endif
};

#ifdef SKIRM_MP_DIAGNOSTICS
void SkirmMpDiagLog(SkirmMpDiagCategory eCategory, const char* szMessage, int iData0 = -1, int iData1 = -1, int iData2 = -1);
#endif

#else

#define SkirmMpDiagLog(cat, msg, d0, d1, d2) ((void)0)

#endif
