/*	-------------------------------------------------------------------------------------------------------
	CvTurnReset.cpp -- the Reset Turn button (UI/MiniMapPanel.lua)

	While at peace, a player can undo what they did this turn, up to the turn set in the lobby (the Reset Turn
	checkbox and its number box: CvGame::IsTurnResetOption, GetTurnResetLastTurnOption, 50 unless changed):
	- unit moves: back to the tile, moves and embarked state each unit had before its first move
	- cities founded: destroyed, and the settler (or whatever founded it) rebuilt on its start tile
	- trade routes sent: cancelled, and the caravan or cargo ship rebuilt unsent on its start tile; one moved to a
	  new home city goes back to where it started the turn
	- tiles bought with gold: back to their old owner, the gold refunded and the next tile's price back down
	- units deleted: rebuilt where they started the turn (cargo that died with them too), the scrap gold taken back
	- tile work: progress taken off, finished improvements, roads and chopped features put back, chop
	  production and food taken back from the city, build gold refunded, a Work Boat used up rebuilt
	- deals made this turn: broken on both sides (CvGameDeals::DoCancelTurnResetDeals)
	The reset is confirmed before it is applied (OnTurnResetRequest and on, below). The button sends a request with
	GetTurnResetFingerprint. Every client marks the reset pending, and UI/SnowveTurnResetLock.lua locks the screen
	("<Player> is resetting their turn") so nobody moves while it settles. Every other connected human player's
	client answers whether its own fingerprint matches; the requester's client waits for them all and sends one
	COMMIT, or CANCEL when one differed (the views of the turn differ: another player's message reached a client in
	another order) or not everyone answered within 15 seconds. COMMIT and CANCEL are the same message on every
	client, so every client applies the reset, or none does. The lock is screen-only on purpose: refusing moves in
	the DLL would itself desync, since a move can reach one client inside the window and another outside it. A move
	sent just before the lock can still land on either side of COMMIT on different clients, so each client checks
	its fingerprint again at COMMIT and warns in chat if it changed.
	Everything else (gold spent elsewhere, production, research, promotions) stays.

	Recording happens as the turn goes:
	- CvUnit::move -> RecordUnitTurnStart, before moves are spent, so the first call is the start of turn
	- CvUnit::found -> RecordUnitConsumed, BeginTurnResetFound, CvPlayer::found, EndTurnResetFound
	- CvUnit::build -> IsTurnResetBuild, BeginTurnResetBuild, the work, RecordUnitConsumed for a unit the build
	  uses up, EndTurnResetBuild; CvPlot::changeBuildProgress -> RecordTurnResetChop; the build mission's
	  gold cost -> RecordTurnResetGoldSpent
	- CvPlayer::initUnit while founding -> RecordTurnResetUnitCreated (free units: Honor's Great General)
	- CvCity::Purchase -> RecordTurnResetCityPurchase (a city with unit or building purchases can't be undone)
	- CvCity::BuyPlot -> RecordTurnResetPlotBuy, before the tile changes hands
	- CvUnit::makeTradeRoute -> RecordUnitConsumed, the route, RecordTurnResetTradeRoute;
	  CvUnit::changeTradeUnitHomeCity -> RecordUnitTurnStart (it teleports rather than moves)
	- CvUnit::DoSpreadReligion / DoRemoveHeresy -> RecordTurnResetReligiousAction: blocks the reset for the rest of
	  the turn. Undoing a spread would mean putting the city's religion state back, which also erases any other
	  player's spread into that city this turn, and taking back what a conversion paid out (adoption gold, Croatia's
	  free Cathedral, science per follower of another religion).
	- CvUnit::kill of a barbarian unit (the killer) and the barbarian camp in CvUnit::setXY ->
	  RecordTurnResetBarbarians: blocks the reset for the rest of the turn. The kill's XP and rewards and the camp's
	  gold stay, and the unit getting its tile and moves back could collect more. Barbarians only exist in snowve
	  games through Han's Border Tribe camps.
	- CvTeam::setHasTech -> RecordTurnResetTech for each human on the team: a technology gained during the turn
	  (a policy's free tech, a teammate's action, ...) blocks the reset for the rest of the turn, since its effects
	  (TeamSetHasTech Lua, revealed resources, unlocks) can't be undone. Research finishing in a player's turn-start
	  processing (CvPlayer::setTurnActive -> doTurn) doesn't count: Begin/EndTurnResetTurnProcessing wrap it.
	- CvUnit::kill -> RecordTurnResetUnitKilled: a Great Person used up during the turn (planted, bulbed, trade
	  mission, golden age, ...) blocks the reset for the rest of the turn, since its effect can't be undone
	- CvUnit::doCommand(COMMAND_DELETE) -> BeginTurnResetScrap, CvUnit::scrap, EndTurnResetScrap: the unit and its
	  cargo recorded as used up, and the scrap gold as negative m_iTurnResetGold. A Great Person deleted isn't
	  "used up": deleting it does nothing to undo. Taking the gold back must not leave the player in debt (it may
	  have gone on something the reset keeps, a purchase in an older city or an upgrade): TURN_RESET_GOLD_SPENT.
	For humans, queued multi-turn orders (ongoing builds, long moves) only run once the turn is ended, when the
	reset is no longer available, so everything recorded while the turn is active came from this turn's orders.

	The state is per game turn (PrepareTurnReset clears it when the turn changes), saved with the player
	(CvPlayer version 21), and applied on every client from CvDllNetMessageHandler::ResponseGiftUnit (TURN_RESET_MESSAGE_BASE - fingerprint).
	------------------------------------------------------------------------------------------------------- */
#include "CvGameCoreDLLPCH.h"
#include "CvGlobals.h"
#include "CvMap.h"
#include "CvPlot.h"
#include "CvCity.h"
#include "CvUnit.h"
#include "CvTeam.h"
#include "CvPlayerAI.h"
#include "CvPlayer.h"
#include "CvGameCoreUtils.h"
#include "CvDealClasses.h"
#include "CvImprovementClasses.h"
#include "CvTreasury.h"
#include "CvInternalGameCoreUtils.h"
#include "ICvDLLUserInterface.h"
#include "CvDllCity.h"

// Depth of players' turn-start processing in progress (CvPlayer::setTurnActive -> doTurn, doTurnUnits). Not saved:
// it only spans that call.
static int s_iTurnResetTurnProcessingDepth = 0;

// A unit being deleted (CvUnit::doCommand(COMMAND_DELETE), Begin/EndTurnResetScrap). Not saved: it only spans that call.
static int s_iTurnResetScrapDepth = 0;

// A requested reset waiting to be confirmed, per requesting player. Each client's own view, not saved and not
// part of the game state: it only drives the replies, the lock screen and the requester's decision.
struct TurnResetPending
{
	bool bPending;
	int iFingerprint;					// the requester's, from the request
	bool bDecided;						// the requester's client: COMMIT or CANCEL sent
	bool abAwaiting[MAX_MAJOR_CIVS];	// the requester's client: players whose answer hasn't come
	bool bCommitted;					// a reset of this player's was applied, in game turn iCommittedTurn,
	int iCommittedTurn;					// from a request with fingerprint iCommittedFingerprint
	int iCommittedFingerprint;
};
static TurnResetPending s_aTurnResetPending[MAX_MAJOR_CIVS];

// How far from a new city its founding can claim tiles: the first ring, more from Colonialism and civ traits, and
// New Zealand's Lua claims resources within 2. Only tiles the founding actually changed are kept.
static const int TURN_RESET_FOUND_RADIUS = 5;

//	--------------------------------------------------------------------------------
/// Starts this game turn's record if the turn changed. False when the game has no Reset Turn or is past its last
/// turn: nothing is recorded.
bool CvPlayer::PrepareTurnReset()
{
	CvGame& kGame = GC.getGame();
	if(!kGame.IsTurnResetOption() || kGame.getElapsedGameTurns() > kGame.GetTurnResetLastTurnOption())
	{
		return false;
	}
	const int iTurn = kGame.getGameTurn();
	if(m_iTurnResetTurn != iTurn)
	{
		m_iTurnResetTurn = iTurn;
		m_aTurnResetUnits.clear();
		m_aTurnResetPlots.clear();
		m_aTurnResetCities.clear();
		m_aTurnResetChops.clear();
		m_aiTurnResetCreatedUnits.clear();
		m_aiTurnResetTradeRoutes.clear();
		m_aiTurnResetPlotBuys.clear();
		m_iTurnResetGold = 0;
		m_iTurnResetImprovementsBuilt = 0;
		m_bTurnResetGreatPersonUsed = false;
		m_bTurnResetReligionUsed = false;
		m_bTurnResetBarbarians = false;
		m_bTurnResetTech = false;
	}
	return true;
}

