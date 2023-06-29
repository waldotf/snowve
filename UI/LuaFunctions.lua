--
Events.SequenceGameInitComplete.Add(function()
	for i = 0, Map:GetNumPlots() - 1, 1 do
		local fPlot = Map.GetPlotByIndex( i );
		if fPlot:IsMountain() then
			if fPlot:GetFeatureType() == -1  then
				fPlot:SetFeatureType(GameInfoTypes.FEATURE_ARARAT_MOUNTAIN,-1);
			end
		end
	end
end)

--
--local iPracticalNumCivs = (GameDefines.MAX_MAJOR_CIVS - 1)
--function JFD_IsCivilisationActive(civilizationID)
	--for iSlot = 0, iPracticalNumCivs, 1 do
		--local slotStatus = PreGame.GetSlotStatus(iSlot)
		--if (slotStatus == SlotStatus["SS_TAKEN"] or slotStatus == SlotStatus["SS_COMPUTER"]) then
			--if PreGame.GetCivilization(iSlot) == civilizationID then
				--return true
			--end
		--end
	--end
	--return false
--end

--


function NQMP_Commerce_OnPolicyAdopted(playerID, policyID)
    local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_ENTREPRENEURSHIP"].ID) then
	    local pCapital = player:GetCapitalCity()
	    pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_GRAND_BAZAAR"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Commerce_OnPolicyAdopted)

--
function NQMP_Patronage_OnPolicyAdopted(playerID, policyID)
	local player = Players[playerID]
	if (policyID == GameInfo.Policies["POLICY_TREASURE_FLEETS"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TREASURE_FLEETS"], 1)
		end
	end

end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Patronage_OnPolicyAdopted)

--
--function CityCaptureBuff(iX, iY)
   -- local plot = Map.GetPlot(iX, iY);
	--local cCity = plot:GetPlotCity();
	--local kNewOwner = cCity:GetOwner();
	--if cCity:GetOriginalOwner() ~= kNewOwner then
	    --cCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TEMPLE"], 1)
	--end
--end
--GameEvents.CityCaptureComplete.Add(CityCaptureBuff)
