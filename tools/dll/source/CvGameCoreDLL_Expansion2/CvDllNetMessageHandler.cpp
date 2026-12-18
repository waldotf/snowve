/*	-------------------------------------------------------------------------------------------------------
	� 1991-2012 Take-Two Interactive Software and its subsidiaries.  Developed by Firaxis Games.  
	Sid Meier's Civilization V, Civ, Civilization, 2K Games, Firaxis Games, Take-Two Interactive Software 
	and their respective logos are all trademarks of Take-Two interactive Software, Inc.  
	All other marks and trademarks are the property of their respective owners.  
	All rights reserved. 
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "NativeExtraCivs.h"
#include "CvDllNetMessageHandler.h"
#include "CvDllContext.h"

#include "CvDiplomacyAI.h"
#include "CvTypes.h"
#include "CvGameCoreUtils.h"
#ifdef SKIRM_CONCEDE
#include "CvSkirmConcede.h"
#endif
#include "CvSkirmDesyncReport.h"
#if defined(SKIRM_MP_DIAGNOSTICS) || defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#include "CvSkirmMpDiagnostics.h"

#ifdef SKIRM_OPTIMIZATIONS_9
static bool SkirmMpRejectIncomingUnitOrder(PlayerTypes ePlayer, int iUnitID, int iOrderType, const char* szRejectMsg)
{
	CvGame& game = GC.getGame();
	if(!game.isGameMultiPlayer())
	{
		return false;
	}

#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return false;
	}
#endif
	const CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if(kPlayer.isHuman() && CvSkirmMpDiagnostics::ShouldRejectTurnLoadingOrder())
	{
#ifdef SKIRM_MP_DIAGNOSTICS
		SkirmMpDiagLog(SKIRM_MP_DIAG_UNIT_ORDER, szRejectMsg, (int)ePlayer, iUnitID, iOrderType);
#endif
#ifdef SKIRM_OPTIMIZATIONS_8
		// Incoming unit orders must be applied identically on every client. ShouldRejectTurnLoadingOrder()
		// reads LOCAL turn-complete state (gDLL->HasReceivedTurnComplete), which can differ per client at the
		// moment this net message is processed. Dropping the order here applies the move on some clients but
		// not others -> units end up in different places -> OOS. The OUTGOING gate in
		// CvGame::selectionListGameNetMessage already prevents issuing orders during the turn-loading window,
		// so here we only log for diagnostics and never drop a transmitted order. Undef SKIRM_OPTIMIZATIONS_8
		// to restore the (asymmetric) incoming drop.
		return false;
#else
		return true;
#endif
	}

	return false;
}
#endif

#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
#define SKIRM_MP_DEDUPE_SLOTS_PER_PLAYER 48

struct SkirmMpIncomingOrderDedupeSlot
{
	int iUnitID;
	int iTurnSlice;
	int iOrderType;
	int iData1;
	int iData2;
	int iFlags;
	bool bShift;

	SkirmMpIncomingOrderDedupeSlot()
		: iUnitID(-1)
		, iTurnSlice(0)
		, iOrderType(-1)
		, iData1(-1)
		, iData2(-1)
		, iFlags(0)
		, bShift(false)
	{
	}
};

static SkirmMpIncomingOrderDedupeSlot s_aDedupeSlots[MAX_MAJOR_CIVS][SKIRM_MP_DEDUPE_SLOTS_PER_PLAYER];

void SkirmMpResetIncomingOrderDedupe()
{
	for(int iI = 0; iI < MAX_MAJOR_CIVS; ++iI)
	{
		for(int iJ = 0; iJ < SKIRM_MP_DEDUPE_SLOTS_PER_PLAYER; ++iJ)
		{
			s_aDedupeSlots[iI][iJ] = SkirmMpIncomingOrderDedupeSlot();
		}
	}
}

static SkirmMpIncomingOrderDedupeSlot* SkirmMpFindDedupeSlot(PlayerTypes ePlayer, int iUnitID)
{
	if(ePlayer < 0 || ePlayer >= MAX_MAJOR_CIVS)
	{
		return NULL;
	}

	SkirmMpIncomingOrderDedupeSlot* pEmptySlot = NULL;
	SkirmMpIncomingOrderDedupeSlot* pOldestSlot = NULL;

	for(int iJ = 0; iJ < SKIRM_MP_DEDUPE_SLOTS_PER_PLAYER; ++iJ)
	{
		SkirmMpIncomingOrderDedupeSlot& kSlot = s_aDedupeSlots[ePlayer][iJ];
		if(kSlot.iUnitID == iUnitID)
		{
			return &kSlot;
		}

		if(kSlot.iUnitID == -1 && pEmptySlot == NULL)
		{
			pEmptySlot = &kSlot;
		}

		if(kSlot.iUnitID != -1 && (pOldestSlot == NULL || kSlot.iTurnSlice < pOldestSlot->iTurnSlice))
		{
			pOldestSlot = &kSlot;
		}
	}

	if(pEmptySlot != NULL)
	{
		return pEmptySlot;
	}

	return pOldestSlot;
}

static bool SkirmMpRejectDuplicateIncomingOrder(PlayerTypes ePlayer, int iUnitID, int iOrderType, int iData1, int iData2, int iFlags, bool bShift)
{
	CvGame& game = GC.getGame();
	if(!game.skirmMpIsSimultaneousMpTurns())
	{
		return false;
	}

	if(ePlayer < 0 || ePlayer >= MAX_MAJOR_CIVS)
	{
		return false;
	}

	const CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if(!kPlayer.isHuman())
	{
		return false;
	}

	SkirmMpIncomingOrderDedupeSlot* pSlot = SkirmMpFindDedupeSlot(ePlayer, iUnitID);
	if(pSlot == NULL)
	{
		return false;
	}

	const int iSlice = game.getTurnSlice();
	const bool bHasPriorOrder = (pSlot->iUnitID == iUnitID);

	if(bHasPriorOrder)
	{
		if(pSlot->iTurnSlice == iSlice)
		{
#ifdef SKIRM_MP_DIAGNOSTICS
			CvSkirmMpDiagnostics::GetInstance().CountDedupeReject("REJECTED_DUPLICATE_SLICE");
			SkirmMpDiagLog(SKIRM_MP_DIAG_UNIT_ORDER, "REJECTED_DUPLICATE_SLICE", (int)ePlayer, iUnitID, iOrderType);
#endif
			return true;
		}

		if((iSlice - pSlot->iTurnSlice) < SKIRM_OPTIMIZATION_5_DEDUPE_SLICE_WINDOW
			&& pSlot->iOrderType == iOrderType
			&& pSlot->iData1 == iData1
			&& pSlot->iData2 == iData2
			&& pSlot->iFlags == iFlags
			&& pSlot->bShift == bShift)
		{
#ifdef SKIRM_MP_DIAGNOSTICS
			CvSkirmMpDiagnostics::GetInstance().CountDedupeReject("REJECTED_DUPLICATE_ORDER");
			SkirmMpDiagLog(SKIRM_MP_DIAG_UNIT_ORDER, "REJECTED_DUPLICATE_ORDER", (int)ePlayer, iUnitID, iOrderType);
#endif
			return true;
		}
	}

	pSlot->iUnitID = iUnitID;
	pSlot->iTurnSlice = iSlice;
	pSlot->iOrderType = iOrderType;
	pSlot->iData1 = iData1;
	pSlot->iData2 = iData2;
	pSlot->iFlags = iFlags;
	pSlot->bShift = bShift;

	return false;
}
#endif

static void SkirmMpNotifyIncomingUnitOrder(PlayerTypes ePlayer, int iUnitID, int iOrderType)
{
	CvGame& game = GC.getGame();
	if(!game.isGameMultiPlayer())
	{
		return;
	}

#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	if(kPlayer.isHuman())
	{
		if(!game.getHasReceivedFirstMission())
		{
			game.setHasReceivedFirstMission(true);
#ifdef SKIRM_OPTIMIZATIONS_9
			CvSkirmMpDiagnostics::GetInstance().NotifyMissionReceived(game.getTurnSlice());
#endif
		}
		game.setMPOrderedMoveOnTurnLoading(false);
	}
#endif

#ifdef SKIRM_OPTIMIZATION_5
	game.skirmMarkHumanUnitMoveTurnSlice(ePlayer);
#endif

#ifdef SKIRM_MP_DIAGNOSTICS
	CvSkirmMpDiagnostics::GetInstance().CountIncomingOrder(ePlayer);
	// Per-order net lines fill the ring buffer; use ORDER_SUMMARY + MARK_MOVE_SLICE instead.
	if((iUnitID % 64) == 0)
	{
		SkirmMpDiagLog(SKIRM_MP_DIAG_NET_RESPONSE, "INCOMING_UNIT_ORDER_SAMPLE", (int)ePlayer, iUnitID, iOrderType);
	}
#endif
}
#endif

CvDllNetMessageHandler::CvDllNetMessageHandler()
{
}
//------------------------------------------------------------------------------
CvDllNetMessageHandler::~CvDllNetMessageHandler()
{
}
//------------------------------------------------------------------------------
void* CvDllNetMessageHandler::QueryInterface(GUID guidInterface)
{
	if(guidInterface == ICvUnknown::GetInterfaceId() ||
	        guidInterface == ICvNetMessageHandler1::GetInterfaceId() ||
	        guidInterface == ICvNetMessageHandler2::GetInterfaceId() ||
			guidInterface == ICvNetMessageHandler3::GetInterfaceId())
	{
		return this;
	}

	return NULL;
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::Destroy()
{
	// Do nothing.
	// This is a static class whose instance is managed externally.
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::operator delete(void* p)
{
	CvDllGameContext::Free(p);
}
//------------------------------------------------------------------------------
void* CvDllNetMessageHandler::operator new(size_t bytes)
{
	return CvDllGameContext::Allocate(bytes);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseAdvancedStartAction(PlayerTypes ePlayer, AdvancedStartActionTypes eAction, int iX, int iY, int iData, bool bAdd)
{
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
	if(!GC.getMap().isPlot(iX, iY))
	{
		return;
	}
#endif
	GET_PLAYER(ePlayer).doAdvancedStartAction(eAction, iX, iY, iData, bAdd);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseAutoMission(PlayerTypes ePlayer, int iUnitID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "AutoMission", iUnitID, -1, -1);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
#endif
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);
	if(pkUnit)
	{
		pkUnit->AutoMission();
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseBarbarianRansom(PlayerTypes ePlayer, int iOptionChosen, int iUnitID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "BarbarianRansom", iUnitID, iOptionChosen, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);

	// Pay ransom
	if(iOptionChosen == 0)
	{
		CvTreasury* pkTreasury = kPlayer.GetTreasury();
		int iNumGold = /*100*/ GC.getBARBARIAN_UNIT_GOLD_RANSOM_exp();
		const int iTreasuryGold = pkTreasury->GetGold();
		if(iNumGold > iTreasuryGold)
		{
			iNumGold = iTreasuryGold;
		}

		pkTreasury->ChangeGold(-iNumGold);
	}
	// Abandon Unit
	else if(iOptionChosen == 1)
	{
		CvUnit* pkUnit = kPlayer.getUnit(iUnitID);
		if(pkUnit != NULL)
			pkUnit->kill(true, BARBARIAN_PLAYER);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseChangeWar(PlayerTypes ePlayer, TeamTypes eRivalTeam, bool bWar)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "ChangeWar", eRivalTeam, bWar ? 1 : 0, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
#ifdef AUI_WARNING_FIXES
	const TeamTypes eTeam = kPlayer.getTeam();
	CvTeam& kTeam = GET_TEAM(eTeam);
#else
	CvTeam& kTeam = GET_TEAM(kPlayer.getTeam());
	const TeamTypes eTeam = kPlayer.getTeam();
#endif

	FAssert(eTeam != eRivalTeam);

	if(bWar)
	{
		kTeam.declareWar(eRivalTeam);
	}
	else
	{
		kTeam.makePeace(eRivalTeam);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseIgnoreWarning(PlayerTypes ePlayer, TeamTypes eRivalTeam)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
#ifdef AUI_WARNING_FIXES
	const TeamTypes eTeam = kPlayer.getTeam();
	CvTeam& kTeam = GET_TEAM(eTeam);
#else
	CvTeam& kTeam = GET_TEAM(kPlayer.getTeam());
	const TeamTypes eTeam = kPlayer.getTeam();
#endif
	FAssert(eTeam != eRivalTeam);
	
	kTeam.PushIgnoreWarning(eRivalTeam);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityBuyPlot(PlayerTypes ePlayer, int iCityID, int iX, int iY)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityBuyPlot", iCityID, iX, iY);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity != NULL)
	{
		CvPlot* pkPlot = NULL;

		// (-1,-1) means pick a random plot to buy
		if(iX == -1 && iY == -1)
		{
			pkPlot = pkCity->GetNextBuyablePlot();
		}
		else
		{
#ifdef SKIRM_OPTIMIZATIONS_2
			if(!GC.getMap().isPlot(iX, iY))
			{
				return;
			}
#endif
			pkPlot = GC.getMap().plot(iX, iY);
		}

		if(pkPlot != NULL)
		{
			if(pkCity->CanBuyPlot(pkPlot->getX(), pkPlot->getY()))
			{
				pkCity->BuyPlot(pkPlot->getX(), pkPlot->getY());
				if(ePlayer == GC.getGame().getActivePlayer() && GC.GetEngineUserInterface()->isCityScreenUp())
				{
					GC.GetEngineUserInterface()->setDirty(CityScreen_DIRTY_BIT, true);
				}
			}
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityDoTask(PlayerTypes ePlayer, int iCityID, TaskTypes eTask, int iData1, int iData2, bool bOption, bool bAlt, bool bShift, bool bCtrl)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityDoTask", iCityID, eTask, iData1);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	if(eTask == TASK_RANGED_ATTACK)
	{
		GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
	}
#endif
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);

	if(pkCity != NULL)
	{
		pkCity->doTask(eTask, iData1, iData2, bOption, bAlt, bShift, bCtrl);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityPopOrder(PlayerTypes ePlayer, int iCityID, int iNum)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityPopOrder", iCityID, iNum, -1);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity != NULL)
	{
		pkCity->popOrder(iNum);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityPurchase(PlayerTypes ePlayer, int iCityID, UnitTypes eUnitType, BuildingTypes eBuildingType, ProjectTypes eProjectType)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityPurchase", iCityID, eUnitType, eBuildingType);
	ResponseCityPurchase(ePlayer, iCityID, eUnitType, eBuildingType, eProjectType, NO_YIELD);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityPurchase(PlayerTypes ePlayer, int iCityID, UnitTypes eUnitType, BuildingTypes eBuildingType, ProjectTypes eProjectType, int ePurchaseYield)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityPurchase", iCityID, eUnitType, eBuildingType);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity && ePurchaseYield >= -1 && ePurchaseYield < NUM_YIELD_TYPES)
	{
		pkCity->Purchase(eUnitType, eBuildingType, eProjectType, static_cast<YieldTypes>(ePurchaseYield));
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCityPushOrder(PlayerTypes ePlayer, int iCityID, OrderTypes eOrder, int iData, bool bAlt, bool bShift, bool bCtrl)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CityPushOrder", iCityID, eOrder, iData);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity != NULL)
	{
		pkCity->pushOrder(eOrder, iData, -1, bAlt, bShift, bCtrl);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseCitySwapOrder(PlayerTypes ePlayer, int iCityID, int iNum)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "CitySwapOrder", iCityID, iNum, -1);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity != NULL)
	{
		pkCity->swapOrder(iNum);
	}
}
//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
void CvDllNetMessageHandler::ResponseChooseElection(PlayerTypes, int, int)
#else
void CvDllNetMessageHandler::ResponseChooseElection(PlayerTypes ePlayer, int iSelection, int iVoteId)
#endif
{
	// Unused
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseDestroyUnit(PlayerTypes ePlayer, int iUnitID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "DestroyUnit", iUnitID, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#ifdef SKIRM_OPTIMIZATIONS_9
	if(SkirmMpRejectIncomingUnitOrder(ePlayer, iUnitID, -1, "REJECTED_TURN_LOADING_IN"))
	{
		return;
	}
#endif
	SkirmMpNotifyIncomingUnitOrder(ePlayer, iUnitID, -1);
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);
#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
#if !defined(SKIRM_OPTIMIZATIONS_9) && !defined(SKIRM_OPTIMIZATION_5)
	CvGame& game = GC.getGame();
	if (game.isGameMultiPlayer() && kPlayer.isHuman())
	{
		if (!game.getHasReceivedFirstMission())
		{
			//SLOG("--- RECEIVED FIRST MISSION THIS TURN ---");
			game.setHasReceivedFirstMission(true);
		}
		game.setMPOrderedMoveOnTurnLoading(false);
	}
	float t1;
	float t2;
	game.GetTurnTimerData(t1, t2);
	//SLOG("%f %f RESPONSE destroy unit player: %d unitID: %d", t1, t2, (int)ePlayer, iUnitID);
#endif
#endif

	if(pkUnit)
	{
		pkUnit->kill(true, ePlayer);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseDiplomacyFromUI(PlayerTypes ePlayer, PlayerTypes eOtherPlayer, FromUIDiploEventTypes eEvent, int iArg1, int iArg2)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eOtherPlayer < 0 || eOtherPlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(eOtherPlayer).GetDiplomacyAI()->DoFromUIDiploEvent(ePlayer, eEvent, iArg1, iArg2);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseDiploVote(PlayerTypes ePlayer, PlayerTypes eVotePlayer)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eVotePlayer < 0 || eVotePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	TeamTypes eVotingTeam = GET_PLAYER(ePlayer).getTeam();
	TeamTypes eVote = GET_PLAYER(eVotePlayer).getTeam();

	GC.getGame().SetVoteCast(eVotingTeam, eVote);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseDoCommand(PlayerTypes ePlayer, int iUnitID, CommandTypes eCommand, int iData1, int iData2, bool bAlt)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "DoCommand", iUnitID, eCommand, iData1);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
#endif
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#ifdef SKIRM_OPTIMIZATIONS_9
	if(SkirmMpRejectIncomingUnitOrder(ePlayer, iUnitID, (int)eCommand, "REJECTED_TURN_LOADING_IN"))
	{
		return;
	}
#endif
#endif
#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
	if(SkirmMpRejectDuplicateIncomingOrder(ePlayer, iUnitID, (int)eCommand, iData1, iData2, 0, false))
	{
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
	SkirmMpNotifyIncomingUnitOrder(ePlayer, iUnitID, (int)eCommand);
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);
#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
#if !defined(SKIRM_OPTIMIZATIONS_9) && !defined(SKIRM_OPTIMIZATION_5)
	CvGame& game = GC.getGame();
	if (game.isGameMultiPlayer() && kPlayer.isHuman())
	{
		if (!game.getHasReceivedFirstMission())
		{
			//SLOG("--- RECEIVED FIRST MISSION THIS TURN ---");
			game.setHasReceivedFirstMission(true);
		}
		game.setMPOrderedMoveOnTurnLoading(false);
	}
	float t1;
	float t2;
	game.GetTurnTimerData(t1, t2);
	//SLOG("%f %f RESPONSE push mission player: %d unitID: %d", t1, t2, (int)ePlayer, iUnitID);
#endif
#endif

	if(pkUnit != NULL)
	{
#ifdef AUI_WARNING_FIXES
		CvCommandInfo* pCommandInfo = GC.getCommandInfo(eCommand);
		if (bAlt && pCommandInfo && pCommandInfo->getAll())
#else
		if(bAlt && GC.getCommandInfo(eCommand)->getAll())
#endif
		{
			const UnitTypes eUnitType = pkUnit->getUnitType();

			CvUnit* pkLoopUnit = NULL;
			int iLoop = 0;

			for(pkLoopUnit = kPlayer.firstUnit(&iLoop); pkLoopUnit != NULL; pkLoopUnit = kPlayer.nextUnit(&iLoop))
			{
				if(pkLoopUnit->getUnitType() == eUnitType)
				{
					pkLoopUnit->doCommand(eCommand, iData1, iData2);
				}
			}
		}
		else
		{
			pkUnit->doCommand(eCommand, iData1, iData2);
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseExtendedGame(PlayerTypes ePlayer)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(ePlayer).makeExtendedGame();
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseFoundPantheon(PlayerTypes ePlayer, BeliefTypes eBelief)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "FoundPantheon", eBelief, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvGame& kGame(GC.getGame());
	CvGameReligions* pkGameReligions(kGame.GetGameReligions());
	CvBeliefXMLEntries* pkBeliefs = GC.GetGameBeliefs();
	CvBeliefEntry* pEntry = pkBeliefs->GetEntry((int)eBelief);

	// Pantheon belief, or adding one through Reformation?
	if (pEntry && ePlayer != NO_PLAYER)
	{
#ifdef SKIRM_POLICY_ENHANCED_PANTHEONS
		if (pEntry->IsPantheonBelief() && pEntry->IsEnhanced())
		{
			CvGameReligions::FOUNDING_RESULT eResult = pkGameReligions->CanAddEnhancedPantheonBelief(ePlayer, eBelief);
			if (eResult == CvGameReligions::FOUNDING_OK)
			{
				pkGameReligions->AddEnhancedPantheonBelief(ePlayer, eBelief);
			}
			else
			{
				CvGameReligions::NotifyPlayer(ePlayer, eResult);
			}
		}
		else if (pEntry->IsPantheonBelief())
#else
		if (pEntry->IsPantheonBelief())
#endif
		{
#ifdef SKIRM_POLICY_ENHANCED_PANTHEONS
			if (GET_PLAYER(ePlayer).GetPlayerPolicies()->HasPolicyGrantingEnhancedPantheon()
				&& !pkGameReligions->HasAddedEnhancedPantheonBelief(ePlayer))
			{
				CvGameReligions::NotifyPlayer(ePlayer, CvGameReligions::FOUNDING_NO_BELIEFS_AVAILABLE);
				return;
			}
#endif
			CvGameReligions::FOUNDING_RESULT eResult = pkGameReligions->CanCreatePantheon(ePlayer, true);
			if(eResult == CvGameReligions::FOUNDING_OK)
			{
				if(pkGameReligions->IsPantheonBeliefAvailable(eBelief))
				{
					pkGameReligions->FoundPantheon(ePlayer, eBelief);
				}
				else
				{
					CvGameReligions::NotifyPlayer(ePlayer, CvGameReligions::FOUNDING_BELIEF_IN_USE);
				}
			}
			else
			{
				CvGameReligions::NotifyPlayer(ePlayer, eResult);
			}
		}
		else if (pEntry->IsReformationBelief())
		{
#ifdef AUI_RELIGION_FIX_NO_BELIEFS_AVAILABLE_CHECK_FOR_NON_PANTHEON_MOVED
			CvGameReligions::FOUNDING_RESULT eResult = pkGameReligions->CanAddReformationBelief(ePlayer, eBelief);
			if (eResult == CvGameReligions::FOUNDING_OK)
			{
				ReligionTypes eReligion = GET_PLAYER(ePlayer).GetReligions()->GetReligionCreatedByPlayer();
#else
			CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
			if (!pkGameReligions->HasAddedReformationBelief(ePlayer) && kPlayer.GetReligions()->HasCreatedReligion())
			{
				ReligionTypes eReligion = kPlayer.GetReligions()->GetReligionCreatedByPlayer();
#endif
				pkGameReligions->AddReformationBelief(ePlayer, eReligion, eBelief);
			}
#ifdef AUI_RELIGION_FIX_NO_BELIEFS_AVAILABLE_CHECK_FOR_NON_PANTHEON_MOVED
			else
			{
				CvGameReligions::NotifyPlayer(ePlayer, eResult);
			}
#endif
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseFoundReligion(PlayerTypes ePlayer, ReligionTypes eReligion, const char* szCustomName, BeliefTypes eBelief1, BeliefTypes eBelief2, BeliefTypes eBelief3, BeliefTypes eBelief4, int iCityX, int iCityY)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "FoundReligion", eReligion, eBelief1, eBelief2);
#ifdef SKIRM_OPTIMIZATIONS // I forgot to properly do this. up to CvCity* is changed.
#endif
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif

	if (!GC.getMap().isPlot(iCityX, iCityY))
	{
		return; // Reject the message: coordinates are outside the map array
	}

	CvPlot* pkPlot = GC.getMap().plot(iCityX, iCityY);
	if (!pkPlot)
	{
		return;
	}

	CvGame& kGame(GC.getGame());
	CvGameReligions* pkGameReligions(kGame.GetGameReligions());

	CvCity* pkCity = pkPlot->getPlotCity();
	if (pkCity && ePlayer != NO_PLAYER)
	{
		CvGameReligions::FOUNDING_RESULT eResult = pkGameReligions->CanFoundReligion(ePlayer, eReligion, szCustomName, eBelief1, eBelief2, eBelief3, eBelief4, pkCity);
		if(eResult == CvGameReligions::FOUNDING_OK)
			pkGameReligions->FoundReligion(ePlayer, eReligion, szCustomName, eBelief1, eBelief2, eBelief3, eBelief4, pkCity);
		else
		{
			CvGameReligions::NotifyPlayer(ePlayer, eResult);
			// We don't want them to lose the opportunity to found the religion, and the Great Prophet is already gone so just repost the notification
			// If someone beat them to the last religion, well... tough luck.
			CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
#ifdef AUI_DLLNETMESSAGEHANDLER_FIX_RESPAWN_PROPHET_IF_BEATEN_TO_LAST_RELIGION
			if (kPlayer.isHuman() && eResult != CvGameReligions::FOUNDING_NO_RELIGIONS_AVAILABLE && eResult != CvGameReligions::FOUNDING_NO_BELIEFS_AVAILABLE)
#else
			if(kPlayer.isHuman() && eResult != CvGameReligions::FOUNDING_NO_RELIGIONS_AVAILABLE)
#endif
			{
				CvNotifications* pNotifications = kPlayer.GetNotifications();
				if(pNotifications)
				{
					CvString strBuffer = GetLocalizedText("TXT_KEY_NOTIFICATION_FOUND_RELIGION");
					CvString strSummary = GetLocalizedText("TXT_KEY_NOTIFICATION_SUMMARY_FOUND_RELIGION");
					pNotifications->Add(NOTIFICATION_FOUND_RELIGION, strBuffer, strSummary, iCityX, iCityY, -1, pkCity->GetID());
				}
				kPlayer.GetReligions()->SetFoundingReligion(true);
			}
#ifdef AUI_DLLNETMESSAGEHANDLER_FIX_RESPAWN_PROPHET_IF_BEATEN_TO_LAST_RELIGION
			else if (kPlayer.getCapitalCity())
			{
				UnitTypes eUnit = (UnitTypes)GC.getInfoTypeForString("UNIT_PROPHET", true);
				if (eUnit != NO_UNIT)
				{
					kPlayer.getCapitalCity()->GetCityCitizens()->DoSpawnGreatPerson(eUnit, false /*bIncrementCount*/, false, true);
				}
			}
#endif
		}
	}
}
//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
void CvDllNetMessageHandler::ResponseEnhanceReligion(PlayerTypes ePlayer, ReligionTypes eReligion, const char*, BeliefTypes eBelief1, BeliefTypes eBelief2, int iCityX, int iCityY)
#else
void CvDllNetMessageHandler::ResponseEnhanceReligion(PlayerTypes ePlayer, ReligionTypes eReligion, const char* szCustomName, BeliefTypes eBelief1, BeliefTypes eBelief2, int iCityX, int iCityY)
#endif
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "EnhanceReligion", eReligion, eBelief1, eBelief2);
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "EnhanceReligion", eReligion, eBelief1, eBelief2);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvGame& kGame(GC.getGame());
	CvGameReligions* pkGameReligions(kGame.GetGameReligions());

	CvGameReligions::FOUNDING_RESULT eResult = pkGameReligions->CanEnhanceReligion(ePlayer, eReligion, eBelief1, eBelief2);
	if(eResult == CvGameReligions::FOUNDING_OK)
		pkGameReligions->EnhanceReligion(ePlayer, eReligion, eBelief1, eBelief2);
	else
	{
		CvGameReligions::NotifyPlayer(ePlayer, eResult);
		// We don't want them to lose the opportunity to enhance the religion, and the Great Prophet is already gone so just repost the notification
#ifdef SKIRM_OPTIMIZATIONS // again, forgot, changed to CvPlayerAI&
#endif
		CvCity* pkCity = NULL;
		if (GC.getMap().isPlot(iCityX, iCityY))
		{
			pkCity = GC.getMap().plot(iCityX, iCityY)->getPlotCity();
		}
		CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
#ifdef AUI_DLLNETMESSAGEHANDLER_FIX_RESPAWN_PROPHET_IF_BEATEN_TO_LAST_RELIGION
		if (kPlayer.isHuman() && pkCity && eResult != CvGameReligions::FOUNDING_NO_BELIEFS_AVAILABLE)
#else
		if(kPlayer.isHuman() && eResult != CvGameReligions::FOUNDING_NO_RELIGIONS_AVAILABLE && pkCity)
#endif
		{
			CvNotifications* pNotifications = kPlayer.GetNotifications();
			if(pNotifications)
			{
				CvString strBuffer = GetLocalizedText("TXT_KEY_NOTIFICATION_ENHANCE_RELIGION");
				CvString strSummary = GetLocalizedText("TXT_KEY_NOTIFICATION_SUMMARY_ENHANCE_RELIGION");
				pNotifications->Add(NOTIFICATION_ENHANCE_RELIGION, strBuffer, strSummary, iCityX, iCityY, -1, pkCity->GetID());
			}
			kPlayer.GetReligions()->SetFoundingReligion(true);
		}
#ifdef AUI_DLLNETMESSAGEHANDLER_FIX_RESPAWN_PROPHET_IF_BEATEN_TO_LAST_RELIGION
		else if (kPlayer.getCapitalCity())
		{
			UnitTypes eUnit = (UnitTypes)GC.getInfoTypeForString("UNIT_PROPHET", true);
			if (eUnit != NO_UNIT)
			{
				kPlayer.getCapitalCity()->GetCityCitizens()->DoSpawnGreatPerson(eUnit, false /*bIncrementCount*/, false, true);
			}
		}
#endif
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMoveSpy(PlayerTypes ePlayer, int iSpyIndex, int iTargetPlayer, int iTargetCity, bool bAsDiplomat)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "MoveSpy", iSpyIndex, iTargetPlayer, iTargetCity);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvPlayerEspionage* pPlayerEspionage = kPlayer.GetEspionage();

	if(pPlayerEspionage)
	{
		if(iTargetCity == -1)
		{
			pPlayerEspionage->ExtractSpyFromCity(iSpyIndex);
			GC.GetEngineUserInterface()->setDirty(EspionageScreen_DIRTY_BIT, true);
		}
		else
		{
			CvAssertMsg(iTargetPlayer != -1, "iTargetPlayer is -1");
			if(iTargetPlayer != -1)
			{
				PlayerTypes eTargetPlayer = (PlayerTypes)iTargetPlayer;
				CvCity* pCity = GET_PLAYER(eTargetPlayer).getCity(iTargetCity);
				CvAssertMsg(pCity, "pCity is null");
				if(pCity)
				{
					pPlayerEspionage->MoveSpyTo(pCity, iSpyIndex, bAsDiplomat);
					GC.GetEngineUserInterface()->setDirty(EspionageScreen_DIRTY_BIT, true);
				}
			}
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseStageCoup(PlayerTypes eSpyPlayer, int iSpyIndex)
{
	CvAssertMsg(eSpyPlayer != NO_PLAYER, "eSpyPlayer invalid");
	CvAssertMsg(iSpyIndex >= 0, "iSpyIndex invalid");
#ifdef SKIRM_OPTIMIZATIONS_8
	if(eSpyPlayer < 0 || eSpyPlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(eSpyPlayer);
	CvPlayerEspionage* pPlayerEspionage = kPlayer.GetEspionage();

	CvAssertMsg(pPlayerEspionage, "pPlayerEspionage is null");
	if(pPlayerEspionage)
	{
#ifdef AUI_WARNING_FIXES
		pPlayerEspionage->AttemptCoup(iSpyIndex);
#else
		bool bCoupSuccess = pPlayerEspionage->AttemptCoup(iSpyIndex);
#endif
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseFaithPurchase(PlayerTypes ePlayer, FaithPurchaseTypes eFaithPurchaseType, int iFaithPurchaseIndex)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "FaithPurchase", eFaithPurchaseType, iFaithPurchaseIndex, -1);
	CvAssertMsg(ePlayer != NO_PLAYER, "ePlayer invalid");
	CvAssertMsg(eFaithPurchaseType > -1, "Faith Purchase Type invalid");
	CvAssertMsg(iFaithPurchaseIndex > -1, "Faith Purchase Index invalid");
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	kPlayer.SetFaithPurchaseType(eFaithPurchaseType);
	kPlayer.SetFaithPurchaseIndex(iFaithPurchaseIndex);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueVoteEnact(LeagueTypes /*eLeague*/, int iResolutionID, PlayerTypes eVoter, int iNumVotes, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueVoteEnact(LeagueTypes eLeague, int iResolutionID, PlayerTypes eVoter, int iNumVotes, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	CvAssertMsg(pLeague->CanVote(eVoter), "eVoter not allowed to vote. Please send Anton your save file and version.");
	pLeague->DoVoteEnact(iResolutionID, eVoter, iNumVotes, iChoice);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueVoteRepeal(LeagueTypes /*eLeague*/, int iResolutionID, PlayerTypes eVoter, int iNumVotes, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueVoteRepeal(LeagueTypes eLeague, int iResolutionID, PlayerTypes eVoter, int iNumVotes, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	CvAssertMsg(pLeague->CanVote(eVoter), "eVoter not allowed to vote. Please send Anton your save file and version.");
	pLeague->DoVoteRepeal(iResolutionID, eVoter, iNumVotes, iChoice);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueVoteAbstain(LeagueTypes /*eLeague*/, PlayerTypes eVoter, int iNumVotes)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueVoteAbstain(LeagueTypes eLeague, PlayerTypes eVoter, int iNumVotes)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eVoter != NO_PLAYER, "eVoter invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	CvAssertMsg(pLeague->CanVote(eVoter), "eVoter not allowed to vote. Please send Anton your save file and version.");
	pLeague->DoVoteAbstain(eVoter, iNumVotes);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueProposeEnact(LeagueTypes /*eLeague*/, ResolutionTypes eResolution, PlayerTypes eProposer, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eResolution != NO_RESOLUTION, "eResolution invalid");
	CvAssertMsg(eProposer != NO_PLAYER, "eProposer invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueProposeEnact(LeagueTypes eLeague, ResolutionTypes eResolution, PlayerTypes eProposer, int iChoice)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eResolution != NO_RESOLUTION, "eResolution invalid");
	CvAssertMsg(eProposer != NO_PLAYER, "eProposer invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	CvAssertMsg(pLeague->CanProposeEnact(eResolution, eProposer, iChoice), "eProposer not allowed to enact Resolution. Please send Anton your save file and version.");
	pLeague->DoProposeEnact(eResolution, eProposer, iChoice);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueProposeRepeal(LeagueTypes /*eLeague*/, int iResolutionID, PlayerTypes eProposer)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eProposer != NO_PLAYER, "eProposer invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueProposeRepeal(LeagueTypes eLeague, int iResolutionID, PlayerTypes eProposer)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");
	CvAssertMsg(eProposer != NO_PLAYER, "eProposer invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	CvAssertMsg(pLeague->CanProposeRepeal(iResolutionID, eProposer), "eProposer not allowed to repeal Resolution. Please send Anton your save file and version.");
	pLeague->DoProposeRepeal(iResolutionID, eProposer);
}
//------------------------------------------------------------------------------
#ifdef AUI_LEAGUES_FIX_POSSIBLE_DEALLOCATION_CRASH
void CvDllNetMessageHandler::ResponseLeagueEditName(LeagueTypes /*eLeague*/, PlayerTypes ePlayer, const char* szCustomName)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetActiveLeague();
	if (pLeague == NULL)
		return;
#else
void CvDllNetMessageHandler::ResponseLeagueEditName(LeagueTypes eLeague, PlayerTypes ePlayer, const char* szCustomName)
{
	CvAssertMsg(eLeague != NO_LEAGUE, "eLeague invalid");

	CvLeague* pLeague = GC.getGame().GetGameLeagues()->GetLeague(eLeague);
#endif
	pLeague->DoChangeCustomName(ePlayer, szCustomName);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSetSwappableGreatWork(PlayerTypes ePlayer, int iWorkClass, int iWorkIndex)
{
	CvAssertMsg(ePlayer != NO_PLAYER, "ePlayer invalid");
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	// is this player alive
	if (GET_PLAYER(ePlayer).isAlive())
	{
		// -1 indicates that they want to clear the slot
		if (iWorkIndex == -1)
		{
			if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_ARTIFACT"))
			{
				GET_PLAYER(ePlayer).GetCulture()->SetSwappableArtifactIndex(-1);
			}
			else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_ART"))
			{
				GET_PLAYER(ePlayer).GetCulture()->SetSwappableArtIndex(-1);
			}
			else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_LITERATURE"))
			{
				GET_PLAYER(ePlayer).GetCulture()->SetSwappableWritingIndex(-1);
			}			
			else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_MUSIC"))
			{
				GET_PLAYER(ePlayer).GetCulture()->SetSwappableMusicIndex(-1);
			}
		}
		else
		{
			// does this player control this work
			if (GET_PLAYER(ePlayer).GetCulture()->ControlsGreatWork(iWorkIndex))
			{
				if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_ARTIFACT"))
				{
					GET_PLAYER(ePlayer).GetCulture()->SetSwappableArtifactIndex(iWorkIndex);
				}
				else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_ART"))
				{
					GET_PLAYER(ePlayer).GetCulture()->SetSwappableArtIndex(iWorkIndex);
				}
				else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_LITERATURE"))
				{
					GET_PLAYER(ePlayer).GetCulture()->SetSwappableWritingIndex(iWorkIndex);
				}			
				else if (iWorkClass == GC.getInfoTypeForString("GREAT_WORK_MUSIC"))
				{
					GET_PLAYER(ePlayer).GetCulture()->SetSwappableMusicIndex(iWorkIndex);
				}				
			}
		}
		GC.GetEngineUserInterface()->setDirty(GreatWorksScreen_DIRTY_BIT, true);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSwapGreatWorks(PlayerTypes ePlayer1, int iWorkIndex1, PlayerTypes ePlayer2, int iWorkIndex2)
{
	GC.getGame().GetGameCulture()->SwapGreatWorks(ePlayer1, iWorkIndex1, ePlayer2, iWorkIndex2);
}

//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMoveGreatWorks(PlayerTypes ePlayer, int iCity1, int iBuildingClass1, int iWorkIndex1, 
																																				 int iCity2, int iBuildingClass2, int iWorkIndex2)
{
	GC.getGame().GetGameCulture()->MoveGreatWorks(ePlayer, iCity1, iBuildingClass1, iWorkIndex1, iCity2, iBuildingClass2, iWorkIndex2);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseChangeIdeology(PlayerTypes ePlayer)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "ChangeIdeology", -1, -1, -1);
	CvAssertMsg(ePlayer != NO_PLAYER, "ePlayer invalid");
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	// is this player alive
	CvPlayer &kPlayer = GET_PLAYER(ePlayer);
	if (kPlayer.isAlive())
	{
		PolicyBranchTypes ePreferredIdeology = kPlayer.GetCulture()->GetPublicOpinionPreferredIdeology();
		kPlayer.SetAnarchyNumTurns(GC.getSWITCH_POLICY_BRANCHES_ANARCHY_TURNS());
		kPlayer.GetPlayerPolicies()->DoSwitchIdeologies(ePreferredIdeology);
	}
}
//------------------------------------------------------------------------------
#ifdef SKIRM_TURN_TIMER_DISCONNECT_PAUSE
// The name a disconnect pause message gives player ePlayer: the Steam name it was played under (its slot has gone to
// the AI, so getName() gives the leader), or getName() when that is empty or the game is anonymous.
static const char* SkirmDisconnectName(PlayerTypes ePlayer)
{
	const CvString& szNickname = CvPreGame::nicknameDisplayed(ePlayer);
	if(szNickname.GetLength() > 0 && !GC.getGame().isMPOption(MPOPTION_ANONYMOUS))
	{
		return szNickname.c_str();
	}
	return GET_PLAYER(ePlayer).getName();
}
#endif
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseGiftUnit(PlayerTypes ePlayer, PlayerTypes eMinor, int iUnitID)
{
#if defined(SKIRM_DESYNC_REPORT) && defined(SKIRM_FIGHT_RESULT_CHECK)
	// The result of a fight, sent by the attacker's machine: compared only, changes nothing in the game.
	if(SkirmDesync::IsFightCode(iUnitID))
	{
		SkirmDesync::OnFightCode((int)ePlayer, iUnitID);
		return;
	}
#endif
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "GiftUnit", iUnitID, eMinor, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
#ifdef TURN_TIMER_RESET_BUTTON
	// here we intercept response, when UnitID equals -1 we agree to reset timer
	if (iUnitID == -1) {
		GC.getGame().resetTurnTimer(true);
		DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_MISC_TURN_TIMER_RESET", GET_PLAYER(ePlayer).getName()).GetCString());
		ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
		CvLuaArgsHandle args;
		bool bResult;
		if (pkScriptSystem)
		{
			args->Push(GC.getGame().m_bIsPaused);
			LuaSupport::CallHook(pkScriptSystem, "EndTurnTimerReset", args.get(), bResult);
		}
	}
	else
#endif
#ifdef TURN_TIMER_PAUSE_BUTTON
	if (iUnitID == -7) {
		if(GC.getGame().isOption(GAMEOPTION_END_TURN_TIMER_ENABLED))
		{
			if(!GC.getGame().m_bIsPaused)
			{
				GC.getGame().m_fCurrentTurnTimerPauseDelta += GC.getGame().m_curTurnTimer.Stop();
				GC.getGame().m_timeSinceGameTurnStart.Stop();
				GC.getGame().m_bIsPaused = true;
				DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_MISC_TURN_TIMER_PAUSE", GET_PLAYER(ePlayer).getName()).GetCString());
			}
			else
			{
				GC.getGame().resetTurnTimer(true);
				GC.getGame().m_timeSinceGameTurnStart.StartWithOffset(GC.getGame().getTimeElapsed());
				GC.getGame().m_curTurnTimer.StartWithOffset(GC.getGame().getTimeElapsed());
				GC.getGame().m_bIsPaused = false;
				DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_MISC_TURN_TIMER_UNPAUSE", GET_PLAYER(ePlayer).getName()).GetCString());
			}
#ifdef SKIRM_TURN_TIMER_DISCONNECT_PAUSE
			// A pause or unpause by hand takes over from a pause for a disconnect: a reconnect no longer unpauses.
			GC.getGame().m_iDisconnectPauseMask = 0;
#endif
			ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
			CvLuaArgsHandle args;
			bool bResult;
			if (pkScriptSystem)
			{
				args->Push(GC.getGame().m_bIsPaused);
				LuaSupport::CallHook(pkScriptSystem, "EndTurnTimerPause", args.get(), bResult);
			}
		}
	}
	else
	// -14 -- the host loaded this game from a save (UI/MiniMap/MiniMapPanel.lua, once on LoadScreenClose): pause the
	// turn timer like -7, so a game reloaded to look at graphs, or after a crash, doesn't run the clock out. Only
	// pauses, and anyone unpauses it with the usual button. Sent by the host alone, so every client pauses at the same
	// point; a player rejoining later sends nothing. Ported from Snowve (-11 there; -11 is a concede code here).
	if (iUnitID == -14) {
		CvGame& kGame = GC.getGame();
		if(kGame.isOption(GAMEOPTION_END_TURN_TIMER_ENABLED) && !kGame.m_bIsPaused)
		{
			kGame.m_fCurrentTurnTimerPauseDelta += kGame.m_curTurnTimer.Stop();
			kGame.m_timeSinceGameTurnStart.Stop();
			kGame.m_bIsPaused = true;
			DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_SKIRM_TURN_TIMER_PAUSED_ON_LOAD").GetCString());
			ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
			if (pkScriptSystem)
			{
				CvLuaArgsHandle args;
				bool bResult;
				args->Push(kGame.m_bIsPaused);
				LuaSupport::CallHook(pkScriptSystem, "EndTurnTimerPause", args.get(), bResult);
			}
		}
	}
	else
#ifdef SKIRM_TURN_TIMER_DISCONNECT_PAUSE
	// -200 - p / -300 - p -- major civ p's human disconnected / is back in the game (UI/MiniMap/MiniMapPanel.lua, sent by
	// the lowest-ID player still connected). A disconnect pauses the turn timer unless it is already paused by hand; once
	// every player whose disconnect paused it is back, it runs again. A pause or unpause by hand, a timer reset and a
	// new turn drop the pause's claim (m_iDisconnectPauseMask), so a reconnect then changes nothing. A repeat of either
	// message is ignored. Not in Pitboss. From megawac1/snowve 5a178c73.
	if (iUnitID <= -200 && iUnitID > -200 - MAX_MAJOR_CIVS) {
		CvGame& kGame = GC.getGame();
		const int iPlayer = -200 - iUnitID;
		const int iBit = 1 << iPlayer;
		if(kGame.isOption(GAMEOPTION_END_TURN_TIMER_ENABLED) && !CvPreGame::isPitBoss() && !(kGame.m_iDisconnectPauseMask & iBit)
			&& (!kGame.m_bIsPaused || kGame.m_iDisconnectPauseMask != 0))
		{
			if(!kGame.m_bIsPaused)
			{
				kGame.m_fCurrentTurnTimerPauseDelta += kGame.m_curTurnTimer.Stop();
				kGame.m_timeSinceGameTurnStart.Stop();
				kGame.m_bIsPaused = true;
			}
			kGame.m_iDisconnectPauseMask |= iBit;
			DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_SKIRM_TURN_TIMER_PAUSED_DISCONNECT", SkirmDisconnectName((PlayerTypes)iPlayer)).GetCString());
			ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
			if (pkScriptSystem)
			{
				CvLuaArgsHandle args;
				bool bResult;
				args->Push(kGame.m_bIsPaused);
				LuaSupport::CallHook(pkScriptSystem, "EndTurnTimerPause", args.get(), bResult);
			}
		}
	}
	else
	if (iUnitID <= -300 && iUnitID > -300 - MAX_MAJOR_CIVS) {
		CvGame& kGame = GC.getGame();
		const int iPlayer = -300 - iUnitID;
		const int iBit = 1 << iPlayer;
		if(kGame.m_iDisconnectPauseMask & iBit)
		{
			kGame.m_iDisconnectPauseMask &= ~iBit;
			if(kGame.m_iDisconnectPauseMask == 0 && kGame.m_bIsPaused)
			{
				// As the unpause of -7
				kGame.resetTurnTimer(true);
				kGame.m_timeSinceGameTurnStart.StartWithOffset(kGame.getTimeElapsed());
				kGame.m_curTurnTimer.StartWithOffset(kGame.getTimeElapsed());
				kGame.m_bIsPaused = false;
				DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_SKIRM_TURN_TIMER_RESUMED_RECONNECT", SkirmDisconnectName((PlayerTypes)iPlayer)).GetCString());
				ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
				if (pkScriptSystem)
				{
					CvLuaArgsHandle args;
					bool bResult;
					args->Push(kGame.m_bIsPaused);
					LuaSupport::CallHook(pkScriptSystem, "EndTurnTimerPause", args.get(), bResult);
				}
			}
		}
	}
	else
#endif
#endif
#ifdef ENHANCED_GRAPHS
	// -8 -- increment num times opened demographics
	if (iUnitID == -8) {
		GET_PLAYER(ePlayer).ChangeNumTimesOpenedDemographics(1);
	}
	else
#endif
#ifdef SKIRM_CONCEDE
	if (iUnitID == -9) {
		CvSkirmConcede::DoConcede(ePlayer);
	}
	else if (iUnitID == -10) {
		CvSkirmConcede::DoForceConcede(ePlayer);
	}
	else if (iUnitID == -11) {
		CvSkirmConcede::DoChooseWinner(ePlayer, 0);
	}
	else if (iUnitID == -12) {
		CvSkirmConcede::DoChooseWinner(ePlayer, 1);
	}
	else if (iUnitID == -13) {
		CvSkirmConcede::DoScrapGame(ePlayer);
	}
	else
#endif
#ifdef TURN_TIMER_SPEED_BUTTON
	// -15 -- the host stepped the turn timer speed (the text in the turn timer circle, UI/InGame/WorldView/MPTurnPanel.lua).
	// Only the host's client shows it clickable; this end cannot tell who the host is.
	if (iUnitID == -15) {
		CvGame& kGame = GC.getGame();
		kGame.CycleTurnTimerSpeed();
		const int iPercent = kGame.GetTurnTimerSpeedPercent();
		CvString strSpeed;
		if (iPercent % 100 == 0) {
			strSpeed.Format("%dx", iPercent / 100);
		}
		else {
			strSpeed.Format("%d.%dx", iPercent / 100, (iPercent % 100) / 10);
		}
		DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_MISC_TURN_TIMER_SPEED", GET_PLAYER(ePlayer).getName(), strSpeed.c_str()).GetCString());
		DLLUI->setDirty(GameData_DIRTY_BIT, true);
	}
	else
#endif
#if defined(TURN_TIMER_RESET_BUTTON) || defined(TURN_TIMER_PAUSE_BUTTON) || defined(ENHANCED_GRAPHS) || defined(SKIRM_CONCEDE) || defined(TURN_TIMER_SPEED_BUTTON)
	{
#endif
		CvUnit* pkUnit = GET_PLAYER(ePlayer).getUnit(iUnitID);
#ifdef SKIRM_OPTIMIZATIONS_2
		if(pkUnit == NULL)
		{
			return;
		}
#endif
#ifdef SKIRM_OPTIMIZATIONS_8
		if(eMinor < 0 || eMinor >= MAX_PLAYERS)
		{
			return;
		}
#endif
		GET_PLAYER(eMinor).DoDistanceGift(ePlayer, pkUnit);

#if defined(TURN_TIMER_RESET_BUTTON) || defined(TURN_TIMER_PAUSE_BUTTON) || defined(ENHANCED_GRAPHS) || defined(SKIRM_CONCEDE) || defined(TURN_TIMER_SPEED_BUTTON)
	}
#endif
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseLaunchSpaceship(PlayerTypes ePlayer, VictoryTypes eVictory)
{
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvTeam& kTeam = GET_TEAM(kPlayer.getTeam());

	if(kTeam.canLaunch(eVictory))
	{
		kPlayer.launch(eVictory);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseLiberatePlayer(PlayerTypes ePlayer, PlayerTypes eLiberatedPlayer, int iCityID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "LiberatePlayer", eLiberatedPlayer, iCityID, -1);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eLiberatedPlayer < 0 || eLiberatedPlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(ePlayer).DoLiberatePlayer(eLiberatedPlayer, iCityID);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorCivBullyGold(PlayerTypes ePlayer, PlayerTypes eMinor, int iGold)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "MinorCivBullyGold", eMinor, iGold, -1);
	GET_PLAYER(eMinor).GetMinorCivAI()->DoMajorBullyGold(ePlayer, iGold);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorCivBullyUnit(PlayerTypes ePlayer, PlayerTypes eMinor, UnitTypes eUnitType)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "MinorCivBullyUnit", eMinor, eUnitType, -1);
	GET_PLAYER(eMinor).GetMinorCivAI()->DoMajorBullyUnit(ePlayer, eUnitType);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorCivGiftGold(PlayerTypes ePlayer, PlayerTypes eMinor, int iGold)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "MinorCivGiftGold", eMinor, iGold, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eMinor < 0 || eMinor >= MAX_PLAYERS)
	{
		return;
	}
#endif
#ifdef NQ_BELIEF_TOGGLE_ALLOW_FAITH_GIFTS_TO_MINORS
	if (iGold > 100000) // HACK!!! ... when sending a faith gift, we still use this function but we add in 100K to clue us in
	{
		int iFaith = iGold - 100000;
		// Enough Faith?
		if(GET_PLAYER(ePlayer).GetFaith() >= iFaith)
		{
			GET_PLAYER(eMinor).GetMinorCivAI()->DoFaithGiftFromMajor(ePlayer, iFaith);
		}
	}
	else
	{
		// Enough Gold?
		if(GET_PLAYER(ePlayer).GetTreasury()->GetGold() >= iGold)
		{
			GET_PLAYER(eMinor).GetMinorCivAI()->DoGoldGiftFromMajor(ePlayer, iGold);
		}
	}
#else
	// Enough Gold?
	if(GET_PLAYER(ePlayer).GetTreasury()->GetGold() >= iGold)
	{
		GET_PLAYER(eMinor).GetMinorCivAI()->DoGoldGiftFromMajor(ePlayer, iGold);
	}
#endif
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorCivGiftTileImprovement(PlayerTypes eMajor, PlayerTypes eMinor, int iPlotX, int iPlotY)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(eMajor < 0 || eMajor >= MAX_PLAYERS || eMinor < 0 || eMinor >= MAX_PLAYERS)
	{
		return;
	}
#endif
#ifdef SKIRM_OPTIMIZATIONS_2
	if(!GC.getMap().isPlot(iPlotX, iPlotY))
	{
		return;
	}
#endif
	GET_PLAYER(eMinor).GetMinorCivAI()->DoTileImprovementGiftFromMajor(eMajor, iPlotX, iPlotY);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorCivBuyout(PlayerTypes eMajor, PlayerTypes eMinor)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(eMajor < 0 || eMajor >= MAX_PLAYERS || eMinor < 0 || eMinor >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(eMinor).GetMinorCivAI()->DoBuyout(eMajor);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMinorNoUnitSpawning(PlayerTypes ePlayer, PlayerTypes eMinor, bool bValue)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eMinor < 0 || eMinor >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(eMinor).GetMinorCivAI()->SetUnitSpawningDisabled(ePlayer, bValue);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponsePlayerDealFinalized(PlayerTypes eFromPlayer, PlayerTypes eToPlayer, PlayerTypes eActBy, bool bAccepted)
{
	SKIRM_DESYNC_NOTE_ORDER(eFromPlayer, "PlayerDealFinalized", eToPlayer, eActBy, bAccepted ? 1 : 0);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(eFromPlayer < 0 || eFromPlayer >= MAX_PLAYERS || eToPlayer < 0 || eToPlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvGame& game = GC.getGame();
#ifndef AUI_WARNING_FIXES
	PlayerTypes eActivePlayer = game.getActivePlayer();
#endif

	// is the deal valid?
	if(!game.GetGameDeals()->FinalizeDeal(eFromPlayer, eToPlayer, bAccepted))
	{
		Localization::String strMessage;
		Localization::String strSummary = Localization::Lookup("TXT_KEY_DEAL_EXPIRED");

		CvPlayerAI& kToPlayer = GET_PLAYER(eToPlayer);
		CvPlayerAI& kFromPlayer = GET_PLAYER(eFromPlayer);
#ifndef AUI_WARNING_FIXES
		CvPlayerAI& kActivePlayer = GET_PLAYER(eActivePlayer);
#endif

		strMessage = Localization::Lookup("TXT_KEY_DEAL_EXPIRED_FROM_YOU");
		strMessage << kToPlayer.getNickName();
		kFromPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eToPlayer, -1, -1);

		strMessage = Localization::Lookup("TXT_KEY_DEAL_EXPIRED_FROM_THEM");
		strMessage << kFromPlayer.getNickName();
		kToPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eFromPlayer, -1, -1);
	}
	else
	{
		CvPlayerAI& kToPlayer = GET_PLAYER(eToPlayer);
		CvPlayerAI& kFromPlayer = GET_PLAYER(eFromPlayer);
		if(bAccepted)
		{
			Localization::String strSummary = Localization::Lookup("TXT_KEY_DEAL_ACCEPTED");
			Localization::String strMessage = Localization::Lookup("TXT_KEY_DEAL_ACCEPTED_BY_THEM");
			strMessage << kToPlayer.getNickName();
			kFromPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eToPlayer, -1, -1);

			strSummary = Localization::Lookup("TXT_KEY_DEAL_ACCEPTED");
			strMessage = Localization::Lookup("TXT_KEY_DEAL_ACCEPTED_BY_YOU");
			strMessage << kFromPlayer.getNickName();
			kToPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eFromPlayer, -1, -1);
		}
		else
		{
			if(eActBy == eFromPlayer)
			{
				Localization::String strSummary = Localization::Lookup("TXT_KEY_DEAL_WITHDRAWN");
				Localization::String strMessage = Localization::Lookup("TXT_KEY_DEAL_WITHDRAWN_BY_YOU");
				strMessage << kToPlayer.getNickName();
				kFromPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eToPlayer, -1, -1);

				strSummary = Localization::Lookup("TXT_KEY_DEAL_WITHDRAWN");
				strMessage = Localization::Lookup("TXT_KEY_DEAL_WITHDRAWN_BY_THEM");
				strMessage << kFromPlayer.getNickName();
				kToPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eFromPlayer, -1, -1);
			}
			else
			{
				Localization::String strSummary = Localization::Lookup("TXT_KEY_DEAL_REJECTED");
				Localization::String strMessage = Localization::Lookup("TXT_KEY_DEAL_REJECTED_BY_THEM");
				strMessage << kToPlayer.getNickName();
				kFromPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eToPlayer, -1, -1);

				strSummary = Localization::Lookup("TXT_KEY_DEAL_REJECTED");
				strMessage = Localization::Lookup("TXT_KEY_DEAL_REJECTED_BY_YOU");
				strMessage << kFromPlayer.getNickName();
				kToPlayer.GetNotifications()->Add(NOTIFICATION_PLAYER_DEAL_RESOLVED, strMessage.toUTF8(), strSummary.toUTF8(), eFromPlayer, -1, -1);
			}
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponsePlayerOption(PlayerTypes ePlayer, PlayerOptionTypes eOption, bool bValue)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(ePlayer).setOption(eOption, bValue);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponsePledgeMinorProtection(PlayerTypes ePlayer, PlayerTypes eMinor, bool bValue, bool bPledgeNowBroken)
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eMinor < 0 || eMinor >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(eMinor).GetMinorCivAI()->DoChangeProtectionFromMajor(ePlayer, bValue, bPledgeNowBroken);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponsePushMission(PlayerTypes ePlayer, int iUnitID, MissionTypes eMission, int iData1, int iData2, int iFlags, bool bShift)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "PushMission", iUnitID, eMission, iData1 * 1000 + iData2);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
#endif
	CvUnit::dispatchingNetMessage(true);

#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#ifdef SKIRM_OPTIMIZATIONS_9
	if(SkirmMpRejectIncomingUnitOrder(ePlayer, iUnitID, (int)eMission, "REJECTED_TURN_LOADING_IN"))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#endif
#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
	if(SkirmMpRejectDuplicateIncomingOrder(ePlayer, iUnitID, (int)eMission, iData1, iData2, iFlags, bShift))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
	SkirmMpNotifyIncomingUnitOrder(ePlayer, iUnitID, (int)eMission);
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);

#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
#if !defined(SKIRM_OPTIMIZATIONS_9) && !defined(SKIRM_OPTIMIZATION_5)
	CvGame& game = GC.getGame();
	if (game.isGameMultiPlayer() && kPlayer.isHuman())
	{
		if (!game.getHasReceivedFirstMission())
		{
			//SLOG("--- RECEIVED FIRST MISSION THIS TURN ---");
			game.setHasReceivedFirstMission(true);
		}
		game.setMPOrderedMoveOnTurnLoading(false);
	}
	float t1;
	float t2;
	game.GetTurnTimerData(t1, t2);
	//SLOG("%f %f RESPONSE push mission player: %d unitID: %d", t1, t2, (int)ePlayer, iUnitID);
#endif
#endif
#ifdef REMOVE_PARADROP_ANIMATION
	if (eMission == CvTypes::getMISSION_PARADROP())
		eMission = (MissionTypes)-2;
#endif
	if(pkUnit != NULL)
	{
		pkUnit->PushMission(eMission, iData1, iData2, iFlags, bShift, true);
	}

	CvUnit::dispatchingNetMessage(false);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseGreatPersonChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "GreatPersonChoice", eGreatPersonUnit, -1, -1);
	if (NativeCivs::CreativeChoice(ePlayer, eGreatPersonUnit)) return;
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pCity = kPlayer.GetGreatPersonSpawnCity(eGreatPersonUnit);
#ifdef NET_FIX_SINGLE_USE_ABILITY_DUPE
	if (pCity && (kPlayer.GetNumFreeGreatPeople() > 0))
#else
	if(pCity)
#endif
	{
		// GJS NQMP - changed 2nd parameter to false so that "free" Great People from liberty finisher & buildings are actually free
		pCity->GetCityCitizens()->DoSpawnGreatPerson(eGreatPersonUnit, false, false);
	}
	kPlayer.ChangeNumFreeGreatPeople(-1);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseMayaBonusChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "MayaBonusChoice", eGreatPersonUnit, -1, -1);
	if (NativeCivs::CreativeChoice(ePlayer, eGreatPersonUnit)) return;
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pCity = kPlayer.GetGreatPersonSpawnCity(eGreatPersonUnit);
#ifdef NET_FIX_SINGLE_USE_ABILITY_DUPE
	if (pCity && (kPlayer.GetNumMayaBoosts() > 0))
#else
	if(pCity)
#endif
	{
#ifdef ENHANCED_GRAPHS
		pCity->GetCityCitizens()->DoSpawnGreatPerson(eGreatPersonUnit, true, false, true);
#else
		pCity->GetCityCitizens()->DoSpawnGreatPerson(eGreatPersonUnit, true, false);
#endif
	}
	kPlayer.ChangeNumMayaBoosts(-1);
	kPlayer.GetPlayerTraits()->SetUnitBaktun(eGreatPersonUnit);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseFaithGreatPersonChoice(PlayerTypes ePlayer, UnitTypes eGreatPersonUnit)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "FaithGreatPersonChoice", eGreatPersonUnit, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pCity = kPlayer.GetGreatPersonSpawnCity(eGreatPersonUnit);
	if(pCity)
	{
		pCity->GetCityCitizens()->DoSpawnGreatPerson(eGreatPersonUnit, true, true);
	}
	kPlayer.ChangeNumFaithGreatPeople(-1);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseGoodyChoice(PlayerTypes ePlayer, int iPlotX, int iPlotY, GoodyTypes eGoody, int iUnitID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "GoodyChoice", iUnitID, eGoody, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvPlot* pPlot = GC.getMap().plot(iPlotX, iPlotY);
	CvUnit* pUnit = kPlayer.getUnit(iUnitID);
#ifdef SKIRM_OPTIMIZATIONS
	if (pPlot == NULL || pUnit == NULL) return;
#endif
	kPlayer.receiveGoody(pPlot, eGoody, pUnit);
}

//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseArchaeologyChoice(PlayerTypes ePlayer, ArchaeologyChoiceType eChoice)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "ArchaeologyChoice", eChoice, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	kPlayer.GetCulture()->DoArchaeologyChoice(eChoice);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseIdeologyChoice(PlayerTypes ePlayer, PolicyBranchTypes eChoice)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "IdeologyChoice", eChoice, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	kPlayer.GetPlayerPolicies()->SetPolicyBranchUnlocked(eChoice, true, false);
}
//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
void CvDllNetMessageHandler::ResponseRenameCity(PlayerTypes ePlayer, int iCityID, _In_z_ const char* szName)
#else
void CvDllNetMessageHandler::ResponseRenameCity(PlayerTypes ePlayer, int iCityID, const char* szName)
#endif
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvCity* pkCity = kPlayer.getCity(iCityID);
	if(pkCity)
	{
		CvString strName = szName;
		pkCity->setName(strName);
	}
}
//------------------------------------------------------------------------------
#ifdef AUI_WARNING_FIXES
void CvDllNetMessageHandler::ResponseRenameUnit(PlayerTypes ePlayer, int iUnitID, _In_z_ const char* szName)
#else
void CvDllNetMessageHandler::ResponseRenameUnit(PlayerTypes ePlayer, int iUnitID, const char* szName)
#endif
{
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);
	if(pkUnit)
	{
		CvString strName = szName;
		pkUnit->setName(strName);
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseResearch(PlayerTypes ePlayer, TechTypes eTech, int iDiscover, bool bShift)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "Research", eTech, iDiscover, -1);
	ResponseResearch(ePlayer, eTech, iDiscover, NO_PLAYER, bShift);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseResearch(PlayerTypes ePlayer, TechTypes eTech, int iDiscover, PlayerTypes ePlayerToStealFrom, bool bShift)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "Research", eTech, iDiscover, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvTeam& kTeam = GET_TEAM(kPlayer.getTeam());

	// Free tech
	if(iDiscover > 0)
	{
		// Make sure we can research this tech for free
		if(kPlayer.GetPlayerTechs()->CanResearchForFree(eTech))
		{
			kTeam.setHasTech(eTech, true, ePlayer, true, true);

			if(iDiscover > 1)
			{
				if(ePlayer == GC.getGame().getActivePlayer())
				{
					kPlayer.chooseTech(iDiscover - 1);
				}
			}
			kPlayer.SetNumFreeTechs(max(0, iDiscover - 1));
		}
	}
	// Stealing tech
	else if(ePlayerToStealFrom != NO_PLAYER)
	{
		// make sure we can still take a tech
		CvAssertMsg(kPlayer.GetEspionage()->m_aiNumTechsToStealList[ePlayerToStealFrom] > 0, "No techs to steal from player");
		CvAssertMsg(kPlayer.GetEspionage()->m_aaPlayerStealableTechList[ePlayerToStealFrom].size() > 0, "No techs to be stolen from this player");
		CvAssertMsg(kPlayer.GetPlayerTechs()->CanResearch(eTech), "Player can't research this technology");
		CvAssertMsg(GET_TEAM(GET_PLAYER(ePlayerToStealFrom).getTeam()).GetTeamTechs()->HasTech(eTech), "ePlayerToStealFrom does not have the requested tech");
		if (kPlayer.GetEspionage()->m_aiNumTechsToStealList[ePlayerToStealFrom] > 0)
		{
			kTeam.setHasTech(eTech, true, ePlayer, true, true);
			kPlayer.GetEspionage()->m_aiNumTechsToStealList[ePlayerToStealFrom]--;
		}
	}
	// Normal tech
	else
	{
		CvPlayerTechs* pPlayerTechs = kPlayer.GetPlayerTechs();
		CvTeamTechs* pTeamTechs = kTeam.GetTeamTechs();

		if(eTech == NO_TECH)
		{
			kPlayer.clearResearchQueue();
		}
		else if(pPlayerTechs->CanEverResearch(eTech))
		{
			if((pTeamTechs->HasTech(eTech) || pPlayerTechs->IsResearchingTech(eTech)) && !bShift)
			{
				kPlayer.clearResearchQueue();
			}

			kPlayer.pushResearch(eTech, !bShift);
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseReturnCivilian(PlayerTypes ePlayer, PlayerTypes eToPlayer, int iUnitID, bool bReturn)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "ReturnCivilian", iUnitID, eToPlayer, bReturn ? 1 : 0);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS || eToPlayer < 0 || eToPlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	GET_PLAYER(ePlayer).DoCivilianReturnLogic(bReturn, eToPlayer, iUnitID);
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSellBuilding(PlayerTypes ePlayer, int iCityID, BuildingTypes eBuilding)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "SellBuilding", iCityID, eBuilding, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvCity* pCity = GET_PLAYER(ePlayer).getCity(iCityID);
	if(pCity)
	{
		pCity->GetCityBuildings()->DoSellBuilding(eBuilding);

		ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
		if (pkScriptSystem) 
		{
			CvLuaArgsHandle args;
			args->Push(ePlayer);
			args->Push(iCityID);
			args->Push(eBuilding);

			bool bResult;
			LuaSupport::CallHook(pkScriptSystem, "CitySoldBuilding", args.get(), bResult);
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSetCityAIFocus(PlayerTypes ePlayer, int iCityID, CityAIFocusTypes eFocus)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "SetCityAIFocus", iCityID, eFocus, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvCity* pCity = GET_PLAYER(ePlayer).getCity(iCityID);
	if(pCity != NULL)
	{
		CvCityCitizens* pkCitizens = pCity->GetCityCitizens();
		if(pkCitizens != NULL)
		{
			pkCitizens->SetFocusType(eFocus);
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSetCityAvoidGrowth(PlayerTypes ePlayer, int iCityID, bool bAvoidGrowth)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "SetCityAvoidGrowth", iCityID, bAvoidGrowth ? 1 : 0, -1);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvCity* pCity = GET_PLAYER(ePlayer).getCity(iCityID);
	if(pCity != NULL)
	{
		CvCityCitizens* pkCitizens = pCity->GetCityCitizens();
		if(pkCitizens != NULL)
		{
			pkCitizens->SetForcedAvoidGrowth(bAvoidGrowth);
		}
	}
}
#ifdef SKIRM_OPTIMIZATIONS
void CvDllNetMessageHandler::ResponseSwapUnits(PlayerTypes ePlayer, int iUnitID, MissionTypes eMission, int iData1, int iData2, int iFlags, bool bShift)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "SwapUnits", iUnitID, eMission, iData1 * 1000 + iData2);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
#endif
	CvUnit::dispatchingNetMessage(true);

#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#ifdef SKIRM_OPTIMIZATIONS_9
	if(SkirmMpRejectIncomingUnitOrder(ePlayer, iUnitID, (int)eMission, "REJECTED_TURN_LOADING_IN"))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#endif
#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
	if(SkirmMpRejectDuplicateIncomingOrder(ePlayer, iUnitID, (int)eMission, iData1, iData2, iFlags, bShift))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
	SkirmMpNotifyIncomingUnitOrder(ePlayer, iUnitID, (int)eMission);
#endif

	if (ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}

	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);

	if (pkUnit != NULL)
	{
		CvMap& kMap = GC.getMap();

		if (kMap.isPlot(iData1, iData2))
		{
			CvPlot* pkTargetPlot = kMap.plot(iData1, iData2);
			CvPlot* pkOriginationPlot = pkUnit->plot();

			if (pkTargetPlot != NULL && pkOriginationPlot != NULL)
			{
				CvUnit* pkSwapTarget = NULL;

#ifdef SKIRM_OPTIMIZATIONS_2
				for (int iI = 0; iI < pkTargetPlot->getNumUnits(); iI++)
				{
					CvUnit* pkUnit2 = pkTargetPlot->getUnitByIndex(iI);
					if (pkUnit2 && pkUnit2->AreUnitsOfSameType(*pkUnit))
					{
						if (pkSwapTarget == NULL || pkUnit2->GetID() < pkSwapTarget->GetID())
						{
							pkSwapTarget = pkUnit2;
						}
					}
				}
#else
				for (int iI = 0; iI < pkTargetPlot->getNumUnits(); iI++)
				{
					CvUnit* pkUnit2 = pkTargetPlot->getUnitByIndex(iI);
					if (pkUnit2 && pkUnit2->AreUnitsOfSameType(*pkUnit))
					{
						pkSwapTarget = pkUnit2;
						break; 
					}
				}
#endif

		
				if (pkSwapTarget != NULL)
				{
					pkUnit->PushMission(CvTypes::getMISSION_MOVE_TO(), iData1, iData2, MOVE_IGNORE_STACKING, bShift, true);

					pkSwapTarget->PushMission(CvTypes::getMISSION_MOVE_TO(), pkOriginationPlot->getX(), pkOriginationPlot->getY());
				}
			}
		}
	}
	CvUnit::dispatchingNetMessage(false);
}
#else
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseSwapUnits(PlayerTypes ePlayer, int iUnitID, MissionTypes eMission, int iData1, int iData2, int iFlags, bool bShift)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "SwapUnits", iUnitID, eMission, iData1 * 1000 + iData2);
#ifdef SKIRM_TURN_TIMER_LATE_ORDER_EXTENSION
	GC.getGame().ExtendTurnTimerForLateOrder(ePlayer, /*bSending*/ false);
#endif
	CvUnit::dispatchingNetMessage(true);

#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
#ifdef SKIRM_OPTIMIZATIONS_9
	if(SkirmMpRejectIncomingUnitOrder(ePlayer, iUnitID, (int)eMission, "REJECTED_TURN_LOADING_IN"))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#endif
#ifdef SKIRM_OPTIMIZATION_5_DEDUPE_INCOMING_ORDERS
	if(SkirmMpRejectDuplicateIncomingOrder(ePlayer, iUnitID, (int)eMission, iData1, iData2, iFlags, bShift))
	{
		CvUnit::dispatchingNetMessage(false);
		return;
	}
#endif
#if defined(SKIRM_OPTIMIZATIONS_9) || defined(SKIRM_OPTIMIZATION_5)
	SkirmMpNotifyIncomingUnitOrder(ePlayer, iUnitID, (int)eMission);
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);
	CvUnit* pkUnit = kPlayer.getUnit(iUnitID);

	if(pkUnit != NULL)
	{
		// Get target plot
		CvMap& kMap = GC.getMap();
#ifdef SKIRM_OPTIMIZATIONS_2
		if(!kMap.isPlot(iData1, iData2))
		{
			CvUnit::dispatchingNetMessage(false);
			return;
		}
#endif
		CvPlot* pkTargetPlot = kMap.plot(iData1, iData2);

		if(pkTargetPlot != NULL)
		{
			CvPlot* pkOriginationPlot = pkUnit->plot();

			// Find unit to move out
#ifdef SKIRM_OPTIMIZATIONS_2
			CvUnit* pkBestSwap = NULL;
			for(int iI = 0; iI < pkTargetPlot->getNumUnits(); iI++)
			{
				CvUnit* pkUnit2 = pkTargetPlot->getUnitByIndex(iI);
				if(pkUnit2 && pkUnit2->AreUnitsOfSameType(*pkUnit))
				{
					if(pkBestSwap == NULL || pkUnit2->GetID() < pkBestSwap->GetID())
					{
						pkBestSwap = pkUnit2;
					}
				}
			}
			if(pkBestSwap != NULL)
			{
				CvUnit* pkUnit2 = pkBestSwap;
#else
			for(int iI = 0; iI < pkTargetPlot->getNumUnits(); iI++)
			{
				CvUnit* pkUnit2 = pkTargetPlot->getUnitByIndex(iI);

				if(pkUnit2 && pkUnit2->AreUnitsOfSameType(*pkUnit))
				{
#endif
#ifdef GAME_ALLOW_ONLY_ONE_UNIT_MOVE_ON_TURN_LOADING
					CvGame& game = GC.getGame();
					if (game.isGameMultiPlayer() && kPlayer.isHuman())
					{
						if (!game.getHasReceivedFirstMission())
						{
							//SLOG("--- RECEIVED FIRST MISSION THIS TURN ---");
							game.setHasReceivedFirstMission(true);
						}
						game.setMPOrderedMoveOnTurnLoading(false);
					}
					float t1;
					float t2;
					game.GetTurnTimerData(t1, t2);
					//SLOG("%f %f RESPONSE swap units player: %d unitID: %d", t1, t2, (int)ePlayer, iUnitID);
#endif
					// Start the swap
					pkUnit->PushMission(CvTypes::getMISSION_MOVE_TO(), iData1, iData2, MOVE_IGNORE_STACKING, bShift, true);

					// Move the other unit back out, again splitting if necessary
					pkUnit2->PushMission(CvTypes::getMISSION_MOVE_TO(), pkOriginationPlot->getX(), pkOriginationPlot->getY());
#ifdef SKIRM_OPTIMIZATIONS_2
			}
#else
				}
			}
#endif
		}
	}
	CvUnit::dispatchingNetMessage(false);
}
#endif
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseUpdateCityCitizens(PlayerTypes ePlayer, int iCityID)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "UpdateCityCitizens", iCityID, -1, -1);
#ifdef SKIRM_OPTIMIZATIONS_2
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvCity* pCity = GET_PLAYER(ePlayer).getCity(iCityID);
	if(NULL != pCity && pCity->GetCityCitizens())
	{
		CvCityCitizens* pkCitizens = pCity->GetCityCitizens();
		if(pkCitizens != NULL)
		{
			pkCitizens->DoVerifyWorkingPlots();
			pkCitizens->DoReallocateCitizens();
		}
	}
}
//------------------------------------------------------------------------------
void CvDllNetMessageHandler::ResponseUpdatePolicies(PlayerTypes ePlayer, bool bNOTPolicyBranch, int iPolicyID, bool bValue)
{
	SKIRM_DESYNC_NOTE_ORDER(ePlayer, "UpdatePolicies", iPolicyID, bNOTPolicyBranch ? 1 : 0, bValue ? 1 : 0);
#ifdef SKIRM_OPTIMIZATIONS_8
	if(ePlayer < 0 || ePlayer >= MAX_PLAYERS)
	{
		return;
	}
#endif
	CvPlayerAI& kPlayer = GET_PLAYER(ePlayer);

	// Policy Update
	if(bNOTPolicyBranch)
	{
		const PolicyTypes ePolicy = static_cast<PolicyTypes>(iPolicyID);
		if(bValue)
		{
			kPlayer.doAdoptPolicy(ePolicy);
		}
		else
		{
			kPlayer.setHasPolicy(ePolicy, bValue);
			kPlayer.DoUpdateHappiness();
#ifdef AUI_CITIZENS_MID_TURN_ASSIGN_RUNS_SELF_CONSISTENCY
			kPlayer.doSelfConsistencyCheckAllCities();
#endif
		}
	}
	// Policy Branch Update
	else
	{
		const PolicyBranchTypes eBranch = static_cast<PolicyBranchTypes>(iPolicyID);
		CvPlayerPolicies* pPlayerPolicies = kPlayer.GetPlayerPolicies();

		// If Branch was blocked by another branch, then unblock this one - this may be the only thing this NetMessage does
		if(pPlayerPolicies->IsPolicyBranchBlocked(eBranch))
		{
			// Can't switch to a Branch that's still locked. DoUnlockPolicyBranch below will handle this for us
			if(pPlayerPolicies->IsPolicyBranchUnlocked(eBranch))
			{
				//pPlayerPolicies->ChangePolicyBranchBlockedCount(eBranch, -1);
				pPlayerPolicies->DoSwitchToPolicyBranch(eBranch);
			}
		}

		// Unlock the branch if it hasn't been already
		if(!pPlayerPolicies->IsPolicyBranchUnlocked(eBranch))
		{
			pPlayerPolicies->DoUnlockPolicyBranch(eBranch);
		}
	}
}
//------------------------------------------------------------------------------