//	--------------------------------------------------------------------------------
/// The unit's tile, moves and embarked state, unless it was already recorded this turn
void CvPlayer::RecordUnitTurnStart(const CvUnit& kUnit)
{
	if(kUnit.getOwner() != GetID() || !PrepareTurnReset())
	{
		return;
	}
	const int iUnitID = kUnit.GetID();
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		if(m_aTurnResetUnits[ui].iUnitID == iUnitID)
		{
			return;
		}
	}
	TurnResetUnit kEntry;
	kEntry.iUnitID = iUnitID;
	kEntry.iX = kUnit.getX();
	kEntry.iY = kUnit.getY();
	kEntry.iMoves = kUnit.getMoves();
	kEntry.bEmbarked = kUnit.isEmbarked();
	kEntry.bConsumed = false;
	kEntry.iUnitType = kUnit.getUnitType();
	kEntry.iUnitAI = kUnit.AI_getUnitAIType();
	kEntry.iExperience = 0;
	kEntry.iLevel = 0;
	kEntry.iDamage = 0;
	kEntry.iReligion = NO_RELIGION;
	kEntry.iReligiousStrength = 0;
	kEntry.iSpreadsLeft = -1;
	m_aTurnResetUnits.push_back(kEntry);
}

//	--------------------------------------------------------------------------------
/// The unit is about to be used up (founding a city, a build that uses it up, a trade route, deleted): remember what
/// it takes to rebuild it
void CvPlayer::RecordUnitConsumed(const CvUnit& kUnit)
{
	RecordUnitTurnStart(kUnit);
	if(kUnit.getOwner() != GetID() || !PrepareTurnReset())
	{
		return;
	}
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		TurnResetUnit& kEntry = m_aTurnResetUnits[ui];
		if(kEntry.iUnitID == kUnit.GetID())
		{
			kEntry.bConsumed = true;
			kEntry.iUnitType = kUnit.getUnitType();
			kEntry.iUnitAI = kUnit.AI_getUnitAIType();
			kEntry.iExperience = kUnit.getExperience();
			kEntry.iLevel = kUnit.getLevel();
			kEntry.iDamage = kUnit.getDamage();
			kEntry.strName = kUnit.getNameNoDesc();
			kEntry.iReligion = kUnit.GetReligionData()->GetReligion();
			kEntry.iReligiousStrength = kUnit.GetReligionData()->GetReligiousStrength();
			kEntry.iSpreadsLeft = std::max(0, kUnit.GetReligionData()->GetSpreadsLeft());
			kEntry.aiPromotions.clear();
			for(int iI = 0; iI < GC.getNumPromotionInfos(); iI++)
			{
				if(kUnit.isHasPromotion((PromotionTypes)iI))
				{
					kEntry.aiPromotions.push_back(iI);
				}
			}
			return;
		}
	}
}

//	--------------------------------------------------------------------------------
/// From CvUnit::makeTradeRoute once the route exists (the unit was already recorded as used up): the reset
/// cancels the route and rebuilds the unit
void CvPlayer::RecordTurnResetTradeRoute(int iRouteID, const CvUnit& kUnit)
{
	if(kUnit.getOwner() != GetID() || !PrepareTurnReset())
	{
		return;
	}
	m_aiTurnResetTradeRoutes.push_back(iRouteID);
	m_aiTurnResetTradeRoutes.push_back(kUnit.GetID());
}

//	--------------------------------------------------------------------------------
/// From CvUnit::kill. A Great Person going away during this player's turn was used up (planted, bulbed, trade
/// mission, golden age, gifted, ...): what it did can't be undone, so the reset is off until next turn.
/// DoTurnReset itself removes Honor's free Great General; that sets the flag too, but the reset then starts the
/// turn's record over, which clears it. Not for one deleted (BeginTurnResetScrap): the reset rebuilds it.
void CvPlayer::RecordTurnResetUnitKilled(const CvUnit& kUnit)
{
	if(s_iTurnResetScrapDepth > 0 || !kUnit.IsGreatPerson() || !isTurnActive() || !PrepareTurnReset())
	{
		return;
	}
	m_bTurnResetGreatPersonUsed = true;
}

//	--------------------------------------------------------------------------------
/// From CvUnit::doCommand(COMMAND_DELETE), just before CvUnit::scrap: the unit and any cargo dying with it
/// (CvUnit::kill kills a transport's cargo) are recorded as used up, so the reset rebuilds them, and the scrap gold
/// it is about to pay is taken off m_iTurnResetGold, so the reset takes it back. Until EndTurnResetScrap, killing a
/// Great Person doesn't count as using it up. A unit that appeared while founding a city this turn (Honor's Great
/// General) isn't rebuilt: the reset removes it anyway.
void CvPlayer::BeginTurnResetScrap(const CvUnit& kUnit)
{
	s_iTurnResetScrapDepth++;
	if(kUnit.getOwner() != GetID() || !isHuman() || !isTurnActive() || s_iTurnResetTurnProcessingDepth > 0 ||
	        kUnit.plot() == NULL || !kUnit.canScrap() || !PrepareTurnReset())
	{
		return;
	}
	CvPlot* pPlot = kUnit.plot();
	// what CvUnit::scrap pays: on our own land only, cargo included
	if(pPlot->getOwner() == GetID())
	{
		m_iTurnResetGold -= kUnit.GetScrapGold();
	}

	int iTransportEntry = -1;
	if(std::find(m_aiTurnResetCreatedUnits.begin(), m_aiTurnResetCreatedUnits.end(), kUnit.GetID()) == m_aiTurnResetCreatedUnits.end())
	{
		RecordUnitConsumed(kUnit);
		for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
		{
			if(m_aTurnResetUnits[ui].iUnitID == kUnit.GetID())
			{
				iTransportEntry = (int)ui;
				break;
			}
		}
	}

	// Cargo goes back aboard: one that didn't move by itself this turn is rebuilt where the transport started the
	// turn, after it (entries are rebuilt in order), so it loads onto it again (CvUnit::setXY -> load)
	for(int iI = 0; iI < pPlot->getNumUnits(); iI++)
	{
		const CvUnit* pCargo = pPlot->getUnitByIndex(iI);
		if(pCargo == NULL || pCargo->getTransportUnit() != &kUnit ||
		        std::find(m_aiTurnResetCreatedUnits.begin(), m_aiTurnResetCreatedUnits.end(), pCargo->GetID()) != m_aiTurnResetCreatedUnits.end())
		{
			continue;
		}
		const unsigned int uiBefore = m_aTurnResetUnits.size();
		RecordUnitConsumed(*pCargo);
		if(m_aTurnResetUnits.size() > uiBefore && iTransportEntry >= 0)
		{
			TurnResetUnit& kCargoEntry = m_aTurnResetUnits.back();
			kCargoEntry.iX = m_aTurnResetUnits[iTransportEntry].iX;
			kCargoEntry.iY = m_aTurnResetUnits[iTransportEntry].iY;
			kCargoEntry.bEmbarked = false;
		}
	}
}

//	--------------------------------------------------------------------------------
/// After CvUnit::scrap (see BeginTurnResetScrap)
void CvPlayer::EndTurnResetScrap()
{
	if(s_iTurnResetScrapDepth > 0)
	{
		s_iTurnResetScrapDepth--;
	}
}

//	--------------------------------------------------------------------------------
/// A unit of ours spread a religion (Missionary, Great Prophet) or removed heresy (Inquisitor) during our turn:
/// city religion changes aren't undone (see the top of this file), so the reset is off until next turn
void CvPlayer::RecordTurnResetReligiousAction()
{
	if(!isTurnActive() || !PrepareTurnReset())
	{
		return;
	}
	m_bTurnResetReligionUsed = true;
}

//	--------------------------------------------------------------------------------
/// During our turn we killed a barbarian unit or cleared a barbarian camp: the rewards stay, so the reset is off
/// until next turn (see the top of this file)
void CvPlayer::RecordTurnResetBarbarians()
{
	if(!isHuman() || !isTurnActive() || !PrepareTurnReset())
	{
		return;
	}
	m_bTurnResetBarbarians = true;
}

//	--------------------------------------------------------------------------------
/// Our team gained a technology during our turn: the reset is off until next turn (see the top of this file)
void CvPlayer::RecordTurnResetTech()
{
	if(s_iTurnResetTurnProcessingDepth > 0 || !GC.getGame().isFinalInitialized() || !isHuman() || !isTurnActive() ||
	        !PrepareTurnReset())
	{
		return;
	}
	m_bTurnResetTech = true;
}

