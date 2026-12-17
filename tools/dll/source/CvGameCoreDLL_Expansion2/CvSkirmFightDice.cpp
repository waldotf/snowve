#include "CvGameCoreDLLPCH.h"

#ifdef SKIRM_FIGHT_DICE

#include "CvSkirmFightDice.h"
#include "CvGame.h"
#include "CvPreGame.h"
#include "CvRandom.h"
#include "CvUnit.h"
#include "CvCity.h"

// include this after all other headers!
#include "LintFree.h"

namespace
{
	bool s_bActive = false;

	CvRandom& Dice()
	{
		// false = no call stack debugging. The instance counts as synced, so desync reports list its rolls.
		static CvRandom s_kDice(false);
		return s_kDice;
	}

	// One step of MurmurHash3 (32 bit).
	unsigned int Mix(unsigned int uiHash, unsigned int uiValue)
	{
		uiValue *= 0xcc9e2d51u;
		uiValue = (uiValue << 15) | (uiValue >> 17);
		uiValue *= 0x1b873593u;
		uiHash ^= uiValue;
		uiHash = (uiHash << 13) | (uiHash >> 19);
		return uiHash * 5u + 0xe6546b64u;
	}

	unsigned int Finish(unsigned int uiHash)
	{
		uiHash ^= uiHash >> 16;
		uiHash *= 0x85ebca6bu;
		uiHash ^= uiHash >> 13;
		uiHash *= 0xc2b2ae35u;
		uiHash ^= uiHash >> 16;
		return uiHash;
	}
}

//	--------------------------------------------------------------------------------
CvSkirmFightDice::CvSkirmFightDice(Kind eKind, const CvUnit& kAttacker, int iX, int iY) : m_bOwner(false)
{
	// Moves left tell two attacks of one unit apart. Only its owner changes them during the turn, so the value
	// does not depend on what other players did in between (damage would).
	const int aiValues[] = { (int)eKind, (int)kAttacker.getOwner(), kAttacker.GetID(), kAttacker.getX(), kAttacker.getY(), kAttacker.getMoves(), iX, iY };
	Begin(aiValues, sizeof(aiValues) / sizeof(aiValues[0]));
}

//	--------------------------------------------------------------------------------
CvSkirmFightDice::CvSkirmFightDice(Kind eKind, const CvCity& kAttacker, int iX, int iY) : m_bOwner(false)
{
	const int aiValues[] = { (int)eKind, (int)kAttacker.getOwner(), kAttacker.GetID(), kAttacker.getX(), kAttacker.getY(), 0, iX, iY };
	Begin(aiValues, sizeof(aiValues) / sizeof(aiValues[0]));
}

//	--------------------------------------------------------------------------------
CvSkirmFightDice::~CvSkirmFightDice()
{
	if(m_bOwner)
		s_bActive = false;
}

//	--------------------------------------------------------------------------------
CvRandom* CvSkirmFightDice::GetActive()
{
	return s_bActive ? &Dice() : NULL;
}

//	--------------------------------------------------------------------------------
void CvSkirmFightDice::Begin(const int* piValues, int iNumValues)
{
	if(s_bActive)
		return;

	// The sync seed is sent to every player before the game starts, is part of the save and never changes.
	// (The seed of the shared generator moves on with every roll, so it must not be used here.)
	unsigned int uiSeed = Mix(0x534b4d31u, CvPreGame::syncRandomSeed());
	uiSeed = Mix(uiSeed, (unsigned int)GC.getGame().getGameTurn());
	for(int i = 0; i < iNumValues; ++i)
		uiSeed = Mix(uiSeed, (unsigned int)piValues[i]);

	Dice().reseed(Finish(uiSeed));
	m_bOwner = true;
	s_bActive = true;
}

#endif // SKIRM_FIGHT_DICE
