/*	-------------------------------------------------------------------------------------------------------
	CvSentry.cpp

	See CvSentry.h and docs/sentry-monitoring.md.

	DESIGN NOTES (read this before changing the crash path)
	---------------------------------------------------------------------------------------------------
	sentry-native (and its crashpad/breakpad backends) is not used here. The relevant reasons are recorded
	in docs/sentry-monitoring.md; the short version is that crashpad needs a modern toolchain this project
	does not have (v90/v120, 32-bit only) and an out-of-process handler process this project has no build
	step to produce. Instead this file talks to Sentry's plain HTTP ingest API directly, using only
	WinHTTP and DbgHelp -- both ship with Windows, so there is nothing new to build or vendor.

	The one place this really costs something bought for free by crashpad's design: crashpad's handler
	runs as a *separate* process, so it can safely network out even while the crashed process's own heap
	and locks are in an undefined state. A handler living inside the crashed process cannot safely assume
	that. So the exception filter below does the minimum possible amount of work -- write a minidump and
	a small JSON sidecar to local disk, nothing else -- and never touches the network. Network upload of a
	pending crash report happens on the *next* launch, from Init(), which is an ordinary, non-crashing
	code path where spawning a thread and calling WinHTTP is safe. The trade-off: a crash report reaches
	Sentry on the player's next session, not the instant it happens. That is the deliberate cost of
	skipping crashpad; see docs/sentry-monitoring.md if a truer instant-upload guarantee ever matters
	enough to justify vendoring crashpad and building it out-of-process.
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvSentry.h"

#ifdef SNOWVE_SENTRY_MONITORING

#include "CvDllVersion.h"

#include <winhttp.h>
#include <DbgHelp.h>
#include <process.h>
#include <string>
#include <vector>
#include <sstream>
#include <iomanip>
#include <fstream>

#pragma comment(lib, "Winhttp.lib")
#pragma comment(lib, "Dbghelp.lib")

// The VS2008-era Windows SDK (v6.0A) predates two WinHTTP constants used below. Both are stable,
// documented values that the *operating system* understands at runtime even when the headers we
// compile against do not declare them, so define them rather than #ifdef-ing the features out --
// otherwise a v90 build would silently lose TLS 1.2 and proxy auto-detection that a v120 build of
// the identical source gets, which is exactly the kind of divergence nobody would think to look for.
#ifndef WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY
#define WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY	4			// Windows 8.1+; HttpsPost falls back at runtime
#endif
#ifndef WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_2
#define WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_2	0x00000800
#endif

extern "C" IMAGE_DOS_HEADER __ImageBase;	// this DLL's own image; see InitDllBuild

namespace CvSentry
{

// ---------------------------------------------------------------------------------------------------
// DSN, split into the pieces the ingest API actually wants. Hardcoded rather than parsed at runtime --
// a DSN is meant to be embedded in client code (it is the same key a browser JS SDK would ship with
// verbatim), so this is not a secret leak; it only lets someone send Sentry *events*, not read them.
// If this project's Sentry key is ever rotated, update these three lines (Project Settings > Client
// Keys (DSN) in Sentry) -- nothing else in this file needs to change.
// ---------------------------------------------------------------------------------------------------
static const wchar_t* const kSentryHost      = L"o4512046046511104.ingest.us.sentry.io";
static const char*    const kSentryProjectId = "4512076943654912";
static const char*    const kSentryPublicKey = "603167f844f1fd83e86b56756a1c1fc3";

// Release = the SNOWVE_VERSION XML define, set by SetModVersion once the database loads. Crashes
// before that (main menu, loading) fall back to CIV5_XP2_DLL_VERSION. Because the release no longer
// changes with the binary, every event also carries dll_build: this DLL's link time, read from its
// own PE header, so rebuilds are told apart with no manual step. Symbolication is separate again --
// Sentry matches PDBs by debug ID -- so upload each build's .pdb regardless (docs/sentry-monitoring.md).
// Fixed buffers, written once and read lock-free, including by the crash handler.
static char g_szModVersion[64] = "";
static char g_szDllBuild[32] = "";

// Context for crash reports, kept in fixed buffers for the same reason: the crash handler reads them
// without a lock. g_szInstallId is random, made on the first run and kept in
// %LOCALAPPDATA%\snowve\install-id; it is sent as the Sentry user id on every event so one machine can be
// followed across releases (it is derived from nothing about the player or the machine). g_szExeName
// is the game executable: CivilizationV.exe (DirectX 9), CivilizationV_DX11.exe or
// CivilizationV_Tablet.exe. Game id, turn and local player are set from CvGame (SetGameId,
// SetGameContext) and only go on crash reports; message events already carry their own turn tag.
static char g_szInstallId[33] = "";
static char g_szExeName[64] = "";
static char g_szGameIdFixed[16] = "";
static volatile LONG g_iTurn = -1;
static volatile LONG g_iLocalPlayer = -1;

void SetModVersion(const char* pszVersion)
{
	char szClean[sizeof(g_szModVersion)];
	size_t n = 0;
	if(pszVersion != NULL)
	{
		const char* pEnd = pszVersion + strlen(pszVersion);
		while(pszVersion < pEnd && isspace((unsigned char)*pszVersion))
			++pszVersion;
		while(pEnd > pszVersion && isspace((unsigned char)pEnd[-1]))
			--pEnd;
		// Sentry rejects some characters in release names; keep a conservative set.
		for(; pszVersion < pEnd && n < sizeof(szClean) - 1; ++pszVersion)
		{
			const char c = *pszVersion;
			szClean[n++] = (isalnum((unsigned char)c) || c == '.' || c == '-' || c == '_' || c == '+') ? c : '_';
		}
	}
	szClean[n] = '\0';
	memcpy(g_szModVersion, szClean, sizeof(g_szModVersion));
}

static const char* VersionSource()
{
	return g_szModVersion[0] != '\0' ? "xml" : "dll";
}

static std::string ReleaseString()
{
	return std::string("snowve@") + (g_szModVersion[0] != '\0' ? g_szModVersion : CIV5_XP2_DLL_VERSION);
}

static void InitDllBuild()
{
	const IMAGE_NT_HEADERS* pNt = (const IMAGE_NT_HEADERS*)((const BYTE*)&__ImageBase + __ImageBase.e_lfanew);
	ULARGE_INTEGER uli;	// seconds since 1970 -> FILETIME (100ns ticks since 1601)
	uli.QuadPart = (ULONGLONG)pNt->FileHeader.TimeDateStamp * 10000000ULL + 116444736000000000ULL;
	FILETIME ft;
	ft.dwLowDateTime = uli.LowPart;
	ft.dwHighDateTime = uli.HighPart;
	SYSTEMTIME st;
	if(!FileTimeToSystemTime(&ft, &st))
		return;
	std::ostringstream oss;
	oss << std::setfill('0')
	    << std::setw(4) << st.wYear << "-" << std::setw(2) << st.wMonth << "-" << std::setw(2) << st.wDay
	    << "T" << std::setw(2) << st.wHour << ":" << std::setw(2) << st.wMinute << ":" << std::setw(2) << st.wSecond << "Z";
	strncpy_s(g_szDllBuild, sizeof(g_szDllBuild), oss.str().c_str(), _TRUNCATE);
}

// ---------------------------------------------------------------------------------------------------
// small helpers
// ---------------------------------------------------------------------------------------------------

static std::wstring Utf8ToWide(const std::string& s)
{
	if(s.empty())
		return std::wstring();
	int iLen = MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), NULL, 0);
	std::wstring wide(iLen, L'\0');
	MultiByteToWideChar(CP_UTF8, 0, s.c_str(), (int)s.size(), &wide[0], iLen);
	return wide;
}

std::string JsonEscape(const std::string& s)
{
	std::string out;
	out.reserve(s.size() + 8);
	for(size_t i = 0; i < s.size(); ++i)
	{
		unsigned char c = (unsigned char)s[i];
		switch(c)
		{
		case '"':  out += "\\\""; break;
		case '\\': out += "\\\\"; break;
		case '\n': out += "\\n"; break;
		case '\r': out += "\\r"; break;
		case '\t': out += "\\t"; break;
		default:
			if(c < 0x20)
			{
				std::ostringstream oss;
				oss << "\\u" << std::hex << std::setw(4) << std::setfill('0') << (int)c;
				out += oss.str();
			}
			else
			{
				out += (char)c;
			}
		}
	}
	return out;
}

// Not a real UUID -- Sentry only requires 32 hex characters that are unlikely to collide within this
// project's event volume, which this comfortably satisfies without pulling in ole32/rpcrt4.
static std::string GenerateEventId()
{
	static volatile LONG s_counter = 0;
	LONG iCounter = InterlockedIncrement(&s_counter);

	LARGE_INTEGER perfCounter;
	QueryPerformanceCounter(&perfCounter);

	std::ostringstream oss;
	oss << std::hex << std::setfill('0')
	    << std::setw(8) << GetTickCount()
	    << std::setw(8) << (unsigned int)perfCounter.LowPart
	    << std::setw(8) << GetCurrentProcessId()
	    << std::setw(4) << (GetCurrentThreadId() & 0xFFFF)
	    << std::setw(4) << (iCounter & 0xFFFF);
	std::string id = oss.str();
	if(id.size() < 32)
		id.append(32 - id.size(), '0');
	return id.substr(0, 32);
}

static std::string IsoTimestampNow()
{
	SYSTEMTIME st;
	GetSystemTime(&st);
	std::ostringstream oss;
	oss << std::setfill('0')
	    << std::setw(4) << st.wYear << "-" << std::setw(2) << st.wMonth << "-" << std::setw(2) << st.wDay
	    << "T" << std::setw(2) << st.wHour << ":" << std::setw(2) << st.wMinute << ":" << std::setw(2) << st.wSecond
	    << "." << std::setw(3) << st.wMilliseconds << "Z";
	return oss.str();
}

static std::wstring GetSnowveFolder()
{
	wchar_t szLocalAppData[MAX_PATH] = { 0 };
	DWORD dwLen = GetEnvironmentVariableW(L"LOCALAPPDATA", szLocalAppData, MAX_PATH);
	std::wstring base = (dwLen > 0 && dwLen < MAX_PATH) ? szLocalAppData : L".";
	return base + L"\\snowve\\";
}

static std::wstring GetCrashFolder()
{
	return GetSnowveFolder() + L"crash-reports\\";
}

static void EnsureDirectoryExists(const std::wstring& path)
{
	size_t pos = 0;
	// Skip a leading drive letter / UNC prefix so we don't try to "create" e.g. "C:".
	if(path.size() > 2 && path[1] == L':')
		pos = 3;
	while(pos != std::wstring::npos)
	{
		pos = path.find(L'\\', pos);
		std::wstring sub = (pos == std::wstring::npos) ? path : path.substr(0, pos);
		if(!sub.empty())
			CreateDirectoryW(sub.c_str(), NULL);	// ignores ERROR_ALREADY_EXISTS by design
		if(pos != std::wstring::npos)
			++pos;
	}
}

// File name (no folder) of a loaded module, UTF-8. False if hModule is not a module.
static bool ModuleFileBaseName(HMODULE hModule, char* pszOut, int iOutSize)
{
	wchar_t szPath[MAX_PATH] = { 0 };
	DWORD dwLen = GetModuleFileNameW(hModule, szPath, MAX_PATH);
	if(dwLen == 0 || dwLen >= MAX_PATH)
		return false;
	const wchar_t* pName = wcsrchr(szPath, L'\\');
	pName = (pName != NULL) ? pName + 1 : szPath;
	if(WideCharToMultiByte(CP_UTF8, 0, pName, -1, pszOut, iOutSize, NULL, NULL) == 0)
	{
		pszOut[0] = '\0';
		return false;
	}
	return true;
}

static void InitExeName()
{
	ModuleFileBaseName(NULL, g_szExeName, sizeof(g_szExeName));
}

static bool IsHex32(const char* p)
{
	for(int i = 0; i < 32; ++i)
	{
		if(!isxdigit((unsigned char)p[i]))
			return false;
	}
	return true;
}

// Reads the install id, or makes one on the first run. If the file cannot be written the id still
// holds for this session; the next launch makes another.
static void InitInstallId()
{
	const std::wstring folder = GetSnowveFolder();
	const std::wstring path = folder + L"install-id";

	char szId[33] = { 0 };
	HANDLE hFile = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
	if(hFile != INVALID_HANDLE_VALUE)
	{
		DWORD dwRead = 0;
		BOOL bRead = ReadFile(hFile, szId, 32, &dwRead, NULL);
		CloseHandle(hFile);
		if(bRead && dwRead == 32 && IsHex32(szId))
		{
			memcpy(g_szInstallId, szId, sizeof(g_szInstallId));
			return;
		}
	}

	const std::string id = GenerateEventId();
	EnsureDirectoryExists(folder);
	hFile = CreateFileW(path.c_str(), GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
	if(hFile != INVALID_HANDLE_VALUE)
	{
		DWORD dwWritten = 0;
		WriteFile(hFile, id.data(), (DWORD)id.size(), &dwWritten, NULL);
		CloseHandle(hFile);
	}
	strncpy_s(g_szInstallId, sizeof(g_szInstallId), id.c_str(), _TRUNCATE);
}

// The Sentry "user" object. ip_address {{auto}} keeps Sentry filling in the location from the
// sender's address, as it did before events had a user object.
static std::string UserJson()
{
	std::ostringstream oss;
	oss << "{\"ip_address\":\"{{auto}}\"";
	if(g_szInstallId[0] != '\0')
		oss << ",\"id\":\"" << g_szInstallId << "\"";
	oss << "}";
	return oss.str();
}

// "CivilizationV_DX11.exe+0x952d36" for a code address, from the module whose image contains it.
// Sentry shows <unknown> for frames in modules it has no symbols for (the game executable), so this
// is the only place a crash in one of those says where it was. VirtualQuery and GetModuleFileNameW
// read loader state only, the same as MiniDumpWriteDump just before. Leaves both strings empty if
// the address is in no module.
static void DescribeAddress(void* pAddress, std::string& strModule, std::string& strLocation)
{
	MEMORY_BASIC_INFORMATION mbi;
	if(pAddress == NULL || VirtualQuery(pAddress, &mbi, sizeof(mbi)) == 0 || mbi.AllocationBase == NULL)
		return;
	char szName[MAX_PATH] = { 0 };
	if(!ModuleFileBaseName((HMODULE)mbi.AllocationBase, szName, sizeof(szName)))
		return;
	strModule = szName;
	std::ostringstream oss;
	oss << szName << "+0x" << std::hex << (unsigned long)((ULONG_PTR)pAddress - (ULONG_PTR)mbi.AllocationBase);
	strLocation = oss.str();
}

// ---------------------------------------------------------------------------------------------------
// breadcrumb ring buffer -- local memory only, never touches the network by itself.
// ---------------------------------------------------------------------------------------------------

static CRITICAL_SECTION g_csBreadcrumbs;
static bool g_bBreadcrumbsCsReady = false;
static std::vector<std::string> g_breadcrumbs;	// each entry is a ready-to-embed JSON object
static const size_t kMaxBreadcrumbs = 40;

void AddBreadcrumb(const char* pszCategory, const char* pszMessage)
{
	if(!g_bBreadcrumbsCsReady)
		return;

	std::ostringstream oss;
	oss << "{\"timestamp\":\"" << IsoTimestampNow() << "\","
	    << "\"category\":\"" << JsonEscape(pszCategory ? pszCategory : "") << "\","
	    << "\"message\":\"" << JsonEscape(pszMessage ? pszMessage : "") << "\","
	    << "\"level\":\"info\"}";

	EnterCriticalSection(&g_csBreadcrumbs);
	g_breadcrumbs.push_back(oss.str());
	if(g_breadcrumbs.size() > kMaxBreadcrumbs)
		g_breadcrumbs.erase(g_breadcrumbs.begin(), g_breadcrumbs.begin() + (g_breadcrumbs.size() - kMaxBreadcrumbs));
	LeaveCriticalSection(&g_csBreadcrumbs);
}

// ---------------------------------------------------------------------------------------------------
// counters -- local tallies for high-frequency events, shipped once rather than one event per tick.
// Shares the breadcrumb lock; a second one would only add a second way to deadlock.
// ---------------------------------------------------------------------------------------------------

struct SentryCounter
{
	std::string name;
	unsigned int count;
};
static std::vector<SentryCounter> g_counters;	// a handful of entries; linear scan is fine

void IncrementCounter(const char* pszName)
{
	if(!g_bBreadcrumbsCsReady || pszName == NULL)
		return;

	EnterCriticalSection(&g_csBreadcrumbs);
	bool bFound = false;
	for(size_t i = 0; i < g_counters.size(); ++i)
	{
		if(g_counters[i].name == pszName)
		{
			++g_counters[i].count;
			bFound = true;
			break;
		}
	}
	if(!bFound)
	{
		SentryCounter kNew;
		kNew.name = pszName;
		kNew.count = 1;
		g_counters.push_back(kNew);
	}
	LeaveCriticalSection(&g_csBreadcrumbs);
}

std::string CountersJson()
{
	if(!g_bBreadcrumbsCsReady)
		return "{}";

	std::ostringstream oss;
	oss << "{";
	EnterCriticalSection(&g_csBreadcrumbs);
	for(size_t i = 0; i < g_counters.size(); ++i)
	{
		if(i != 0)
			oss << ",";
		oss << "\"" << JsonEscape(g_counters[i].name) << "\":" << g_counters[i].count;
	}
	LeaveCriticalSection(&g_csBreadcrumbs);
	oss << "}";
	return oss.str();
}

// Identity tags attached to every event. g_sessionId is per DLL load; g_gameId is the synced game
// seed, so it matches across clients and across a reload of the same game.
static std::string g_sessionId;
static std::string g_gameId;

// Start of the last CvGame::update, for the stall timing below. Declared here so SetGameId can clear it.
static LONGLONG g_llLastUpdateBegin = 0;

void SetGameId(unsigned int uiSeed)
{
	// A game is starting (CvGame::DoGameStarted): the time spent in menus or setting up since the last
	// update of a previous game in this process is not a stall.
	g_llLastUpdateBegin = 0;

	std::ostringstream oss;
	oss << std::hex << uiSeed;
	strncpy_s(g_szGameIdFixed, sizeof(g_szGameIdFixed), oss.str().c_str(), _TRUNCATE);
	if(!g_bBreadcrumbsCsReady)
		return;
	EnterCriticalSection(&g_csBreadcrumbs);
	g_gameId = oss.str();
	LeaveCriticalSection(&g_csBreadcrumbs);
}

// ---------------------------------------------------------------------------------------------------
// memory -- how full this 32-bit process's address space is. Sampled on every turn change and every game
// load (an MP resync is a full reload of the game), and stamped on crash reports and events. A 32-bit
// process runs out when no free block is big enough for an allocation, so the largest free block says
// more than the total: a fragmented space fails a big texture or buffer with plenty "free" in total.
// ---------------------------------------------------------------------------------------------------

struct MemorySample
{
	LONG iTurn;
	LONG iUsedMB;			// address space in use (reserved + committed), from GlobalMemoryStatusEx
	LONG iLargestFreeMB;	// largest free block of address space
	LONG iPrivateMB;		// committed private memory: heaps, the DLL's and the driver's allocations
	LONG iLoads;			// games loaded so far in this process (first load + every resync/reload)
	LONG iMaxGapMs;			// over the turn that just ended: longest time between two CvGame::update starts
	LONG iMaxUpdateMs;		// over the turn that just ended: longest single CvGame::update
	LONG iStalls;			// over the turn that just ended: gaps or updates of kStallMs or more
};
static const LONG kMemorySamples = 32;
static MemorySample g_aMemorySamples[kMemorySamples];
static volatile LONG g_iMemorySampleCount = 0;
static volatile LONG g_iGameLoads = 0;
static volatile LONG g_iPeakUsedMB = 0;

// ---------------------------------------------------------------------------------------------------
// game core update timing -- the FireTuner probe (docs/probes/update-timing.lua) built in, since the
// tuner can't attach to MP games. CvGame::update runs on the game core thread. The gap between two
// starts grows when the core is held up, e.g. waiting for the game core lock while the UI holds it; a
// long update is the core holding it. Per-turn maxima go into the memory history, and every stall
// leaves a breadcrumb, so a crash report shows what the last seconds looked like.
// ---------------------------------------------------------------------------------------------------
static const LONG kStallMs = 1000;
static LARGE_INTEGER g_liQpcFrequency;
static LONGLONG g_llUpdateBegin = 0;
static volatile LONG g_iTurnMaxGapMs = 0;
static volatile LONG g_iTurnMaxUpdateMs = 0;
static volatile LONG g_iTurnStalls = 0;
static volatile LONG g_iLastUpdateTick = 0;	// GetTickCount() at the last update start, read by the crash filter

static LONG QpcDeltaMs(LONGLONG llFrom, LONGLONG llTo)
{
	if(g_liQpcFrequency.QuadPart == 0)
		return 0;
	return (LONG)((llTo - llFrom) * 1000 / g_liQpcFrequency.QuadPart);
}

void NoteCoreUpdateBegin()
{
	LARGE_INTEGER liNow;
	if(g_liQpcFrequency.QuadPart == 0)
		QueryPerformanceFrequency(&g_liQpcFrequency);
	QueryPerformanceCounter(&liNow);
	InterlockedExchange(&g_iLastUpdateTick, (LONG)GetTickCount());
	if(g_llLastUpdateBegin != 0)
	{
		const LONG iGapMs = QpcDeltaMs(g_llLastUpdateBegin, liNow.QuadPart);
		if(iGapMs > g_iTurnMaxGapMs)
			g_iTurnMaxGapMs = iGapMs;
		if(iGapMs >= kStallMs)
		{
			++g_iTurnStalls;
			IncrementCounter("core.update_gap_stall");
			std::ostringstream oss;
			oss << "no game core update for " << iGapMs << " ms";
			AddBreadcrumb("timing", oss.str().c_str());
		}
	}
	g_llLastUpdateBegin = liNow.QuadPart;
	g_llUpdateBegin = liNow.QuadPart;
}

void NoteCoreUpdateEnd()
{
	if(g_llUpdateBegin == 0)
		return;
	LARGE_INTEGER liNow;
	QueryPerformanceCounter(&liNow);
	const LONG iUpdateMs = QpcDeltaMs(g_llUpdateBegin, liNow.QuadPart);
	if(iUpdateMs > g_iTurnMaxUpdateMs)
		g_iTurnMaxUpdateMs = iUpdateMs;
	if(iUpdateMs >= kStallMs)
	{
		++g_iTurnStalls;
		IncrementCounter("core.update_long");
		std::ostringstream oss;
		oss << "game core update took " << iUpdateMs << " ms";
		AddBreadcrumb("timing", oss.str().c_str());
	}
}

// VirtualQuery walk plus GlobalMemoryStatusEx: no allocation, so it is safe from the exception filter.
static void SampleMemory(MemorySample& kOut)
{
	kOut.iTurn = g_iTurn;
	kOut.iLoads = g_iGameLoads;
	kOut.iMaxGapMs = g_iTurnMaxGapMs;
	kOut.iMaxUpdateMs = g_iTurnMaxUpdateMs;
	kOut.iStalls = g_iTurnStalls;

	MEMORYSTATUSEX kStatus;
	kStatus.dwLength = sizeof(kStatus);
	kOut.iUsedMB = GlobalMemoryStatusEx(&kStatus) ? (LONG)((kStatus.ullTotalVirtual - kStatus.ullAvailVirtual) >> 20) : -1;

	SYSTEM_INFO kInfo;
	GetSystemInfo(&kInfo);
	ULONG_PTR uiAddress = (ULONG_PTR)kInfo.lpMinimumApplicationAddress;
	const ULONG_PTR uiEnd = (ULONG_PTR)kInfo.lpMaximumApplicationAddress;
	SIZE_T uiLargestFree = 0;
	SIZE_T uiPrivate = 0;
	MEMORY_BASIC_INFORMATION mbi;
	while(uiAddress < uiEnd && VirtualQuery((LPCVOID)uiAddress, &mbi, sizeof(mbi)) == sizeof(mbi))
	{
		if(mbi.State == MEM_FREE)
		{
			if(mbi.RegionSize > uiLargestFree)
				uiLargestFree = mbi.RegionSize;
		}
		else if(mbi.State == MEM_COMMIT && mbi.Type == MEM_PRIVATE)
		{
			uiPrivate += mbi.RegionSize;
		}
		const ULONG_PTR uiNext = (ULONG_PTR)mbi.BaseAddress + mbi.RegionSize;
		if(uiNext <= uiAddress)
			break;	// wrapped past the top of the address space
		uiAddress = uiNext;
	}
	kOut.iLargestFreeMB = (LONG)(uiLargestFree >> 20);
	kOut.iPrivateMB = (LONG)(uiPrivate >> 20);
}

static void RecordMemorySample(const char* pszWhy)
{
	MemorySample kSample;
	SampleMemory(kSample);
	const LONG iIndex = InterlockedIncrement(&g_iMemorySampleCount) - 1;
	g_aMemorySamples[iIndex % kMemorySamples] = kSample;
	if(kSample.iUsedMB > g_iPeakUsedMB)
		InterlockedExchange(&g_iPeakUsedMB, kSample.iUsedMB);
	g_iTurnMaxGapMs = 0;
	g_iTurnMaxUpdateMs = 0;
	g_iTurnStalls = 0;

	if(pszWhy != NULL)
	{
		std::ostringstream oss;
		oss << pszWhy << ": used " << kSample.iUsedMB << " MB, largest free " << kSample.iLargestFreeMB
		    << " MB, private " << kSample.iPrivateMB << " MB, loads " << kSample.iLoads;
		AddBreadcrumb("memory", oss.str().c_str());
	}
}

// Oldest first, e.g. [{"turn":180,"used_mb":3100,"largest_free_mb":40,"private_mb":1900,"loads":3},...]
static std::string MemoryHistoryJson()
{
	const LONG iCount = g_iMemorySampleCount;
	const LONG iFirst = iCount > kMemorySamples ? iCount - kMemorySamples : 0;
	std::ostringstream oss;
	oss << "[";
	for(LONG i = iFirst; i < iCount; ++i)
	{
		const MemorySample& k = g_aMemorySamples[i % kMemorySamples];
		if(i != iFirst)
			oss << ",";
		oss << "{\"turn\":" << k.iTurn << ",\"used_mb\":" << k.iUsedMB << ",\"largest_free_mb\":" << k.iLargestFreeMB
		    << ",\"private_mb\":" << k.iPrivateMB << ",\"loads\":" << k.iLoads
		    << ",\"max_update_gap_ms\":" << k.iMaxGapMs << ",\"max_update_ms\":" << k.iMaxUpdateMs
		    << ",\"stalls\":" << k.iStalls << "}";
	}
	oss << "]";
	return oss.str();
}

// Tag fragment (leading comma) with the memory picture right now, for events and crash reports.
static std::string MemoryTagsJson()
{
	MemorySample kNow;
	SampleMemory(kNow);
	std::ostringstream oss;
	oss << ",\"vm_used_mb\":\"" << kNow.iUsedMB << "\""
	    << ",\"vm_largest_free_mb\":\"" << kNow.iLargestFreeMB << "\""
	    << ",\"vm_private_mb\":\"" << kNow.iPrivateMB << "\""
	    << ",\"vm_peak_used_mb\":\"" << (kNow.iUsedMB > g_iPeakUsedMB ? kNow.iUsedMB : g_iPeakUsedMB) << "\""
	    << ",\"game_loads\":\"" << kNow.iLoads << "\"";
	const LONG iLastTick = g_iLastUpdateTick;
	if(iLastTick != 0)
		oss << ",\"ms_since_core_update\":\"" << (unsigned long)(GetTickCount() - (DWORD)iLastTick) << "\"";
	return oss.str();
}

void SetGameContext(int iTurn, int iLocalPlayer)
{
	const LONG iOldTurn = InterlockedExchange(&g_iTurn, iTurn);
	InterlockedExchange(&g_iLocalPlayer, iLocalPlayer);
	if(iOldTurn != iTurn)
		RecordMemorySample(NULL);	// once per turn; no breadcrumb, which would push real ones out of the ring
}

void NoteGameLoaded()
{
	InterlockedIncrement(&g_iGameLoads);
	IncrementCounter("game.loads");
	g_llLastUpdateBegin = 0;	// the load itself is not a stall
	RecordMemorySample("game loaded");
}

static std::string IdentityTagsJson()
{
	std::ostringstream oss;
	oss << "\"session\":\"" << JsonEscape(g_sessionId) << "\"";
	oss << ",\"version_source\":\"" << VersionSource() << "\"";
	if(g_szDllBuild[0] != '\0')
		oss << ",\"dll_build\":\"" << g_szDllBuild << "\"";
	if(g_szExeName[0] != '\0')
		oss << ",\"exe\":\"" << JsonEscape(g_szExeName) << "\"";
	if(g_bBreadcrumbsCsReady)
	{
		EnterCriticalSection(&g_csBreadcrumbs);
		const std::string gameId = g_gameId;
		LeaveCriticalSection(&g_csBreadcrumbs);
		if(!gameId.empty())
			oss << ",\"game_id\":\"" << JsonEscape(gameId) << "\"";
	}
	oss << MemoryTagsJson();
	return oss.str();
}

void ResetCounters()
{
	if(!g_bBreadcrumbsCsReady)
		return;
	EnterCriticalSection(&g_csBreadcrumbs);
	g_counters.clear();
	LeaveCriticalSection(&g_csBreadcrumbs);
}

// Snapshot the ring buffer as a Sentry "breadcrumbs" object. bTryOnly = true is used from the crash
// filter, where blocking on this lock could deadlock if the crashing thread died while holding it.
static std::string SnapshotBreadcrumbsJson(bool bTryOnly)
{
	if(!g_bBreadcrumbsCsReady)
		return "{\"values\":[]}";

	bool bLocked;
	if(bTryOnly)
		bLocked = TryEnterCriticalSection(&g_csBreadcrumbs) != 0;
	else
	{
		EnterCriticalSection(&g_csBreadcrumbs);
		bLocked = true;
	}

	if(!bLocked)
		return "{\"values\":[]}";

	std::ostringstream oss;
	oss << "{\"values\":[";
	for(size_t i = 0; i < g_breadcrumbs.size(); ++i)
	{
		if(i != 0)
			oss << ",";
		oss << g_breadcrumbs[i];
	}
	oss << "]}";
	LeaveCriticalSection(&g_csBreadcrumbs);
	return oss.str();
}

// ---------------------------------------------------------------------------------------------------
// WinHTTP transport
// ---------------------------------------------------------------------------------------------------

// Posts `body` to https://kSentryHost/<pszPath>. Blocking, with short timeouts. Never throws. Meant to
// be called from a background thread, never from the exception filter.
static bool HttpsPost(const wchar_t* pszPath, const std::string& contentType, const std::string& body)
{
	bool bOk = false;
	// WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY needs Windows 8.1 or later -- older systems reject it from
	// WinHttpOpen with ERROR_INVALID_PARAMETER rather than degrading -- so fall back to the machine-wide
	// WinHTTP proxy configuration, which every version understands.
	HINTERNET hSession = WinHttpOpen(L"snowve-dll/1.0",
	                                  WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
	                                  WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
	if(!hSession)
		hSession = WinHttpOpen(L"snowve-dll/1.0",
		                       WINHTTP_ACCESS_TYPE_DEFAULT_PROXY,
		                       WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
	if(!hSession)
		return false;

	WinHttpSetTimeouts(hSession, 5000, 5000, 5000, 5000);

	// Sentry's ingest requires TLS 1.2. Best-effort: on a system whose schannel predates it this call
	// fails and we continue with the system default, in which case the POST fails -- which every caller
	// here already tolerates (a crash report stays on disk and is retried on the next launch).
	DWORD dwProtocols = WINHTTP_FLAG_SECURE_PROTOCOL_TLS1_2;
	WinHttpSetOption(hSession, WINHTTP_OPTION_SECURE_PROTOCOLS, &dwProtocols, sizeof(dwProtocols));

	HINTERNET hConnect = WinHttpConnect(hSession, kSentryHost, INTERNET_DEFAULT_HTTPS_PORT, 0);
	if(hConnect)
	{
		HINTERNET hRequest = WinHttpOpenRequest(hConnect, L"POST", pszPath, NULL,
		                                         WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
		                                         WINHTTP_FLAG_SECURE);
		if(hRequest)
		{
			std::ostringstream authHeader;
			authHeader << "Sentry sentry_version=7, sentry_client=snowve-dll/1.0, sentry_key=" << kSentryPublicKey;

			std::wstring headers = L"Content-Type: " + Utf8ToWide(contentType) + L"\r\n"
			                        L"X-Sentry-Auth: " + Utf8ToWide(authHeader.str()) + L"\r\n";

			BOOL bSent = WinHttpSendRequest(hRequest, headers.c_str(), (DWORD)-1,
			                                 (LPVOID)(body.empty() ? "" : body.data()), (DWORD)body.size(),
			                                 (DWORD)body.size(), 0);
			if(bSent && WinHttpReceiveResponse(hRequest, NULL))
			{
				DWORD dwStatus = 0, dwStatusSize = sizeof(dwStatus);
				WinHttpQueryHeaders(hRequest, WINHTTP_QUERY_FLAG_NUMBER | WINHTTP_QUERY_STATUS_CODE,
				                    WINHTTP_HEADER_NAME_BY_INDEX, &dwStatus, &dwStatusSize, WINHTTP_NO_HEADER_INDEX);
				bOk = (dwStatus >= 200 && dwStatus < 300);
			}
			WinHttpCloseHandle(hRequest);
		}
		WinHttpCloseHandle(hConnect);
	}
	WinHttpCloseHandle(hSession);
	return bOk;
}

// ---------------------------------------------------------------------------------------------------
// CaptureMessage -- fire-and-forget background send
// ---------------------------------------------------------------------------------------------------

struct MessagePayload
{
	std::string path;			// ingest path, e.g. "/api/<project>/store/"
	std::string contentType;
	std::string body;
	std::string what;			// short label, used only in the failure breadcrumb
};

static unsigned __stdcall SendMessageThreadProc(void* pParam)
{
	MessagePayload* pPayload = (MessagePayload*)pParam;
	if(!HttpsPost(Utf8ToWide(pPayload->path).c_str(), pPayload->contentType, pPayload->body))
	{
		// Rides along on the next event that succeeds. Without it a refused send left no trace at all --
		// and a 413 for an oversized payload looks exactly like being offline from here.
		std::ostringstream oss;
		oss << pPayload->what << " send failed, " << (unsigned int)pPayload->body.size() << " bytes";
		AddBreadcrumb("sentry.transport", oss.str().c_str());
	}
	delete pPayload;
	return 0;
}

// Hands the body to a short-lived detached thread. Swaps `body` away rather than copying: an envelope
// can run to a few hundred KB in a 32-bit process with a well-fragmented heap.
static void PostInBackground(const std::string& path, const std::string& contentType,
                             std::string& body, const char* pszWhat)
{
	MessagePayload* pPayload = new MessagePayload();
	pPayload->path = path;
	pPayload->contentType = contentType;
	pPayload->body.swap(body);
	pPayload->what = pszWhat ? pszWhat : "event";

	HANDLE hThread = (HANDLE)_beginthreadex(NULL, 0, SendMessageThreadProc, pPayload, 0, NULL);
	if(hThread)
		CloseHandle(hThread);	// don't wait for it; let it run detached
	else
		delete pPayload;	// couldn't spawn the thread -- drop the event rather than block the caller
}

// The event JSON shared by CaptureMessage and CaptureMessageWithAttachment. The caller supplies the
// event id so an envelope can repeat it in its header and bind the attachment to this same event.
static std::string BuildEventJson(const std::string& eventId, const char* pszLevel, const char* pszMessage,
                                  const char* const* pTags, const char* pszExtraJson)
{
	std::ostringstream oss;
	oss << "{"
	    << "\"event_id\":\"" << eventId << "\","
	    << "\"timestamp\":\"" << IsoTimestampNow() << "\","
	    << "\"platform\":\"native\","
	    << "\"level\":\"" << JsonEscape(pszLevel ? pszLevel : "info") << "\","
	    << "\"release\":\"" << JsonEscape(ReleaseString()) << "\","
	    << "\"message\":{\"formatted\":\"" << JsonEscape(pszMessage ? pszMessage : "") << "\"},"
	    << "\"user\":" << UserJson() << ","
	    << "\"breadcrumbs\":" << SnapshotBreadcrumbsJson(false);

	// Tags are always emitted: session/game_id go on every event, caller tags follow.
	oss << ",\"tags\":{" << IdentityTagsJson();
	if(pTags != NULL)
	{
		for(const char* const* p = pTags; p[0] != NULL && p[1] != NULL; p += 2)
			oss << ",\"" << JsonEscape(p[0]) << "\":\"" << JsonEscape(p[1]) << "\"";
	}
	oss << "}";

	if(pszExtraJson != NULL)
	{
		// Caller-built JSON, embedded verbatim. Not validated here; an invalid blob breaks only this
		// one event. Keep it small -- Sentry trims "extra" during normalization (see
		// CaptureMessageWithAttachment for anything that has to arrive whole).
		oss << ",\"extra\":" << pszExtraJson;
	}

	oss << "}";
	return oss.str();
}

void CaptureMessage(const char* pszLevel, const char* pszMessage, const char* const* pTags, const char* pszExtraJson)
{
	std::string body = BuildEventJson(GenerateEventId(), pszLevel, pszMessage, pTags, pszExtraJson);
	PostInBackground("/api/" + std::string(kSentryProjectId) + "/store/", "application/json", body, "event");
}

void CaptureMessageWithAttachment(const char* pszLevel, const char* pszMessage, const char* const* pTags,
                                   const char* pszExtraJson, const char* pszAttachmentFilename,
                                   const char* pszAttachmentContentType, const std::string& attachmentBody)
{
	const std::string eventId = GenerateEventId();
	const std::string eventJson = BuildEventJson(eventId, pszLevel, pszMessage, pTags, pszExtraJson);

	// Header naming the event, then one item header + payload per item. `length` is explicit on both
	// rather than relying on newline termination -- attachment bytes may contain newlines.
	std::ostringstream envelope;
	envelope << "{\"event_id\":\"" << eventId << "\"}\n";
	envelope << "{\"type\":\"event\",\"length\":" << (unsigned int)eventJson.size() << "}\n";
	envelope << eventJson << "\n";
	envelope << "{\"type\":\"attachment\",\"length\":" << (unsigned int)attachmentBody.size()
	         << ",\"attachment_type\":\"event.attachment\""
	         << ",\"content_type\":\""
	         << JsonEscape(pszAttachmentContentType ? pszAttachmentContentType : "application/octet-stream")
	         << "\",\"filename\":\""
	         << JsonEscape(pszAttachmentFilename ? pszAttachmentFilename : "attachment.bin")
	         << "\"}\n";
	envelope << attachmentBody << "\n";

	std::string body = envelope.str();
	PostInBackground("/api/" + std::string(kSentryProjectId) + "/envelope/",
	                 "application/x-sentry-envelope", body, "envelope");
}

// ---------------------------------------------------------------------------------------------------
// CaptureLog -- Sentry Logs, for telemetry that must not use the error quota
// ---------------------------------------------------------------------------------------------------

// Seconds since the Unix epoch, with milliseconds: the timestamp a log entry takes.
static std::string UnixTimestampNow()
{
	FILETIME ft;
	GetSystemTimeAsFileTime(&ft);
	ULARGE_INTEGER uli;
	uli.LowPart = ft.dwLowDateTime;
	uli.HighPart = ft.dwHighDateTime;
	const unsigned __int64 ui100ns = uli.QuadPart - 116444736000000000ui64;	// FILETIME counts from 1601
	std::ostringstream oss;
	oss << (ui100ns / 10000000) << "." << std::setfill('0') << std::setw(3)
	    << (unsigned int)((ui100ns / 10000) % 1000);
	return oss.str();
}

// One string attribute, `"key":{"value":"...","type":"string"}`, comma-separated from the ones before.
static void AppendLogAttribute(std::ostringstream& oss, bool& bFirst, const char* pszKey, const std::string& value)
{
	if(!bFirst)
		oss << ",";
	bFirst = false;
	oss << "\"" << JsonEscape(pszKey) << "\":{\"value\":\"" << JsonEscape(value) << "\",\"type\":\"string\"}";
}

void CaptureLog(const char* pszLevel, const char* pszBody, const char* const* pAttributes, const char* pszExtraJson)
{
	std::string level = pszLevel ? pszLevel : "info";
	if(level == "warning")
		level = "warn";	// Logs' name for it
	AddBreadcrumb("log", pszBody ? pszBody : "");

	// The same identity CaptureMessage puts in tags. trace_id is the session id (32 hex characters, one
	// per DLL load), so one session's entries share a trace.
	std::ostringstream entry;
	entry << "{\"timestamp\":" << UnixTimestampNow()
	      << ",\"trace_id\":\"" << JsonEscape(g_sessionId.empty() ? GenerateEventId() : g_sessionId) << "\""
	      << ",\"level\":\"" << JsonEscape(level) << "\""
	      << ",\"body\":\"" << JsonEscape(pszBody ? pszBody : "") << "\""
	      << ",\"attributes\":{";
	bool bFirst = true;
	AppendLogAttribute(entry, bFirst, "sentry.release", ReleaseString());
	AppendLogAttribute(entry, bFirst, "session", g_sessionId);
	AppendLogAttribute(entry, bFirst, "version_source", VersionSource());
	if(g_szDllBuild[0] != '\0')
		AppendLogAttribute(entry, bFirst, "dll_build", g_szDllBuild);
	if(g_szExeName[0] != '\0')
		AppendLogAttribute(entry, bFirst, "exe", g_szExeName);
	if(g_szInstallId[0] != '\0')
		AppendLogAttribute(entry, bFirst, "user.id", g_szInstallId);
	if(g_bBreadcrumbsCsReady)
	{
		EnterCriticalSection(&g_csBreadcrumbs);
		const std::string gameId = g_gameId;
		LeaveCriticalSection(&g_csBreadcrumbs);
		if(!gameId.empty())
			AppendLogAttribute(entry, bFirst, "game_id", gameId);
	}
	if(pAttributes != NULL)
	{
		for(const char* const* p = pAttributes; p[0] != NULL && p[1] != NULL; p += 2)
			AppendLogAttribute(entry, bFirst, p[0], p[1]);
	}
	if(pszExtraJson != NULL)
		AppendLogAttribute(entry, bFirst, "extra", pszExtraJson);
	entry << "}}";

	// One `log` item holding one entry. ingest_settings has Sentry fill in the sender's location, as
	// ip_address {{auto}} does for events.
	std::ostringstream payload;
	payload << "{\"version\":2,\"ingest_settings\":{\"infer_ip\":\"auto\",\"infer_user_agent\":\"auto\"},"
	        << "\"items\":[" << entry.str() << "]}";
	const std::string strPayload = payload.str();

	std::ostringstream envelope;
	envelope << "{}\n";
	envelope << "{\"type\":\"log\",\"item_count\":1,\"content_type\":\"application/vnd.sentry.items.log+json\","
	         << "\"length\":" << (unsigned int)strPayload.size() << "}\n";
	envelope << strPayload << "\n";

	std::string body = envelope.str();
	PostInBackground("/api/" + std::string(kSentryProjectId) + "/envelope/",
	                 "application/x-sentry-envelope", body, "log");
}

// ---------------------------------------------------------------------------------------------------
// crash capture: exception filter writes to disk only, never touches the network.
// ---------------------------------------------------------------------------------------------------

static LPTOP_LEVEL_EXCEPTION_FILTER g_pPreviousFilter = NULL;

// Does all the real (C++, destructor-owning) work. Kept separate from SentryExceptionFilter on purpose:
// mixing __try/__except with local objects that have destructors in the same function is a well-known
// MSVC foot-gun (warning C4509 -- SEH cannot guarantee those destructors run), so the SEH wrapper below
// stays free of anything but a function call.
static void WriteCrashReportToDisk(EXCEPTION_POINTERS* pExceptionInfo)
{
	std::wstring folder = GetCrashFolder();
	EnsureDirectoryExists(folder);

	std::string eventId = GenerateEventId();
	std::wstring wideEventId = Utf8ToWide(eventId);
	std::wstring dmpPath = folder + wideEventId + L".dmp";
	std::wstring jsonPath = folder + wideEventId + L".json";

	HANDLE hFile = CreateFileW(dmpPath.c_str(), GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
	if(hFile != INVALID_HANDLE_VALUE)
	{
		MINIDUMP_EXCEPTION_INFORMATION mdei;
		mdei.ThreadId = GetCurrentThreadId();
		mdei.ExceptionPointers = pExceptionInfo;
		mdei.ClientPointers = FALSE;

		MiniDumpWriteDump(GetCurrentProcess(), GetCurrentProcessId(), hFile,
		                   MiniDumpNormal, &mdei, NULL, NULL);
		CloseHandle(hFile);
	}

	DWORD dwCode = pExceptionInfo && pExceptionInfo->ExceptionRecord
	                   ? pExceptionInfo->ExceptionRecord->ExceptionCode : 0;
	void* pAddress = pExceptionInfo && pExceptionInfo->ExceptionRecord
	                     ? pExceptionInfo->ExceptionRecord->ExceptionAddress : NULL;

	std::ostringstream ossCode;
	ossCode << "0x" << std::hex << (unsigned long)dwCode;
	std::ostringstream ossAddress;
	ossAddress << "0x" << std::hex << (unsigned long)(ULONG_PTR)pAddress;

	// Module + offset is stable across machines and launches where the absolute address is not (a
	// relocated module moves it), so it goes in the message and in its own tags for searching.
	std::string strModule, strLocation;
	DescribeAddress(pAddress, strModule, strLocation);
	const std::string strWhere = strLocation.empty() ? ossAddress.str() : strLocation + " (" + ossAddress.str() + ")";

	const LONG iTurn = g_iTurn;
	const LONG iLocalPlayer = g_iLocalPlayer;

	std::ostringstream json;
	json << "{"
	     << "\"event_id\":\"" << eventId << "\","
	     << "\"timestamp\":\"" << IsoTimestampNow() << "\","
	     << "\"platform\":\"native\","
	     << "\"level\":\"fatal\","
	     << "\"release\":\"" << JsonEscape(ReleaseString()) << "\","
	     << "\"message\":{\"formatted\":\"Native crash " << ossCode.str() << " at " << JsonEscape(strWhere) << "\"},"
	     << "\"user\":" << UserJson() << ","
	     << "\"tags\":{\"exception_code\":\"" << ossCode.str() << "\","
	     << "\"version_source\":\"" << VersionSource() << "\","
	     << "\"dll_build\":\"" << g_szDllBuild << "\","
	     << "\"session\":\"" << JsonEscape(g_sessionId) << "\"";
	if(g_szExeName[0] != '\0')
		json << ",\"exe\":\"" << JsonEscape(g_szExeName) << "\"";
	if(g_szGameIdFixed[0] != '\0')
		json << ",\"game_id\":\"" << JsonEscape(g_szGameIdFixed) << "\"";
	if(iTurn >= 0)
		json << ",\"turn\":\"" << std::dec << iTurn << "\"";
	if(iLocalPlayer >= 0)
		json << ",\"local_player\":\"" << std::dec << iLocalPlayer << "\"";
	if(!strModule.empty())
		json << ",\"crash_module\":\"" << JsonEscape(strModule) << "\""
		     << ",\"crash_location\":\"" << JsonEscape(strLocation) << "\"";
	json << MemoryTagsJson();
	json << "},"
	     << "\"extra\":{\"memory_history\":" << MemoryHistoryJson() << "},"
	     << "\"breadcrumbs\":" << SnapshotBreadcrumbsJson(/*bTryOnly=*/true)
	     << "}";

	HANDLE hJson = CreateFileW(jsonPath.c_str(), GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
	if(hJson != INVALID_HANDLE_VALUE)
	{
		const std::string utf8 = json.str();

		DWORD dwWritten = 0;
		WriteFile(hJson, utf8.data(), (DWORD)utf8.size(), &dwWritten, NULL);
		CloseHandle(hJson);
	}
}