//	--------------------------------------------------------------------------------
/// The request, on every client (this is the requester). The requester's client works out who must answer;
/// every other human player's client answers whether its fingerprint for us matches the one sent.
void CvPlayer::OnTurnResetRequest(int iFingerprint)
{
	if(GetID() < 0 || GetID() >= MAX_MAJOR_CIVS)
	{
		return;
	}
	CvGame& kGame = GC.getGame();
	TurnResetPending& kPending = s_aTurnResetPending[GetID()];
	// One request at a time. Clicks sent before the first request came back queue up in the network stream; each
	// would start the replies over and could commit twice. Every client gets the messages in the same order and
	// sets and clears bPending on the same ones, so every client drops the same requests. Also dropped: one that
	// repeats the reset just applied this turn (sent before it was applied, delivered after).
	if(kPending.bPending)
	{
		return;
	}
	if(kPending.bCommitted && kPending.iCommittedTurn == kGame.getGameTurn() && kPending.iCommittedFingerprint == iFingerprint)
	{
		return;
	}
	kPending.bPending = true;
	kPending.iFingerprint = iFingerprint;
	kPending.bDecided = false;
	for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
	{
		kPending.abAwaiting[iI] = false;
	}
	DLLUI->setDirty(GameData_DIRTY_BIT, true);

	const PlayerTypes eActive = kGame.getActivePlayer();
	if(eActive == GetID())
	{
		// Everyone else who plays a civ and is connected must answer. Not a network game: nobody to ask.
		bool bAwaiting = false;
		if(kGame.isNetworkMultiPlayer())
		{
			for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
			{
				const CvPlayer& kOther = GET_PLAYER((PlayerTypes)iI);
				if(iI != GetID() && kOther.isAlive() && kOther.isHuman() && kOther.isConnected())
				{
					kPending.abAwaiting[iI] = true;
					bAwaiting = true;
				}
			}
		}
		if(!bAwaiting)
		{
			kPending.bDecided = true;
			gDLL->sendGiftUnit(NO_PLAYER, TURN_RESET_COMMIT_MESSAGE);
		}
	}
	else if(eActive >= 0 && eActive < MAX_MAJOR_CIVS && GET_PLAYER(eActive).isAlive() && GET_PLAYER(eActive).isHuman())
	{
		const bool bMismatch = (GetTurnResetFingerprint() != iFingerprint);
		gDLL->sendGiftUnit(NO_PLAYER, TURN_RESET_REPLY_MESSAGE_BASE - (GetID() * 2 + (bMismatch ? 1 : 0)));
	}
}

//	--------------------------------------------------------------------------------
/// eReplier's answer to our request, on every client; only the requester's client acts on it
void CvPlayer::OnTurnResetReply(PlayerTypes eReplier, bool bMismatch)
{
	if(GetID() < 0 || GetID() >= MAX_MAJOR_CIVS || eReplier < 0 || eReplier >= MAX_MAJOR_CIVS)
	{
		return;
	}
	TurnResetPending& kPending = s_aTurnResetPending[GetID()];
	if(!kPending.bPending || kPending.bDecided || GC.getGame().getActivePlayer() != GetID())
	{
		return;
	}
	if(bMismatch)
	{
		kPending.bDecided = true;
		gDLL->sendGiftUnit(NO_PLAYER, TURN_RESET_CANCEL_MISMATCH_MESSAGE);
		return;
	}
	kPending.abAwaiting[eReplier] = false;
	for(int iI = 0; iI < MAX_MAJOR_CIVS; iI++)
	{
		if(kPending.abAwaiting[iI])
		{
			return;
		}
	}
	kPending.bDecided = true;
	gDLL->sendGiftUnit(NO_PLAYER, TURN_RESET_COMMIT_MESSAGE);
}

//	--------------------------------------------------------------------------------
/// Everyone agreed: apply the reset, on every client. DoTurnReset checks again whether it is allowed. A client
/// whose fingerprint changed since the request (a move sent just before the lock landed in between here) still
/// applies it but says so in chat, so the players know to reload.
void CvPlayer::OnTurnResetCommit()
{
	if(GetID() < 0 || GetID() >= MAX_MAJOR_CIVS || !s_aTurnResetPending[GetID()].bPending)
	{
		return;
	}
	TurnResetPending& kPending = s_aTurnResetPending[GetID()];
	kPending.bPending = false;
	kPending.bCommitted = true;
	kPending.iCommittedTurn = GC.getGame().getGameTurn();
	kPending.iCommittedFingerprint = kPending.iFingerprint;
	if(GetTurnResetFingerprint() != kPending.iFingerprint)
	{
		gDLL->sendChat(GetLocalizedText("TXT_KEY_SNOWVE_TURN_RESET_MISMATCH", getName()), CHATTARGET_ALL, NO_PLAYER);
	}
	if(DoTurnReset())
	{
		DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText("TXT_KEY_SNOWVE_TURN_RESET_DONE", getName(), GetActionResetCount()).GetCString());
	}
	DLLUI->setDirty(GameData_DIRTY_BIT, true);
}

//	--------------------------------------------------------------------------------
/// The request was called off, on every client: nothing changes, and the requester can try again
void CvPlayer::OnTurnResetCancel(bool bTimeout)
{
	if(GetID() < 0 || GetID() >= MAX_MAJOR_CIVS || !s_aTurnResetPending[GetID()].bPending)
	{
		return;
	}
	s_aTurnResetPending[GetID()].bPending = false;
	const char* szKey = bTimeout ? "TXT_KEY_SNOWVE_TURN_RESET_CANCELLED_TIMEOUT" : "TXT_KEY_SNOWVE_TURN_RESET_CANCELLED_MISMATCH";
	DLLUI->AddMessage(0, CvPreGame::activePlayer(), true, GC.getEVENT_MESSAGE_TIME(), GetLocalizedText(szKey, getName()).GetCString());
	DLLUI->setDirty(GameData_DIRTY_BIT, true);
}

//	--------------------------------------------------------------------------------
/// Is a reset we requested waiting to be confirmed (as this client sees it)? UI/SnowveTurnResetLock.lua
bool CvPlayer::IsTurnResetPending() const
{
	return GetID() >= 0 && GetID() < MAX_MAJOR_CIVS && s_aTurnResetPending[GetID()].bPending;
}

//	--------------------------------------------------------------------------------
/// From uninit: forget a reset waiting to be confirmed, quietly
void CvPlayer::ClearTurnResetPending()
{
	if(GetID() >= 0 && GetID() < MAX_MAJOR_CIVS)
	{
		s_aTurnResetPending[GetID()].bPending = false;
		s_aTurnResetPending[GetID()].bCommitted = false;
	}
}

//	--------------------------------------------------------------------------------
void CvPlayer::BeginTurnResetTurnProcessing()
{
	s_iTurnResetTurnProcessingDepth++;
}

//	--------------------------------------------------------------------------------
void CvPlayer::EndTurnResetTurnProcessing()
{
	if(s_iTurnResetTurnProcessingDepth > 0)
	{
		s_iTurnResetTurnProcessingDepth--;
	}
}

//	--------------------------------------------------------------------------------
/// The unit did something that can't be undone (tile work by a Great Person, say): it stays where it is, moves spent
void CvPlayer::DropUnitFromTurnReset(int iUnitID)
{
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		if(m_aTurnResetUnits[ui].iUnitID == iUnitID)
		{
			m_aTurnResetUnits.erase(m_aTurnResetUnits.begin() + ui);
			return;
		}
	}
}

//	--------------------------------------------------------------------------------
/// Can work of eBuild by this unit be undone? Not by Great People or Archaeologists (they are used up and their
/// improvements do more than the tile: culture bombs, Great Works), nor improvements that ask for an archaeology
/// choice, turn into a barbarian camp (Han Border Tribe) or claim tiles.
bool CvPlayer::IsTurnResetBuild(const CvUnit& kUnit, BuildTypes eBuild) const
{
	if(kUnit.IsGreatPerson())
	{
		return false;
	}
	static const UnitClassTypes eArchaeologistClass = (UnitClassTypes)GC.getInfoTypeForString("UNITCLASS_ARCHAEOLOGIST", true);
	if(eArchaeologistClass != NO_UNITCLASS && kUnit.getUnitClassType() == eArchaeologistClass)
	{
		return false;
	}
	CvBuildInfo* pkBuildInfo = (eBuild != NO_BUILD) ? GC.getBuildInfo(eBuild) : NULL;
	if(pkBuildInfo == NULL)
	{
		return false;
	}
	const ImprovementTypes eImprovement = (ImprovementTypes)pkBuildInfo->getImprovement();
	if(eImprovement != NO_IMPROVEMENT)
	{
		CvImprovementEntry* pkImprovementInfo = GC.getImprovementInfo(eImprovement);
		if(pkImprovementInfo == NULL || pkImprovementInfo->IsPromptWhenComplete() || pkImprovementInfo->IsBecomesBarbarianCamp() ||
		        pkImprovementInfo->IsCultureBomb() || pkImprovementInfo->GetCultureBombRadiusNeutral() > 0)
		{
			return false;
		}
	}
	return true;
}

//	--------------------------------------------------------------------------------
/// Before undoable tile work: the unit as it was, the tile as it was, and chops count from here to EndTurnResetBuild
void CvPlayer::BeginTurnResetBuild(const CvUnit& kUnit)
{
	if(!PrepareTurnReset())
	{
		return;
	}
	RecordUnitTurnStart(kUnit);
	if(kUnit.plot() != NULL)
	{
		RecordPlotTurnStart(*kUnit.plot(), /*bRestoreOwner*/ false);
	}
	m_bTurnResetBuildActive = true;
}

