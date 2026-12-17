#include "CvGameCoreDLLPCH.h"
#include "CvSkirmDesyncReport.h"

#ifdef SKIRM_DESYNC_REPORT

#include "CvGame.h"
#include "CvPlayer.h"
#include "CvPreGame.h"
#include "CvRandom.h"
#include "CvSkirmFightDice.h"
#include "CvStructs.h"
#include "CvUnit.h"
#include "CvCity.h"
#include "CvPlot.h"
#ifdef SKIRM_GAME_SNAPSHOT_UPLOAD
#include "CvSkirmSnapshotTracker.h"
#endif
#include <windows.h>
#include <stdio.h>
#include <vector>
#include <algorithm>

#pragma comment(lib, "shell32.lib")

// shlobj.h does not compile with the PCH's lean Windows headers: declare the one function used.
extern "C" __declspec(dllimport) HRESULT __stdcall SHGetFolderPathW(HWND hwnd, int csidl, HANDLE hToken, DWORD dwFlags, LPWSTR pszPath);
#ifndef CSIDL_PERSONAL
#define CSIDL_PERSONAL 0x0005
#endif
#ifndef SHGFP_TYPE_CURRENT
#define SHGFP_TYPE_CURRENT 0
#endif

// include this after all other headers!
#include "LintFree.h"

namespace
{
	enum
	{
		RAND_RING = 8192,
		ORDER_RING = 1024,
		COMBAT_RING = 512,
		MAX_TURNS = 1000,
		MAX_EVENTS = 300,
		MAX_REPORTS_PER_GAME = 25,
		KEEP_REPORT_FILES = 40,
		REASON_CHARS = 47,
	};

	struct RandEntry
	{
		int iTurn;
		int iSlice;
		unsigned int uiRange;
		unsigned int uiValue;
		unsigned long ulCall;
		char cInstance;		// J = game (Jon) random, F = dice of one fight, M = map random, S = other synced instance
		char szReason[REASON_CHARS];
	};

	struct OrderEntry
	{
		int iTurn;
		int iSlice;
		int iPlayer;
		const char* szKind;	// always a string literal
		int iData0;
		int iData1;
		int iData2;
		unsigned long ulRandCalls;
	};

	struct CombatSide
	{
		int iOwner;
		int iUnitID;
		int iUnitType;
		int iCityID;
		int iInflicted;
		int iFinalDamage;
		int iExperience;
	};

	struct CombatEntry
	{
		int iTurn;
		int iSlice;
		char cKind;			// M melee, C melee vs city, R ranged, Y city ranged, B bombing, S air sweep, N nuclear
		int iX;
		int iY;
		CombatSide kAttacker;
		CombatSide kDefender;
		unsigned long ulRandCalls;
	};

	struct TurnEntry
	{
		int iTurn;
		int iChecksum;
		unsigned long ulJonSeed;
		unsigned long ulJonCalls;
		unsigned long ulMapSeed;
		unsigned int uiMsSincePrevious;
	};

	struct EventEntry
	{
		int iTurn;
		int iSlice;
		const char* szKind;	// string literal
		int iData0;
		int iData1;
	};

	// Session state. Lives in the DLL, so it survives a resync's reload of the game.
	RandEntry s_aRand[RAND_RING];
	int s_iRandNext = 0;
	int s_iRandCount = 0;
	OrderEntry s_aOrder[ORDER_RING];
	int s_iOrderNext = 0;
	int s_iOrderCount = 0;
	CombatEntry s_aCombat[COMBAT_RING];
	int s_iCombatNext = 0;
	int s_iCombatCount = 0;
	std::vector<TurnEntry> s_aTurns;
	std::vector<EventEntry> s_aEvents;

	std::string s_strGameId;
	std::vector<int> s_aRngMismatchTurns;	// distinct turns with a random number generator mismatch
	std::vector<int> s_aLoadTurns;			// the running game was loaded again (resync, rejoin, reload)
	std::vector<int> s_aLoadSeconds;		// load start to the first game update afterwards
	int s_iLastMismatchReportTurn = -1;
	int s_iReportsWritten = 0;
	unsigned int s_uiLastDoTurnMs = 0;

	bool s_bLoading = false;
	unsigned int s_uiLoadStartMs = 0;
	unsigned int s_uiPendingLoadMs = 0;		// load start of the reload whose duration is not measured yet
	bool s_bReportAfterLoad = false;		// players are read after CvGame::Read: write the reload report on the next update
	std::string s_strIdBeforeLoad;
	bool s_bHadDataBeforeLoad = false;

#ifdef SKIRM_FIGHT_RESULT_CHECK
	// All times in turn slices (about 8 per second). Orders can wait for a unit that is still moving, so a code
	// and the fight it belongs to may be some slices apart.
	enum
	{
		FIGHT_CODE_WAIT = 40,		// a code without an equal fight here: compare after this time
		FIGHT_LOCAL_WAIT = 160,		// a fight here without a code from the attacker: it did not happen there
		MAX_PENDING_FIGHTS = 256,
		MAX_FIGHT_DIFFS = 200,
		MAX_FIGHT_REPORTS = 8,
		CITY_HP_MASK = 0x3FF,
		UNIT_HP_MASK = 0x7F,
	};