static LONG WINAPI SentryExceptionFilter(EXCEPTION_POINTERS* pExceptionInfo)
{
	__try
	{
		WriteCrashReportToDisk(pExceptionInfo);
	}
	__except(EXCEPTION_EXECUTE_HANDLER)
	{
		// Writing the crash report itself must never be what takes the process down.
	}

	if(g_pPreviousFilter)
		return g_pPreviousFilter(pExceptionInfo);
	return EXCEPTION_CONTINUE_SEARCH;
}

// ---------------------------------------------------------------------------------------------------
// startup: upload whatever crash reports a previous run left behind
// ---------------------------------------------------------------------------------------------------

static bool ReadFileBinary(const std::wstring& path, std::string& out)
{
	std::ifstream f(path.c_str(), std::ios::binary);
	if(!f)
		return false;
	std::ostringstream oss;
	oss << f.rdbuf();
	out = oss.str();
	return true;
}

static void UploadPendingCrashReport(const std::wstring& folder, const std::wstring& baseName)
{
	std::string dmpBytes, eventJson;
	if(!ReadFileBinary(folder + baseName + L".dmp", dmpBytes))
		return;
	if(!ReadFileBinary(folder + baseName + L".json", eventJson))
		return;

	std::ostringstream envelope;
	envelope << "{\"event_id\":\"" << std::string(baseName.begin(), baseName.end()) << "\"}\n";
	envelope << "{\"type\":\"attachment\",\"length\":" << dmpBytes.size()
	         << ",\"attachment_type\":\"event.minidump\",\"filename\":\"crash.dmp\"}\n";
	envelope << dmpBytes << "\n";
	envelope << "{\"type\":\"event\"}\n";
	envelope << eventJson << "\n";

	std::wstring path = L"/api/" + Utf8ToWide(kSentryProjectId) + L"/envelope/";
	if(HttpsPost(path.c_str(), "application/x-sentry-envelope", envelope.str()))
	{
		DeleteFileW((folder + baseName + L".dmp").c_str());
		DeleteFileW((folder + baseName + L".json").c_str());
	}
	else
	{
		// Both files stay on disk for the next launch to retry. The breadcrumb makes a run of
		// failures visible on whatever event does get through, instead of showing up only as silence.
		std::ostringstream oss;
		oss << "crash report upload failed, " << (unsigned int)(dmpBytes.size() + eventJson.size()) << " bytes";
		AddBreadcrumb("sentry.transport", oss.str().c_str());
	}
}

