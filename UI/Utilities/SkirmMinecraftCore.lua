-- Shared Creative Mode rules and UI queries. Gameplay state changes only in
-- SkirmMinecraft.lua's synchronized events. The popup sends framed, rejected
-- building-sale commands; see SkirmMinecraftChoice.lua for the transport.
include("SkirmMinecraftChoice");

SkirmMinecraft = SkirmMinecraft or {};
local M = SkirmMinecraft;

M.ROUND_BONUS = 5;
M.iCiv = GameInfoTypes.CIVILIZATION_MINECRAFT;
M.iBonus = GameInfoTypes.BUILDING_MINECRAFT_BONUS;
M.iWaited = GameInfoTypes.BUILDING_MINECRAFT_WAITED;
M.iPending = GameInfoTypes.BUILDING_MINECRAFT_PENDING;
M.iLastTech = GameInfoTypes.BUILDING_MINECRAFT_LAST_TECH;
M.NOTIFICATION_TAG = 1296257618;
M.iTurn = GameInfoTypes.BUILDING_MINECRAFT_TURN;

M.OPTIONS = {
	{ Key = "FOOD", Base = 2 },
	{ Key = "PRODUCTION", Base = 2 },
	{ Key = "GOLD", Base = 10 },
	{ Key = "CULTURE", Base = 2 },
	{ Key = "FAITH", Base = 5 },
	{ Key = "GOLDEN_AGE", Base = 10 },
	{ Key = "ENGINEER", Base = 1, PerRound = 2 },
	{ Key = "TILES", Base = 1, Fixed = true },
	{ Key = "UNIT", Base = 1, Fixed = true, Last = true },
};

for i, tOption in ipairs( M.OPTIONS ) do
	tOption.Index = i;
	tOption.Picked = GameInfoTypes[ "BUILDING_MINECRAFT_PICKED_" .. tOption.Key ];
	tOption.Text = "TXT_KEY_SKIRM_MINECRAFT_" .. tOption.Key;
end

-- The free unit: the weakest land unit (Combat, then Cost) that Minecraft trains with each technology.
local tCivUnit = {};
for row in GameInfo.UnitClasses() do
	tCivUnit[ row.Type ] = row.DefaultUnit;
end
for row in GameInfo.Civilization_UnitClassOverrides{ CivilizationType = "CIVILIZATION_MINECRAFT" } do
	tCivUnit[ row.UnitClassType ] = row.UnitType;
end
local tTechUnit = {};
local tStartUnit = nil;
for row in GameInfo.Units() do
	if row.Domain == "DOMAIN_LAND" and row.Combat > 0 and row.Cost > 0 and row.PolicyType == nil
	and tCivUnit[ row.Class ] == row.Type then
		local iTech = -1;
		if row.PrereqTech ~= nil then
			iTech = GameInfoTypes[ row.PrereqTech ];
		end
		local tBest = tTechUnit[ iTech ];
		if tBest == nil or row.Combat < tBest.Combat or ( row.Combat == tBest.Combat and row.Cost < tBest.Cost ) then
			tTechUnit[ iTech ] = row;
		end
	end
end
tStartUnit = tTechUnit[ -1 ];
tTechUnit[ -1 ] = nil;