	struct PendingFight
	{
		int iPlayer;		// owner of the attacker
		int iTurn;
		int iSlice;
		unsigned int uiCode;
		int iUnitID;		// attacker here, -1 for a city or if only the code is known
	};

	struct FightDiff
	{
		int iTurn;
		int iSlice;
		int iPlayer;
		const char* szKind;	// DIFFERENT, MISSING (only at the attacker's), EXTRA (only here)
		int iUnitID;
		unsigned int uiTheirCode;	// 0 = none
		unsigned int uiOurCode;		// 0 = none
	};

	std::vector<int> s_aFightCodesToSend;
	std::vector<PendingFight> s_aFightsHere;	// fights of other players, waiting for the attacker's code
	std::vector<PendingFight> s_aFightCodes;	// codes of other players, waiting for the fight here
	std::vector<FightDiff> s_aFightDiffs;
	std::vector<int> s_aFightDiffTurns;
	int s_iFightDiffCount = 0;
	int s_iFightsChecked = 0;
	int s_iFightReports = 0;
	int s_iLastFightReportTurn = -1;
#endif

	std::string s_strPackage;
	std::string s_strDllStamp;
	std::wstring s_szReportDir;

	std::string NarrowUtf8(const std::wstring& szWide)
	{
		if(szWide.empty())
			return std::string();
		const int iLen = WideCharToMultiByte(CP_UTF8, 0, szWide.c_str(), (int)szWide.size(), NULL, 0, NULL, NULL);
		if(iLen <= 0)
			return std::string();
		std::string strOut(iLen, '\0');
		WideCharToMultiByte(CP_UTF8, 0, szWide.c_str(), (int)szWide.size(), &strOut[0], iLen, NULL, NULL);
		return strOut;
	}

	std::string CurrentGameId()
	{
#ifdef SKIRM_GAME_SNAPSHOT_UPLOAD
		return std::string(CvSkirmSnapshotTracker::GetGameId());
#else
		char szId[32];
		sprintf_s(szId, "%08x%08x", (unsigned int)CvPreGame::mapRandomSeed(), (unsigned int)CvPreGame::syncRandomSeed());
		return std::string(szId);
#endif
	}

	void ClearGameData()
	{
		s_iRandNext = s_iRandCount = 0;
		s_iOrderNext = s_iOrderCount = 0;
		s_iCombatNext = s_iCombatCount = 0;
		s_aTurns.clear();
		s_aEvents.clear();
		s_aRngMismatchTurns.clear();
		s_aLoadTurns.clear();
		s_aLoadSeconds.clear();
		s_iLastMismatchReportTurn = -1;
		s_iReportsWritten = 0;
		s_uiLastDoTurnMs = 0;
		s_uiPendingLoadMs = 0;
		s_bReportAfterLoad = false;
#ifdef SKIRM_FIGHT_RESULT_CHECK
		s_aFightCodesToSend.clear();
		s_aFightsHere.clear();
		s_aFightCodes.clear();
		s_aFightDiffs.clear();
		s_aFightDiffTurns.clear();
		s_iFightDiffCount = 0;
		s_iFightsChecked = 0;
		s_iFightReports = 0;
		s_iLastFightReportTurn = -1;
#endif
	}

	// A new game (not a reload of the one recorded) starts a new record.
	void EnsureGame()
	{
		const std::string strId = CurrentGameId();
		if(strId != s_strGameId)
		{
			ClearGameData();
			s_strGameId = strId;
		}
	}

	void AddEvent(const char* szKind, int iData0, int iData1)
	{
		if((int)s_aEvents.size() >= MAX_EVENTS)
			s_aEvents.erase(s_aEvents.begin());
		EventEntry kEntry;
		kEntry.iTurn = GC.getGame().getGameTurn();
		kEntry.iSlice = GC.getGame().getTurnSlice();
		kEntry.szKind = szKind;
		kEntry.iData0 = iData0;
		kEntry.iData1 = iData1;
		s_aEvents.push_back(kEntry);
	}

	void AddUniqueTurn(std::vector<int>& aTurns, int iTurn)
	{
		if(std::find(aTurns.begin(), aTurns.end(), iTurn) == aTurns.end())
			aTurns.push_back(iTurn);
	}

	const std::wstring& ReportDir()
	{
		if(s_szReportDir.empty())
		{
			wchar_t szDocs[MAX_PATH];
			if(SUCCEEDED(SHGetFolderPathW(NULL, CSIDL_PERSONAL, NULL, SHGFP_TYPE_CURRENT, szDocs)))
			{
				std::wstring szDir = szDocs;
				szDir += L"\\My Games";
				CreateDirectoryW(szDir.c_str(), NULL);
				szDir += L"\\Sid Meier's Civilization 5";
				CreateDirectoryW(szDir.c_str(), NULL);
				szDir += L"\\Logs";
				CreateDirectoryW(szDir.c_str(), NULL);
				szDir += L"\\SkirmDesync";
				CreateDirectoryW(szDir.c_str(), NULL);
				s_szReportDir = szDir + L"\\";
			}
		}
		return s_szReportDir;
	}

	struct ReportFile
	{
		std::wstring szName;
		FILETIME ftWrite;
	};

	bool NewerFirst(const ReportFile& a, const ReportFile& b)
	{
		return CompareFileTime(&a.ftWrite, &b.ftWrite) > 0;
	}

