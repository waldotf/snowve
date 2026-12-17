/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
//
//  FILE:    CvDllDatabaseUtility.cpp
//
//  AUTHOR:		Eric MacDonald  --  8/2003
//				Mustafa Thamer
//				Shaun Seckman	--	3/2009
//  PURPOSE: Group of functions to load in the xml files for Civilization 5
//
#include "CvGameCoreDLLPCH.h"
#include "CvPromotionClasses.h"
#include <algorithm>
#include <cwctype>
#include "CvDLLDatabaseUtility.h"
#include "CvDllContext.h"
#include "CvGlobals.h"
#include "CvGrandStrategyAI.h"
#include "CvEconomicAI.h"
#include "CvMilitaryAI.h"
#include "CvCitySpecializationAI.h"
#include "CvMinorCivAI.h"
#include "CvImprovementClasses.h"
#include "CvDatabaseUtility.h"
#include "CvGameTextMgr.h"
#include "CvGameCoreUtils.h"
#include "cvStopWatch.h"
#include "CvTypes.h"

#include <CvLocalization.h>
#include <CvGameDatabase.h>
// include this after all other headers
#include "LintFree.h"

#ifdef SKIRM_EXE_PATCHES
const char* SnowveExePatchStatus();	// CvSnowveExePatches.cpp
#endif

#define GAMEPLAYXML_PATH "Gameplay\\XML\\"


//------------------------------------------------------------------------------
// Malros patch fingerprint, for the lobby patch check (UI/StagingRoom/SkirmPatchCheck.lua).
//
// Ported from Snowve (GetSnowvePatchFingerprint, megawac1/snowve 9.1.0 to 9.3.1).
//
// A hash of the files in this DLL's own folder (Assets/DLC/<mod folder>) that change what the game runs:
// every .xml, .lua and .sql, and the .dll files. Two players with the same fingerprint run the same
// build, whether or not the version was bumped (a pull, a rebuilt DLL, one edited file). Skipped:
// folders starting with '.', and the top-level folders listed in MalrosIsSkippedTopDir (tools, with
// the DLL source and the installer, and tests; release zips leave them out); art (.dds) and
// everything else. CR bytes are dropped from text files, so a Windows git checkout (core.autocrlf,
// CRLF) and a release zip (LF) of the same commit hash the same. Paths are hashed lowercased and sorted.
// Computed once per run (the files can't change under a loaded DLL) and written into Defines by
// PerformDatabasePostProcessing as MALROS_PATCH_FINGERPRINT (16 hex digits),
// MALROS_PATCH_FILES (number of files hashed) and MALROS_PATCH_PARTS ("group=6 hex;..." per
// top-level folder, "root" for the files beside the DLL), so the front end can read them with
// DB.Query (Game is not there in the front end).
//------------------------------------------------------------------------------
extern "C" IMAGE_DOS_HEADER __ImageBase;	// this DLL's own image, to find its folder