function M.IsMinecraft( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == M.iCiv;
end

-- The original Capital while the player holds it, else nil.
function M.GetCapital( pPlayer )
	local iPlayer = pPlayer:GetID();
	for pCity in pPlayer:Cities() do
		if pCity:IsOriginalCapital() and pCity:GetOriginalOwner() == iPlayer then
			return pCity;
		end
	end
	return nil;
end

function M.GetState( pPlayer, iBuilding )
	if Game.GetNativeMinecraftState then return Game.GetNativeMinecraftState(pPlayer:GetID(), iBuilding); end
	local iCount = 0;
	for pCity in pPlayer:Cities() do
		iCount = math.max( iCount, pCity:GetNumRealBuilding( iBuilding ) );
	end
	return iCount;
end

function M.SetState( pPlayer, iBuilding, iCount )
	for pCity in pPlayer:Cities() do
		if pCity:GetNumRealBuilding( iBuilding ) ~= iCount then
			pCity:SetNumRealBuilding( iBuilding, iCount );
		end
	end
end

function M.IsPicked( pPlayer, tOption )
	return M.GetState( pPlayer, tOption.Picked ) > 0;
end

function M.CountPicked( pPlayer )
	local iCount = 0;
	for _, tOption in ipairs( M.OPTIONS ) do
		if M.IsPicked( pPlayer, tOption ) then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

function M.IsAllowed( pPlayer, tOption )
	if M.IsPicked( pPlayer, tOption ) then
		return false;
	end
	if tOption.Last then
		return M.CountPicked( pPlayer ) == #M.OPTIONS - 1;
	end
	return true;
end

-- Pending contains the eligible game turn + 1; zero means already chosen.
function M.IsPending( pPlayer )
	return M.GetState( pPlayer, M.iPending ) == Game.GetGameTurn() + 1;
end

function M.GetAmount( pPlayer, tOption )
	if tOption.Fixed then
		return tOption.Base;
	end
	local bonus = M.GetState( pPlayer, M.iBonus );
	if tOption.PerRound ~= nil then
		return tOption.Base + tOption.PerRound * math.floor(bonus / M.ROUND_BONUS);
	end
	return tOption.Base + bonus;
end

-- The technology's free unit, nil if Minecraft trains no land unit with it.
function M.GetTechUnit( iTech )
	return tTechUnit[ iTech ];
end

function M.GetFreeUnit( pPlayer )
	return tTechUnit[ M.GetState( pPlayer, M.iLastTech ) - 1 ] or tStartUnit;
end

function M.GetText( pPlayer, tOption )
	if tOption.Key == "UNIT" then
		local tUnit = M.GetFreeUnit( pPlayer );
		return Locale.ConvertTextKey( tOption.Text, tUnit ~= nil and tUnit.Description or "" );
	end
	return Locale.ConvertTextKey( tOption.Text, M.GetAmount( pPlayer, tOption ) );
end

-- UI only: sending does not apply a bonus or touch local gameplay state.
function M.SendChoice(pPlayer, tOption, iTurn)
	if not M.IsMinecraft(pPlayer) or pPlayer:GetID() ~= Game.GetActivePlayer()
	or not pPlayer:IsHuman() or not pPlayer:IsTurnActive() or iTurn ~= Game.GetGameTurn()
	or tOption == nil or M.OPTIONS[tOption.Index] ~= tOption
	or not M.IsPending(pPlayer) or not M.IsAllowed(pPlayer, tOption) then
		return false;
	end
	local pCapital = M.GetCapital(pPlayer);
	if Game.GetNativeMinecraftState then
		if pCapital == nil then return false; end
		Network.SendMayaBonusChoice(pPlayer:GetID(), -1000000000 - iTurn * 16 - tOption.Index);
		return true;
	end
	local frame = SkirmMinecraftChoice.Encode(iTurn, tOption.Index);
	if pCapital == nil or frame == nil then
		return false;
	end
	for _, iSignal in ipairs(frame) do
		Network.SendSellBuilding(pCapital:GetID(), iSignal);
	end
	return true;
end

local tResourceBuilds = {};
for row in GameInfo.Unit_Builds{ UnitType = "UNIT_MINECRAFT_STEVE_USED" } do
	local tBuild = GameInfo.Builds[ row.BuildType ];
	local tImprovement = tBuild ~= nil and tBuild.ImprovementType ~= nil and GameInfo.Improvements[ tBuild.ImprovementType ] or nil;
	if tImprovement ~= nil and not tBuild.SpecificCivRequired and not tImprovement.SpecificCivRequired then
		for tResource in GameInfo.Improvement_ResourceTypes{ ImprovementType = tBuild.ImprovementType } do
			if tResource.ResourceTrade then
				local iResource = GameInfoTypes[ tResource.ResourceType ];
				tResourceBuilds[ iResource ] = tResourceBuilds[ iResource ] or {};
				table.insert( tResourceBuilds[ iResource ], tBuild );
			end
		end
	end
end


function M.GetResourceBuild( pPlayer, pPlot )
	local iResource = pPlot:GetResourceType( pPlayer:GetTeam() );
	local pTeam = Teams[ pPlayer:GetTeam() ];
	for _, tBuild in ipairs( tResourceBuilds[ iResource ] or {} ) do
		if tBuild.PrereqTech == nil or pTeam:IsHasTech( GameInfoTypes[ tBuild.PrereqTech ] ) then
			return tBuild;
		end
	end
	return nil;
end


-- Pure eligibility query shared by the worker action and the synchronized receiver.
function M.GetSteveBuild(pPlayer, pUnit)
	if not M.IsMinecraft(pPlayer) or pUnit == nil or pUnit:GetOwner() ~= pPlayer:GetID()
	or pUnit:GetUnitType() ~= GameInfoTypes.UNIT_MINECRAFT_STEVE
	or not pUnit:IsHasPromotion(GameInfoTypes.PROMOTION_MINECRAFT_STEVE)
	or pUnit:GetMoves() <= 0 or pUnit:IsEmbarked() then
		return nil;
	end
	local pPlot = pUnit:GetPlot();
	if pPlot == nil or pPlot:GetOwner() ~= pPlayer:GetID() then
		return nil;
	end
	local tBuild = M.GetResourceBuild(pPlayer, pPlot);
	if tBuild == nil then
		return nil;
	end
	if pPlot:GetImprovementType() == GameInfoTypes[tBuild.ImprovementType] and not pPlot:IsImprovementPillaged() then
		return nil;
	end
	return tBuild;
end

function M.GetSteveHurryCity(pPlayer, pUnit)
	if not M.IsMinecraft(pPlayer) or pUnit == nil or pUnit:GetOwner() ~= pPlayer:GetID()
	or (pUnit:GetUnitType() ~= GameInfoTypes.UNIT_MINECRAFT_STEVE
	and pUnit:GetUnitType() ~= GameInfoTypes.UNIT_MINECRAFT_STEVE_USED)
	or pUnit:GetMoves() <= 0 then return nil; end
	local pPlot = pUnit:GetPlot();
	local pCity = pPlot ~= nil and pPlot:GetPlotCity() or nil;
	if pCity ~= nil and pCity:GetOwner() == pPlayer:GetID()
	and pCity:IsHasBuilding(GameInfoTypes.BUILDING_MINECRAFT_CRAFTING_TABLE) and pCity:IsProduction()
	and not pCity:IsProductionProcess() then
		return pCity;
	end
	return nil;
end

function M.SendSteveChoice(pPlayer, pUnit, hurry)
	if not M.IsMinecraft(pPlayer) or pPlayer:GetID() ~= Game.GetActivePlayer()
	or not pPlayer:IsHuman() or not pPlayer:IsTurnActive() then
		return false;
	end
	if hurry then
		if M.GetSteveHurryCity(pPlayer, pUnit) == nil then return false; end
	elseif M.GetSteveBuild(pPlayer, pUnit) == nil then return false; end
	local pCity;
	for city in pPlayer:Cities() do pCity = city; break; end
	if pCity == nil then return false; end
	local frame = SkirmMinecraftChoice.EncodeSteve(Game.GetGameTurn(), pUnit:GetID(), pUnit:GetPlot():GetPlotIndex(), hurry);
	if frame == nil then return false; end
	for _, signal in ipairs(frame) do Network.SendSellBuilding(pCity:GetID(), signal); end
	return true;
end
