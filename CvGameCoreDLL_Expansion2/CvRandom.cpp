/*	-------------------------------------------------------------------------------------------------------
	© 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */

#include "CvGameCoreDLLPCH.h"
#include "CvRandom.h"
#include "CvGlobals.h"
#include "FCallStack.h"
#include "FStlContainerSerialization.h"

#ifdef WIN32
#	include "Win32/FDebugHelper.h"
#endif//_WINPC
#include "CvSentry.h"
#include <sstream>

// include this after all other headers!
#include "LintFree.h"

#ifdef SNOWVE_SENTRY_MONITORING
// Call sites already reported this session. Locations are copied, not kept as pointers: the EXE can pass
// its own, possibly temporary, strings through CvDllGame::GetJonRandNum. File scope so the lock is built
// during DLL load -- a function-local static would be lazily (and, under VC9, unsafely) initialised.
struct SeenRandLocations
{
	CRITICAL_SECTION cs;
	char aszSeen[8][64];
	int iCount;
	SeenRandLocations() : iCount(0) { InitializeCriticalSection(&cs); }
};
static SeenRandLocations s_kSeen;

// Firaxis's own desync check (the CvAssertMsg in get(), compiled out of release builds), made to report:
// the app side must not advance the synchronous RNG while the game core is running, or this client's seed
// silently diverges from everyone else's. Like Firaxis's assert, it ignores calls made while the game core
// is idle: the app thread then runs game logic (combat, unit names, diplomacy rolls) the same way on every
// client. Without that condition every such call was reported as an error (SNOWVE-GQ, ~2000 events, all
// with game_core_executing=no and seen by several clients of the same game). Counts every hit and reports
// each call site once per session -- the location string names the culprit. Before the first turn slice,
// setup and map generation legitimately use it.
static void SentryNoteOffThreadSyncRand(const char* pszLog)
{
	if(gDLL->IsGameCoreThread() || !gDLL->IsGameCoreExecuting() || GC.getGame().getTurnSlice() <= 0)
		return;

	CvSentry::IncrementCounter("rng.off_game_core_thread");
	const char* pszWhere = (pszLog != NULL) ? pszLog : "?";
	CvSentry::AddBreadcrumb("rng.off_game_core_thread", pszWhere);

	bool bNew = false;
	EnterCriticalSection(&s_kSeen.cs);
	if(s_kSeen.iCount < 8)
	{
		bNew = true;
		for(int i = 0; i < s_kSeen.iCount; ++i)
			if(strncmp(s_kSeen.aszSeen[i], pszWhere, sizeof(s_kSeen.aszSeen[i]) - 1) == 0)
				bNew = false;
		if(bNew)
			strncpy_s(s_kSeen.aszSeen[s_kSeen.iCount++], sizeof(s_kSeen.aszSeen[0]), pszWhere, _TRUNCATE);
	}
	LeaveCriticalSection(&s_kSeen.cs);
	if(!bNew)
		return;

	std::ostringstream ossTurn;
	ossTurn << GC.getGame().getGameTurn();
	const std::string strTurn = ossTurn.str();
	const char* pTags[] = {
		"rng_location", pszWhere,
		"game_core_executing", gDLL->IsGameCoreExecuting() ? "yes" : "no",
		"turn", strTurn.c_str(),
		NULL };
	CvSentry::CaptureMessage("error", "Synchronous RNG advanced off the game core thread", pTags);
}
#endif

#define RANDOM_A      (1103515245)
#define RANDOM_C      (12345)
#define RANDOM_SHIFT  (16)


CvRandom::CvRandom() :
	m_ulRandomSeed(0)
	, m_ulCallCount(0)
	, m_ulResetCount(0)
	, m_bSynchronous(false)
#ifdef _DEBUG
	, m_bExtendedCallStackDebugging(false)
	, m_kCallStacks()
	, m_seedHistory()
	, m_resolvedCallStacks()
#endif//_debug
{
	reset();
}

CvRandom::CvRandom(bool extendedCallStackDebugging) :
	m_ulRandomSeed(0)
	, m_ulCallCount(0)
	, m_ulResetCount(0)
	, m_bSynchronous(true)
#ifdef _DEBUG
	, m_bExtendedCallStackDebugging(extendedCallStackDebugging || GC.getOutOfSyncDebuggingEnabled())
	, m_kCallStacks()
	, m_seedHistory()
	, m_resolvedCallStacks()