	void PruneOldReports(const std::wstring& szDir)
	{
		std::vector<ReportFile> aFiles;
		WIN32_FIND_DATAW kFind;
		HANDLE hFind = FindFirstFileW((szDir + L"SkirmDesync_*.txt").c_str(), &kFind);
		if(hFind == INVALID_HANDLE_VALUE)
			return;
		do
		{
			if((kFind.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) == 0)
			{
				ReportFile kFile;
				kFile.szName = kFind.cFileName;
				kFile.ftWrite = kFind.ftLastWriteTime;
				aFiles.push_back(kFile);
			}
		}
		while(FindNextFileW(hFind, &kFind));
		FindClose(hFind);

		if((int)aFiles.size() <= KEEP_REPORT_FILES)
			return;
		std::sort(aFiles.begin(), aFiles.end(), NewerFirst);
		for(size_t i = KEEP_REPORT_FILES; i < aFiles.size(); ++i)
			DeleteFileW((szDir + aFiles[i].szName).c_str());
	}

	void WriteTurnList(FILE* pFile, const char* szLabel, const std::vector<int>& aValues)
	{
		fprintf(pFile, "%s=", szLabel);
		for(size_t i = 0; i < aValues.size(); ++i)
			fprintf(pFile, i == 0 ? "%d" : ",%d", aValues[i]);
		fprintf(pFile, "\n");
	}

	void WriteSide(FILE* pFile, const char* szLabel, const CombatSide& kSide)
	{
		fprintf(pFile, " %s=p%d unit=%d type=%d city=%d dealt=%d finalDmg=%d xp=%d", szLabel, kSide.iOwner, kSide.iUnitID, kSide.iUnitType, kSide.iCityID, kSide.iInflicted, kSide.iFinalDamage, kSide.iExperience);
	}

#ifdef SKIRM_FIGHT_RESULT_CHECK
	void WriteFightCode(FILE* pFile, unsigned int uiCode)
	{
		if(uiCode == 0)
			fprintf(pFile, " -/-");
		else
			fprintf(pFile, " %u/%u", (uiCode >> 12) & CITY_HP_MASK, (uiCode >> 5) & UNIT_HP_MASK);
	}
#endif