//	--------------------------------------------------------------------------------
/// After undoable tile work. bImprovementOrRouteBuilt: it finished an improvement or road, which
/// CvUnit::build counted in changeTotalImprovementsBuilt (that count raises the gold cost of later builds)
void CvPlayer::EndTurnResetBuild(bool bImprovementOrRouteBuilt)
{
	if(m_bTurnResetBuildActive && bImprovementOrRouteBuilt)
	{
		m_iTurnResetImprovementsBuilt++;
	}
	m_bTurnResetBuildActive = false;
}

//	--------------------------------------------------------------------------------
void CvPlayer::RecordTurnResetGoldSpent(int iGold)
{
	if(iGold > 0 && PrepareTurnReset())
	{
		m_iTurnResetGold += iGold;
	}
}

//	--------------------------------------------------------------------------------
/// A chop during undoable tile work gave kCity production or food
void CvPlayer::RecordTurnResetChop(const CvCity& kCity, int iProduction, int iFood)
{
	if(!m_bTurnResetBuildActive || !PrepareTurnReset() || (iProduction == 0 && iFood == 0))
	{
		return;
	}
	TurnResetChop kChop;
	kChop.iCityOwner = kCity.getOwner();
	kChop.iCityID = kCity.GetID();
	kChop.iProduction = iProduction;
	kChop.iFood = iFood;
	m_aTurnResetChops.push_back(kChop);
}

//	--------------------------------------------------------------------------------
/// The tile as it is now, unless it was already recorded this turn (the first record is the start of the turn).
/// bRestoreOwner: a founding may claim it, so its owner is put back too.
void CvPlayer::RecordPlotTurnStart(const CvPlot& kPlot, bool bRestoreOwner)
{
	const int iPlotIndex = kPlot.GetPlotIndex();
	for(unsigned int ui = 0; ui < m_aTurnResetPlots.size(); ui++)
	{
		if(m_aTurnResetPlots[ui].iPlotIndex == iPlotIndex)
		{
			if(bRestoreOwner)
			{
				m_aTurnResetPlots[ui].bRestoreOwner = true;
			}
			return;
		}
	}
	CvPlot& kMutablePlot = const_cast<CvPlot&>(kPlot);	// GetCityPurchaseID is not const
	TurnResetPlot kEntry;
	kEntry.iPlotIndex = iPlotIndex;
	kEntry.bRestoreOwner = bRestoreOwner;
	kEntry.iOwner = kPlot.getOwner();
	kEntry.iCityPurchaseID = kMutablePlot.GetCityPurchaseID();
	kEntry.iFeature = kPlot.getFeatureType();
	kEntry.iFeatureVariety = kPlot.getFeatureVariety();
	kEntry.iResource = kPlot.getResourceType();
	kEntry.iResourceNum = kPlot.getNumResource();
	kEntry.iImprovement = kPlot.getImprovementType();
	kEntry.bImprovementPillaged = kPlot.IsImprovementPillaged();
	kEntry.iImprovementResponsible = kPlot.GetPlayerResponsibleForImprovement();
	kEntry.iRoute = kPlot.getRouteType();
	kEntry.bRoutePillaged = kPlot.IsRoutePillaged();
	kEntry.iRouteResponsible = kPlot.GetPlayerResponsibleForRoute();
	kPlot.GetBuildProgressForTurnReset(kEntry.iImprovementUnderConstruction, kEntry.aiBuildProgress);
	m_aTurnResetPlots.push_back(kEntry);
}

//	--------------------------------------------------------------------------------
/// The player counters founding a city can change, in a fixed order (ApplyTurnResetCounterDeltas reads the same order)
void CvPlayer::GetTurnResetCounters(std::vector<int>& aiCounters) const
{
	aiCounters.clear();
	aiCounters.push_back(GetNumCitiesFounded());
	aiCounters.push_back(isFoundedFirstCity() ? 1 : 0);
	aiCounters.push_back(GetNumCitiesFreeAestheticsSchools());
	aiCounters.push_back(GetNumCitiesFreePietyGardens());
	aiCounters.push_back(GetNumCitiesFreeWalls());
	aiCounters.push_back(GetNumCitiesFreeCultureBuilding());
	aiCounters.push_back(GetNumCitiesFreeFoodBuilding());
	aiCounters.push_back(GetNumGeneralsTotal());
	aiCounters.push_back(GetNumAdmiralsTotal());
	for(int iI = 0; iI < GC.getNumBuildingClassInfos(); iI++)
	{
		aiCounters.push_back(GetNumCitiesFreeChosenBuilding((BuildingClassTypes)iI));
	}
}

//	--------------------------------------------------------------------------------
/// Adds iSign * aiDeltas to the counters GetTurnResetCounters reads (iSign -1 undoes a founding)
void CvPlayer::ApplyTurnResetCounterDeltas(const std::vector<int>& aiDeltas, int iSign)
{
	const int iFixed = 9;
	if((int)aiDeltas.size() < iFixed)
	{
		return;
	}
	ChangeNumCitiesFounded(iSign * aiDeltas[0]);
	if(aiDeltas[1] != 0)
	{
		setFoundedFirstCity((isFoundedFirstCity() ? 1 : 0) + iSign * aiDeltas[1] > 0);
	}
	ChangeNumCitiesFreeAestheticsSchools(iSign * aiDeltas[2]);
	ChangeNumCitiesFreePietyGardens(iSign * aiDeltas[3]);
	ChangeNumCitiesFreeWalls(iSign * aiDeltas[4]);
	ChangeNumCitiesFreeCultureBuilding(iSign * aiDeltas[5]);
	ChangeNumCitiesFreeFoodBuilding(iSign * aiDeltas[6]);
	ChangeNumGeneralsTotal(iSign * aiDeltas[7]);
	ChangeNumAdmiralsTotal(iSign * aiDeltas[8]);
	for(int iI = 0; iI < GC.getNumBuildingClassInfos() && iFixed + iI < (int)aiDeltas.size(); iI++)
	{
		if(aiDeltas[iFixed + iI] != 0)
		{
			ChangeNumCitiesFreeChosenBuilding((BuildingClassTypes)iI, iSign * aiDeltas[iFixed + iI]);
		}
	}
}

//	--------------------------------------------------------------------------------
/// Before CvPlayer::found: every tile the founding could claim, and the counters it could change
void CvPlayer::BeginTurnResetFound(int iX, int iY)
{
	m_iTurnResetFoundDepth++;	// always, so EndTurnResetFound's decrement matches
	if(!PrepareTurnReset())
	{
		return;
	}
	m_iTurnResetFoundFirstPlot = (int)m_aTurnResetPlots.size();
	for(int iDX = -TURN_RESET_FOUND_RADIUS; iDX <= TURN_RESET_FOUND_RADIUS; iDX++)
	{
		for(int iDY = -TURN_RESET_FOUND_RADIUS; iDY <= TURN_RESET_FOUND_RADIUS; iDY++)
		{
			CvPlot* pLoopPlot = plotXYWithRangeCheck(iX, iY, iDX, iDY, TURN_RESET_FOUND_RADIUS);
			if(pLoopPlot != NULL)
			{
				RecordPlotTurnStart(*pLoopPlot, /*bRestoreOwner*/ true);
			}
		}
	}
	GetTurnResetCounters(m_aiTurnResetFoundCounters);
}

//	--------------------------------------------------------------------------------
/// After CvPlayer::found (and its PlayerCityFounded Lua hooks): keep the tiles the founding changed and how the
/// counters moved. If no city came of it, forget the unit being used up.
void CvPlayer::EndTurnResetFound(const CvUnit& kUnit)
{
	if(m_iTurnResetFoundDepth > 0)
	{
		m_iTurnResetFoundDepth--;
	}
	if(!PrepareTurnReset())
	{
		return;
	}

	CvPlot* pPlot = kUnit.plot();
	CvCity* pCity = (pPlot != NULL) ? pPlot->getPlotCity() : NULL;
	const bool bFounded = (pCity != NULL && pCity->getOwner() == GetID());

	// Tiles first recorded by this founding that it left as they were: drop them, so a tile bought later this
	// turn isn't taken back
	for(int iI = (int)m_aTurnResetPlots.size() - 1; iI >= m_iTurnResetFoundFirstPlot && iI >= 0; iI--)
	{
		const TurnResetPlot& kEntry = m_aTurnResetPlots[iI];
		CvPlot* pLoopPlot = GC.getMap().plotByIndex(kEntry.iPlotIndex);
		bool bUnchanged = !bFounded;
		if(pLoopPlot != NULL && bFounded)
		{
			int iUnderConstruction = 0;
			std::vector<int> aiBuildProgress;
			pLoopPlot->GetBuildProgressForTurnReset(iUnderConstruction, aiBuildProgress);
			bUnchanged = pLoopPlot->getOwner() == kEntry.iOwner && pLoopPlot->GetCityPurchaseID() == kEntry.iCityPurchaseID &&
			             pLoopPlot->getFeatureType() == kEntry.iFeature && pLoopPlot->getResourceType() == kEntry.iResource &&
			             pLoopPlot->getNumResource() == kEntry.iResourceNum && pLoopPlot->getImprovementType() == kEntry.iImprovement &&
			             pLoopPlot->getRouteType() == kEntry.iRoute && aiBuildProgress == kEntry.aiBuildProgress;
		}
		if(bUnchanged)
		{
			m_aTurnResetPlots.erase(m_aTurnResetPlots.begin() + iI);
		}
	}

	if(!bFounded)
	{
		for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
		{
			if(m_aTurnResetUnits[ui].iUnitID == kUnit.GetID())
			{
				m_aTurnResetUnits[ui].bConsumed = false;
			}
		}
		return;
	}

	std::vector<int> aiAfter;
	GetTurnResetCounters(aiAfter);
	TurnResetCity kEntry;
	kEntry.iCityID = pCity->GetID();
	kEntry.bPurchased = false;
	for(unsigned int ui = 0; ui < aiAfter.size(); ui++)
	{
		kEntry.aiCounterDeltas.push_back(aiAfter[ui] - (ui < m_aiTurnResetFoundCounters.size() ? m_aiTurnResetFoundCounters[ui] : 0));
	}
	m_aTurnResetCities.push_back(kEntry);
}