#endif//_debug
{
	extendedCallStackDebugging;
}

CvRandom::CvRandom(const CvRandom& source) :
	m_ulRandomSeed(source.m_ulRandomSeed)
	, m_ulCallCount(source.m_ulCallCount)
	, m_ulResetCount(source.m_ulResetCount)
	, m_bSynchronous(source.m_bSynchronous)
#ifdef _DEBUG
	, m_bExtendedCallStackDebugging(source.m_bExtendedCallStackDebugging)
	, m_kCallStacks(source.m_kCallStacks)
	, m_seedHistory(source.m_seedHistory)
	, m_resolvedCallStacks(source.m_resolvedCallStacks)
#endif//_debug
{
}

bool CvRandom::operator==(const CvRandom& source) const
{
	return(m_ulRandomSeed == source.m_ulRandomSeed);
}

bool CvRandom::operator!=(const CvRandom& source) const
{
	return !(*this == source);
}


CvRandom::~CvRandom()
{
	uninit();
}


void CvRandom::init(unsigned long ulSeed)
{
	//--------------------------------
	// Init saved data
	reset(ulSeed);

	//--------------------------------
	// Init non-saved data
}


void CvRandom::uninit()
{
}


// FUNCTION: reset()
// Initializes data members that are serialized.
void CvRandom::reset(unsigned long ulSeed)
{
	//--------------------------------
	// Uninit class
	uninit();

	recordCallStack();
	m_ulRandomSeed = ulSeed;
	m_ulResetCount++;
}

unsigned short CvRandom::get(unsigned short usNum, const char* pszLog)
{
#ifdef SNOWVE_SENTRY_MONITORING
	if(m_bSynchronous)
		SentryNoteOffThreadSyncRand(pszLog);
#endif
	recordCallStack();
	m_ulCallCount++;

	unsigned long ulNewSeed = ((RANDOM_A * m_ulRandomSeed) + RANDOM_C);
	unsigned short us = ((unsigned short)((((ulNewSeed >> RANDOM_SHIFT) & MAX_UNSIGNED_SHORT) * ((unsigned long)usNum)) / (MAX_UNSIGNED_SHORT + 1)));

	if(GC.getLogging())
	{
		int iRandLogging = GC.getRandLogging();
		if(iRandLogging > 0 && (m_bSynchronous || (iRandLogging & RAND_LOGGING_ASYNCHRONOUS_FLAG) != 0))
		{
#if !defined(FINAL_RELEASE)
			if(!gDLL->IsGameCoreThread() && gDLL->IsGameCoreExecuting() && m_bSynchronous)
			{
				CvAssertMsg(0, "App side is accessing the synchronous random number generator while the game core is running.");
			}
#endif
			CvGame& kGame = GC.getGame();
			if(kGame.getTurnSlice() > 0 || ((iRandLogging & RAND_LOGGING_PREGAME_FLAG) != 0))
			{
				FILogFile* pLog = LOGFILEMGR.GetLog("RandCalls.csv", FILogFile::kDontTimeStamp, "Game Turn, Turn Slice, Range, Value, Seed, Instance, Type, Location\n");
				if(pLog)
				{
					char szOut[1024] = {0};
					sprintf_s(szOut, "%d, %d, %u, %u, %u, %8x, %s, %s\n", kGame.getGameTurn(), kGame.getTurnSlice(), (uint)usNum, (uint)us, getSeed(), (uint)this, m_bSynchronous?"sync":"async", (pszLog != NULL)?pszLog:"Unknown");
					pLog->Msg(szOut);

#if !defined(FINAL_RELEASE)
					if((iRandLogging & RAND_LOGGING_CALLSTACK_FLAG) != 0)
					{
#ifdef _DEBUG
						if(m_bExtendedCallStackDebugging)
						{
							// Use the callstack from the extended callstack debugging system
							const FCallStack& callStack = m_kCallStacks.back();
							std::string stackTrace = callStack.toString(true, 6);
							pLog->Msg(stackTrace.c_str());
						}
						else
#endif
						{
#ifdef WIN32
							// Get callstack directly
							FCallStack callStack;
							FDebugHelper::GetInstance().GetCallStack(&callStack, 0, 8);
							std::string stackTrace = callStack.toString(true, 6);
							pLog->Msg(stackTrace.c_str());
#endif
						}
					}
#endif
				}
			}
		}
	}

	m_ulRandomSeed = ulNewSeed;
	return us;
}