	void WriteReport(const char* szReason)
	{
		if(s_iReportsWritten >= MAX_REPORTS_PER_GAME)
			return;
		const std::wstring& szDir = ReportDir();
		if(szDir.empty())
			return;

		CvGame& kGame = GC.getGame();
		SYSTEMTIME kTime;
		GetLocalTime(&kTime);
		wchar_t szName[160];
		swprintf_s(szName, L"SkirmDesync_%04d%02d%02d-%02d%02d%02d_T%d_P%d_%S.txt",
		           kTime.wYear, kTime.wMonth, kTime.wDay, kTime.wHour, kTime.wMinute, kTime.wSecond,
		           kGame.getGameTurn(), (int)kGame.getActivePlayer(), szReason);
		FILE* pFile = NULL;
		if(_wfopen_s(&pFile, (szDir + szName).c_str(), L"w") != 0 || pFile == NULL)
			return;
		++s_iReportsWritten;

		const CvRandom& kJon = kGame.getJonRand();
		fprintf(pFile, "Skirm desync report v1\n");
		fprintf(pFile, "reason=%s\n", szReason);
		fprintf(pFile, "time=%04d-%02d-%02d %02d:%02d:%02d\n", kTime.wYear, kTime.wMonth, kTime.wDay, kTime.wHour, kTime.wMinute, kTime.wSecond);
		fprintf(pFile, "package=%s\n", s_strPackage.c_str());
		fprintf(pFile, "dllBuild=%s\n", s_strDllStamp.c_str());
		fprintf(pFile, "gameId=%s\n", s_strGameId.c_str());
		fprintf(pFile, "turn=%d slice=%d\n", kGame.getGameTurn(), kGame.getTurnSlice());
		fprintf(pFile, "localPlayer=%d host=%d\n", (int)kGame.getActivePlayer(), gDLL->IsHost() ? 1 : 0);
		fprintf(pFile, "jonRand seed=%lu calls=%lu resets=%lu\n", kJon.getSeed(), kJon.getCallCount(), kJon.getResetCount());
		WriteTurnList(pFile, "rngMismatchTurns", s_aRngMismatchTurns);
		WriteTurnList(pFile, "reloadTurns", s_aLoadTurns);
		WriteTurnList(pFile, "reloadSeconds", s_aLoadSeconds);

		fprintf(pFile, "\n[players] slot team human civ name\n");
		for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
		{
			const CvPlayer& kPlayer = GET_PLAYER((PlayerTypes)iI);
			if(!kPlayer.isEverAlive())
				continue;
			const PlayerTypes ePlayer = (PlayerTypes)iI;
			const char* szName = kPlayer.isHuman() ? CvPreGame::nicknameDisplayed(ePlayer).c_str() : kPlayer.getName();
			fprintf(pFile, "%d %d %d %s %s\n", iI, (int)kPlayer.getTeam(), kPlayer.isHuman() ? 1 : 0, kPlayer.getCivilizationShortDescription(), szName ? szName : "");
		}

		fprintf(pFile, "\n[events] turn slice kind data0 data1\n");
		for(size_t i = 0; i < s_aEvents.size(); ++i)
		{
			const EventEntry& kEntry = s_aEvents[i];
			fprintf(pFile, "%d %d %s %d %d\n", kEntry.iTurn, kEntry.iSlice, kEntry.szKind, kEntry.iData0, kEntry.iData1);
		}

#ifdef SKIRM_FIGHT_RESULT_CHECK
		fprintf(pFile, "\n[fightcheck] turn slice attackingPlayer kind attackerUnitHere | total damage of defender/attacker: at the attacker's, here  (%d fights equal, %d different; first difference = cause)\n", s_iFightsChecked, s_iFightDiffCount);
		for(size_t i = 0; i < s_aFightDiffs.size(); ++i)
		{
			const FightDiff& kDiff = s_aFightDiffs[i];
			fprintf(pFile, "%d %d %d %s %d |", kDiff.iTurn, kDiff.iSlice, kDiff.iPlayer, kDiff.szKind, kDiff.iUnitID);
			WriteFightCode(pFile, kDiff.uiTheirCode);
			WriteFightCode(pFile, kDiff.uiOurCode);
			fprintf(pFile, "\n");
		}
#endif

		fprintf(pFile, "\n[turns] turn checksum jonSeed jonCalls mapSeed secondsSincePreviousTurn  (state when the turn ended)\n");
		for(size_t i = 0; i < s_aTurns.size(); ++i)
		{
			const TurnEntry& kEntry = s_aTurns[i];
			fprintf(pFile, "%d %d %lu %lu %lu %u\n", kEntry.iTurn, kEntry.iChecksum, kEntry.ulJonSeed, kEntry.ulJonCalls, kEntry.ulMapSeed, kEntry.uiMsSincePrevious / 1000);
		}

		fprintf(pFile, "\n[orders] turn slice player kind data0 data1 data2 jonCallsBefore  (last %d incoming orders)\n", (int)ORDER_RING);
		const int iOrderStart = (s_iOrderCount < ORDER_RING) ? 0 : s_iOrderNext;
		for(int i = 0; i < s_iOrderCount; ++i)
		{
			const OrderEntry& kEntry = s_aOrder[(iOrderStart + i) % ORDER_RING];
			fprintf(pFile, "%d %d %d %s %d %d %d %lu\n", kEntry.iTurn, kEntry.iSlice, kEntry.iPlayer, kEntry.szKind, kEntry.iData0, kEntry.iData1, kEntry.iData2, kEntry.ulRandCalls);
		}

		fprintf(pFile, "\n[combats] turn slice kind x y attacker defender jonCallsBefore  (last %d combats)\n", (int)COMBAT_RING);
		const int iCombatStart = (s_iCombatCount < COMBAT_RING) ? 0 : s_iCombatNext;
		for(int i = 0; i < s_iCombatCount; ++i)
		{
			const CombatEntry& kEntry = s_aCombat[(iCombatStart + i) % COMBAT_RING];
			fprintf(pFile, "%d %d %c %d %d", kEntry.iTurn, kEntry.iSlice, kEntry.cKind, kEntry.iX, kEntry.iY);
			WriteSide(pFile, "att", kEntry.kAttacker);
			WriteSide(pFile, "def", kEntry.kDefender);
			fprintf(pFile, " jonCalls=%lu\n", kEntry.ulRandCalls);
		}

		fprintf(pFile, "\n[random] turn slice instance callCount range value reason  (last %d synced random calls)\n", (int)RAND_RING);
		const int iRandStart = (s_iRandCount < RAND_RING) ? 0 : s_iRandNext;
		for(int i = 0; i < s_iRandCount; ++i)
		{
			const RandEntry& kEntry = s_aRand[(iRandStart + i) % RAND_RING];
			fprintf(pFile, "%d %d %c %lu %u %u %s\n", kEntry.iTurn, kEntry.iSlice, kEntry.cInstance, kEntry.ulCall, kEntry.uiRange, kEntry.uiValue, kEntry.szReason);
		}

		fclose(pFile);
		PruneOldReports(szDir);
	}

	void FillSide(CombatSide& kSide, const CvCombatInfo& kInfo, BattleUnitTypes eSide)
	{
		kSide.iOwner = -1;
		kSide.iUnitID = -1;
		kSide.iUnitType = -1;
		kSide.iCityID = -1;
		const CvUnit* pUnit = kInfo.getUnit(eSide);
		const CvCity* pCity = kInfo.getCity(eSide);
		if(pUnit != NULL)
		{
			kSide.iOwner = (int)pUnit->getOwner();
			kSide.iUnitID = pUnit->GetID();
			kSide.iUnitType = (int)pUnit->getUnitType();
		}
		else if(pCity != NULL)
		{
			kSide.iOwner = (int)pCity->getOwner();
			kSide.iCityID = pCity->GetID();
		}
		kSide.iInflicted = kInfo.getDamageInflicted(eSide);
		kSide.iFinalDamage = kInfo.getFinalDamage(eSide);
		kSide.iExperience = kInfo.getExperience(eSide);
	}

#ifdef SKIRM_FIGHT_RESULT_CHECK
	unsigned int HashFightValue(unsigned int uiHash, int iValue)
	{
		// FNV-1a over the four bytes, then folded
		for(int i = 0; i < 4; ++i)
		{
			uiHash ^= ((unsigned int)iValue >> (8 * i)) & 0xFFu;
			uiHash *= 16777619u;
		}
		return uiHash;
	}

