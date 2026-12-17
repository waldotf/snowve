#pragma once

// SKIRM_FIGHT_DICE: every fight (and every pillage) rolls its own dice instead of the shared synced generator.
// The shared generator hands out one long row of numbers: if two players' fights arrive in a different order on
// two machines, the fights swap their rolls and the results differ. Here the rolls only depend on values that are
// the same on every machine whatever the order: game seed, turn, attacker, its moves left and the target plot.
// Melee and ranged damage between units is fixed in this mod; this covers the damage of city attacks and of
// interception, withdrawal, capturing units, pillage and capture Gold, buildings surviving a capture, reviving
// units and the ranged counterattack option.
// While an object of this class is alive, CvGame::getJonRandNum & co. use the dice of the fight.

#ifdef SKIRM_FIGHT_DICE

class CvUnit;
class CvCity;
class CvRandom;

class CvSkirmFightDice
{
public:
	enum Kind
	{
		KIND_MELEE = 1,
		KIND_RANGED,
		KIND_AIR,
		KIND_AIR_SWEEP,
		KIND_CITY_ASSAULT,
		KIND_NUKE,
		KIND_CITY_STRIKE,
		KIND_PILLAGE
	};

	CvSkirmFightDice(Kind eKind, const CvUnit& kAttacker, int iX, int iY);
	CvSkirmFightDice(Kind eKind, const CvCity& kAttacker, int iX, int iY);
	~CvSkirmFightDice();

	// The dice of the running fight, NULL outside of one.
	static CvRandom* GetActive();

private:
	void Begin(const int* piValues, int iNumValues);

	bool m_bOwner;	// false for support fire inside a fight: it goes on with the dice of that fight

	CvSkirmFightDice(const CvSkirmFightDice&);
	CvSkirmFightDice& operator=(const CvSkirmFightDice&);
};

#endif