namespace
{
typedef unsigned __int64 MalrosHash;
const MalrosHash MALROS_FNV_OFFSET = 14695981039346656037ULL;	// FNV-1a 64
const MalrosHash MALROS_FNV_PRIME = 1099511628211ULL;

struct MalrosPatchFingerprint
{
	std::string strHash;	// empty if the folder could not be read
	std::string strParts;
	int iNumFiles;
};

void MalrosHashBytes(MalrosHash& h, const unsigned char* p, size_t n)
{
	for(size_t i = 0; i < n; ++i)
	{
		h ^= p[i];
		h *= MALROS_FNV_PRIME;
	}
}

void MalrosHashU64(MalrosHash& h, MalrosHash v)
{
	unsigned char a[8];
	for(int i = 0; i < 8; ++i)
		a[i] = (unsigned char)(v >> (8 * i));
	MalrosHashBytes(h, a, 8);
}

// 0 = not hashed, 1 = text (CR bytes dropped), 2 = binary. szName is lowercase.
int MalrosFileKind(const std::wstring& szName)
{
	const size_t iDot = szName.rfind(L'.');
	if(iDot == std::wstring::npos)
		return 0;
	const std::wstring szExt = szName.substr(iDot);
	if(szExt == L".xml" || szExt == L".lua" || szExt == L".sql")
		return 1;
	if(szExt == L".dll")
		return 2;
	return 0;
}

bool MalrosIsSkippedTopDir(const std::wstring& szName)
{
	return szName == L"tools" || szName == L"tests";
}

// Appends the lowercase paths (relative to szRoot, '\\'-separated) of every hashed file under szRel.
void MalrosCollectFiles(const std::wstring& szRoot, const std::wstring& szRel, std::vector<std::wstring>& aFiles)
{
	WIN32_FIND_DATAW kFind;
	HANDLE hFind = FindFirstFileW((szRoot + szRel + L"*").c_str(), &kFind);
	if(hFind == INVALID_HANDLE_VALUE)
		return;
	do
	{
		std::wstring szName(kFind.cFileName);
		if(szName.empty() || szName[0] == L'.')
			continue;
		for(size_t i = 0; i < szName.size(); ++i)
			szName[i] = (wchar_t)towlower(szName[i]);
		if(kFind.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)
		{
			if(kFind.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)
				continue;	// a junction could loop
			if(szRel.empty() && MalrosIsSkippedTopDir(szName))
				continue;
			MalrosCollectFiles(szRoot, szRel + szName + L"\\", aFiles);
		}
		else if(MalrosFileKind(szName) != 0)
		{
			aFiles.push_back(szRel + szName);
		}
	}
	while(FindNextFileW(hFind, &kFind));
	FindClose(hFind);
}

bool MalrosHashFile(const std::wstring& szPath, bool bText, MalrosHash& h)
{
	HANDLE hFile = CreateFileW(szPath.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
	                           NULL, OPEN_EXISTING, FILE_FLAG_SEQUENTIAL_SCAN, NULL);
	if(hFile == INVALID_HANDLE_VALUE)
		return false;
	h = MALROS_FNV_OFFSET;
	std::vector<unsigned char> aBuffer(1 << 16);
	DWORD uiRead = 0;
	while(ReadFile(hFile, &aBuffer[0], (DWORD)aBuffer.size(), &uiRead, NULL) && uiRead > 0)
	{
		for(DWORD i = 0; i < uiRead; ++i)
		{
			const unsigned char c = aBuffer[i];
			if(bText && c == '\r')
				continue;
			h ^= c;
			h *= MALROS_FNV_PRIME;
		}
	}
	CloseHandle(hFile);
	return true;
}

std::string MalrosPatchToUtf8(const std::wstring& sz)
{
	if(sz.empty())
		return std::string();
	const int iLen = WideCharToMultiByte(CP_UTF8, 0, sz.c_str(), (int)sz.size(), NULL, 0, NULL, NULL);
	if(iLen <= 0)
		return std::string();
	std::string szOut(iLen, '\0');
	WideCharToMultiByte(CP_UTF8, 0, sz.c_str(), (int)sz.size(), &szOut[0], iLen, NULL, NULL);
	return szOut;
}

const MalrosPatchFingerprint& GetMalrosPatchFingerprint()
{
	static bool s_bDone = false;
	static MalrosPatchFingerprint s_kFingerprint;
	if(s_bDone)
		return s_kFingerprint;
	s_bDone = true;
	s_kFingerprint.iNumFiles = 0;

	wchar_t szModule[MAX_PATH * 4];
	const DWORD uiLen = GetModuleFileNameW((HMODULE)&__ImageBase, szModule, sizeof(szModule) / sizeof(szModule[0]));
	if(uiLen == 0 || uiLen >= sizeof(szModule) / sizeof(szModule[0]))
		return s_kFingerprint;
	std::wstring szRoot(szModule, uiLen);
	const size_t iSlash = szRoot.find_last_of(L"\\/");
	if(iSlash == std::wstring::npos)
		return s_kFingerprint;
	szRoot.erase(iSlash + 1);

	std::vector<std::wstring> aFiles;
	MalrosCollectFiles(szRoot, L"", aFiles);
	std::sort(aFiles.begin(), aFiles.end());
	if(aFiles.empty())
		return s_kFingerprint;

	MalrosHash hAll = MALROS_FNV_OFFSET;
	std::map<std::string, MalrosHash> kParts;
	for(size_t i = 0; i < aFiles.size(); ++i)
	{
		MalrosHash hFile;
		if(!MalrosHashFile(szRoot + aFiles[i], MalrosFileKind(aFiles[i]) == 1, hFile))
			continue;
		const std::string szPath = MalrosPatchToUtf8(aFiles[i]);
		const size_t iSep = szPath.find('\\');
		const std::string szGroup = (iSep == std::string::npos) ? std::string("root") : szPath.substr(0, iSep);
		std::map<std::string, MalrosHash>::iterator it = kParts.find(szGroup);
		if(it == kParts.end())
			it = kParts.insert(std::make_pair(szGroup, MALROS_FNV_OFFSET)).first;

		MalrosHashBytes(hAll, (const unsigned char*)szPath.c_str(), szPath.size() + 1);
		MalrosHashU64(hAll, hFile);
		MalrosHashBytes(it->second, (const unsigned char*)szPath.c_str(), szPath.size() + 1);
		MalrosHashU64(it->second, hFile);
		++s_kFingerprint.iNumFiles;
	}

	char szHex[32];
	sprintf_s(szHex, "%016I64x", hAll);
	s_kFingerprint.strHash = szHex;
	for(std::map<std::string, MalrosHash>::const_iterator it = kParts.begin(); it != kParts.end(); ++it)
	{
		sprintf_s(szHex, "%06x", (unsigned int)(it->second & 0xFFFFFF));
		if(!s_kFingerprint.strParts.empty())
			s_kFingerprint.strParts += ";";
		s_kFingerprint.strParts += it->first + "=" + szHex;
	}
	return s_kFingerprint;
}

//------------------------------------------------------------------------------
// Other mods in Assets\DLC, for the lobby patch check: the folders beside this DLL's own that hold a
// package (*.Civ5Pkg) and are not one of Firaxis' (MalrosIsOfficialDlcFolder). A folder with an
// official name is never counted, whatever it holds: Expansion and Expansion2 ship the game cores
// (CvGameCore_Expansion1.dll / CvGameCore_Expansion2.dll), so a .dll there says nothing; Folders named UI_...
// (any case) are always left out: UI mods such as EUI (UI_bc1) and its add-ons (UI_bc1_xits, ...),
// which the mod supports. The game loads every
// package there, so another mod pack (or an older copy of Malros) loads alongside this one and can
// override its XML, UI files or DLL. The patch fingerprint only covers this folder, so it can't see
// them. Written into Defines as MALROS_OTHER_DLC_MODS ("Folder;Folder", empty for none) by
// PerformDatabasePostProcessing. Empty when this DLL isn't in an Assets\DLC\<folder>.
//------------------------------------------------------------------------------
bool MalrosIsOfficialDlcFolder(const std::wstring& szName)	// szName is lowercase
{
	static const wchar_t* const s_aszOfficial[] =
	{
		L"expansion", L"expansion2", L"shared", L"dlc_deluxe", L"dlc_sp_maps", L"dlc_sp_maps_2", L"dlc_sp_maps_3",
		L"dlc_01", L"dlc_02", L"dlc_03", L"dlc_04", L"dlc_05", L"dlc_06", L"dlc_07", L"tablet",
	};
	for(size_t i = 0; i < sizeof(s_aszOfficial) / sizeof(s_aszOfficial[0]); ++i)
	{
		if(szName == s_aszOfficial[i])
			return true;
	}
	return false;
}

// True if szDir (ending in '\\') directly holds a file matching szPattern.
bool MalrosFolderHasFile(const std::wstring& szDir, const wchar_t* szPattern)
{
	WIN32_FIND_DATAW kFind;
	HANDLE hFind = FindFirstFileW((szDir + szPattern).c_str(), &kFind);
	if(hFind == INVALID_HANDLE_VALUE)
		return false;
	bool bFound = false;
	do
	{
		if(!(kFind.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY))
			bFound = true;
	}
	while(!bFound && FindNextFileW(hFind, &kFind));
	FindClose(hFind);
	return bFound;
}

const std::string& GetMalrosOtherDlcMods()
{
	static bool s_bDone = false;
	static std::string s_strMods;
	if(s_bDone)
		return s_strMods;
	s_bDone = true;

	wchar_t szModule[MAX_PATH * 4];
	const DWORD uiLen = GetModuleFileNameW((HMODULE)&__ImageBase, szModule, sizeof(szModule) / sizeof(szModule[0]));
	if(uiLen == 0 || uiLen >= sizeof(szModule) / sizeof(szModule[0]))
		return s_strMods;
	// ...\Assets\DLC\<own folder>\CvGameCore_Expansion2.dll
	std::wstring szPath(szModule, uiLen);
	for(size_t i = 0; i < szPath.size(); ++i)
	{
		if(szPath[i] == L'/')
			szPath[i] = L'\\';
	}
	const size_t iFile = szPath.rfind(L'\\');
	if(iFile == std::wstring::npos || iFile == 0)
		return s_strMods;
	const size_t iOwn = szPath.rfind(L'\\', iFile - 1);
	if(iOwn == std::wstring::npos || iOwn == 0)
		return s_strMods;
	const size_t iDlc = szPath.rfind(L'\\', iOwn - 1);
	if(iDlc == std::wstring::npos)
		return s_strMods;
	std::wstring szDlcName = szPath.substr(iDlc + 1, iOwn - iDlc - 1);
	std::wstring szOwnName = szPath.substr(iOwn + 1, iFile - iOwn - 1);
	for(size_t i = 0; i < szDlcName.size(); ++i)
		szDlcName[i] = (wchar_t)towlower(szDlcName[i]);
	for(size_t i = 0; i < szOwnName.size(); ++i)
		szOwnName[i] = (wchar_t)towlower(szOwnName[i]);
	if(szDlcName != L"dlc")
		return s_strMods;
	const std::wstring szDlc = szPath.substr(0, iOwn + 1);

	std::vector<std::string> aMods;
	WIN32_FIND_DATAW kFind;
	HANDLE hFind = FindFirstFileW((szDlc + L"*").c_str(), &kFind);
	if(hFind == INVALID_HANDLE_VALUE)
		return s_strMods;
	do
	{
		const std::wstring szName(kFind.cFileName);
		if(szName.empty() || szName[0] == L'.' || !(kFind.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY))
			continue;
		std::wstring szLower(szName);
		for(size_t i = 0; i < szLower.size(); ++i)
			szLower[i] = (wchar_t)towlower(szLower[i]);
		if(szLower == szOwnName)
			continue;
		const std::wstring szDir = szDlc + szName + L"\\";
		if(!MalrosFolderHasFile(szDir, L"*.civ5pkg"))
			continue;	// not a package
		if(szLower.compare(0, 3, L"ui_") == 0)
			continue;	// a UI mod: EUI (UI_bc1) and its add-ons
		if(MalrosIsOfficialDlcFolder(szLower))
			continue;	// Firaxis' DLC
		std::string szUtf8 = MalrosPatchToUtf8(szName);
		for(size_t i = 0; i < szUtf8.size(); ++i)
		{
			if(szUtf8[i] == ';' || szUtf8[i] == '|' || szUtf8[i] == '}' || szUtf8[i] == '{' || szUtf8[i] == '\'')
				szUtf8[i] = '_';	// the separators of the define and of the lobby stamp, and SQL's quote
		}
		aMods.push_back(szUtf8);
	}
	while(FindNextFileW(hFind, &kFind));
	FindClose(hFind);

	std::sort(aMods.begin(), aMods.end());
	for(size_t i = 0; i < aMods.size(); ++i)
	{
		if(i > 0)
			s_strMods += ";";
		s_strMods += aMods[i];
	}
	return s_strMods;
}
}