float CvRandom::getFloat()
{
	return (((float)(get(MAX_UNSIGNED_SHORT))) / ((float)MAX_UNSIGNED_SHORT));
}


void CvRandom::reseed(unsigned long ulNewValue)
{
	recordCallStack();
	m_ulResetCount++;
	m_ulRandomSeed = ulNewValue;
}


unsigned long CvRandom::getSeed() const
{
	return m_ulRandomSeed;
}

unsigned long CvRandom::getCallCount() const
{
	return m_ulCallCount;
}

unsigned long CvRandom::getResetCount() const
{
	return m_ulResetCount;
}

void CvRandom::read(FDataStream& kStream)
{
	reset();

	// Version number to maintain backwards compatibility
	uint uiVersion;
	kStream >> uiVersion;

	kStream >> m_ulRandomSeed;
	kStream >> m_ulCallCount;
	kStream >> m_ulResetCount;
#ifdef _DEBUG
	kStream >> m_bExtendedCallStackDebugging;
	if(m_bExtendedCallStackDebugging)
	{
		kStream >> m_seedHistory;
		kStream >> m_resolvedCallStacks;
	}
#else
	bool b;
	kStream >> b;
#endif//_DEBUG
}


void CvRandom::write(FDataStream& kStream) const
{
	// Current version number
	uint uiVersion = 1;
	kStream << uiVersion;

	kStream << m_ulRandomSeed;
	kStream << m_ulCallCount;
	kStream << m_ulResetCount;
#ifdef _DEBUG
	kStream << m_bExtendedCallStackDebugging;
	if(m_bExtendedCallStackDebugging)
	{
		resolveCallStacks();
		kStream << m_seedHistory;
		kStream << m_resolvedCallStacks;
	}
#else
	kStream << false;
#endif
}

void CvRandom::recordCallStack()
{
#ifdef _DEBUG
	if(m_bExtendedCallStackDebugging)
	{
		FDebugHelper& debugHelper = FDebugHelper::GetInstance();
		FCallStack callStack;
		debugHelper.GetCallStack(&callStack, 1, 8);
		m_kCallStacks.push_back(callStack);
		m_seedHistory.push_back(m_ulRandomSeed);
	}
#endif//_DEBUG
}

void CvRandom::resolveCallStacks() const
{
#ifdef _DEBUG
	std::vector<FCallStack>::const_iterator i;
	for(i = m_kCallStacks.begin() + m_resolvedCallStacks.size(); i != m_kCallStacks.end(); ++i)
	{
		const FCallStack callStack = *i;
		std::string stackTrace = callStack.toString(true);
		m_resolvedCallStacks.push_back(stackTrace);
	}
#endif//_DEBUG
}

const std::vector<std::string>& CvRandom::getResolvedCallStacks() const
{
#ifdef _DEBUG
	return m_resolvedCallStacks;
#else
	static std::vector<std::string> empty;
	return empty;
#endif//_debug
}

const std::vector<unsigned long>& CvRandom::getSeedHistory() const
{
#ifdef _DEBUG
	return m_seedHistory;
#else
	static std::vector<unsigned long> empty;
	return empty;
#endif//_DEBUG
}

bool CvRandom::callStackDebuggingEnabled() const
{
#ifdef _DEBUG
	return m_bExtendedCallStackDebugging;
#else
	return false;
#endif//_DEBUG
}

void CvRandom::setCallStackDebuggingEnabled(bool enabled)
{
#ifdef _DEBUG
	m_bExtendedCallStackDebugging = enabled;
#endif//_DEBUG
	enabled;
}

void CvRandom::clearCallstacks()
{
#ifdef _DEBUG
	m_kCallStacks.clear();
	m_seedHistory.clear();
	m_resolvedCallStacks.clear();
#endif//_DEBUG
}
FDataStream& operator<<(FDataStream& saveTo, const CvRandom& readFrom)
{
	readFrom.write(saveTo);
	return saveTo;
}

FDataStream& operator>>(FDataStream& loadFrom, CvRandom& writeTo)
{
	writeTo.read(loadFrom);
	return loadFrom;
}
