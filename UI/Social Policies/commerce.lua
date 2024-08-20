-- 7_CommerceChanges
-- Author: Fruitstrike
-- DateCreated: 5/4/2015(My 12th birthday :D) 10:37:07 PM
--------------------------------------------------------------

function NQMP_UpdateGrandBazaar(iPlayer)
	local player = Players[iPlayer]
	local pCapital = player:GetCapitalCity()

	-- destroy extraneous Grand Bazaar

	-- add Grand Bazaar to capital if needed
	if (pCapital:GetNumRealBuilding(GameInfoTypes["BUILDING_GRAND_BAZAAR"]) < 1) then
		pCapital:SetNumRealBuilding(GameInfoTypes["BUILDING_GRAND_BAZAAR"], 1)
	end

end



function NQMP_Horoscope_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if (policyID == GameInfo.Policies["POLICY_SILK"].ID) then
		NQMP_UpdateGrandBazaar(playerID)
	end
    end
end
GameEvents.PlayerAdoptPolicy.Add(NQMP_Horoscope_OnPolicyAdopted)


--------------------------------------------

