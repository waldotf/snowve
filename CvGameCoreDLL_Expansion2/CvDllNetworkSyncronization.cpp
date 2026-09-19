/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvDllNetworkSyncronization.h"
#include "CvDllContext.h"
#include "CvCity.h"
#include "CvPlayer.h"
#include "CvPlot.h"
#include "CvUnit.h"
#include "CvSentry.h"

// Sync*() is how the EXE asks this DLL for full object state. These once raised one Sentry event each,
// on the theory that implies a resync -- wrong: ~1600/day per source, all three in lockstep. It is
// routine traffic. Now breadcrumb + counter only; the per-game totals ship on the game-over event.
#ifdef SNOWVE_SENTRY_MONITORING
// The unit/plot/player sync-check sets are unlocked std::sets the game core inserts into and erases from
// (only cities got a lock). If the EXE ever calls Sync*() while the game core is running on its own
// thread, those iterations race unit creation and deletion. Report once per session if it happens.
static void SentryNoteSyncThread(const char* pszName)
{
	if(gDLL->IsGameCoreThread() || !gDLL->IsGameCoreExecuting())
		return;
	CvSentry::IncrementCounter("sync.concurrent_with_game_core");
	static volatile LONG s_lReported = 0;
	if(InterlockedExchange(&s_lReported, 1) == 0)
	{
		const char* pTags[] = { "sync_call", pszName, NULL };
		CvSentry::CaptureMessage("warning", "Sync check ran while the game core was executing", pTags);
	}
}

#define SNOWVE_RESYNC_EVENT(name) \
	do { \
		CvSentry::AddBreadcrumb("sync", name); \
		CvSentry::IncrementCounter(name); \
		SentryNoteSyncThread(name); \
	} while(0)
#else
#define SNOWVE_RESYNC_EVENT(name) ((void)0)
#endif


CvDllNetworkSyncronization::CvDllNetworkSyncronization()
{
}
//------------------------------------------------------------------------------
CvDllNetworkSyncronization::~CvDllNetworkSyncronization()
{
}
//------------------------------------------------------------------------------
void* CvDllNetworkSyncronization::QueryInterface(GUID guidInterface)
{
	if(guidInterface == ICvUnknown::GetInterfaceId() ||
	        guidInterface == ICvNetworkSyncronization1::GetInterfaceId())
	{
		return this;
	}

	return NULL;
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::Destroy()
{
	// Do nothing.
	// This is a static class whose instance is managed externally.
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::operator delete(void* p)
{
	CvDllGameContext::Free(p);
}
//------------------------------------------------------------------------------
void* CvDllNetworkSyncronization::operator new(size_t bytes)
{
	return CvDllGameContext::Allocate(bytes);
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::ClearCityDeltas()
{
	FSerialization::ClearCityDeltas();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::ClearPlayerDeltas()
{
	FSerialization::ClearPlayerDeltas();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::ClearPlotDeltas()
{
	FSerialization::ClearPlotDeltas();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::ClearRandomDeltas()
{
	GC.getGame().getJonRand().clearCallstacks();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::ClearUnitDeltas()
{
	FSerialization::ClearUnitDeltas();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::SyncCities()
{
	SNOWVE_RESYNC_EVENT("SyncCities");
	FSerialization::SyncCities();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::SyncPlayers()
{
	SNOWVE_RESYNC_EVENT("SyncPlayers");
	FSerialization::SyncPlayer();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::SyncPlots()
{
	SNOWVE_RESYNC_EVENT("SyncPlots");
	FSerialization::SyncPlots();
}
//------------------------------------------------------------------------------
void CvDllNetworkSyncronization::SyncUnits()
{
	SNOWVE_RESYNC_EVENT("SyncUnits");
	FSerialization::SyncUnits();
}
//------------------------------------------------------------------------------