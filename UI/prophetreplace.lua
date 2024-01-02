--

--
local iPracticalNumCivs = (GameDefines.MAX_MAJOR_CIVS - 1)
function JFD_IsCivilisationActive(civilizationID)
	for iSlot = 0, iPracticalNumCivs, 1 do
		local slotStatus = PreGame.GetSlotStatus(iSlot)
		if (slotStatus == SlotStatus["SS_TAKEN"] or slotStatus == SlotStatus["SS_COMPUTER"]) then
			if PreGame.GetCivilization(iSlot) == civilizationID then
				return true
			end
		end
	end
	return false
end

--


local iCiv = GameInfoTypes["CIVILIZATION_SCOTLAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
function DummyPolicy(player)
	print("working - Wales")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SCOTLAND"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_SCOTLAND"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_SCOTLAND"], true)	
			end
		end
	end 
end
if bIsActive then
Events.SequenceGameInitComplete.Add(DummyPolicy)
end







local sUnitType = "UNIT_PROPHET"
local iProphetID = GameInfo.Units.UNIT_PROPHET.ID
local iProphetOverride = GameInfo.Units.UNIT_DALAILAMA.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_TIBET"].ID

function TibetOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer];
    if (pPlayer:IsEverAlive()) then
        if (pPlayer:GetCivilizationType() == iCivType) then
      	    if pPlayer:GetUnitByID(iUnit) ~= nil then
		pUnit = pPlayer:GetUnitByID(iUnit);
               if (pUnit:GetUnitType() == iProphetID) then
                   local newUnit = pPlayer:InitUnit(iProphetOverride, pUnit:GetX(), pUnit:GetY())
                    newUnit:Convert(pUnit);
                end
            end
        end
    end
end

Events.SerialEventUnitCreated.Add(TibetOverride)


-- krivis
-- Author: lek10
-- DateCreated: 4/25/2018 8:23:15 PM
--------------------------------------------------------------

local sUnitType = "UNIT_PROPHET"
local iProphetID = GameInfo.Units.UNIT_PROPHET.ID
local iProphetOverride = GameInfo.Units.UNIT_KRIVIS.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_LITHUANIA"].ID

function KriviOverride(iPlayer, iUnit)
    local pPlayer = Players[iPlayer];
    if (pPlayer:IsEverAlive()) then
        if (pPlayer:GetCivilizationType() == iCivType) then
       	    if pPlayer:GetUnitByID(iUnit) ~= nil then
		pUnit = pPlayer:GetUnitByID(iUnit);
                if (pUnit:GetUnitType() == iProphetID) then
                    local newUnit = pPlayer:InitUnit(iProphetOverride, pUnit:GetX(), pUnit:GetY())
                    newUnit:Convert(pUnit);
                end
            end
        end
    end
end

Events.SerialEventUnitCreated.Add(KriviOverride)


-- Free Granary on Opener
-- Author: Kuba
-- DatCreated: 3.12.2023

--function GranaryOnExchangeOpener(playerID, policyBranchID)
--	print("Granary on exchange opener active")
--	local player = Players[playerID]

--	if	(player:HasPolicy(GameInfo.Policies["POLICY_PATRONAGE"].ID)) then
--		print("Exchange opened")
--		local pCity = player:GetCapitalCity();
--		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GRANARY"], 1)
--	end
--end
--GameEvents.PlayerAdoptPolicyBranch.Add(GranaryOnExchangeOpener);

-- Goods Exchange trade route slot
-- Author: Kuba
-- DatCreated: 3.12.2023

function GoodsExchangeTradeRouteSlot(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(policyID==GameInfo.Policies["POLICY_GOODS_EXCHANGE"].ID) then
		print("Exchanging goods")
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GOODS_EXCHANGE"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(GoodsExchangeTradeRouteSlot);

-- Exchange finisher trade routes
-- Author: Kuba
-- DatCreated: 3.12.2023

function ExchangeFinisherTradeRouteSlots(playerID, policyID)
	local player = Players[playerID]
	-- local hasExchangeOpener = (policyID==GameInfo.Policies["POLICY_BETTER_STORAGE"].ID)

	if	(player:HasPolicy(GameInfo.Policies["POLICY_PATRONAGE_FINISHER"].ID)) then
		print("Exchange finished")
		local pCity = player:GetCapitalCity();
		pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_EXCHANGE_FINISHER"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(ExchangeFinisherTradeRouteSlots);

-- Scriptorium at Epic Training
-- Author: Kuba
-- DatCreated: 2.01.2024

function ScriptoriumAtEpicTraining(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_EPIC_TRAINING"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_SCRIPTORIUM"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(ScriptoriumAtEpicTraining);

-- Conservatory at Rallying Cry
-- Author: Kuba
-- DatCreated: 2.01.2024

function ConservatoryAtRallyingCry(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_RALLYING_CRY"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CONSERVATORY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(ConservatoryAtRallyingCry);

-- Gallery at War Heroes
-- Author: Kuba
-- DatCreated: 2.01.2024

function GalleryAtWarHeroes(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_WAR_HEROES"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GALLERY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(GalleryAtWarHeroes);