/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvGlobals.h"
#include "ICvDLLUserInterface.h"
#include "Win32/FDebugHelper.h"
#include "CvDllContext.h"
#include "CvSkirmDesyncReport.h"
#ifdef SKIRM_MP_DIAGNOSTICS
#include "CvSkirmMpDiagnostics.h"
#endif
#ifdef AUI_MINIDUMPS
#include <windows.h>
#endif

// must be included after all other headers
#include "LintFree.h"

#ifdef SKIRM_EXE_PATCHES
void SnowveInstallExePatches();	// CvSnowveExePatches.cpp: guards in the game executable
#endif
void MalrosSyncMapScripts(HMODULE hModule);	// CvDllDatabaseUtility.cpp: copies Maps\<pack>\ into Assets\Maps\<pack>\

//------------------------------------------------------------------------------
extern "C" ICvGameContext1* DllGetGameContext()
{
	return CvDllGameContext::GetSingleton();
}
//------------------------------------------------------------------------------
BOOL APIENTRY DllMain(HANDLE hModule,
                      DWORD  ul_reason_for_call,
                      LPVOID)
{
	switch(ul_reason_for_call)
	{
	case DLL_PROCESS_ATTACH:
	{
		// The DLL is being loaded into the virtual address space of the current process as a result of the process starting up
		OutputDebugString("DLL_PROCESS_ATTACH\n");
		FDebugHelper::GetInstance().LoadSymbols((HMODULE)hModule);
#ifdef SKIRM_EXE_PATCHES
		SnowveInstallExePatches();	// before any game runs; see CvSnowveExePatches.cpp
#endif
		MalrosSyncMapScripts((HMODULE)hModule);	// as early as the DLL runs; see CvDllDatabaseUtility.cpp
#ifdef SKIRM_DESYNC_REPORT
		SkirmDesync::Init(hModule);
#endif
		// set timer precision
#ifdef CVASSERT_ENABLE
		MMRESULT iTimeSet = timeBeginPeriod(1);		// set timeGetTime and sleep resolution to 1 ms, otherwise it's 10-16ms
		DEBUG_VARIABLE(iTimeSet);
		CvAssertMsg(iTimeSet==TIMERR_NOERROR, "failed setting timer resolution to 1 ms");
#else
		timeBeginPeriod(1);		// set timeGetTime and sleep resolution to 1 ms, otherwise it's 10-16ms
#endif
		CvDllGameContext::InitializeSingleton();
#ifdef SKIRM_MP_DIAGNOSTICS
#ifdef AUI_MINIDUMPS
		SetUnhandledExceptionFilter(CustomFilter);
#endif
#endif
	}
	break;
	case DLL_THREAD_ATTACH:
		OutputDebugString("DLL_THREAD_ATTACH\n");
		break;
	case DLL_THREAD_DETACH:
		OutputDebugString("DLL_THREAD_DETACH\n");
		break;
	case DLL_PROCESS_DETACH:
		OutputDebugString("DLL_PROCESS_DETACH\n");
		timeEndPeriod(1);
		CvDllGameContext::DestroySingleton();
		GC.setDLLIFace(NULL);
		break;
	}

	return TRUE;	// success
}