static unsigned __stdcall UploadPendingCrashesThreadProc(void*)
{
	std::wstring folder = GetCrashFolder();
	std::wstring pattern = folder + L"*.dmp";

	WIN32_FIND_DATAW findData;
	HANDLE hFind = FindFirstFileW(pattern.c_str(), &findData);
	if(hFind == INVALID_HANDLE_VALUE)
		return 0;

	// Cap how much work one launch will do; a run of bad luck (offline, or Sentry down) should not turn
	// into scanning hundreds of stale dumps on every subsequent launch.
	int iBudget = 5;
	do
	{
		if(iBudget-- <= 0)
			break;
		std::wstring fileName(findData.cFileName);
		std::wstring baseName = fileName.substr(0, fileName.size() - 4);	// strip ".dmp"
		UploadPendingCrashReport(folder, baseName);
	}
	while(FindNextFileW(hFind, &findData));

	FindClose(hFind);
	return 0;
}

// ---------------------------------------------------------------------------------------------------
// Init / Shutdown
// ---------------------------------------------------------------------------------------------------

void Init()
{
	if(!g_bBreadcrumbsCsReady)
	{
		InitializeCriticalSection(&g_csBreadcrumbs);
		g_bBreadcrumbsCsReady = true;
	}

	if(g_sessionId.empty())
		g_sessionId = GenerateEventId();	// one per DLL load; a reload gets a new one
	InitDllBuild();
	InitExeName();
	InitInstallId();

	g_pPreviousFilter = SetUnhandledExceptionFilter(SentryExceptionFilter);

	HANDLE hThread = (HANDLE)_beginthreadex(NULL, 0, UploadPendingCrashesThreadProc, NULL, 0, NULL);
	if(hThread)
		CloseHandle(hThread);
}

void Shutdown()
{
	SetUnhandledExceptionFilter(g_pPreviousFilter);
	g_pPreviousFilter = NULL;
}

}	// namespace CvSentry

#endif	// SNOWVE_SENTRY_MONITORING