	unsigned int FoldFightHash(unsigned int uiHash, unsigned int uiMask)
	{
		return (uiHash ^ (uiHash >> 9) ^ (uiHash >> 18) ^ (uiHash >> 27)) & uiMask;
	}

	unsigned int ClampHP(int iDamage, int iMax)
	{
		return (unsigned int)((iDamage < 0) ? 0 : ((iDamage > iMax) ? iMax : iDamage));
	}

	// Bits: 31-30 marker "10", 29-22 attacker, 21-12 total damage of the defender, 11-5 total damage of the
	// attacker, 4-0 check value over defender, plot and kind.
	unsigned int MakeFightCode(const CombatEntry& kEntry)
	{
		unsigned int uiAttacker = HashFightValue(2166136261u, kEntry.kAttacker.iUnitID);
		uiAttacker = HashFightValue(uiAttacker, kEntry.kAttacker.iCityID);

		unsigned int uiCheck = HashFightValue(2166136261u, kEntry.kDefender.iOwner);
		uiCheck = HashFightValue(uiCheck, kEntry.kDefender.iUnitID);
		uiCheck = HashFightValue(uiCheck, kEntry.kDefender.iCityID);
		uiCheck = HashFightValue(uiCheck, kEntry.iX);
		uiCheck = HashFightValue(uiCheck, kEntry.iY);
		uiCheck = HashFightValue(uiCheck, (int)kEntry.cKind);

		return 0x80000000u
		       | (FoldFightHash(uiAttacker, 0xFFu) << 22)
		       | (ClampHP(kEntry.kDefender.iFinalDamage, CITY_HP_MASK) << 12)
		       | (ClampHP(kEntry.kAttacker.iFinalDamage, UNIT_HP_MASK) << 5)
		       | FoldFightHash(uiCheck, 0x1Fu);
	}

	unsigned int FightAttacker(unsigned int uiCode)
	{
		return (uiCode >> 22) & 0xFFu;
	}

	bool IsRemoteHuman(int iPlayer)
	{
		if(iPlayer < 0 || iPlayer >= MAX_MAJOR_CIVS || iPlayer == (int)GC.getGame().getActivePlayer())
			return false;
		return GET_PLAYER((PlayerTypes)iPlayer).isHuman();
	}

	void AddPending(std::vector<PendingFight>& aFights, int iPlayer, unsigned int uiCode, int iUnitID)
	{
		if((int)aFights.size() >= MAX_PENDING_FIGHTS)
			aFights.erase(aFights.begin());
		PendingFight kFight;
		kFight.iPlayer = iPlayer;
		kFight.iTurn = GC.getGame().getGameTurn();
		kFight.iSlice = GC.getGame().getTurnSlice();
		kFight.uiCode = uiCode;
		kFight.iUnitID = iUnitID;
		aFights.push_back(kFight);
	}

	// Oldest entry of this player with this code; removes it.
	bool TakeEqual(std::vector<PendingFight>& aFights, int iPlayer, unsigned int uiCode)
	{
		for(size_t i = 0; i < aFights.size(); ++i)
		{
			if(aFights[i].iPlayer == iPlayer && aFights[i].uiCode == uiCode)
			{
				aFights.erase(aFights.begin() + i);
				return true;
			}
		}
		return false;
	}

	void AddFightDiff(const char* szKind, const PendingFight& kFight, int iUnitID, unsigned int uiTheirCode, unsigned int uiOurCode)
	{
		++s_iFightDiffCount;
		AddUniqueTurn(s_aFightDiffTurns, kFight.iTurn);
		if((int)s_aFightDiffs.size() >= MAX_FIGHT_DIFFS)
			return;		// the first differences are the interesting ones
		FightDiff kDiff;
		kDiff.iTurn = kFight.iTurn;
		kDiff.iSlice = kFight.iSlice;
		kDiff.iPlayer = kFight.iPlayer;
		kDiff.szKind = szKind;
		kDiff.iUnitID = iUnitID;
		kDiff.uiTheirCode = uiTheirCode;
		kDiff.uiOurCode = uiOurCode;
		s_aFightDiffs.push_back(kDiff);
	}

	// Compares what has waited long enough. bAll: the game is about to be reloaded, do not wait for the codes' time.
	// Returns true if a difference was found.
	bool ComparePendingFights(bool bAll)
	{
		const int iSlice = GC.getGame().getTurnSlice();
		const int iDiffsBefore = s_iFightDiffCount;

		while(!s_aFightCodes.empty() && (bAll || iSlice - s_aFightCodes.front().iSlice >= FIGHT_CODE_WAIT))
		{
			const PendingFight kTheirs = s_aFightCodes.front();
			s_aFightCodes.erase(s_aFightCodes.begin());

			bool bFound = false;
			for(size_t i = 0; i < s_aFightsHere.size() && !bFound; ++i)
			{
				const PendingFight kOurs = s_aFightsHere[i];
				if(kOurs.iPlayer == kTheirs.iPlayer && FightAttacker(kOurs.uiCode) == FightAttacker(kTheirs.uiCode))
				{
					s_aFightsHere.erase(s_aFightsHere.begin() + i);
					AddFightDiff("DIFFERENT", kOurs, kOurs.iUnitID, kTheirs.uiCode, kOurs.uiCode);
					bFound = true;
				}
			}
			if(!bFound)
				AddFightDiff("MISSING", kTheirs, -1, kTheirs.uiCode, 0);
		}

		const int iLocalWait = bAll ? (int)FIGHT_CODE_WAIT : (int)FIGHT_LOCAL_WAIT;
		while(!s_aFightsHere.empty() && iSlice - s_aFightsHere.front().iSlice >= iLocalWait)
		{
			const PendingFight kOurs = s_aFightsHere.front();
			s_aFightsHere.erase(s_aFightsHere.begin());
			// A player who left meanwhile sends no codes any more.
			if(IsRemoteHuman(kOurs.iPlayer))
				AddFightDiff("EXTRA", kOurs, kOurs.iUnitID, 0, kOurs.uiCode);
		}
		return s_iFightDiffCount != iDiffsBefore;
	}

