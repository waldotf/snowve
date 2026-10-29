-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Atlantis. Runs inside the game core's events on every client, so it must stay deterministic.
-- City of Riches: River tiles give +1 Gold after Civil Service. Traits cannot unlock a building in every city by tech,
-- so each city of an Atlantis player gets the hidden BUILDING_ATLANTIS_RIVER_GOLD (Building_RiverPlotYieldChanges)
-- once its team knows Civil Service.
-- River Guardian: +20% Combat Strength on River tiles. Promotions cannot check rivers, so PROMOTION_ATLANTIS_RIVERBANK
-- is added while a unit with PROMOTION_ATLANTIS_RIVER_GUARDIAN stands on a River tile and removed when it leaves.

local iCivilService = GameInfoTypes.TECH_CIVIL_SERVICE;
local iRiverGold = GameInfoTypes.BUILDING_ATLANTIS_RIVER_GOLD;
local iGuardian = GameInfoTypes.PROMOTION_ATLANTIS_RIVER_GUARDIAN;
local iRiverbank = GameInfoTypes.PROMOTION_ATLANTIS_RIVERBANK;

local tLeaders = {};
for row in GameInfo.Leader_Traits{ TraitType = "TRAIT_ATLANTIS" } do
	tLeaders[ GameInfoTypes[ row.LeaderType ] ] = true;
end

local function IsAtlantis( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and tLeaders[ pPlayer:GetLeaderType() ] == true;
end

local function UpdateRiverGold( pPlayer )
	if not IsAtlantis( pPlayer ) then
		return;
	end
	local iWanted = 0;
	if Teams[ pPlayer:GetTeam() ]:IsHasTech( iCivilService ) then
		iWanted = 1;
	end
	for pCity in pPlayer:Cities() do
		if pCity:GetNumRealBuilding( iRiverGold ) ~= iWanted then
			pCity:SetNumRealBuilding( iRiverGold, iWanted );
		end
	end
end

local function UpdateRiverbank( pUnit )
	local bOnRiver = false;
	if pUnit:IsHasPromotion( iGuardian ) then
		local pPlot = pUnit:GetPlot();
		bOnRiver = pPlot ~= nil and pPlot:IsRiver();
	end
	if pUnit:IsHasPromotion( iRiverbank ) ~= bOnRiver then
		pUnit:SetHasPromotion( iRiverbank, bOnRiver );
	end
end

function SkirmAtlantisDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if not IsAtlantis( pPlayer ) then
		return;
	end
	UpdateRiverGold( pPlayer );
	for pUnit in pPlayer:Units() do
		UpdateRiverbank( pUnit );
	end
end
GameEvents.PlayerDoTurn.Add( SkirmAtlantisDoTurn );

function SkirmAtlantisTechResearched( iTeam, iTech, iChange )
	if iTech ~= iCivilService then
		return;
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if pPlayer ~= nil and pPlayer:GetTeam() == iTeam then
			UpdateRiverGold( pPlayer );
		end
	end
end
GameEvents.TeamTechResearched.Add( SkirmAtlantisTechResearched );

function SkirmAtlantisCityFounded( iPlayer, iX, iY )
	UpdateRiverGold( Players[ iPlayer ] );
end
GameEvents.PlayerCityFounded.Add( SkirmAtlantisCityFounded );

function SkirmAtlantisCityCaptured( iOldOwner, bIsCapital, iX, iY, iNewOwner )
	UpdateRiverGold( Players[ iNewOwner ] );
end
GameEvents.CityCaptureComplete.Add( SkirmAtlantisCityCaptured );

function SkirmAtlantisUnitSetXY( iPlayer, iUnit, iX, iY )
	if iX < 0 or iY < 0 then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil then
		UpdateRiverbank( pUnit );
	end
end
GameEvents.UnitSetXY.Add( SkirmAtlantisUnitSetXY );
