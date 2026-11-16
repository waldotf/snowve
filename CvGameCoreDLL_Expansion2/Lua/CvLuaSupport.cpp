/*	-------------------------------------------------------------------------------------------------------
	© 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
//+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//!	 \file		CvLuaSupport.cpp
//!  \brief     Private implementation of the Gamecore Lua framework.
//!
//!		This file includes methods for registering game data w/ Lua.
//!
//+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
#include <CvGameCoreDLLPCH.h>
#include "CvLuaSupport.h"
#include "CvSentry.h"

// Bumped by ~CvUnit and ~CvCity. Lets the hook wrappers below tell whether the game core deleted
// anything while they had dropped the game core lock.
volatile unsigned int g_uiSnowveDeleteEpoch = 0;

namespace
{
// Every GameEvent call drops the game core lock (see the comment in each wrapper). When the
// caller is the UI thread (a UI script called a DLL function such as Game.CanHandleAction or
// city:CanTrain, which then fired a TestAll hook) and the game core is executing, the game core
// can run in the middle of that DLL function and delete the unit or city it is holding a raw
// pointer to. Diagnostics only: count those windows and the ones in which something was deleted.
struct UIHookWindow
{
	bool m_bTrack;
	unsigned int m_uiEpoch;
	const char* m_szName;
	UIHookWindow(const char* szName, bool bHadLock)
		: m_bTrack(bHadLock && !gDLL->IsGameCoreThread() && gDLL->IsGameCoreExecuting())
		, m_uiEpoch(g_uiSnowveDeleteEpoch)
		, m_szName(szName)
	{
		if(m_bTrack)
			CvSentry::IncrementCounter("lua.ui_hook_dropped_core_lock");
	}
	void Done() const
	{
		if(m_bTrack && m_uiEpoch != g_uiSnowveDeleteEpoch)
		{
			CvSentry::IncrementCounter("lua.ui_hook_core_deleted_objects");
			CvSentry::AddBreadcrumb("lua.ui_hook_core_deleted_objects", m_szName ? m_szName : "?");
		}
	}
};

// Suggested fix, off by default: GlobalDefines SNOWVE_UI_HOOK_GUARD = 1 turns it on.
// When the UI thread asks a TestAll/TestAny/Accumulator question while the game core is executing,
// skip the Lua listeners instead of dropping the game core lock to run them. The caller sees "no
// listeners" and keeps its default answer, so a UI screen can briefly show an option a listener would
// hide; real orders are checked again on the game core thread, so nothing desyncs. Plain hooks
// (CallHook) still run, since they are events rather than questions.
bool SkipUIThreadQuery()
{
	static int s_iGuard = -1;	// read once; a racing first read just reads the define twice
	if(s_iGuard < 0)
		s_iGuard = GC.getDefineINT("SNOWVE_UI_HOOK_GUARD", false);
	if(s_iGuard <= 0 || gDLL->IsGameCoreThread() || !gDLL->IsGameCoreExecuting())
		return false;
	CvSentry::IncrementCounter("lua.ui_hook_skipped");
	return true;
}
}
#if defined(SNOWVE_SKIP_UNLISTENED_LUA_HOOKS)
// GameEvents nothing in this mod listens to (no GameEvents.<Name> in any .lua in the repo, EUI or IGE).
// Every GameEvent call releases the game core lock, listeners or not, so each of these let the other
// thread run in the middle of the DLL function that fired it -- the UI thread inside game logic, or the
// game core inside a DLL function the UI called (CanStartMission per mission action in
// Game.CanHandleAction, CityCanTrain per item in a production list, ...). With no listeners the call
// does nothing else, so returning "no listeners" up front changes no behaviour.
// Kept in strcmp order for the binary search. tests/check_skipped_hooks.py reads the names between the
// BEGIN/END markers and fails if a script starts listening to one; remove it here before adding one.
static const char* const s_aszUnlistenedLuaHooks[] =
{
	// SKIPPED_LUA_HOOKS_BEGIN
	"CanDeclareWar",
	"CanDisplaceCivilian",
	"CanLoadAt",
	"CanParadropFrom",
	"CanRaze",
	"CanRazeOverride",
	"CanRebaseInCity",
	"CanRebaseTo",
	"CanSaveUnit",
	"CanStartMission",
	"CircumnavigatedGlobe",
	"CityBuildingsIsBuildingSellable",
	"CityCanAcquirePlot",
	"CityCanBuyAnyPlot",
	"CityCanBuyPlot",
	"CityCanConstruct",
	"CityCanCreate",
	"CityCanMaintain",
	"CityCanPrepare",
	"CityCanTrain",
	"CityConvertsReligion",
	"CityCreated",
	"CityStrategyCanActivate",
	"DeclareWar",
	"EconomicStrategyCanActivate",
	"EndTurnTimerPause",
	"EndTurnTimerReset",
	"GameCoreTestVictory",
	"GatherPerTurnReplayStats",
	"GetFounderBenefitsReligion",
	"GetReligionToFound",
	"GetReligionToSpread",
	"GetScenarioDiploModifier1",
	"GetScenarioDiploModifier2",
	"GetScenarioDiploModifier3",
	"GoodyHutCanResearch",
	"GoodyHutTechResearched",
	"IsAbleToMakePeace",
	"MakePeace",
	"MilitaryStrategyCanActivate",
	"MinorAlliesChanged",
	"MinorFriendsChanged",
	"NaturalWonderDiscovered",
	"NuclearDetonation",
	"PantheonFounded",
	"ParadropAt",
	"PlayerAdoptPolicyBranch",
	"PlayerCanAdoptPolicy",
	"PlayerCanAdoptPolicyBranch",
	"PlayerCanConstruct",
	"PlayerCanCreate",
	"PlayerCanEverResearch",
	"PlayerCanFoundPantheon",
	"PlayerCanFoundReligion",
	"PlayerCanMaintain",
	"PlayerCanPrepare",
	"PlayerCanResearch",
	"PlayerCanTrain",
	"PlayerPreAIUnitUpdate",
	"SetAlly",
	"TeamMeet",
	"TeamSetEra",
	"UiDiploEvent",
	"UnitGetSpecialExploreTarget",
	"UnitKilledInCombat",
	"UnitPrekill",
	"UnitPromoted",
	"UnitSetXY",
	// SKIPPED_LUA_HOOKS_END
};

static bool IsUnlistenedLuaHook(const char* szName)
{
	if(szName == NULL)
		return false;
	int iLow = 0;
	int iHigh = (int)(sizeof(s_aszUnlistenedLuaHooks) / sizeof(s_aszUnlistenedLuaHooks[0])) - 1;
	while(iLow <= iHigh)
	{
		const int iMid = (iLow + iHigh) / 2;
		const int iCmp = strcmp(szName, s_aszUnlistenedLuaHooks[iMid]);
		if(iCmp == 0)
			return true;
		if(iCmp < 0)
			iHigh = iMid - 1;
		else
			iLow = iMid + 1;
	}
	return false;
}
#else
static bool IsUnlistenedLuaHook(const char*) { return false; }
#endif

#include "CvLuaEnums.h"
#include "CvLuaFractal.h"
#include "CvLuaGameInfo.h"
#include "CvLuaMap.h"
#include "CvLuaGame.h"
#include "CvLuaPlayer.h"
#include "CvLuaTeam.h"

//------------------------------------------------------------------------------
// Utility methods
//------------------------------------------------------------------------------
bool luaL_optbool(lua_State* L, int idx, bool bdefault)
{
	if(lua_isnoneornil(L, idx))
	{
		return bdefault;
	}
	else
	{
		return (bool)lua_toboolean(L, idx);
	}
}

//------------------------------------------------------------------------------
void LuaSupport::RegisterScriptData(lua_State* L)
{
	CvLuaEnums::Register(L);
	CvLuaFractal::Register(L);
	CvLuaGameInfo::Register(L);
	CvLuaMap::Register(L);
	CvLuaGame::Register(L);
	CvLuaPlayer::Register(L);
	CvLuaTeam::Register(L);
}

//------------------------------------------------------------------------------
void LuaSupport::DumpCallStack(lua_State* L)
{
	for(int i = 1; i < 10; ++i)
	{
		lua_Debug ar;
		if(lua_getstack(L, i, &ar))
		{
			lua_getinfo(L, "Sl", &ar);
			if(ar.currentline > 0)
			{
				FStringFixedBuffer(szTemp, 512);
				szTemp.Format("%s:%d\n", (ar.source)?ar.source:"", ar.currentline);
				OutputDebugString(szTemp.c_str());
			}
		}
	}
}

//------------------------------------------------------------------------------
bool LuaSupport::CallHook(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	UIHookWindow kWindow(szName, bHadLock);
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallHook(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	kWindow.Done();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallTestAll(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	if(SkipUIThreadQuery())
		return false;	// as if nothing listens
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	UIHookWindow kWindow(szName, bHadLock);
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallTestAll(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	kWindow.Done();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallTestAny(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	if(SkipUIThreadQuery())
		return false;	// as if nothing listens
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	UIHookWindow kWindow(szName, bHadLock);
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallTestAny(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	kWindow.Done();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallAccumulator(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, int& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	if(SkipUIThreadQuery())
		return false;	// as if nothing listens
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	UIHookWindow kWindow(szName, bHadLock);
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallAccumulator(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	kWindow.Done();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallAccumulator(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, float& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	if(SkipUIThreadQuery())
		return false;	// as if nothing listens
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	UIHookWindow kWindow(szName, bHadLock);
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallAccumulator(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	kWindow.Done();
	return bResult;
}

//------------------------------------------------------------------------------