	void NoteFightForCheck(const CombatEntry& kEntry)
	{
		// Nukes have no single defender. Fights of AI players, city states and barbarians have no attacker's machine.
		const int iPlayer = kEntry.kAttacker.iOwner;
		CvGame& kGame = GC.getGame();
		if(!kGame.isNetworkMultiPlayer() || kEntry.cKind == 'N' || iPlayer < 0 || iPlayer >= MAX_MAJOR_CIVS)
			return;

		const unsigned int uiCode = MakeFightCode(kEntry);
		if(iPlayer == (int)kGame.getActivePlayer())
		{
			// Sent on the next game update, not from the middle of a fight.
			if((int)s_aFightCodesToSend.size() < MAX_PENDING_FIGHTS && GET_PLAYER((PlayerTypes)iPlayer).isHuman())
				s_aFightCodesToSend.push_back((int)uiCode);
		}
		else if(IsRemoteHuman(iPlayer))
		{
			if(TakeEqual(s_aFightCodes, iPlayer, uiCode))
				++s_iFightsChecked;
			else
				AddPending(s_aFightsHere, iPlayer, uiCode, kEntry.kAttacker.iUnitID);
		}
	}

	void UpdateFightCheck()
	{
		if(!s_aFightCodesToSend.empty())
		{
			std::vector<int> aCodes;
			aCodes.swap(s_aFightCodesToSend);
			for(size_t i = 0; i < aCodes.size(); ++i)
				gDLL->sendGiftUnit(NO_PLAYER, aCodes[i]);
		}

		if((!s_aFightCodes.empty() || !s_aFightsHere.empty()) && ComparePendingFights(false))
		{
			const int iTurn = GC.getGame().getGameTurn();
			if(iTurn != s_iLastFightReportTurn && s_iFightReports < MAX_FIGHT_REPORTS)
			{
				s_iLastFightReportTurn = iTurn;
				++s_iFightReports;
				WriteReport("fight-result");
			}
		}
	}
#endif
}

