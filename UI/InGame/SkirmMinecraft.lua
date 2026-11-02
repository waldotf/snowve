-- Native Civs PR1 supplies this rule in the paired DLL.
if Game.GetNativeCivRulesVersion and Game.GetNativeCivRulesVersion() == 1 then return; end
-- Minecraft game rules. Runs in synchronized game-core events on every client.
-- Creative Mode uses its own popup and no-op sale frames, never free Great People.
-- One reward per active human turn, immediately on a complete valid frame. Missed
-- choices lose the first turn, then give a synced random reward on the second;
-- the new turn still offers its own choice. AI chooses randomly every turn.
-- Free unit: TeamTechResearched stores the last technology that unlocks a land unit for Minecraft.
-- Steve: PROMOTION_MINECRAFT_STEVE (Instant Build) is given when a Steve of a Minecraft player is created, except when it
-- was just captured (UnitPrekill of the captured unit on the same tile comes right before). A gift creates the new unit
-- first and copies the promotions, then kills the old one, so UnitPrekill removes
-- the charge from foreign recipients. The instant action sends a synchronized
-- turn/unit/plot request and consumes only the existing unit's charge. Legacy
-- queued placeholder builds are handled without replacing the worker as well.
-- Steve sacrifice uses an explicit synchronized action for exactly 10 Production;
-- the native speed-scaled hurry mission is disabled in the unit definitions.

include( "SkirmMinecraftCore" );
local M = SkirmMinecraft;

local iSteve = GameInfoTypes.UNIT_MINECRAFT_STEVE;
local iSteveUsed = GameInfoTypes.UNIT_MINECRAFT_STEVE_USED;
local iInstantBuild = GameInfoTypes.BUILD_MINECRAFT_INSTANT;
local iInstantImprovement = GameInfoTypes.IMPROVEMENT_MINECRAFT_INSTANT;
local ROUND_BONUS = M.ROUND_BONUS;
local iStevePromotion = GameInfoTypes.PROMOTION_MINECRAFT_STEVE;
local iCraftingTable = GameInfoTypes.BUILDING_MINECRAFT_CRAFTING_TABLE;
local iEngineer = GameInfoTypes.SPECIALIST_ENGINEER;
local iHurry = MissionTypes.MISSION_HURRY;
local tState = { M.iBonus, M.iWaited, M.iLastTech, M.iPending, M.iTurn };

for _, tOption in ipairs( M.OPTIONS ) do
	table.insert( tState, tOption.Picked );
end

-- tRemoves[ build ][ feature ]: the build removes the feature.
local tRemoves = {};
for row in GameInfo.BuildFeatures() do
	if row.Remove then
		local iBuild = GameInfoTypes[ row.BuildType ];
		tRemoves[ iBuild ] = tRemoves[ iBuild ] or {};
		tRemoves[ iBuild ][ GameInfoTypes[ row.FeatureType ] ] = true;
	end
end

-- Copies the state into every city, so new cities hold it too.
local function SyncState( pPlayer )
	for _, iBuilding in ipairs( tState ) do
		M.SetState( pPlayer, iBuilding, M.GetState( pPlayer, iBuilding ) );
	end
end

local function GiveBonus( pPlayer, pCapital, tOption )
	local iAmount = M.GetAmount( pPlayer, tOption );
	local sKey = tOption.Key;
	if sKey == "FOOD" then
		pCapital:ChangeFood( iAmount );
	elseif sKey == "PRODUCTION" then
		pCapital:ChangeProduction( iAmount );
	elseif sKey == "GOLD" then
		pPlayer:ChangeGold( iAmount );
	elseif sKey == "CULTURE" then
		pPlayer:ChangeJONSCulture( iAmount );
		pCapital:ChangeJONSCultureStored( iAmount );
	elseif sKey == "FAITH" then
		pPlayer:ChangeFaith( iAmount );
	elseif sKey == "GOLDEN_AGE" then
		pPlayer:ChangeGoldenAgeProgressMeter( iAmount );
	elseif sKey == "ENGINEER" then
		pCapital:ChangeSpecialistGreatPersonProgressTimes100( iEngineer, iAmount * 100 );
	elseif sKey == "TILES" then
		for i = 1, iAmount do
			local pPlot = pCapital:GetNextBuyablePlot();
			if pPlot ~= nil then
				pPlot:SetOwner( pPlayer:GetID(), pCapital:GetID(), true, true );
			end
		end
	elseif sKey == "UNIT" then
		local tUnit = M.GetFreeUnit( pPlayer );
		if tUnit ~= nil then
			local pUnit = pPlayer:InitUnit( tUnit.ID, pCapital:GetX(), pCapital:GetY() );
			if pUnit ~= nil then
				pUnit:JumpToNearestValidPlot();
			end
		end
	end