//	--------------------------------------------------------------------------------
/// A unit appeared while a city was being founded (a free unit from the founding)
void CvPlayer::RecordTurnResetUnitCreated(const CvUnit& kUnit)
{
	if(PrepareTurnReset())
	{
		m_aiTurnResetCreatedUnits.push_back(kUnit.GetID());
	}
}

//	--------------------------------------------------------------------------------
/// Gold or faith was spent in kCity; if it was founded this turn, the founding can no longer be undone
void CvPlayer::RecordTurnResetCityPurchase(const CvCity& kCity)
{
	if(m_iTurnResetTurn != GC.getGame().getGameTurn())
	{
		return;
	}
	for(unsigned int ui = 0; ui < m_aTurnResetCities.size(); ui++)
	{
		if(m_aTurnResetCities[ui].iCityID == kCity.GetID())
		{
			m_aTurnResetCities[ui].bPurchased = true;
		}
	}
}

//	--------------------------------------------------------------------------------
/// kCity is about to buy kPlot for iGold: the tile as it is now (its owner is put back) and what was paid
void CvPlayer::RecordTurnResetPlotBuy(const CvCity& kCity, const CvPlot& kPlot, int iGold)
{
	if(kCity.getOwner() != GetID() || !PrepareTurnReset())
	{
		return;
	}
	RecordPlotTurnStart(kPlot, /*bRestoreOwner*/ true);
	m_aiTurnResetPlotBuys.push_back(kCity.GetID());
	m_aiTurnResetPlotBuys.push_back(iGold);
}

//	--------------------------------------------------------------------------------
/// Why this player can't reset their turn now (TURN_RESET_OK if they can). The UI greys the button out with the
/// matching tooltip; DoTurnReset checks again on every client when the message arrives.
int CvPlayer::GetTurnResetBlocker() const
{
	CvGame& kGame = GC.getGame();
	if(!kGame.IsTurnResetOption())
	{
		return TURN_RESET_DISABLED;
	}
	if(kGame.getElapsedGameTurns() > kGame.GetTurnResetLastTurnOption())
	{
		return TURN_RESET_TOO_LATE;
	}
	// Never while at war, whatever the lobby set: civs and city-states (the barbarian team is outside
	// MAX_CIV_TEAMS, so barbarians don't count)
	if(GET_TEAM(getTeam()).getAtWarCount(false) > 0)
	{
		return TURN_RESET_AT_WAR;
	}
	// Not once the player has pressed End Turn either: from then on the turn can roll at any moment, and a reset
	// arriving at some clients before the roll and at others after it would be applied on only some of them. One
	// player's messages should reach every client in the order sent, so every client sees this player's reset and
	// End Turn in the same order. Cancelling End Turn makes the reset available again.
	if(!isTurnActive() || (kGame.isNetworkMultiPlayer() && gDLL->HasReceivedTurnComplete(GetID())))
	{
		return TURN_RESET_TURN_OVER;
	}
	if(m_iTurnResetTurn == kGame.getGameTurn() && m_bTurnResetGreatPersonUsed)
	{
		return TURN_RESET_GREAT_PERSON;
	}
	if(m_iTurnResetTurn == kGame.getGameTurn() && m_bTurnResetReligionUsed)
	{
		return TURN_RESET_RELIGION;
	}
	if(m_iTurnResetTurn == kGame.getGameTurn() && m_bTurnResetBarbarians)
	{
		return TURN_RESET_BARBARIANS;
	}
	if(m_iTurnResetTurn == kGame.getGameTurn() && m_bTurnResetTech)
	{
		return TURN_RESET_TECH;
	}

	CvGameDeals* pDeals = kGame.GetGameDeals();
	const bool bDeals = (pDeals != NULL && pDeals->HasTurnResetDeal(GetID()));
	const bool bRecorded = (m_iTurnResetTurn == kGame.getGameTurn()) &&
	                       (!m_aTurnResetUnits.empty() || !m_aTurnResetPlots.empty() || !m_aTurnResetCities.empty() ||
	                        !m_aTurnResetChops.empty() || !m_aiTurnResetPlotBuys.empty() || m_iTurnResetGold != 0);
	if(!bDeals && !bRecorded)
	{
		return TURN_RESET_NOTHING_TO_RESET;
	}
	if(bDeals && pDeals->HasTurnResetLockedDeal(GetID()))
	{
		return TURN_RESET_DEAL_LOCKED;
	}
	if(!bRecorded)
	{
		return TURN_RESET_OK;
	}

	for(unsigned int ui = 0; ui < m_aTurnResetCities.size(); ui++)
	{
		if(m_aTurnResetCities[ui].bPurchased)
		{
			return TURN_RESET_CITY_PURCHASE;
		}
	}

	// The gold the reset gives back (tile work, tiles bought) and takes back (units deleted) must not leave the player
	// in debt: the scrap gold may have gone on something the reset keeps (a purchase in an older city, an upgrade)
	int iGoldBack = m_iTurnResetGold;
	for(unsigned int ui = 0; ui + 1 < m_aiTurnResetPlotBuys.size(); ui += 2)
	{
		iGoldBack += m_aiTurnResetPlotBuys[ui + 1];
	}
	if(GetTreasury()->GetGold() + iGoldBack < 0)
	{
		return TURN_RESET_GOLD_SPENT;
	}

	// a tile a unit started on may hold another player's unit or city now. Any other player, teammates too: one unit
	// per tile counts every other civ's unit (CvPlot::getNumFriendlyUnitsOfType), so putting ours back would stack
	// two civs' units (a teammate moved onto the tile, or onto it with a unit we gifted them).
	CvMap& kMap = GC.getMap();
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		const TurnResetUnit& kEntry = m_aTurnResetUnits[ui];
		CvPlot* pPlot = kMap.plot(kEntry.iX, kEntry.iY);
		if(pPlot == NULL)
		{
			continue;
		}
		if(!kEntry.bConsumed)
		{
			const CvUnit* pUnit = getUnit(kEntry.iUnitID);
			if(pUnit == NULL || pUnit->at(kEntry.iX, kEntry.iY))
			{
				continue;
			}
		}
		if(pPlot->isCity() && pPlot->getPlotCity()->getOwner() != GetID())
		{
			return TURN_RESET_TILE_TAKEN;
		}
		for(int iI = 0; iI < pPlot->getNumUnits(); iI++)
		{
			const CvUnit* pLoopUnit = pPlot->getUnitByIndex(iI);
			if(pLoopUnit != NULL && pLoopUnit->getOwner() != GetID())
			{
				return TURN_RESET_TILE_TAKEN;
			}
		}
	}
	return TURN_RESET_OK;
}

//	--------------------------------------------------------------------------------
static inline unsigned int TurnResetHash(unsigned int uiHash, int iValue)
{
	return (uiHash ^ (unsigned int)iValue) * 16777619u;	// FNV-1a over whole ints
}