//------------------------------------------------------------------------------
// Malros maps: copy this DLC folder's Maps\<pack>\ folders into Assets\Maps\<pack>\.
//
// The game lists map scripts only from Assets\Maps (and Documents' Maps) and from the MapDirectory
// of Firaxis' own DLC packages; <MapDirectory>Maps</MapDirectory> in MPModsPack.Civ5Pkg was tried in
// 8.5.3-B3.8 and ignored. So the DLL mirrors each folder in the mod's Maps\ (e.g. "Defiance Map
// Pack v2.0.3", with its skirm subfolder) into Assets\Maps\ under the same name, two folders up from
// its own (Assets\DLC\<mod>): it copies every file that is missing there or whose bytes differ, and
// deletes a .lua there that the mod's folder no longer has. The folder name is the same as the
// installer's copy, since in multiplayer the game finds a map script by its path. Nothing else under
// Assets\Maps is touched, and nothing at all if the DLL isn't in an Assets\DLC\<folder>.
//
// Called from DllMain, the earliest point the DLL runs. That is still after the map scan of the same
// DLC activation (the game parses map scripts before it loads the DLL), so whenever this copied or
// deleted a file the map list is out of date. PerformDatabasePostProcessing writes MALROS_MAPS_HASH
// (a hash of every file in the mod's Maps\ folder, names and bytes, like the maps= part of Snowve's
// SNOWVE_PATCH_PARTS) and MALROS_MAP_PACKS (the folder names) into Defines. The front end then reloads
// the DLC once to scan again when the hash differs from the one the map list was last updated for, or
// a pack folder isn't listed (MalrosRescanMapsIfStale, UI/Main Menu/SkirmMapSync.lua).
// Same approach as Snowve's SnowveSyncMapScripts / SnowveRescanMapsIfStale (megawac1/snowve, snowve-dev).
//------------------------------------------------------------------------------
namespace
{
std::string s_strMalrosMapSync;			// what MalrosSyncMapScripts did, for xml.log
std::string s_strMalrosMapPacks;		// ";"-separated names of the folders copied
unsigned int s_uiMalrosMapsHash = 0;	// FNV-1a over the mod's map files (relative names and bytes)
bool s_bMalrosMapsHashed = false;		// false when the copy was skipped: no MALROS_MAPS_HASH then

std::wstring MalrosLower(const std::wstring& sz)
{
	std::wstring szOut(sz);
	for(size_t i = 0; i < szOut.size(); ++i)
		szOut[i] = (wchar_t)towlower(szOut[i]);
	return szOut;
}

std::string MalrosToUtf8(const std::wstring& sz)
{
	if(sz.empty())
		return std::string();
	const int iLen = WideCharToMultiByte(CP_UTF8, 0, sz.c_str(), (int)sz.size(), NULL, 0, NULL, NULL);
	if(iLen <= 0)
		return std::string();
	std::string szOut(iLen, '\0');
	WideCharToMultiByte(CP_UTF8, 0, sz.c_str(), (int)sz.size(), &szOut[0], iLen, NULL, NULL);
	return szOut;
}

// Last path component of szPath (no trailing separator), lowercased; szParent gets the rest.
std::wstring MalrosSplitLast(const std::wstring& szPath, std::wstring& szParent)
{
	const size_t iSep = szPath.find_last_of(L"\\/");
	if(iSep == std::wstring::npos)
	{
		szParent.clear();
		return MalrosLower(szPath);
	}
	szParent = szPath.substr(0, iSep);
	return MalrosLower(szPath.substr(iSep + 1));
}

bool MalrosIsLuaName(const std::wstring& szName)
{
	return szName.size() >= 4 && MalrosLower(szName.substr(szName.size() - 4)) == L".lua";
}

// Files (bFolders false) or subfolders (bFolders true) directly in szDir, which ends in a separator.
void MalrosListEntries(const std::wstring& szDir, bool bFolders, std::vector<std::wstring>& aNames)
{
	WIN32_FIND_DATAW kFind;
	HANDLE hFind = FindFirstFileW((szDir + L"*").c_str(), &kFind);
	if(hFind == INVALID_HANDLE_VALUE)
		return;
	do
	{
		const std::wstring szName(kFind.cFileName);
		if(szName == L"." || szName == L"..")
			continue;
		if(((kFind.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0) == bFolders)
			aNames.push_back(szName);
	}
	while(FindNextFileW(hFind, &kFind));
	FindClose(hFind);
}

bool MalrosReadFile(const std::wstring& szPath, std::vector<unsigned char>& aBytes)
{
	aBytes.clear();
	HANDLE hFile = CreateFileW(szPath.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
	                           NULL, OPEN_EXISTING, FILE_FLAG_SEQUENTIAL_SCAN, NULL);
	if(hFile == INVALID_HANDLE_VALUE)
		return false;
	std::vector<unsigned char> aBuffer(1 << 16);
	DWORD uiRead = 0;
	bool bOk = true;
	for(;;)
	{
		if(!ReadFile(hFile, &aBuffer[0], (DWORD)aBuffer.size(), &uiRead, NULL))
		{
			bOk = false;
			break;
		}
		if(uiRead == 0)
			break;
		aBytes.insert(aBytes.end(), aBuffer.begin(), aBuffer.begin() + uiRead);
	}
	CloseHandle(hFile);
	return bOk;
}

struct MalrosMapSyncCount
{
	int iCopied, iSame, iRemoved;
	unsigned int uiHash;
	std::string strFirstError;
	MalrosMapSyncCount() : iCopied(0), iSame(0), iRemoved(0), uiHash(2166136261u) {}

	void Hash(const unsigned char* pBytes, size_t uiCount)
	{
		for(size_t i = 0; i < uiCount; ++i)
		{
			uiHash ^= pBytes[i];
			uiHash *= 16777619u;
		}
	}

	void Error(const char* szWhat, const std::wstring& szPath)
	{
		if(!strFirstError.empty())
			return;
		char szCode[32];
		sprintf_s(szCode, " (error %lu)", GetLastError());
		strFirstError = std::string(szWhat) + " " + MalrosToUtf8(szPath) + szCode;
	}
};

// Mirrors szSource into szTarget (both end in a separator), subfolders included. Each source file's
// name relative to the mod's Maps\ (szRel, lowercased) and bytes go into kCount's hash, in name order.
void MalrosMirrorFolder(const std::wstring& szSource, const std::wstring& szTarget, const std::wstring& szRel, MalrosMapSyncCount& kCount)
{
	if(!CreateDirectoryW(szTarget.c_str(), NULL) && GetLastError() != ERROR_ALREADY_EXISTS)
	{
		kCount.Error("creating", szTarget);
		return;
	}

	std::vector<std::wstring> aFiles, aFilesLower;
	MalrosListEntries(szSource, false, aFiles);
	std::sort(aFiles.begin(), aFiles.end());
	std::vector<unsigned char> aFrom, aTo;
	for(size_t i = 0; i < aFiles.size(); ++i)
	{
		aFilesLower.push_back(MalrosLower(aFiles[i]));
		const std::wstring szFrom = szSource + aFiles[i];
		const std::wstring szTo = szTarget + aFiles[i];
		const bool bReadFrom = MalrosReadFile(szFrom, aFrom);
		const std::string strName = MalrosToUtf8(MalrosLower(szRel + aFiles[i]));
		kCount.Hash((const unsigned char*)strName.c_str(), strName.size() + 1);	// with its 0, as a separator
		if(bReadFrom && !aFrom.empty())
			kCount.Hash(&aFrom[0], aFrom.size());
		if(bReadFrom && MalrosReadFile(szTo, aTo) && aFrom == aTo)
		{
			++kCount.iSame;
			continue;
		}
		if(CopyFileW(szFrom.c_str(), szTo.c_str(), FALSE))
			++kCount.iCopied;
		else
			kCount.Error("copying", szTo);
	}

	// A map script the mod no longer has would still be listed (and could be loaded through an include).
	std::vector<std::wstring> aOld;
	MalrosListEntries(szTarget, false, aOld);
	for(size_t i = 0; i < aOld.size(); ++i)
	{
		if(!MalrosIsLuaName(aOld[i]))
			continue;
		if(std::find(aFilesLower.begin(), aFilesLower.end(), MalrosLower(aOld[i])) != aFilesLower.end())
			continue;
		if(DeleteFileW((szTarget + aOld[i]).c_str()))
			++kCount.iRemoved;
		else
			kCount.Error("deleting", szTarget + aOld[i]);
	}

	std::vector<std::wstring> aFolders;
	MalrosListEntries(szSource, true, aFolders);
	std::sort(aFolders.begin(), aFolders.end());
	for(size_t i = 0; i < aFolders.size(); ++i)
		MalrosMirrorFolder(szSource + aFolders[i] + L"\\", szTarget + aFolders[i] + L"\\", szRel + aFolders[i] + L"\\", kCount);
}
}

void MalrosSyncMapScripts(HMODULE hModule)
{
	s_strMalrosMapSync.clear();
	s_strMalrosMapPacks.clear();
	s_uiMalrosMapsHash = 0;
	s_bMalrosMapsHashed = false;

	wchar_t szModule[MAX_PATH * 4];
	const DWORD uiLen = GetModuleFileNameW(hModule, szModule, sizeof(szModule) / sizeof(szModule[0]));
	if(uiLen == 0 || uiLen >= sizeof(szModule) / sizeof(szModule[0]))
	{
		s_strMalrosMapSync = "skipped: the DLL's own path is unavailable";
		return;
	}
	// ...\Assets\DLC\<package>\CvGameCore_Expansion2.dll
	// The mod folder can also sit deeper (Assets\DLC\<zip name>\<mod>\, as a zip unpacked into its own
	// folder): the game finds the .Civ5Pkg in subfolders too. So look up to 4 levels for Assets\DLC.
	std::wstring szPackage, szDlc, szAssets, szAbove;
	MalrosSplitLast(std::wstring(szModule, uiLen), szPackage);
	bool bFound = false;
	std::wstring szUp = szPackage;
	for(int iLevel = 0; iLevel < 4 && !bFound && !szUp.empty(); ++iLevel)
	{
		std::wstring szParent;
		MalrosSplitLast(szUp, szParent);
		szDlc = szParent;
		if(szDlc.empty())
			break;
		const std::wstring szDlcName = MalrosSplitLast(szDlc, szAssets);
		const std::wstring szAssetsName = MalrosSplitLast(szAssets, szAbove);
		bFound = (szDlcName == L"dlc" && szAssetsName == L"assets");
		szUp = szParent;
	}
	if(!bFound)
	{
		s_strMalrosMapSync = "skipped: the DLL is not in an Assets\\DLC folder";
		return;
	}

	const std::wstring szSource = szPackage + L"\\Maps\\";
	const std::wstring szTarget = szAssets + L"\\Maps\\";
	std::vector<std::wstring> aPacks;
	MalrosListEntries(szSource, true, aPacks);
	std::sort(aPacks.begin(), aPacks.end());
	if(aPacks.empty())
	{
		s_strMalrosMapSync = "skipped: no folders in the mod's Maps folder";
		return;
	}

	MalrosMapSyncCount kCount;
	if(!CreateDirectoryW(szTarget.c_str(), NULL) && GetLastError() != ERROR_ALREADY_EXISTS)
		kCount.Error("creating", szTarget);
	else
	{
		for(size_t i = 0; i < aPacks.size(); ++i)
		{
			MalrosMirrorFolder(szSource + aPacks[i] + L"\\", szTarget + aPacks[i] + L"\\", aPacks[i] + L"\\", kCount);
			if(!s_strMalrosMapPacks.empty())
				s_strMalrosMapPacks += ";";
			s_strMalrosMapPacks += MalrosToUtf8(aPacks[i]);
		}
	}

	s_uiMalrosMapsHash = kCount.uiHash & 0x7FFFFFFF;	// an int Define, read by Lua as a number
	s_bMalrosMapsHashed = true;
	char szSummary[256];
	sprintf_s(szSummary, ": %d copied, %d unchanged, %d removed, maps hash %08x", kCount.iCopied, kCount.iSame, kCount.iRemoved, s_uiMalrosMapsHash);
	s_strMalrosMapSync = MalrosToUtf8(szTarget) + s_strMalrosMapPacks + szSummary;
	if(!kCount.strFirstError.empty())
		s_strMalrosMapSync += "; FAILED " + kCount.strFirstError;
}


//Just a quick utility function to save from writing lots of verbose code.
void InsertGameDefine(Database::Results& kInsertDefine, const char* szValue, int iValue)
{
	kInsertDefine.Bind(1, szValue);
	kInsertDefine.Bind(2, iValue);
	kInsertDefine.Execute();
	kInsertDefine.Reset();
}

//////////////////////////////////////////////////////////////////////////
CvDllDatabaseUtility::CvDllDatabaseUtility(Database::Connection& db)
	: m_kGameplayDatabase(db)
	, m_bGameDatabaseNeedsCaching(true)
	, m_uiRefCount(1)
{
}
//------------------------------------------------------------------------------
CvDllDatabaseUtility::~CvDllDatabaseUtility()
{
}
//------------------------------------------------------------------------------
void* CvDllDatabaseUtility::QueryInterface(GUID guidInterface)
{
	if(guidInterface == ICvUnknown::GetInterfaceId() ||
	        guidInterface == ICvDLLDatabaseUtility1::GetInterfaceId())
	{
		IncrementReference();
		return this;
	}

	return NULL;
}
//------------------------------------------------------------------------------
unsigned int CvDllDatabaseUtility::IncrementReference()
{
	++m_uiRefCount;
	return m_uiRefCount;
}
//------------------------------------------------------------------------------
unsigned int CvDllDatabaseUtility::DecrementReference()
{
	if(m_uiRefCount == 1)
	{
		delete this;
		return 0;
	}
	else
	{
		--m_uiRefCount;
		return m_uiRefCount;
	}
}
//------------------------------------------------------------------------------
unsigned int CvDllDatabaseUtility::GetReferenceCount()
{
	return m_uiRefCount;
}
//------------------------------------------------------------------------------
void CvDllDatabaseUtility::Destroy()
{
	DecrementReference();
}
//------------------------------------------------------------------------------
void CvDllDatabaseUtility::operator delete(void* p)
{
	CvDllGameContext::Free(p);
}
//------------------------------------------------------------------------------
void* CvDllDatabaseUtility::operator new(size_t bytes)
{
	return CvDllGameContext::Allocate(bytes);
}
//------------------------------------------------------------------------------
bool CvDllDatabaseUtility::CacheGameDatabaseData()
{
	//Do not cache everything if we don't need to.
	if(m_bGameDatabaseNeedsCaching == false)
		return true;

	//The following code depends on a valid initialized database.
	bool bSuccess = true;

	//TODO: Figure out how to handle cases where Validation has failed.
	/*bSuccess &= */
	ValidateGameDatabase();
	//bSuccess &= PerformDatabasePostProcessing();

	//HACK Legacy 'FindInfoByType' support.
	//In order to support the legacy code still using the old infos system,
	//all of the id/type pairs must be added to gc.m_infosMap
	//I apologize for this horrendous code, please remove it in the near future.
	GC.infoTypeFromStringReset();
	Database::Results kTables("name");
	if(DB.SelectAt(kTables, "sqlite_master", "type", "table"))
	{
		while(kTables.Step())
		{
			Database::Results kTypes;
			if(DB.SelectAll(kTypes, kTables.GetText(0)))
			{
				bool bFirstStep = true;
				while(kTypes.Step())
				{
					if(bFirstStep)
					{
						if(!kTypes.HasColumn("ID") || !kTypes.HasColumn("Type"))
						{
							break;
						}

						bFirstStep = false;
					}

					const int rowid = kTypes.GetInt("ID");
					const char* szType = kTypes.GetText("Type");
					if(szType)
						GC.setInfoTypeFromString(szType, rowid);
				}
			}
		}
	}

	bSuccess &= LoadGlobalDefines();
	bSuccess &= PrefetchGameData();
	bSuccess &= UpdatePlayableCivilizationCounts();

	CvTypes::AcquireTypes(DB);

	bSuccess &= SetGlobalActionInfo();

	//Clear out database cache and tune for runtime use.
	DB.ClearCountCache();

	//Log Database Memory statistics
	LogMsg(DB.CalculateMemoryStats());

	CvAssertMsg(bSuccess, "Failed to load Gameplay Database Data! Not Good!");

	if(bSuccess)
		m_bGameDatabaseNeedsCaching = false;

	return bSuccess;
}
//------------------------------------------------------------------------------
bool CvDllDatabaseUtility::FlushGameDatabaseData()
{
	m_bGameDatabaseNeedsCaching = true;
	return true;
}
//------------------------------------------------------------------------------
bool CvDllDatabaseUtility::PerformDatabasePostProcessing()
{
	//Insert any database methods that you would like performed after the database
	//has been fully loaded.  This method will execute every single time the game
	//is run.
	//Updates performed here are done AFTER the database has been built or read
	//from cache.
	Database::Connection* db = GC.GetGameDatabase();

	//Update Defines table from references in PostDefines table
	db->BeginTransaction();
	Database::Results kPostDefines;

	//Build insertion statement
	Database::Results kInsert;
	db->Execute(kInsert, "INSERT OR REPLACE INTO Defines(Name, Value) VALUES(?, ?)");

	db->SelectAll(kPostDefines, "PostDefines");
	while(kPostDefines.Step())
	{
		const char* szName = kPostDefines.GetText("Name");
		const char* szKeyName = kPostDefines.GetText("Key");
		const char* szTableName = kPostDefines.GetText("Table");
		char szSQL[512];

		sprintf_s(szSQL, "select ROWID from %s where Type = '%s' LIMIT 1", szTableName, szKeyName);

		Database::Results kLookup;

		//Compile the command.
		if(db->Execute(kLookup, szSQL))
		{
			//Run the command.
			if(kLookup.Step())
			{
				//Perform insertion
				kInsert.Bind(1, szName);
				kInsert.Bind(2, kLookup.GetInt(0));
				kInsert.Step();
				kInsert.Reset();
			}
		}
	}

	// ** Modify ResourceUsage of Resources table **
	// Set ResourceUsage to 1 if it's referenced in Unit_ResourceQuantityRequirements
	// NOTE: This query could be simplified using the IN operator but when analyzed this
	//			statement generates faster operations.
	const char* szStrategicResource
	    = "UPDATE Resources SET ResourceUsage = 1 WHERE EXISTS (SELECT * FROM Unit_ResourceQuantityRequirements WHERE ResourceType = Type)";
	db->Execute(szStrategicResource);

	// Set ResourceUsage to 2 if the Resource has a happiness value greater than 0
	const char* szLuxoryResource
	    = "UPDATE Resources SET ResourceUsage = 2 where Happiness > 0";
	db->Execute(szLuxoryResource);

	//These are hard-coded GameDefines enum values, let's share them with the database so that they
	//get the same amount of love as the DB.
	Database::Results kInsertDefine;
	if(db->Execute(kInsertDefine, "INSERT OR REPLACE INTO Defines(Name, Value) VALUES(?, ?);"))
	{
		InsertGameDefine(kInsertDefine, "MAX_CIV_PLAYERS", MAX_CIV_PLAYERS);
		InsertGameDefine(kInsertDefine, "MAX_CIV_TEAMS", MAX_CIV_TEAMS);
		InsertGameDefine(kInsertDefine, "MAX_MAJOR_CIVS", MAX_MAJOR_CIVS);
		InsertGameDefine(kInsertDefine, "MAX_MINOR_CIVS", MAX_MINOR_CIVS);
		InsertGameDefine(kInsertDefine, "MAX_PLAYERS", MAX_PLAYERS);
		InsertGameDefine(kInsertDefine, "MAX_TEAMS", MAX_TEAMS);
		InsertGameDefine(kInsertDefine, "BARBARIAN_PLAYER", BARBARIAN_PLAYER);
		InsertGameDefine(kInsertDefine, "BARBARIAN_TEAM", BARBARIAN_TEAM);

		InsertGameDefine(kInsertDefine, "NUM_CITY_PLOTS", NUM_CITY_PLOTS);
		InsertGameDefine(kInsertDefine, "CITY_HOME_PLOT", CITY_HOME_PLOT);
		InsertGameDefine(kInsertDefine, "CITY_PLOTS_RADIUS", CITY_PLOTS_RADIUS);
		InsertGameDefine(kInsertDefine, "CITY_PLOTS_DIAMETER", CITY_PLOTS_DIAMETER);
	}

	// Lobby patch check: the fingerprint of this DLC folder's files (see GetMalrosPatchFingerprint).
	{
		cvStopWatch kPerfTest("MalrosPatchFingerprint", "xml-perf.log");
		const MalrosPatchFingerprint& kFingerprint = GetMalrosPatchFingerprint();
		Database::Results kInsertPatch;
		if(!kFingerprint.strHash.empty() && db->Execute(kInsertPatch, "INSERT OR REPLACE INTO Defines(Name, Value) VALUES(?, ?);"))
		{
			kInsertPatch.Bind(1, "MALROS_PATCH_FINGERPRINT");
			kInsertPatch.Bind(2, kFingerprint.strHash.c_str());
			kInsertPatch.Execute();
			kInsertPatch.Reset();
			kInsertPatch.Bind(1, "MALROS_PATCH_PARTS");
			kInsertPatch.Bind(2, kFingerprint.strParts.c_str());
			kInsertPatch.Execute();
			kInsertPatch.Reset();
			InsertGameDefine(kInsertPatch, "MALROS_PATCH_FILES", kFingerprint.iNumFiles);
			LogMsg("Malros patch fingerprint %s (%d files): %s", kFingerprint.strHash.c_str(), kFingerprint.iNumFiles, kFingerprint.strParts.c_str());
		}
		else
		{
			LogMsg("Malros patch fingerprint unavailable: the lobby patch check falls back to the version");
		}

		// Other mod packages beside this one in Assets\DLC (see GetMalrosOtherDlcMods); the lobby warns about them.
		const std::string& strOtherMods = GetMalrosOtherDlcMods();
		Database::Results kInsertMods;
		if(db->Execute(kInsertMods, "INSERT OR REPLACE INTO Defines(Name, Value) VALUES(?, ?);"))
		{
			kInsertMods.Bind(1, "MALROS_OTHER_DLC_MODS");
			kInsertMods.Bind(2, strOtherMods.c_str());
			kInsertMods.Execute();
		}
		LogMsg("Malros other DLC mods: %s", strOtherMods.empty() ? "none" : strOtherMods.c_str());
	}

	// Malros maps: what MalrosSyncMapScripts (run from DllMain) did with Maps\ this load.
	{
		Database::Results kInsertMaps;
		if(db->Execute(kInsertMaps, "INSERT OR REPLACE INTO Defines(Name, Value) VALUES(?, ?);"))
		{
			if(s_bMalrosMapsHashed)
				InsertGameDefine(kInsertMaps, "MALROS_MAPS_HASH", (int)s_uiMalrosMapsHash);
			kInsertMaps.Bind(1, "MALROS_MAP_PACKS");
			kInsertMaps.Bind(2, s_strMalrosMapPacks.c_str());
			kInsertMaps.Execute();
			kInsertMaps.Reset();
		}
		if(!s_strMalrosMapSync.empty())
			LogMsg("Malros maps: %s", s_strMalrosMapSync.c_str());
	}

#ifdef SKIRM_EXE_PATCHES
	// What SnowveInstallExePatches (run from DllMain) did.
	LogMsg("Snowve exe patches: %s", SnowveExePatchStatus());
#endif

	db->EndTransaction();

	return true;
}
//------------------------------------------------------------------------------
bool CvDllDatabaseUtility::PrefetchGameData()
{
	cvStopWatch kTest("PrefetchGameData", "xml-perf.log");

	//Because Colors and PlayerColors are used everywhere during load
	//(by the translator) we load interface infos first.
	//Interface
	PrefetchCollection(GC.GetColorInfo(), "Colors");
	PrefetchCollection(GC.GetPlayerColorInfo(), "PlayerColors");
	PrefetchCollection(GC.getInterfaceModeInfo(), "InterfaceModes");

	// Flavor type count and strings must exist before any PrefetchCollection that calls
	// CvDatabaseUtility::SetFlavors (Policies, Leaders, etc.). Otherwise GC.getNumFlavorTypes()
	// is still 0 while flavor arrays are sized, and later gameplay reads OOB.
	{
		CvDatabaseUtility kUtility;
		CvString*& paFlavors = GC.getFlavorTypes();
		const int iNumFlavorsRaw = kUtility.MaxRows("Flavors");
		// Match CvDatabaseUtility empty-table behavior: never allocate 0 flavor slots (InitializeArray asserts / UB).
		const int iNumFlavors = (iNumFlavorsRaw > 0) ? iNumFlavorsRaw : 1;
		GC.setNumFlavorTypes(iNumFlavors);
		paFlavors = FNEW(CvString[iNumFlavors], c_eCiv5GameplayDLL, 0);

		Database::Results kResults;
		if(DB.SelectWhere(kResults, "Flavors", "ID > -1"))
		{
			while(kResults.Step())
			{
				const int iFlavor = kResults.GetInt("ID");
				CvAssert(iFlavor >= 0 && iFlavor < iNumFlavors);
				if(iFlavor >= 0 && iFlavor < iNumFlavors)
				{
					paFlavors[iFlavor] = kResults.GetText("Type");
				}
			}
		}
		else
		{
			CvAssertMsg(false, DB.ErrorMessage());
		}
	}

	//AI
	PrefetchCollection(GC.getAICityStrategyInfo(), "AICityStrategies");
	PrefetchCollection(GC.getEconomicAIStrategyInfo(), "AIEconomicStrategies");
	PrefetchCollection(GC.getAIGrandStrategyInfo(), "AIGrandStrategies");
	PrefetchCollection(GC.getMilitaryAIStrategyInfo(), "AIMilitaryStrategies");
	PrefetchCollection(GC.getCitySpecializationInfo(), "CitySpecializations");
	PrefetchCollection(GC.getTacticalMoveInfo(), "TacticalMoves");

	//BasicInfos
	//AnimationOperators?
	//Attitudes?
	PrefetchCollection(GC.getUnitAIInfo(), "UnitAIInfos");
	PrefetchCollection(GC.getUnitCombatClassInfo(), "UnitCombatInfos");

	//Buildings
	PrefetchCollection(GC.getBuildingClassInfo(), "BuildingClasses");
	PrefetchCollection(GC.getBuildingInfo(), "Buildings");

	//GameInfo
	PrefetchCollection(GC.getEmphasisInfo(), "EmphasizeInfos");
	PrefetchCollection(GC.getEraInfo(), "Eras");
	PrefetchCollection(GC.getGameOptionInfo(), "GameOptions");
	PrefetchCollection(GC.getGameSpeedInfo(), "GameSpeeds");
	PrefetchCollection(GC.getHandicapInfo(), "HandicapInfos");
	PrefetchCollection(GC.getHurryInfo(), "HurryInfos");
	PrefetchCollection(GC.getMPOptionInfo(), "MultiplayerOptions");
	PrefetchCollection(GC.getPlayerOptionInfo(), "PlayerOptions");
	PrefetchCollection(GC.getPolicyInfo(), "Policies");
	PrefetchCollection(GC.getPolicyBranchInfo(), "PolicyBranchTypes");
	PrefetchCollection(GC.getProcessInfo(), "Processes");
	PrefetchCollection(GC.getProjectInfo(), "Projects");
	PrefetchCollection(GC.getSmallAwardInfo(), "SmallAwards");
	PrefetchCollection(GC.getSpecialistInfo(), "Specialists");
	PrefetchCollection(GC.getVictoryInfo(), "Victories");
	PrefetchCollection(GC.getVoteInfo(), "Votes");
	PrefetchCollection(GC.getVoteSourceInfo(), "VoteSources");
	PrefetchCollection(GC.getUnitDomainInfo(), "Domains");

	//Leaders
	PrefetchCollection(GC.getLeaderHeadInfo(), "Leaders");

	//Misc
	PrefetchCollection(GC.getRouteInfo(), "Routes");

	CvNotificationXMLEntries* pkNotificationEntries =  GC.GetNotificationEntries();
	if(pkNotificationEntries != NULL)
	{
		PrefetchCollection(pkNotificationEntries->GetNotificationEntries(), "Notifications");
	}

	//Technologies
	PrefetchCollection(GC.getTechInfo(), "Technologies");

	//Terrain
	PrefetchCollection(GC.getFeatureInfo(), "Features");
	PrefetchCollection(GC.getImprovementInfo(), "Improvements");
	PrefetchCollection(GC.getResourceClassInfo(), "ResourceClasses");
	PrefetchCollection(GC.getResourceInfo(), "Resources");
	PrefetchCollection(GC.getTerrainInfo(), "Terrains");
	PrefetchCollection(GC.getYieldInfo(), "Yields");

	//Units
	PrefetchCollection(GC.getAutomateInfo(), "Automates");
	PrefetchCollection(GC.getBuildInfo(), "Builds");
	PrefetchCollection(GC.getCommandInfo(), "Commands");
	PrefetchCollection(GC.getControlInfo(), "Controls");
	PrefetchCollection(GC.getEntityEventInfo(), "EntityEvents");
	PrefetchCollection(GC.getMissionInfo(), "Missions");
	PrefetchCollection(GC.getMultiUnitFormationInfo(), "MultiUnitFormations");
	PrefetchCollection(GC.getSpecialUnitInfo(), "SpecialUnits");
	PrefetchCollection(GC.getUnitClassInfo(), "UnitClasses");
	PrefetchCollection(GC.getPromotionInfo(), "UnitPromotions");
	GC.GetGamePromotions()->CacheUnitEffectPromotions();
	PrefetchCollection(GC.getUnitInfo(), "Units");

	//Civilizations - must be after buildings and units
	PrefetchCollection(GC.getCivilizationInfo(), "Civilizations");
	PrefetchCollection(GC.getMinorCivInfo(), "MinorCivilizations");
	PrefetchCollection(GC.getTraitInfo(), "Traits");
	PrefetchCollection(GC.getReligionInfo(), "Religions");
	PrefetchCollection(GC.getBeliefInfo(), "Beliefs");
	PrefetchCollection(GC.getLeagueSpecialSessionInfo(), "LeagueSpecialSessions");
	PrefetchCollection(GC.getLeagueNameInfo(), "LeagueNames");
	PrefetchCollection(GC.getLeagueProjectInfo(), "LeagueProjects");
	PrefetchCollection(GC.getLeagueProjectRewardInfo(), "LeagueProjectRewards");
	PrefetchCollection(GC.getResolutionInfo(), "Resolutions");

	ValidatePrefetchProcess();

	return true;
}
//------------------------------------------------------------------------------
bool CvDllDatabaseUtility::ValidateGameDatabase()
{
	//This function contains a suite of useful game database unit tests that will
	//ensure the database conforms to certain unique rules of Civ5.
	if(!gDLL->ShouldValidateGameDatabase())
	{
		LogMsg("*** SKIPPING Game Database Validation. ****");
		LogMsg("You can enable it by setting 'ValidateGameDatabase = 1' in config.ini");
		return true;
	}

	cvStopWatch kPerfTest("Validating Game Database", "xml-perf.log");
	bool bError = false;

	LogMsg("**** Validating Game Database *****");

	//Test that all Tables w/ 'ID' column start at 0 and not 1.
	{
		cvStopWatch watch("Ensure All Tables with 'ID' column start at 0");
		Database::Results kTables("name");
		if(DB.SelectAt(kTables, "sqlite_master", "type", "table"))
		{
			while(kTables.Step())
			{
				const char* szTableName = kTables.GetText(0);
				if(DB.Count(szTableName) > 0)
				{
					//Test if table has 'ID' column
					bool bHasIDColumn = false;
					{
						//Execute "select ID from <table_name> limit 1;
						//If there's a SQL error, it's most likely due to a lack of an 'id' column.
						char szSQL[512];
						sprintf_s(szSQL, "pragma table_info(%s)", szTableName);
						Database::Results kResults;
						DB.Execute(kResults, szSQL);
						while(kResults.Step())
						{
							const char* szName = kResults.GetText("name");
							if(strcmp(szTableName, szName) == 0)
							{
								bHasIDColumn = true;
								break;
							}

						}
					}

					if(bHasIDColumn)
					{
						Database::SingleResult kTest;
						if(!DB.SelectAt(kTest, szTableName, "ID", 0))
						{
							//Table has 'ID' column and contains data but does not use ID 0.
							char szError[512];
							sprintf_s(szError, "Table '%s' contains 'ID' column that starts at 1 instead of 0.", szTableName);
							LogMsg(szError);
							bError = true;
						}
					}

				}
			}
		}
	}

	//Validate FK constraints
	{
		cvStopWatch watch("Validate FK Constraints");
		DB.ValidateFKConstraints();
	}

	LogMsg("Performing Localization Checks");
	{
		cvStopWatch watch("Localization Checks");
		LogMsg("Checking Tag Format...");
		LogMsg("Note: Tags must only use [A-Z_] characters, start with 'TXT_KEY_', and be under 128 characters long.");

		Database::Results kLanguages;
		if(DB.SelectAll(kLanguages, "Languages"))
		{
			while(kLanguages.Step())
			{
				const char* szTagColumnName = kLanguages.GetText("TagColumnName");
				const char* szTableName = kLanguages.GetText("TableName");

				Database::Results kResults;
				char szSQL[512];
				sprintf_s(szSQL, "SELECT DISTINCT %s from %s", szTagColumnName, szTableName);
				if(DB.Execute(kResults, szSQL))
				{
					bool bFirst = true;
					while(kResults.Step())
					{
						const char* szTag = kResults.GetText(0);
						const size_t len = strlen(szTag);
						if(len > 128)
						{
							if(bFirst)
							{
								LogMsg("In table %s...", szTableName);
								bFirst = false;
							}

							bError =  true;
							LogMsg("Tag (%s) has size greater than 127 characters.", szTag);
						}
						else
						{
							if(strncmp("TXT_KEY_", szTag, 8) != 0)
							{
								if(bFirst)
								{
									LogMsg("In table %s...", szTableName);
									bFirst = false;
								}

								bError = true;
								LogMsg("Tag (%s) does not start with 'TXT_KEY_'", szTag);
							}

							for(size_t i = 0; i < len; ++i)
							{
								char ch = szTag[i];
								if(ch != '_' && !((ch >= 'A' && ch <= 'Z') || (ch >= '0' && ch <= '9')))
								{
									if(bFirst)
									{
										LogMsg("In table %s...", szTableName);
										bFirst = false;
									}

									bError = true;
									LogMsg("Tag (%s) contains invalid character (%.1s)", szTag, &ch);
								}
							}
						}
					}
				}
			}
		}
	}

	LogMsg("Validating UnitGameplay2DScripts");
	{
		cvStopWatch watch("Validating UnitGameplay2DScripts");
		Database::Results kResults;
		if(DB.Execute(kResults, "Select Type from Units where not exists (select 1 from UnitGameplay2DScripts where UnitType = Units.Type limit 1)"))
		{
			while(kResults.Step())
			{
				const char* szUnitType = kResults.GetText(0);
				LogMsg("Missing Entry for %s", szUnitType);
				bError = true;
			}
		}
	}

	if(bError)
	{
		LogMsg("**** VALIDATION FAILED *****");
	}
	else
	{
		LogMsg("**** Validation Success *****");
	}

	kPerfTest.EndPerfTest();
	LogMsg("Validation Took %f seconds", kPerfTest.GetDeltaInSeconds());

	return !bError;
}


#ifdef AUI_WARNING_FIXES
#define ValidateCount(func) if(func() <= 0){bError = true; LogMsg("ERROR: %s <= 0", #func);}
#else
#define ValidateCount(func) if(func() <= 0){bError = true, LogMsg("ERROR: %s <= 0", #func);}
#endif
#define ValidateVectorSize(vec) ValidateCount(gc.##vec);
bool CvDllDatabaseUtility::ValidatePrefetchProcess()
{
	bool bError = false;
	CvGlobals& gc = GC;

	LogMsg("**** Validating Prefetch Process *****");
	ValidateVectorSize(getNumWorldInfos);
	ValidateVectorSize(getNumClimateInfos);
	ValidateVectorSize(getNumSeaLevelInfos);
	ValidateVectorSize(GetNumColorInfos);
	ValidateVectorSize(GetNumPlayerColorInfos);
	ValidateVectorSize(getNumEntityEventInfos);
	ValidateVectorSize(getNumMultiUnitFormationInfos);
	ValidateVectorSize(getNumTerrainInfos);
	ValidateVectorSize(getNumResourceClassInfos);
	ValidateVectorSize(getNumResourceInfos);
	ValidateVectorSize(getNumFeatureInfos);
	ValidateVectorSize(getNumCivilizationInfos);
	ValidateVectorSize(getNumMinorCivInfos);
	ValidateVectorSize(getNumLeaderHeadInfos);
	ValidateVectorSize(getNumTraitInfos);
	ValidateVectorSize(getNumUnitInfos);
	ValidateVectorSize(getNumSpecialUnitInfos);
	ValidateVectorSize(getNumVoteSourceInfos);
	ValidateVectorSize(getNumUnitCombatClassInfos);

	ValidateCount(gc.getUnitAIInfo().size);


	ValidateVectorSize(getNumGameOptionInfos);
	ValidateVectorSize(getNumMPOptionInfos);

	ValidateCount(gc.getPlayerOptionInfo().size);
	ValidateCount(gc.getYieldInfo().size);

	ValidateVectorSize(getNumRouteInfos);
	ValidateVectorSize(getNumImprovementInfos);
	ValidateVectorSize(getNumBuildInfos);
	ValidateVectorSize(getNumHandicapInfos);
	ValidateVectorSize(getNumGameSpeedInfos);
	ValidateVectorSize(getNumProcessInfos);
	ValidateVectorSize(getNumVoteInfos);
	ValidateVectorSize(getNumProjectInfos);
	ValidateVectorSize(getNumBuildingClassInfos);
	ValidateVectorSize(getNumBuildingInfos);
	ValidateVectorSize(getNumUnitClassInfos);
	//ValidateVectorSize(getNumActionInfos);	//Action Infos are generated as a post process.

	ValidateCount(gc.getMissionInfo().size);
	ValidateCount(gc.getControlInfo().size);
	ValidateCount(gc.getCommandInfo().size);

	ValidateVectorSize(getNumAutomateInfos);
	ValidateVectorSize(getNumPromotionInfos);
	ValidateVectorSize(getNumSpecialistInfos);
	ValidateVectorSize(getNumEconomicAIStrategyInfos);
	ValidateVectorSize(getNumCitySpecializationInfos);
	ValidateVectorSize(getNumTacticalMoveInfos);
	ValidateVectorSize(getNumMilitaryAIStrategyInfos);
	ValidateVectorSize(getNumAIGrandStrategyInfos);
	ValidateVectorSize(getNumAICityStrategyInfos);
	ValidateVectorSize(getNumPolicyInfos);
	ValidateVectorSize(getNumPolicyBranchInfos);
	ValidateVectorSize(getNumTechInfos);
	ValidateVectorSize(getNumEraInfos);
	ValidateVectorSize(getNumHurryInfos);
	ValidateVectorSize(getNumEmphasisInfos);
	ValidateVectorSize(getNumVictoryInfos);

	// The domains are a special case in that the contents must match a populated enum exactly.
#define ValidateDomain(domain) { CvDomainInfo* pkDomainInfo; if (GC.getNumUnitDomainInfos() <= (int)domain || (pkDomainInfo = GC.getUnitDomainInfo(domain)) == NULL || strcmp(pkDomainInfo->GetType(), #domain) != 0) bError = true; }

	ValidateDomain(DOMAIN_SEA);
	ValidateDomain(DOMAIN_AIR);
	ValidateDomain(DOMAIN_LAND);
	ValidateDomain(DOMAIN_IMMOBILE);
	ValidateDomain(DOMAIN_HOVER);

	if(bError)
	{
		LogMsg("**** VALIDATION FAILED *****");
	}
	else
	{
		LogMsg("**** Validation Success *****");
	}

	return !bError;
}

//------------------------------------------------------------------------------------------------------
//
//  FUNCTION:   LoadPostGlobalsGlobalDefines()
//
//  PURPOSE :   This function assumes that the LoadGlobalDefines function has already been called
//							it then loads the few global defines that needed to reference a global variable that
//							hadn't been loaded in prior to the SetGlobalDefines call
//
//------------------------------------------------------------------------------------------------------
bool CvDllDatabaseUtility::LoadGlobalDefines()
{
	GC.cacheGlobals();
	return true;
}

//
// Globals which must be loaded before the main menus.
// Don't put anything in here unless it has to be loaded before the main menus,
// instead try to load things in LoadPostMenuGlobals()
//
bool CvDllDatabaseUtility::UpdatePlayableCivilizationCounts()
{
	cvStopWatch kPerfTest("UpdatePlayableCivilizationCounts", "xml-perf.log");

	int numPlayableCivilizations = 0;
	int numAIPlayableCivilizations = 0;

	// Check Playables
#ifdef AUI_WARNING_FIXES
	for (uint i = 0; i < GC.getNumCivilizationInfos(); ++i)
#else
	for(int i = 0; i < GC.getNumCivilizationInfos(); ++i)
#endif
	{
		CvCivilizationInfo* pkCivilization = GC.getCivilizationInfo((CivilizationTypes) i);
		if(pkCivilization)
		{
			if(pkCivilization->isPlayable())
				numPlayableCivilizations++;

			if(pkCivilization->isAIPlayable())
				numAIPlayableCivilizations++;
		}

		GC.getNumPlayableCivilizationInfos() = numPlayableCivilizations;
		GC.getNumAIPlayableCivilizationInfos() = numAIPlayableCivilizations;
	}

	return true;
}

//------------------------------------------------------------------------------------------------------
//
//  FUNCTION:   SetGlobalActionInfo(CvActionInfo** ppActionInfo, int* iNumVals)
//
//  PURPOSE :   Takes the szTagName parameter and if it exists in the xml it loads the ppActionInfo
//				with the value under it and sets the value of the iNumVals parameter to the total number
//				of occurances of the szTagName tag in the xml.
//
//------------------------------------------------------------------------------------------------------
bool CvDllDatabaseUtility::SetGlobalActionInfo()
{
	cvStopWatch kPerfTest("SetGlobalActionInfo", "xml-perf.log");
	LogMsg("SetGlobalActionInfo\n");

	typedef std::vector<CvActionInfo*> ActionInfoVector;
	ActionInfoVector& actionInfos = GC.getActionInfo();

	//First, clear out action info data
	for(ActionInfoVector::iterator it = actionInfos.begin(); it != actionInfos.end(); ++it)
	{
		CvActionInfo* pActionInfo = (*it);
		delete pActionInfo;
	}
	actionInfos.clear();

#ifdef AUI_WARNING_FIXES
	const uint iNumMissionTypes = CvTypes::getNUM_MISSION_TYPES();
#else
	const int iNumMissionTypes = CvTypes::getNUM_MISSION_TYPES();
#endif

	//Verify action counts
	if(!(NUM_INTERFACEMODE_TYPES > 0))
	{
		LogMsg("NUM_INTERFACE_TYPES is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(GC.getNumBuildInfos() > 0))
	{
		LogMsg("GC.getNumBuildInfos() is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(GC.getNumPromotionInfos() > 0))
	{
		LogMsg("GC.getNumPromotionInfos() is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(GC.getNumSpecialistInfos() > 0))
	{
		LogMsg("GC.getNumSpecialistInfos() is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(NUM_CONTROL_TYPES > 0))
	{
		LogMsg("NUM_CONTROL_TYPES is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(GC.getNumAutomateInfos() > 0))
	{
		LogMsg("GC.getNumAutomateInfos() is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(NUM_COMMAND_TYPES > 0))
	{
		LogMsg("NUM_COMMAND_TYPES is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}
	if(!(iNumMissionTypes > 0))
	{
		LogMsg("NUM_MISSION_TYPES is not greater than zero in CvDllDatabaseUtility::SetGlobalActionInfo.");
	}

	int iEstimatedNumActionInfos =
	    NUM_INTERFACEMODE_TYPES +
	    GC.getNumBuildInfos() +
	    GC.getNumPromotionInfos() +
	    GC.getNumSpecialistInfos() +
	    NUM_CONTROL_TYPES +
	    NUM_COMMAND_TYPES +
	    GC.getNumAutomateInfos() +
	    iNumMissionTypes;

	int* piBuffer = FNEW(int[iEstimatedNumActionInfos * 4], c_eCiv5GameplayDLL, 0);
	memset(piBuffer,0, sizeof(int) * iEstimatedNumActionInfos * 4);

	int* piIndexList = piBuffer + iEstimatedNumActionInfos * 0;				//FNEW(int[iNumActionInfos], c_eCiv5GameplayDLL, 0);
	int* piPriorityList = piBuffer + iEstimatedNumActionInfos * 1;			//FNEW(int[iNumActionInfos], c_eCiv5GameplayDLL, 0);
	int* piActionInfoTypeList = piBuffer + iEstimatedNumActionInfos * 2;	//FNEW(int[iNumActionInfos], c_eCiv5GameplayDLL, 0);
	int* piOrderedIndex = piBuffer + iEstimatedNumActionInfos * 3;			//FNEW(int[iNumActionInfos], c_eCiv5GameplayDLL, 0);


	//Gather all available infos, checking for NULL entries as they may have been removed.
#ifdef AUI_WARNING_FIXES
	uint iTotalActionInfoCount = 0;
	uint i = 0;
#else
	int iTotalActionInfoCount = 0;
	int i = 0;
#endif
	for(i=0; i<NUM_COMMAND_TYPES; i++)
	{
		CvCommandInfo* commandInfo = GC.getCommandInfo((CommandTypes)i);
		if(commandInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = commandInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_COMMAND;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<NUM_INTERFACEMODE_TYPES; i++)
	{
		CvInterfaceModeInfo* interfaceInfo = GC.getInterfaceModeInfo((InterfaceModeTypes)i);
		if(interfaceInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = interfaceInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_INTERFACEMODE;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<GC.getNumBuildInfos(); i++)
	{
		CvBuildInfo* buildInfo = GC.getBuildInfo((BuildTypes)i);
		if(buildInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = buildInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_BUILD;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<GC.getNumPromotionInfos(); i++)
	{
		CvPromotionEntry* promotionEntry = GC.getPromotionInfo((PromotionTypes)i);
		if(promotionEntry)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = promotionEntry->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_PROMOTION;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<GC.getNumSpecialistInfos(); i++)
	{
		CvSpecialistInfo* specialistInfo = GC.getSpecialistInfo((SpecialistTypes)i);
		if(specialistInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = specialistInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_SPECIALIST;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<NUM_CONTROL_TYPES; i++)
	{
		CvControlInfo* controlInfo = GC.getControlInfo((ControlTypes)i);
		if(controlInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = controlInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_CONTROL;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<GC.getNumAutomateInfos(); i++)
	{
		CvAutomateInfo* automateInfo = GC.getAutomateInfo(i);
		if(automateInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = automateInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_AUTOMATE;
			iTotalActionInfoCount++;
		}
	}

	for(i=0; i<iNumMissionTypes; i++)
	{
		CvMissionInfo* missionInfo = GC.getMissionInfo((MissionTypes)i);
		if(missionInfo)
		{
			piIndexList[iTotalActionInfoCount] = i;
			piPriorityList[iTotalActionInfoCount] = missionInfo->getOrderPriority();
			piActionInfoTypeList[iTotalActionInfoCount] = ACTIONSUBTYPE_MISSION;
			iTotalActionInfoCount++;
		}
	}

	//Preallocate
	actionInfos.reserve(iTotalActionInfoCount);

	//Sort and add action infos.
	orderHotkeyInfo(&piOrderedIndex, piPriorityList, iTotalActionInfoCount);
	for(i = 0; i < iTotalActionInfoCount; i++)
	{
		CvActionInfo* pActionInfo = FNEW(CvActionInfo, c_eCiv5GameplayDLL, 0);
		CvAssert(piIndexList[piOrderedIndex[i]] != -1);

		pActionInfo->setOriginalIndex(piIndexList[piOrderedIndex[i]]);
		pActionInfo->setSubType((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]]);
		if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_COMMAND)
		{
			GC.getCommandInfo((CommandTypes)piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_INTERFACEMODE)
		{
			GC.getInterfaceModeInfo((InterfaceModeTypes)piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_BUILD)
		{
			GC.getBuildInfo((BuildTypes)piIndexList[piOrderedIndex[i]])->setMissionType(GC.getInfoTypeForString("MISSION_BUILD"));
			GC.getBuildInfo((BuildTypes)piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_PROMOTION)
		{
			CvPromotionEntry* pkEntry = GC.getPromotionInfo((PromotionTypes)piIndexList[piOrderedIndex[i]]);

			pkEntry->SetCommandType(GC.getInfoTypeForString("COMMAND_PROMOTION"));
			pkEntry->setActionInfoIndex(i);
			CvString strHotKey = pkEntry->CreateHotKeyFromDescription(pkEntry->getHotKey(), pkEntry->isShiftDown(), pkEntry->isAltDown(), pkEntry->isCtrlDown());
			pkEntry->setHotKeyDescription(pkEntry->GetDescription(), GC.getCommandInfo((CommandTypes)(pkEntry->GetCommandType()))->GetDescription(), strHotKey);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_SPECIALIST)
		{
			CvSpecialistInfo* pkSpecialist = GC.getSpecialistInfo((SpecialistTypes)piIndexList[piOrderedIndex[i]]);

			pkSpecialist->setMissionType(GC.getInfoTypeForString("MISSION_JOIN"));
			pkSpecialist->setActionInfoIndex(i);
			CvString strHotKey = pkSpecialist->CreateHotKeyFromDescription(pkSpecialist->getHotKey(), pkSpecialist->isShiftDown(), pkSpecialist->isAltDown(), pkSpecialist->isCtrlDown());
			pkSpecialist->setHotKeyDescription(pkSpecialist->GetDescription(), GC.getMissionInfo((MissionTypes)(pkSpecialist->getMissionType()))->GetDescription(), strHotKey);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_CONTROL)
		{
			GC.getControlInfo((ControlTypes)piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_AUTOMATE)
		{
			GC.getAutomateInfo(piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}
		else if((ActionSubTypes)piActionInfoTypeList[piOrderedIndex[i]] == ACTIONSUBTYPE_MISSION)
		{
			GC.getMissionInfo((MissionTypes)piIndexList[piOrderedIndex[i]])->setActionInfoIndex(i);
		}

		GC.getActionInfo().push_back(pActionInfo);
	}

	SAFE_DELETE_ARRAY(piBuffer);
// 	SAFE_DELETE_ARRAY(piOrderedIndex);
// 	SAFE_DELETE_ARRAY(piIndexList);
// 	SAFE_DELETE_ARRAY(piPriorityList);
// 	SAFE_DELETE_ARRAY(piActionInfoTypeList);

	return true;
}


//
// helper sort predicate
//
struct OrderIndex
{
	int m_iPriority;
	int m_iIndex;
};
bool sortHotkeyPriority(const OrderIndex& orderIndex1, const OrderIndex& orderIndex2)
{
	return (orderIndex1.m_iPriority > orderIndex2.m_iPriority);
}

template <class T>
void CvDllDatabaseUtility::orderHotkeyInfo(int** ppiSortedIndex, T* pHotkeyInfos, int iLength)
{
	int iI;
	int* piSortedIndex;
	std::vector<OrderIndex> viOrderPriority;

	viOrderPriority.resize(iLength);
	piSortedIndex = *ppiSortedIndex;

	// set up vector
	for(iI=0; iI<iLength; iI++)
	{
		viOrderPriority[iI].m_iPriority = pHotkeyInfos[iI].getOrderPriority();
		viOrderPriority[iI].m_iIndex = iI;
	}

	// sort the array
	std::sort(viOrderPriority.begin(), viOrderPriority.end(), sortHotkeyPriority);

	// insert new order into the array to return
	for(iI=0; iI<iLength; iI++)
	{
		piSortedIndex[iI] = viOrderPriority[iI].m_iIndex;
	}
}

void CvDllDatabaseUtility::orderHotkeyInfo(int** ppiSortedIndex, int* pHotkeyIndex, int iLength)
{
	int iI;
	int* piSortedIndex;
	std::vector<OrderIndex> viOrderPriority;

	viOrderPriority.resize(iLength);
	piSortedIndex = *ppiSortedIndex;

	// set up vector
	for(iI=0; iI<iLength; iI++)
	{
		viOrderPriority[iI].m_iPriority = pHotkeyIndex[iI];
		viOrderPriority[iI].m_iIndex = iI;
	}

	// sort the array
	std::sort(viOrderPriority.begin(), viOrderPriority.end(), sortHotkeyPriority);

	// insert new order into the array to return
	for(iI=0; iI<iLength; iI++)
	{
		piSortedIndex[iI] = viOrderPriority[iI].m_iIndex;
	}
}

//------------------------------------------------------------------------------
//
// PRIVATE FUNCTIONS
//
//
// for logging
//
void CvDllDatabaseUtility::LogMsg(const char* format, ...) const
{
	const size_t kBuffSize = 1024;
	static char buf[kBuffSize];
	const uint uiFlags = 0;    // Default (0) is to not write to console and to time stamp

	va_list vl;
	va_start(vl,format);
	vsprintf_s(buf, format, vl);
	va_end(vl);

	LOGFILEMGR.GetLog("xml.log", uiFlags)->Msg(buf);
}