end

local function Apply( pPlayer, pCapital, tOption )
	GiveBonus( pPlayer, pCapital, tOption );
	M.SetState( pPlayer, M.iWaited, 0 );
	M.SetState( pPlayer, tOption.Picked, 1 );
	if M.CountPicked( pPlayer ) == #M.OPTIONS then
		for _, tPicked in ipairs( M.OPTIONS ) do
			M.SetState( pPlayer, tPicked.Picked, 0 );
		end
		M.SetState( pPlayer, M.iBonus, M.GetState( pPlayer, M.iBonus ) + ROUND_BONUS );
	end
end

local function RandomOption( pPlayer )
	local tAllowed = {};
	for _, tOption in ipairs( M.OPTIONS ) do
		if M.IsAllowed( pPlayer, tOption ) then
			table.insert( tAllowed, tOption );
		end
	end
	if #tAllowed == 0 then
		return nil;
	end
	return tAllowed[ Game.Rand( #tAllowed, "Skirm Minecraft Creative Mode" ) + 1 ];
end

local ApplySteve;

local function DoCreativeMode( pPlayer )
	local iTurn = Game.GetGameTurn();
	-- Some engine paths may emit PlayerDoTurn again; never reopen a used choice.
	if M.GetState( pPlayer, M.iTurn ) == iTurn + 1 then
		return;
	end
	M.SetState( pPlayer, M.iTurn, iTurn + 1 );
	local pCapital = M.GetCapital( pPlayer );
	local bMissed = M.GetState( pPlayer, M.iPending ) > 0;
	M.SetState( pPlayer, M.iPending, 0 );
	if pCapital == nil then
		M.SetState( pPlayer, M.iWaited, 0 );
		return;
	end
	SkirmMinecraftChoice.Reset( pCapital );
	if pCapital:GetGameTurnFounded() >= iTurn then
		return;
	end
	if not pPlayer:IsHuman() then
		local tOption = RandomOption( pPlayer );
		if tOption ~= nil then
			Apply( pPlayer, pCapital, tOption );
		end
		return;
	end
	if bMissed then
		if M.GetState( pPlayer, M.iWaited ) == 0 then
			M.SetState( pPlayer, M.iWaited, 1 );
		else
			local tOption = RandomOption( pPlayer );
			if tOption ~= nil then
				Apply( pPlayer, pCapital, tOption );
			end
		end
	end
	M.SetState( pPlayer, M.iPending, iTurn + 1 );
	pPlayer:AddNotification(NotificationTypes.NOTIFICATION_GREAT_PERSON_ACTIVE_PLAYER,
		Locale.ConvertTextKey("TXT_KEY_SKIRM_MINECRAFT_NOTIFICATION"),
		Locale.ConvertTextKey("TXT_KEY_TRAIT_MINECRAFT_SHORT"),
		pCapital:GetX(), pCapital:GetY(), M.NOTIFICATION_TAG, iTurn);
end

-- The sender's identity and city come from the engine's network handler.
-- BEGIN/digits cannot grant anything. The final option consumes this turn before
-- applying the reward, so retries and duplicate frames cannot grant it twice.
function SkirmMinecraftCitySoldBuilding( iPlayer, iCity, iBuilding )
	local C = SkirmMinecraftChoice;
	if C.tTokens[iBuilding] == nil then
		return;
	end
	local pPlayer = Players[iPlayer];
	if not M.IsMinecraft(pPlayer) or not pPlayer:IsHuman() then
		return;
	end
	local pCity;
	for city in pPlayer:Cities() do if city:GetID() == iCity then pCity = city; break; end end
	if pCity == nil then return; end
	local iTurn, iOption, iUnit, iPlot, bHurry = C.Receive(pCity, iBuilding);
	if iTurn == nil or iTurn ~= Game.GetGameTurn() or not pPlayer:IsTurnActive() then return; end
	if iUnit ~= nil then
		ApplySteve(pPlayer, iUnit, iPlot, bHurry);
		return;
	end
	local pCapital = M.GetCapital(pPlayer);
	if pCapital == nil or pCapital:GetID() ~= iCity then return; end
	local tOption = M.OPTIONS[iOption];
	if iTurn ~= Game.GetGameTurn() or not pPlayer:IsTurnActive()
	or not M.IsPending(pPlayer) or tOption == nil or not M.IsAllowed(pPlayer, tOption) then
		return;
	end
	M.SetState(pPlayer, M.iPending, 0);
	Apply(pPlayer, pCapital, tOption);
end
GameEvents.CitySoldBuilding.Add( SkirmMinecraftCitySoldBuilding );

-- Consume the charge on the existing unit; never create a replacement worker.
local function UseUpSteve(pPlayer, pUnit)
	pUnit:SetHasPromotion(iStevePromotion, false);
end

ApplySteve = function(pPlayer, unitID, plotIndex, hurry)
	local pUnit = pPlayer:GetUnitByID(unitID);
	if pUnit == nil or pUnit:GetPlot() == nil or pUnit:GetPlot():GetPlotIndex() ~= plotIndex then return; end
	if hurry then
		local pCity = M.GetSteveHurryCity(pPlayer, pUnit);
		if pCity ~= nil then
			-- No active unit mission is executing here: removing this unit is safe.
			pUnit:Kill(false, -1);
			pCity:ChangeProduction(10);
		end
		return;
	end
	local tBuild = M.GetSteveBuild(pPlayer, pUnit);
	if tBuild == nil or pUnit:GetPlot():GetPlotIndex() ~= plotIndex then return; end
	local pPlot = pUnit:GetPlot();
	local feature = pPlot:GetFeatureType();
	local build = GameInfoTypes[tBuild.Type];
	UseUpSteve(pPlayer, pUnit);
	if feature >= 0 and tRemoves[build] ~= nil and tRemoves[build][feature] then
		pPlot:SetFeatureType(-1);
	end
	pPlot:SetImprovementType(GameInfoTypes[tBuild.ImprovementType], pPlayer:GetID());
	pUnit:SetMoves(0);
end

function SkirmMinecraftBuildFinished( iPlayer, iX, iY, iImprovement )
	if iImprovement ~= iInstantImprovement then
		return;
	end
	local pPlayer = Players[ iPlayer ];
	local pPlot = Map.GetPlot( iX, iY );
	if pPlayer == nil or pPlot == nil then
		return;
	end
	local pSteve = nil;
	for i = 0, pPlot:GetNumUnits() - 1 do
		local pUnit = pPlot:GetUnit( i );
		if pUnit ~= nil and pUnit:GetOwner() == iPlayer and pUnit:GetUnitType() == iSteve
		and ( pSteve == nil or pUnit:GetBuildType() == iInstantBuild ) then
			pSteve = pUnit;
		end
	end
	local tBuild = M.GetResourceBuild( pPlayer, pPlot );
	local sReason = nil;
	if pSteve == nil or not M.IsMinecraft( pPlayer ) or not pSteve:IsHasPromotion( iStevePromotion ) then
		sReason = "TXT_KEY_SKIRM_MINECRAFT_INSTANT_NO_CHARGE";
	elseif tBuild == nil then
		sReason = "TXT_KEY_SKIRM_MINECRAFT_INSTANT_NO_TECH";
	end
	if sReason ~= nil then
		pPlot:SetImprovementType( -1, iPlayer );
		if pPlayer:IsHuman() then
			pPlayer:AddNotification( NotificationTypes.NOTIFICATION_GENERIC,
				Locale.ConvertTextKey( "TXT_KEY_SKIRM_MINECRAFT_INSTANT_FAILED", Locale.ConvertTextKey( sReason ) ),
				Locale.ConvertTextKey( "TXT_KEY_PROMOTION_MINECRAFT_STEVE" ), iX, iY );
		end
	else
		local iBuild = GameInfoTypes[ tBuild.Type ];
		local iFeature = pPlot:GetFeatureType();
		if iFeature >= 0 and tRemoves[ iBuild ] ~= nil and tRemoves[ iBuild ][ iFeature ] then
			pPlot:SetFeatureType( -1 );
		end
		pPlot:SetImprovementType( GameInfoTypes[ tBuild.ImprovementType ], iPlayer );
	end
	if pSteve ~= nil and sReason ~= "TXT_KEY_SKIRM_MINECRAFT_INSTANT_NO_TECH" then
		UseUpSteve( pPlayer, pSteve );
	end
end
GameEvents.BuildFinished.Add( SkirmMinecraftBuildFinished );

function SkirmMinecraftDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if pPlayer == nil or not pPlayer:IsAlive() then
		return;
	end
	if not M.IsMinecraft( pPlayer ) then
		return;
	end
	SyncState( pPlayer );
	DoCreativeMode( pPlayer );
	-- AI has no local action panel. Spend its one charge on an eligible resource.
	if not pPlayer:IsHuman() then
		local units = {};
		for unit in pPlayer:Units() do units[#units + 1] = unit:GetID(); end
		table.sort(units);
		for _, id in ipairs(units) do
			local unit = pPlayer:GetUnitByID(id);
			if M.GetSteveBuild(pPlayer, unit) ~= nil then
				ApplySteve(pPlayer, id, unit:GetPlot():GetPlotIndex(), false);
			end
		end
	end
end
GameEvents.PlayerDoTurn.Add( SkirmMinecraftDoTurn );

function SkirmMinecraftTechResearched( iTeam, iTech )
	if M.GetTechUnit( iTech ) == nil then
		return;
	end
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if M.IsMinecraft( pPlayer ) and pPlayer:GetTeam() == iTeam then
			M.SetState( pPlayer, M.iLastTech, iTech + 1 );
		end
	end
end
GameEvents.TeamTechResearched.Add( SkirmMinecraftTechResearched );

-- Steve: Instant Build for new Steves, not for captured ones.
local sKilledPlot = nil;

function SkirmMinecraftUnitPrekill( iPlayer, iUnit, iUnitType, iX, iY )
	sKilledPlot = iX .. "," .. iY;
	if iUnitType ~= iSteve then
		return;
	end
	local pPlot = Map.GetPlot( iX, iY );
	if pPlot == nil then
		return;
	end
	for i = 0, pPlot:GetNumUnits() - 1 do
		local pUnit = pPlot:GetUnit( i );
		if pUnit ~= nil and pUnit:GetOwner() ~= iPlayer and pUnit:IsHasPromotion( iStevePromotion ) then
			pUnit:SetHasPromotion( iStevePromotion, false );
		end
	end
end
GameEvents.UnitPrekill.Add( SkirmMinecraftUnitPrekill );

function SkirmMinecraftUnitCreated( iPlayer, iUnit )
	local sCapturedPlot = sKilledPlot;
	sKilledPlot = nil;
	local pPlayer = Players[ iPlayer ];
	local pUnit = pPlayer ~= nil and pPlayer:GetUnitByID( iUnit ) or nil;
	if pUnit == nil then
		return;
	end
	if not M.IsMinecraft( pPlayer ) or pUnit:GetUnitType() ~= iSteve then
		return;
	end
	if sCapturedPlot ~= pUnit:GetX() .. "," .. pUnit:GetY() then
		pUnit:SetHasPromotion( iStevePromotion, true );
	end
end
GameEvents.UnitCreated.Add( SkirmMinecraftUnitCreated );

-- Steve can only be expended for Production in a city of its owner with a Crafting Table.
function SkirmMinecraftCanStartMission( iPlayer, iUnit, iMission )
	if iMission ~= iHurry then
		return true;
	end
	local pUnit = Players[ iPlayer ]:GetUnitByID( iUnit );
	if pUnit == nil or ( pUnit:GetUnitType() ~= iSteve and pUnit:GetUnitType() ~= iSteveUsed ) then
		return true;
	end
	local pPlot = pUnit:GetPlot();
	local pCity = pPlot ~= nil and pPlot:GetPlotCity() or nil;
	return pCity ~= nil and pCity:GetOwner() == iPlayer and pCity:IsHasBuilding( iCraftingTable );
end
GameEvents.CanStartMission.Add( SkirmMinecraftCanStartMission );

-- Steves that exist before the first city (starting units) were created before this script ran.
for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
	local pPlayer = Players[ iPlayer ];
	if M.IsMinecraft( pPlayer ) and pPlayer:GetNumCities() == 0 then
		for pUnit in pPlayer:Units() do
			if pUnit:GetUnitType() == iSteve then
				pUnit:SetHasPromotion( iStevePromotion, true );
			end
		end
	end
end