/// A checksum of what a reset would do right now: whether it's allowed, and everything recorded for this turn
/// (units, tiles, cities, chops, created units, trade routes, gold) plus the deals it would cancel. The button sends
/// it with the request (UI/MiniMapPanel.lua); every client compares it with its own before applying
/// (CvDllNetMessageHandler::ResponseGiftUnit). 0 to TURN_RESET_FINGERPRINT_MAX, so it fits in the message's unit ID.
int CvPlayer::GetTurnResetFingerprint() const
{
	CvGame& kGame = GC.getGame();
	unsigned int uiHash = 2166136261u;
	uiHash = TurnResetHash(uiHash, GetTurnResetBlocker() == TURN_RESET_OK ? 1 : 0);
	if(m_iTurnResetTurn == kGame.getGameTurn())
	{
		for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
		{
			const TurnResetUnit& kEntry = m_aTurnResetUnits[ui];
			uiHash = TurnResetHash(uiHash, kEntry.iUnitID);
			uiHash = TurnResetHash(uiHash, kEntry.iX);
			uiHash = TurnResetHash(uiHash, kEntry.iY);
			uiHash = TurnResetHash(uiHash, kEntry.iMoves);
			uiHash = TurnResetHash(uiHash, (kEntry.bEmbarked ? 1 : 0) + (kEntry.bConsumed ? 2 : 0));
		}
		for(unsigned int ui = 0; ui < m_aTurnResetPlots.size(); ui++)
		{
			const TurnResetPlot& kEntry = m_aTurnResetPlots[ui];
			uiHash = TurnResetHash(uiHash, kEntry.iPlotIndex);
			uiHash = TurnResetHash(uiHash, kEntry.iOwner);
			uiHash = TurnResetHash(uiHash, kEntry.iImprovement);
			uiHash = TurnResetHash(uiHash, kEntry.iRoute);
			uiHash = TurnResetHash(uiHash, kEntry.iFeature);
		}
		for(unsigned int ui = 0; ui < m_aTurnResetCities.size(); ui++)
		{
			uiHash = TurnResetHash(uiHash, m_aTurnResetCities[ui].iCityID);
		}
		for(unsigned int ui = 0; ui < m_aTurnResetChops.size(); ui++)
		{
			uiHash = TurnResetHash(uiHash, m_aTurnResetChops[ui].iCityID);
			uiHash = TurnResetHash(uiHash, m_aTurnResetChops[ui].iProduction);
			uiHash = TurnResetHash(uiHash, m_aTurnResetChops[ui].iFood);
		}
		for(unsigned int ui = 0; ui < m_aiTurnResetCreatedUnits.size(); ui++)
		{
			uiHash = TurnResetHash(uiHash, m_aiTurnResetCreatedUnits[ui]);
		}
		for(unsigned int ui = 0; ui < m_aiTurnResetTradeRoutes.size(); ui++)
		{
			uiHash = TurnResetHash(uiHash, m_aiTurnResetTradeRoutes[ui]);
		}
		for(unsigned int ui = 0; ui < m_aiTurnResetPlotBuys.size(); ui++)
		{
			uiHash = TurnResetHash(uiHash, m_aiTurnResetPlotBuys[ui]);
		}
		uiHash = TurnResetHash(uiHash, m_iTurnResetGold);
	}
	if(kGame.GetGameDeals() != NULL)
	{
		uiHash = kGame.GetGameDeals()->GetTurnResetDealFingerprint(GetID(), uiHash);
	}
	return (int)(uiHash % ((unsigned int)TURN_RESET_FINGERPRINT_MAX + 1));
}

//	--------------------------------------------------------------------------------
/// Take a city founded this turn off the map on this machine's screen, as CvPlayer::disband does before its kill():
/// CvCity::kill removes the city from the game but never tells the engine, so its model, banner and any wonder being
/// built there stayed drawn (the city gone from the player's city list, still shown on the map).
static void RemoveTurnResetCityVisuals(CvCity* pCity)
{
	auto_ptr<ICvCity1> pkDllCity(new CvDllCity(pCity));
	for(int iBuilding = 0; iBuilding < GC.getNumBuildingInfos(); iBuilding++)
	{
		CvBuildingEntry* pkBuilding = GC.getBuildingInfo((BuildingTypes)iBuilding);
		if(pkBuilding == NULL || pkBuilding->GetPreferredDisplayPosition() <= 0)
		{
			continue;
		}
		if(pCity->GetCityBuildings()->GetNumRealBuilding((BuildingTypes)iBuilding) > 0
			|| (pCity->getProductionBuilding() == iBuilding && isWorldWonderClass(pkBuilding->GetBuildingClassInfo())))
		{
			GC.GetEngineUserInterface()->AddDeferredWonderCommand(WONDER_REMOVED, pkDllCity.get(), (BuildingTypes)iBuilding, 0);
		}
	}
	gDLL->GameplayCitySetDamage(pkDllCity.get(), 0, pCity->getDamage());
	gDLL->GameplayCityDestroyed(pkDllCity.get(), NO_PLAYER);
}

