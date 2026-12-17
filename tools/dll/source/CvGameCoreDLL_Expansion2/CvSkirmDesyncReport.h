#pragma once

// SKIRM_DESYNC_REPORT: always-on, low-cost desync recorder for network games.
// Keeps the last synced random number calls, combats and incoming orders in memory and writes them to
// <My Games>\Sid Meier's Civilization 5\Logs\SkirmDesync\ when this machine sees a desync (random number
// generator mismatch) or the running game is loaded again (resync, rejoin, reload). Two players' reports
// of the same game and turn can be compared line by line: the first differing random call names the cause.
// It also counts desyncs and reloads per game for the stats upload (CvSkirmGameSnapshot).

#ifdef SKIRM_DESYNC_REPORT

#include <string>

class CvRandom;
class CvCombatInfo;

namespace SkirmDesync
{
	void Init(void* hModule);	// DllMain: own package folder name and DLL build stamp

	void NoteRandom(const CvRandom* pRandom, unsigned int uiRange, unsigned int uiValue, unsigned long ulCallCount, const char* szReason);
	void NoteOrder(int iPlayer, const char* szKind, int iData0 = -1, int iData1 = -1, int iData2 = -1);
	void NoteCombat(const CvCombatInfo& kInfo);

	void OnDoTurn();
	void OnGameUpdate();

#ifdef SKIRM_FIGHT_RESULT_CHECK
	// SKIRM_FIGHT_RESULT_CHECK: after every fight of a human the attacker's machine sends a result code to all
	// players (over the gift unit message, like the turn timer buttons); they compare it with their own result.
	// The codes fill -2147483648..-1073741825, far away from unit IDs and the other special gift codes.
	bool IsFightCode(int iGiftUnitID);
	void OnFightCode(int iPlayer, int iCode);
#endif
	void OnRngMismatch(int iRemotePlayer, unsigned long ulLocalCalls, unsigned long ulRemoteCalls);
	void OnLoadBegin();
	void OnLoadEnd();

	// Appends ,"build":{...},"desync":{...} to the stats snapshot object (before its closing brace).
	void AppendSnapshotJson(std::string& strJson);
}

#define SKIRM_DESYNC_NOTE_ORDER(ePlayer, szKind, d0, d1, d2) SkirmDesync::NoteOrder((int)(ePlayer), szKind, (int)(d0), (int)(d1), (int)(d2))

#else

#define SKIRM_DESYNC_NOTE_ORDER(ePlayer, szKind, d0, d1, d2) ((void)0)

#endif
