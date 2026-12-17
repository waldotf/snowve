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
#include "CvLuaEnums.h"
#include "CvLuaFractal.h"
#include "CvLuaGameInfo.h"
#include "CvLuaMap.h"
#include "CvLuaGame.h"
#include "CvLuaPlayer.h"
#include "CvLuaTeam.h"

#ifdef SKIRM_SKIP_UNLISTENED_LUA_HOOKS
// GameEvents nothing in this mod listens to: no GameEvents.<Name> in any .lua of the repo, and none in the game's
// own or DLC scripts outside scenarios. Every GameEvent call below releases the game core lock, listeners or not,
// so each of these let the UI thread run in the middle of the game logic that fired it (a unit's death, a step,
// a promotion), or let the game core run in the middle of a DLL function the UI called (CanStartMission,
// CityCanTrain, ...), which can then hold a unit or city the game core has deleted. With no listeners the call
// does nothing else, so answering "no listeners" up front changes no behaviour.
// Taken from Snowve (snowve-dev fb5ab0f0), with this mod's own list of events.
// Kept in strcmp order for the binary search. tests/check_skipped_hooks.py reads the names between the
// BEGIN/END markers, checks the order and fails if a script listens to one: remove it here before adding a listener.
static const char* const s_aszUnlistenedLuaHooks[] =
{
	// SKIPPED_LUA_HOOKS_BEGIN
	"CanDeclareWar",
	"CanDisplaceCivilian",
	"CanHaveAnyUpgrade",
	"CanHaveUpgrade",
	"CanLoadAt",
	"CanParadropFrom",
	"CanRaze",
	"CanRazeOverride",
	"CanRebaseInCity",
	"CanRebaseTo",
	"CanSaveUnit",
	"CannotParadropFrom",
	"CircumnavigatedGlobe",
	"CityBoughtPlot",
	"CityBuildingsIsBuildingSellable",
	"CityCanAcquirePlot",
	"CityCanBuyAnyPlot",
	"CityCanBuyPlot",
	"CityCanCreate",
	"CityCanMaintain",
	"CityCanPrepare",
	"CityCanTrain",
	"CityCreated",
	"CityStrategyCanActivate",
	"DeclareWar",
	"EconomicStrategyCanActivate",
	"EndTurnTimerPause",
	"EndTurnTimerReset",
	"GameCoreTestVictory",
	"GameCoreUpdateBegin",
	"GameCoreUpdateEnd",
	"GatherPerTurnReplayStats",
	"GetFounderBenefitsReligion",
	"GetReligionToFound",
	"GetReligionToSpread",
	"GetScenarioDiploModifier1",
	"GetScenarioDiploModifier2",
	"GetScenarioDiploModifier3",
	"GoodyHutCanResearch",
	"GoodyHutTechResearched",
	"GreatPersonExpended",
	"IsAbleToMakePeace",
	"MakePeace",
	"MilitaryStrategyCanActivate",
	"MinorAlliesChanged",
	"MinorFriendsChanged",
	"NaturalWonderDiscovered",
	"NuclearDetonation",
	"ParadropAt",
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
	"RebaseTo",
	"SetAlly",
	"SkirmConcedeStateChanged",
	"TeamMeet",
	"UiDiploEvent",
	"UnitGetSpecialExploreTarget",
	"UnitPromoted",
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
#ifdef AUI_WARNING_FIXES
bool LuaSupport::CallHook(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, bool& value)
#else
bool LuaSupport::CallHook(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
#endif
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallHook(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	return bResult;
}

//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
bool LuaSupport::CallTestAll(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, bool& value)
#else
bool LuaSupport::CallTestAll(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
#endif
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallTestAll(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	return bResult;
}

//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
bool LuaSupport::CallTestAny(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, bool& value)
#else
bool LuaSupport::CallTestAny(ICvEngineScriptSystem1* pkScriptSystem, const char* szName, ICvEngineScriptSystemArgs1* args, bool& value)
#endif
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallTestAny(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallAccumulator(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, int& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallAccumulator(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	return bResult;
}

//------------------------------------------------------------------------------
bool LuaSupport::CallAccumulator(_In_ ICvEngineScriptSystem1* pkScriptSystem, _In_z_ const char* szName, _In_opt_ ICvEngineScriptSystemArgs1* args, float& value)
{
	if(IsUnlistenedLuaHook(szName))
		return false;	// nothing listens; see s_aszUnlistenedLuaHooks
	// Must release our lock so that if the main thread has the Lua lock and is waiting for the Game Core lock, we don't freeze
	bool bHadLock = gDLL->HasGameCoreLock();
	if(bHadLock)
		gDLL->ReleaseGameCoreLock();
	bool bResult = pkScriptSystem->CallAccumulator(szName, args, value);
	if(bHadLock)
		gDLL->GetGameCoreLock();
	return bResult;
}

//------------------------------------------------------------------------------
