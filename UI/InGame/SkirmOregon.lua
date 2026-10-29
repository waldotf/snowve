-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Skirm Oregon. Runs inside the game core's events on every client, so it must stay deterministic.
-- Manifest Destiny: Settlers have +1 Movement. Settlers have no unit combat type, so Trait_MovesChangeUnitCombats and
-- Trait_FreePromotionUnitCombats cannot reach them; each Settler of an Oregon player gets PROMOTION_OREGON_SETTLER
-- (MovesChange 1) when it is created (GameEvents.UnitCreated, fired at the end of CvUnit::init), at the start of each
-- turn of its owner, and when this script loads (the starting Settler is created before the script runs). A Settler
-- that still has all its Movement gets the extra point at once; promotions are saved, so loading a game changes nothing.

local iOregon = GameInfoTypes.CIVILIZATION_OREGON;
local iSettlerClass = GameInfoTypes.UNITCLASS_SETTLER;
local iSettlerPromotion = GameInfoTypes.PROMOTION_OREGON_SETTLER;

local function IsOregon( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == iOregon;
end

local function UpdateSettler( pUnit )
	if pUnit:GetUnitClassType() ~= iSettlerClass or pUnit:IsHasPromotion( iSettlerPromotion ) then
		return;
	end
	local iFullMoves = pUnit:MaxMoves();
	local bFull = pUnit:GetMoves() >= iFullMoves;
	pUnit:SetHasPromotion( iSettlerPromotion, true );
	if bFull then
		pUnit:SetMoves( pUnit:MaxMoves() );
	end
end

local function UpdatePlayer( pPlayer )
	if not IsOregon( pPlayer ) then
		return;
	end
	for pUnit in pPlayer:Units() do
		UpdateSettler( pUnit );
	end
end

function SkirmOregonUnitCreated( iPlayer, iUnit )
	local pPlayer = Players[ iPlayer ];
	if not IsOregon( pPlayer ) then
		return;
	end
	local pUnit = pPlayer:GetUnitByID( iUnit );
	if pUnit ~= nil then
		UpdateSettler( pUnit );
	end
end
GameEvents.UnitCreated.Add( SkirmOregonUnitCreated );

function SkirmOregonDoTurn( iPlayer )
	UpdatePlayer( Players[ iPlayer ] );
end
GameEvents.PlayerDoTurn.Add( SkirmOregonDoTurn );

for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	UpdatePlayer( Players[ iPlayer ] );
end
