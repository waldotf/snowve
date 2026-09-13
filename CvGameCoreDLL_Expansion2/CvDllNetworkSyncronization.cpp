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

// The EXE compares calculateSyncChecksum() results between clients and decides on its own, outside
// this DLL, whether a resync is needed -- there is no direct "a resync just happened" callback into
// CvGameCoreDLL_Expansion2. These Sync*() entry points (as opposed to the Clear*Deltas() ones, which
// fire routinely every turn) are the closest DLL-side proxy available: they are how the EXE asks this
// DLL to hand over full object state, which is what a resync needs. Treat SNOWVE_RESYNC_EVENT firing
// far more than "rare" as a signal this assumption needs rechecking against the SDK's
// ICvNetworkSyncronization1 documentation, not as ground truth on its own.
#ifdef SNOWVE_SENTRY_MONITORING
#define SNOWVE_RESYNC_EVENT(name) \
	do { \
		const char* pTags[] = { "resync.source", name, NULL }; \
		CvSentry::CaptureMessage("warning", "Multiplayer resync: " name " requested full state", pTags); \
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