namespace SkirmDesync
{
//	--------------------------------------------------------------------------------
void Init(void* hModule)
{
	wchar_t szModule[MAX_PATH * 4];
	const DWORD uiLen = GetModuleFileNameW((HMODULE)hModule, szModule, sizeof(szModule) / sizeof(szModule[0]));
	if(uiLen > 0 && uiLen < sizeof(szModule) / sizeof(szModule[0]))
	{
		// ...\<package>\CvGameCore_Expansion2.dll: the installed folder name carries the version
		std::wstring szPath(szModule, uiLen);
		const size_t uiSlash = szPath.find_last_of(L"\\/");
		if(uiSlash != std::wstring::npos)
		{
			szPath.erase(uiSlash);
			const size_t uiParent = szPath.find_last_of(L"\\/");
			s_strPackage = NarrowUtf8(uiParent == std::wstring::npos ? szPath : szPath.substr(uiParent + 1));
		}
	}

	// PE link time of this DLL: tells builds apart even when the package folder name is the same.
	const IMAGE_DOS_HEADER* pDos = (const IMAGE_DOS_HEADER*)hModule;
	if(pDos != NULL && pDos->e_magic == IMAGE_DOS_SIGNATURE)
	{
		const IMAGE_NT_HEADERS* pNt = (const IMAGE_NT_HEADERS*)((const char*)hModule + pDos->e_lfanew);
		if(pNt->Signature == IMAGE_NT_SIGNATURE)
		{
			char szStamp[16];
			sprintf_s(szStamp, "%08lx", (unsigned long)pNt->FileHeader.TimeDateStamp);
			s_strDllStamp = szStamp;
		}
	}
}

//	--------------------------------------------------------------------------------
void NoteRandom(const CvRandom* pRandom, unsigned int uiRange, unsigned int uiValue, unsigned long ulCallCount, const char* szReason)
{
	CvGame& kGame = GC.getGame();
	RandEntry& kEntry = s_aRand[s_iRandNext];
	kEntry.iTurn = kGame.getGameTurn();
	kEntry.iSlice = kGame.getTurnSlice();
	kEntry.uiRange = uiRange;
	kEntry.uiValue = uiValue;
	kEntry.ulCall = ulCallCount;
	kEntry.cInstance = (pRandom == &kGame.getJonRand()) ? 'J' : ((pRandom == &kGame.getMapRand()) ? 'M' : 'S');
#ifdef SKIRM_FIGHT_DICE
	if(pRandom == CvSkirmFightDice::GetActive())
		kEntry.cInstance = 'F';
#endif
	if(szReason != NULL)
	{
		// The reason can be a stack buffer (getJonRandNumVA): copy it. Spaces would break the columns.
		int i = 0;
		for(; i < REASON_CHARS - 1 && szReason[i] != '\0'; ++i)
			kEntry.szReason[i] = (szReason[i] == ' ' || szReason[i] == '\n' || szReason[i] == '\t') ? '_' : szReason[i];
		kEntry.szReason[i] = '\0';
	}
	else
	{
		strcpy_s(kEntry.szReason, "?");
	}
	s_iRandNext = (s_iRandNext + 1) % RAND_RING;
	if(s_iRandCount < RAND_RING)
		++s_iRandCount;
}

//	--------------------------------------------------------------------------------
void NoteOrder(int iPlayer, const char* szKind, int iData0, int iData1, int iData2)
{
	CvGame& kGame = GC.getGame();
	if(!kGame.isNetworkMultiPlayer())
		return;
	OrderEntry& kEntry = s_aOrder[s_iOrderNext];
	kEntry.iTurn = kGame.getGameTurn();
	kEntry.iSlice = kGame.getTurnSlice();
	kEntry.iPlayer = iPlayer;
	kEntry.szKind = szKind;
	kEntry.iData0 = iData0;
	kEntry.iData1 = iData1;
	kEntry.iData2 = iData2;
	kEntry.ulRandCalls = kGame.getJonRand().getCallCount();
	s_iOrderNext = (s_iOrderNext + 1) % ORDER_RING;
	if(s_iOrderCount < ORDER_RING)
		++s_iOrderCount;
}

//	--------------------------------------------------------------------------------
void NoteCombat(const CvCombatInfo& kInfo)
{
	CvGame& kGame = GC.getGame();
	CombatEntry& kEntry = s_aCombat[s_iCombatNext];
	kEntry.iTurn = kGame.getGameTurn();
	kEntry.iSlice = kGame.getTurnSlice();
	if(kInfo.getAttackIsNuclear())
		kEntry.cKind = 'N';
	else if(kInfo.getAttackIsBombingMission())
		kEntry.cKind = 'B';
	else if(kInfo.getAttackIsAirSweep())
		kEntry.cKind = 'S';
	else if(kInfo.getAttackIsRanged())
		kEntry.cKind = (kInfo.getUnit(BATTLE_UNIT_ATTACKER) != NULL) ? 'R' : 'Y';
	else
		kEntry.cKind = (kInfo.getCity(BATTLE_UNIT_DEFENDER) != NULL) ? 'C' : 'M';
	const CvPlot* pPlot = kInfo.getPlot();
	kEntry.iX = (pPlot != NULL) ? pPlot->getX() : -1;
	kEntry.iY = (pPlot != NULL) ? pPlot->getY() : -1;
	FillSide(kEntry.kAttacker, kInfo, BATTLE_UNIT_ATTACKER);
	FillSide(kEntry.kDefender, kInfo, BATTLE_UNIT_DEFENDER);
	kEntry.ulRandCalls = kGame.getJonRand().getCallCount();
	s_iCombatNext = (s_iCombatNext + 1) % COMBAT_RING;
	if(s_iCombatCount < COMBAT_RING)
		++s_iCombatCount;
#ifdef SKIRM_FIGHT_RESULT_CHECK
	NoteFightForCheck(kEntry);
#endif
}

#ifdef SKIRM_FIGHT_RESULT_CHECK
//	--------------------------------------------------------------------------------
bool IsFightCode(int iGiftUnitID)
{
	return ((unsigned int)iGiftUnitID >> 30) == 2u;
}

//	--------------------------------------------------------------------------------
void OnFightCode(int iPlayer, int iCode)
{
	// The own code comes back too: only the other players compare.
	if(!GC.getGame().isNetworkMultiPlayer() || !IsRemoteHuman(iPlayer))
		return;
	if(TakeEqual(s_aFightsHere, iPlayer, (unsigned int)iCode))
		++s_iFightsChecked;
	else
		AddPending(s_aFightCodes, iPlayer, (unsigned int)iCode, -1);
}
#endif

//	--------------------------------------------------------------------------------
void OnDoTurn()
{
	CvGame& kGame = GC.getGame();
	EnsureGame();
	if((int)s_aTurns.size() >= MAX_TURNS)
		s_aTurns.erase(s_aTurns.begin());

	const unsigned int uiNow = timeGetTime();
	TurnEntry kEntry;
	kEntry.iTurn = kGame.getGameTurn();
	kEntry.iChecksum = kGame.calculateSyncChecksum();
	kEntry.ulJonSeed = kGame.getJonRand().getSeed();
	kEntry.ulJonCalls = kGame.getJonRand().getCallCount();
	kEntry.ulMapSeed = kGame.getMapRand().getSeed();
	kEntry.uiMsSincePrevious = (s_uiLastDoTurnMs != 0) ? (uiNow - s_uiLastDoTurnMs) : 0;
	s_uiLastDoTurnMs = uiNow;
	s_aTurns.push_back(kEntry);
}

//	--------------------------------------------------------------------------------
void OnGameUpdate()
{
#ifdef SKIRM_FIGHT_RESULT_CHECK
	UpdateFightCheck();
#endif
	if(s_uiPendingLoadMs == 0)
		return;
	const unsigned int uiSeconds = (timeGetTime() - s_uiPendingLoadMs + 500) / 1000;
	s_uiPendingLoadMs = 0;
	if(!s_aLoadSeconds.empty())
		s_aLoadSeconds.back() = (int)uiSeconds;
	if(s_bReportAfterLoad)
	{
		s_bReportAfterLoad = false;
		WriteReport("reload");
	}
}

//	--------------------------------------------------------------------------------
void OnRngMismatch(int iRemotePlayer, unsigned long ulLocalCalls, unsigned long ulRemoteCalls)
{
	CvGame& kGame = GC.getGame();
	EnsureGame();
	const int iTurn = kGame.getGameTurn();
	AddEvent("RNG_MISMATCH", iRemotePlayer, (int)ulRemoteCalls - (int)ulLocalCalls);
	AddUniqueTurn(s_aRngMismatchTurns, iTurn);
	if(iTurn != s_iLastMismatchReportTurn)
	{
		s_iLastMismatchReportTurn = iTurn;
		WriteReport("rng-mismatch");
	}
}

//	--------------------------------------------------------------------------------
void OnLoadBegin()
{
#ifdef SKIRM_FIGHT_RESULT_CHECK
	// The differences before a resync are its likely cause: compare now, the reload report lists them.
	ComparePendingFights(true);
	s_aFightCodesToSend.clear();
	s_aFightsHere.clear();
	s_aFightCodes.clear();
#endif
	s_bLoading = true;
	s_uiLoadStartMs = timeGetTime();
	s_strIdBeforeLoad = s_strGameId;
	s_bHadDataBeforeLoad = (s_iRandCount > 0 || !s_aTurns.empty());
}

//	--------------------------------------------------------------------------------
void OnLoadEnd()
{
	if(!s_bLoading)
		return;
	s_bLoading = false;

	CvGame& kGame = GC.getGame();
	const std::string strId = CurrentGameId();
	if(s_bHadDataBeforeLoad && strId == s_strIdBeforeLoad && kGame.isNetworkMultiPlayer())
	{
		// The game this machine was playing was loaded again: resync, rejoin or reload.
		AddEvent("RELOAD", -1, -1);
		AddUniqueTurn(s_aLoadTurns, kGame.getGameTurn());
		if(s_aLoadSeconds.size() < s_aLoadTurns.size())
			s_aLoadSeconds.push_back(-1);
		s_uiPendingLoadMs = (s_uiLoadStartMs != 0) ? s_uiLoadStartMs : 1;
		s_bReportAfterLoad = true;
	}
	else if(strId != s_strGameId)
	{
		ClearGameData();
		s_strGameId = strId;
		AddEvent("LOADED", -1, -1);
	}
}

//	--------------------------------------------------------------------------------
void AppendSnapshotJson(std::string& strJson)
{
	std::string strOut;
	strOut += ",\"build\":{\"package\":\"";
	for(size_t i = 0; i < s_strPackage.size(); ++i)
	{
		const char c = s_strPackage[i];
		if(c == '"' || c == '\\')
			strOut += '\\';
		if((unsigned char)c >= 0x20)
			strOut += c;
	}
	strOut += "\",\"dll\":\"";
	strOut += s_strDllStamp;
	strOut += "\"}";

	char szBuf[32];
	strOut += ",\"desync\":{\"rngMismatches\":";
	sprintf_s(szBuf, "%d", (int)s_aRngMismatchTurns.size());
	strOut += szBuf;
	strOut += ",\"rngMismatchTurns\":[";
	for(size_t i = 0; i < s_aRngMismatchTurns.size(); ++i)
	{
		sprintf_s(szBuf, i == 0 ? "%d" : ",%d", s_aRngMismatchTurns[i]);
		strOut += szBuf;
	}
	strOut += "],\"reloads\":";
	sprintf_s(szBuf, "%d", (int)s_aLoadTurns.size());
	strOut += szBuf;
	strOut += ",\"reloadTurns\":[";
	for(size_t i = 0; i < s_aLoadTurns.size(); ++i)
	{
		sprintf_s(szBuf, i == 0 ? "%d" : ",%d", s_aLoadTurns[i]);
		strOut += szBuf;
	}
	strOut += "],\"reloadSeconds\":[";
	for(size_t i = 0; i < s_aLoadSeconds.size(); ++i)
	{
		sprintf_s(szBuf, i == 0 ? "%d" : ",%d", s_aLoadSeconds[i]);
		strOut += szBuf;
	}
	strOut += "]";
#ifdef SKIRM_FIGHT_RESULT_CHECK
	strOut += ",\"fightsChecked\":";
	sprintf_s(szBuf, "%d", s_iFightsChecked);
	strOut += szBuf;
	strOut += ",\"fightDifferences\":";
	sprintf_s(szBuf, "%d", s_iFightDiffCount);
	strOut += szBuf;
	strOut += ",\"fightDifferenceTurns\":[";
	for(size_t i = 0; i < s_aFightDiffTurns.size(); ++i)
	{
		sprintf_s(szBuf, i == 0 ? "%d" : ",%d", s_aFightDiffTurns[i]);
		strOut += szBuf;
	}
	strOut += "]";
#endif
	strOut += "}";
	strJson += strOut;
}
}

#endif // SKIRM_DESYNC_REPORT