//	--------------------------------------------------------------------------------
/// Undoes this turn (see the top of this file). Runs on every client from ResponseGiftUnit.
bool CvPlayer::DoTurnReset()
{
	if(GetTurnResetBlocker() != TURN_RESET_OK)
	{
		return false;
	}
	CvGame& kGame = GC.getGame();
	CvMap& kMap = GC.getMap();

	// Deals made this turn, on both sides
	if(kGame.GetGameDeals() != NULL)
	{
		kGame.GetGameDeals()->DoCancelTurnResetDeals(GetID());
	}

	if(m_iTurnResetTurn == kGame.getGameTurn())
	{
		// Trade routes sent this turn, before the cities (one can start in a city founded this turn, and killing
		// the city would end it first). EmptyTradeRoute removes the route's moving unit and line, and recomputes
		// both sides' trade yields. A route already gone (its city lost) leaves its caravan unbuilt.
		CvGameTrade* pGameTrade = kGame.GetGameTrade();
		for(unsigned int ui = 0; ui + 1 < m_aiTurnResetTradeRoutes.size(); ui += 2)
		{
			const int iRouteIndex = (pGameTrade != NULL) ? pGameTrade->GetIndexFromID(m_aiTurnResetTradeRoutes[ui]) : -1;
			if(iRouteIndex >= 0 && !pGameTrade->IsTradeRouteIndexEmpty(iRouteIndex))
			{
				pGameTrade->EmptyTradeRoute(iRouteIndex);
			}
			else
			{
				DropUnitFromTurnReset(m_aiTurnResetTradeRoutes[ui + 1]);
			}
		}

		// Cities founded this turn, latest first, with the counters their founding moved and the units it created
		for(int iI = (int)m_aTurnResetCities.size() - 1; iI >= 0; iI--)
		{
			CvCity* pCity = getCity(m_aTurnResetCities[iI].iCityID);
			if(pCity != NULL)
			{
				RemoveTurnResetCityVisuals(pCity);
				pCity->kill();
			}
			ApplyTurnResetCounterDeltas(m_aTurnResetCities[iI].aiCounterDeltas, -1);
		}
		for(unsigned int ui = 0; ui < m_aiTurnResetCreatedUnits.size(); ui++)
		{
			CvUnit* pUnit = getUnit(m_aiTurnResetCreatedUnits[ui]);
			if(pUnit != NULL)
			{
				pUnit->kill(false);
			}
		}

		// Tiles: owners a founding claimed, then what tile work or the city changed
		for(unsigned int ui = 0; ui < m_aTurnResetPlots.size(); ui++)
		{
			const TurnResetPlot& kEntry = m_aTurnResetPlots[ui];
			CvPlot* pPlot = kMap.plotByIndex(kEntry.iPlotIndex);
			if(pPlot == NULL)
			{
				continue;
			}
			if(kEntry.bRestoreOwner)
			{
				if(pPlot->getOwner() != kEntry.iOwner)
				{
					pPlot->setOwner((PlayerTypes)kEntry.iOwner, kEntry.iCityPurchaseID, /*bCheckUnits*/ false);
				}
				if(pPlot->GetCityPurchaseID() != kEntry.iCityPurchaseID)
				{
					pPlot->SetCityPurchaseID(kEntry.iCityPurchaseID);
				}
			}
			if(pPlot->getFeatureType() != kEntry.iFeature)
			{
				pPlot->setFeatureType((FeatureTypes)kEntry.iFeature, kEntry.iFeatureVariety);
			}
			if(pPlot->getResourceType() != kEntry.iResource || pPlot->getNumResource() != kEntry.iResourceNum)
			{
				pPlot->setResourceType((ResourceTypes)kEntry.iResource, kEntry.iResourceNum);
			}
			if(pPlot->getImprovementType() != kEntry.iImprovement)
			{
				const PlayerTypes eBuilder = (kEntry.iImprovementResponsible != NO_PLAYER) ? (PlayerTypes)kEntry.iImprovementResponsible : pPlot->getOwner();
				pPlot->setImprovementType((ImprovementTypes)kEntry.iImprovement, eBuilder);
				// an improvement on an unowned tile: whoever built it pays its maintenance again
				const PlayerTypes eResponsible = (PlayerTypes)kEntry.iImprovementResponsible;
				if(eResponsible != NO_PLAYER && kEntry.iImprovement != NO_IMPROVEMENT && pPlot->GetPlayerResponsibleForImprovement() != eResponsible)
				{
					pPlot->SetPlayerResponsibleForImprovement(eResponsible);
					if(pPlot->MustPayMaintenanceHere(eResponsible))
					{
						GET_PLAYER(eResponsible).GetTreasury()->ChangeBaseImprovementGoldMaintenance(GC.getImprovementInfo((ImprovementTypes)kEntry.iImprovement)->GetGoldMaintenance());
					}
				}
			}
			if(pPlot->IsImprovementPillaged() != kEntry.bImprovementPillaged)
			{
				pPlot->SetImprovementPillaged(kEntry.bImprovementPillaged);
			}
			if(pPlot->getRouteType() != kEntry.iRoute)
			{
				pPlot->setRouteType((RouteTypes)kEntry.iRoute);
				const PlayerTypes eResponsible = (PlayerTypes)kEntry.iRouteResponsible;
				if(eResponsible != NO_PLAYER && kEntry.iRoute != NO_ROUTE && pPlot->GetPlayerResponsibleForRoute() != eResponsible)
				{
					pPlot->SetPlayerResponsibleForRoute(eResponsible);
					if(pPlot->MustPayMaintenanceHere(eResponsible))
					{
						GET_PLAYER(eResponsible).GetTreasury()->ChangeBaseImprovementGoldMaintenance(GC.getRouteInfo((RouteTypes)kEntry.iRoute)->GetGoldMaintenance());
					}
				}
			}
			if(pPlot->IsRoutePillaged() != kEntry.bRoutePillaged)
			{
				pPlot->SetRoutePillaged(kEntry.bRoutePillaged);
			}
			pPlot->SetBuildProgressForTurnReset(kEntry.iImprovementUnderConstruction, kEntry.aiBuildProgress);
		}

		// Chops: take the production and food back (a city founded this turn is gone already)
		for(unsigned int ui = 0; ui < m_aTurnResetChops.size(); ui++)
		{
			const TurnResetChop& kChop = m_aTurnResetChops[ui];
			if(kChop.iCityOwner < 0 || kChop.iCityOwner >= MAX_PLAYERS)
			{
				continue;
			}
			CvPlayer& kCityOwner = GET_PLAYER((PlayerTypes)kChop.iCityOwner);
			CvCity* pCity = kCityOwner.getCity(kChop.iCityID);
			if(pCity == NULL)
			{
				continue;
			}
			if(kChop.iProduction != 0)
			{
				pCity->changeFeatureProduction(-kChop.iProduction);
				kCityOwner.ChangeNumChops(-kChop.iProduction);
			}
			if(kChop.iFood != 0)
			{
				pCity->changeFood(-kChop.iFood);
			}
		}

		GetTreasury()->ChangeGold(m_iTurnResetGold);
		changeTotalImprovementsBuilt(-m_iTurnResetImprovementsBuilt);

		// Tiles bought with gold went back to their old owner with the other tiles above (bRestoreOwner). Now the gold
		// and the buy counters: NumPlotsBought raises the price of every later tile, GoldSpentBuys is a replay graph, and
		// the city's gold-invested count for Quebec's trait (each 100 spent there is +1 Culture/Gold for good).
		std::vector<int> aiBuyCities;
		for(unsigned int ui = 0; ui + 1 < m_aiTurnResetPlotBuys.size(); ui += 2)
		{
			const int iGold = m_aiTurnResetPlotBuys[ui + 1];
			GetTreasury()->ChangeGold(iGold);
			ChangeGoldSpentBuys(-iGold);
			ChangeNumPlotsBought(-1);
			CvCity* pBuyCity = getCity(m_aiTurnResetPlotBuys[ui]);
			if(pBuyCity != NULL)
			{
				pBuyCity->UndoGoldSpentTraitYields(iGold);
			}
			if(std::find(aiBuyCities.begin(), aiBuyCities.end(), m_aiTurnResetPlotBuys[ui]) == aiBuyCities.end())
			{
				aiBuyCities.push_back(m_aiTurnResetPlotBuys[ui]);
			}
		}
		// Each city that bought (a city founded this turn is gone already): its cheapest next tile, and CityBoughtPlot
		// again so Lua that works out a bonus from the city's tiles (Finland's allied neighbours) counts them as they
		// are now. Its PlayerDoTurn recount only comes after the cities are processed at the end of the turn.
		// Listeners must recount rather than grant something per purchase.
		ICvEngineScriptSystem1* pkScriptSystem = gDLL->GetScriptSystem();
		for(unsigned int ui = 0; ui < aiBuyCities.size(); ui++)
		{
			CvCity* pCity = getCity(aiBuyCities[ui]);
			if(pCity == NULL)
			{
				continue;
			}
			pCity->DoUpdateCheapestPlotInfluence();
			if(pkScriptSystem)
			{
				CvLuaArgsHandle args;
				args->Push(GetID());
				args->Push(pCity->GetID());
				args->Push(pCity->getX());
				args->Push(pCity->getY());
				args->Push(true);	// bGold
				args->Push(false);	// bFaith/bCulture
				bool bResult;
				LuaSupport::CallHook(pkScriptSystem, "CityBoughtPlot", args.get(), bResult);
			}
		}

		// Units: back to where they started; units used up are rebuilt there
		for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
		{
			const TurnResetUnit& kEntry = m_aTurnResetUnits[ui];
			CvPlot* pPlot = kMap.plot(kEntry.iX, kEntry.iY);
			if(pPlot == NULL)
			{
				continue;
			}
			CvUnit* pUnit = NULL;
			if(kEntry.bConsumed)
			{
				pUnit = initUnit((UnitTypes)kEntry.iUnitType, kEntry.iX, kEntry.iY, (UnitAITypes)kEntry.iUnitAI);
				if(pUnit == NULL)
				{
					continue;
				}
				for(unsigned int uj = 0; uj < kEntry.aiPromotions.size(); uj++)
				{
					if(!pUnit->isHasPromotion((PromotionTypes)kEntry.aiPromotions[uj]))
					{
						pUnit->setHasPromotion((PromotionTypes)kEntry.aiPromotions[uj], true);
					}
				}
				pUnit->setLevel(kEntry.iLevel);
				pUnit->setExperience(kEntry.iExperience);
				if(kEntry.iDamage > 0)
				{
					pUnit->setDamage(kEntry.iDamage);
				}
				if(!kEntry.strName.empty())
				{
					pUnit->setName(kEntry.strName);
				}
				// initUnit gave a religious unit the religion of the city it stands in, with full spreads
				if(kEntry.iSpreadsLeft >= 0 && (pUnit->getUnitInfo().IsSpreadReligion() || pUnit->getUnitInfo().IsRemoveHeresy()))
				{
					pUnit->GetReligionData()->SetReligion((ReligionTypes)kEntry.iReligion);
					pUnit->GetReligionData()->SetReligiousStrength(kEntry.iReligiousStrength);
					pUnit->GetReligionData()->SetSpreadsLeft(kEntry.iSpreadsLeft);
				}
				if(!pUnit->at(kEntry.iX, kEntry.iY))	// initUnit may have bumped it off a full tile
				{
					pUnit->setXY(kEntry.iX, kEntry.iY);
				}
			}
			else
			{
				pUnit = getUnit(kEntry.iUnitID);
				if(pUnit == NULL)
				{
					continue;
				}
				pUnit->ClearMissionQueue();
				if(!pUnit->at(kEntry.iX, kEntry.iY))
				{
					pUnit->setXY(kEntry.iX, kEntry.iY);
				}
			}
			if(kEntry.bEmbarked && !pUnit->isEmbarked())
			{
				pUnit->embark(pPlot);
			}
			else if(!kEntry.bEmbarked && pUnit->isEmbarked())
			{
				pUnit->disembark(pPlot);
			}
			pUnit->setMoves(kEntry.iMoves);
		}
	}

	m_iActionResetCount++;

	// Start the turn's record over: what happens next is recorded from where things are now
	m_iTurnResetTurn = -1;
	PrepareTurnReset();

	if(GetID() == kGame.getActivePlayer())
	{
		GetUnitCycler().Rebuild();
		DLLUI->setDirty(UnitInfo_DIRTY_BIT, true);
		DLLUI->setDirty(GameData_DIRTY_BIT, true);
	}
	return true;
}

//	--------------------------------------------------------------------------------
void CvPlayer::ReadTurnReset(FDataStream& kStream)
{
	int iCount = 0;
	kStream >> m_iTurnResetTurn;

	kStream >> iCount;
	m_aTurnResetUnits.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		TurnResetUnit& kEntry = m_aTurnResetUnits[iI];
		kStream >> kEntry.iUnitID;
		kStream >> kEntry.iX;
		kStream >> kEntry.iY;
		kStream >> kEntry.iMoves;
		kStream >> kEntry.bEmbarked;
		kStream >> kEntry.bConsumed;
		kStream >> kEntry.iUnitType;
		kStream >> kEntry.iUnitAI;
		kStream >> kEntry.iExperience;
		kStream >> kEntry.iLevel;
		kStream >> kEntry.iDamage;
		kStream >> kEntry.strName;
		kEntry.iReligion = NO_RELIGION;		// ReadTurnResetUnitReligions, from CvPlayer version 24
		kEntry.iReligiousStrength = 0;
		kEntry.iSpreadsLeft = -1;
		int iNum = 0;
		kStream >> iNum;
		kEntry.aiPromotions.resize(iNum);
		for(int iJ = 0; iJ < iNum; iJ++)
		{
			kStream >> kEntry.aiPromotions[iJ];
		}
	}

	kStream >> iCount;
	m_aTurnResetPlots.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		TurnResetPlot& kEntry = m_aTurnResetPlots[iI];
		kStream >> kEntry.iPlotIndex;
		kStream >> kEntry.bRestoreOwner;
		kStream >> kEntry.iOwner;
		kStream >> kEntry.iCityPurchaseID;
		kStream >> kEntry.iFeature;
		kStream >> kEntry.iFeatureVariety;
		kStream >> kEntry.iResource;
		kStream >> kEntry.iResourceNum;
		kStream >> kEntry.iImprovement;
		kStream >> kEntry.bImprovementPillaged;
		kStream >> kEntry.iImprovementResponsible;
		kStream >> kEntry.iRoute;
		kStream >> kEntry.bRoutePillaged;
		kStream >> kEntry.iRouteResponsible;
		kStream >> kEntry.iImprovementUnderConstruction;
		int iNum = 0;
		kStream >> iNum;
		kEntry.aiBuildProgress.resize(iNum);
		for(int iJ = 0; iJ < iNum; iJ++)
		{
			kStream >> kEntry.aiBuildProgress[iJ];
		}
	}

	kStream >> iCount;
	m_aTurnResetCities.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		TurnResetCity& kEntry = m_aTurnResetCities[iI];
		kStream >> kEntry.iCityID;
		kStream >> kEntry.bPurchased;
		int iNum = 0;
		kStream >> iNum;
		kEntry.aiCounterDeltas.resize(iNum);
		for(int iJ = 0; iJ < iNum; iJ++)
		{
			kStream >> kEntry.aiCounterDeltas[iJ];
		}
	}

	kStream >> iCount;
	m_aTurnResetChops.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		TurnResetChop& kEntry = m_aTurnResetChops[iI];
		kStream >> kEntry.iCityOwner;
		kStream >> kEntry.iCityID;
		kStream >> kEntry.iProduction;
		kStream >> kEntry.iFood;
	}

	kStream >> iCount;
	m_aiTurnResetCreatedUnits.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		kStream >> m_aiTurnResetCreatedUnits[iI];
	}

	kStream >> m_iTurnResetGold;
	kStream >> m_iTurnResetImprovementsBuilt;
	kStream >> m_iActionResetCount;
	kStream >> m_bTurnResetGreatPersonUsed;

	kStream >> iCount;
	m_aiTurnResetTradeRoutes.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		kStream >> m_aiTurnResetTradeRoutes[iI];
	}

	kStream >> iCount;
	m_aiTurnResetPlotBuys.resize(iCount);
	for(int iI = 0; iI < iCount; iI++)
	{
		kStream >> m_aiTurnResetPlotBuys[iI];
	}

	kStream >> m_bTurnResetReligionUsed;
	kStream >> m_bTurnResetBarbarians;
	kStream >> m_bTurnResetTech;
}

//	--------------------------------------------------------------------------------
void CvPlayer::WriteTurnReset(FDataStream& kStream) const
{
	kStream << m_iTurnResetTurn;

	kStream << (int)m_aTurnResetUnits.size();
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		const TurnResetUnit& kEntry = m_aTurnResetUnits[ui];
		kStream << kEntry.iUnitID;
		kStream << kEntry.iX;
		kStream << kEntry.iY;
		kStream << kEntry.iMoves;
		kStream << kEntry.bEmbarked;
		kStream << kEntry.bConsumed;
		kStream << kEntry.iUnitType;
		kStream << kEntry.iUnitAI;
		kStream << kEntry.iExperience;
		kStream << kEntry.iLevel;
		kStream << kEntry.iDamage;
		kStream << kEntry.strName;
		kStream << (int)kEntry.aiPromotions.size();
		for(unsigned int uj = 0; uj < kEntry.aiPromotions.size(); uj++)
		{
			kStream << kEntry.aiPromotions[uj];
		}
	}

	kStream << (int)m_aTurnResetPlots.size();
	for(unsigned int ui = 0; ui < m_aTurnResetPlots.size(); ui++)
	{
		const TurnResetPlot& kEntry = m_aTurnResetPlots[ui];
		kStream << kEntry.iPlotIndex;
		kStream << kEntry.bRestoreOwner;
		kStream << kEntry.iOwner;
		kStream << kEntry.iCityPurchaseID;
		kStream << kEntry.iFeature;
		kStream << kEntry.iFeatureVariety;
		kStream << kEntry.iResource;
		kStream << kEntry.iResourceNum;
		kStream << kEntry.iImprovement;
		kStream << kEntry.bImprovementPillaged;
		kStream << kEntry.iImprovementResponsible;
		kStream << kEntry.iRoute;
		kStream << kEntry.bRoutePillaged;
		kStream << kEntry.iRouteResponsible;
		kStream << kEntry.iImprovementUnderConstruction;
		kStream << (int)kEntry.aiBuildProgress.size();
		for(unsigned int uj = 0; uj < kEntry.aiBuildProgress.size(); uj++)
		{
			kStream << kEntry.aiBuildProgress[uj];
		}
	}

	kStream << (int)m_aTurnResetCities.size();
	for(unsigned int ui = 0; ui < m_aTurnResetCities.size(); ui++)
	{
		const TurnResetCity& kEntry = m_aTurnResetCities[ui];
		kStream << kEntry.iCityID;
		kStream << kEntry.bPurchased;
		kStream << (int)kEntry.aiCounterDeltas.size();
		for(unsigned int uj = 0; uj < kEntry.aiCounterDeltas.size(); uj++)
		{
			kStream << kEntry.aiCounterDeltas[uj];
		}
	}

	kStream << (int)m_aTurnResetChops.size();
	for(unsigned int ui = 0; ui < m_aTurnResetChops.size(); ui++)
	{
		const TurnResetChop& kEntry = m_aTurnResetChops[ui];
		kStream << kEntry.iCityOwner;
		kStream << kEntry.iCityID;
		kStream << kEntry.iProduction;
		kStream << kEntry.iFood;
	}

	kStream << (int)m_aiTurnResetCreatedUnits.size();
	for(unsigned int ui = 0; ui < m_aiTurnResetCreatedUnits.size(); ui++)
	{
		kStream << m_aiTurnResetCreatedUnits[ui];
	}

	kStream << m_iTurnResetGold;
	kStream << m_iTurnResetImprovementsBuilt;
	kStream << m_iActionResetCount;
	kStream << m_bTurnResetGreatPersonUsed;

	kStream << (int)m_aiTurnResetTradeRoutes.size();
	for(unsigned int ui = 0; ui < m_aiTurnResetTradeRoutes.size(); ui++)
	{
		kStream << m_aiTurnResetTradeRoutes[ui];
	}

	kStream << (int)m_aiTurnResetPlotBuys.size();
	for(unsigned int ui = 0; ui < m_aiTurnResetPlotBuys.size(); ui++)
	{
		kStream << m_aiTurnResetPlotBuys[ui];
	}

	kStream << m_bTurnResetReligionUsed;
	kStream << m_bTurnResetBarbarians;
	kStream << m_bTurnResetTech;
}

//	--------------------------------------------------------------------------------
/// Religion data of the units recorded this turn (CvPlayer version 24), one triple per m_aTurnResetUnits entry
void CvPlayer::ReadTurnResetUnitReligions(FDataStream& kStream)
{
	int iCount = 0;
	kStream >> iCount;
	for(int iI = 0; iI < iCount; iI++)
	{
		int iReligion = NO_RELIGION;
		int iReligiousStrength = 0;
		int iSpreadsLeft = -1;
		kStream >> iReligion;
		kStream >> iReligiousStrength;
		kStream >> iSpreadsLeft;
		if(iI < (int)m_aTurnResetUnits.size())
		{
			m_aTurnResetUnits[iI].iReligion = iReligion;
			m_aTurnResetUnits[iI].iReligiousStrength = iReligiousStrength;
			m_aTurnResetUnits[iI].iSpreadsLeft = iSpreadsLeft;
		}
	}
}

//	--------------------------------------------------------------------------------
void CvPlayer::WriteTurnResetUnitReligions(FDataStream& kStream) const
{
	kStream << (int)m_aTurnResetUnits.size();
	for(unsigned int ui = 0; ui < m_aTurnResetUnits.size(); ui++)
	{
		kStream << m_aTurnResetUnits[ui].iReligion;
		kStream << m_aTurnResetUnits[ui].iReligiousStrength;
		kStream << m_aTurnResetUnits[ui].iSpreadsLeft;
	}
}

//	--------------------------------------------------------------------------------
/// How many times this player used Reset Turn this game, for the "Actions Reset" replay graph
int CvPlayer::GetActionResetCount() const
{
	return m_iActionResetCount;
}
