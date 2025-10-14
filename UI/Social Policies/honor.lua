function UpdateDiscipline(playerID)
	local player = Players[playerID]
	for city in player:Cities() do
		if city:IsHasBuilding(GameInfoTypes["BUILDING_HEROIC_EPIC"]) then
			city:SetNumRealBuilding(GameInfoTypes["BUILDING_DISCIPLINE"], 1);
		end
	end
end




function Discipline_OnPolicyAdopted(playerID, policyID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if (policyID == GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID) then
		UpdateDiscipline(playerID)
	end
    end
end

function Discipline_PlayerDoTurn(playerID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID) then
		UpdateDiscipline(playerID)
	end
    end
end

GameEvents.PlayerAdoptPolicy.Add(Discipline_OnPolicyAdopted)
GameEvents.PlayerDoTurn.Add(Discipline_PlayerDoTurn)

local unitPromotionActiveID	= GameInfoTypes["PROMOTION_DUMMY_HONOR"]

function UpdateFinisher(playerID)
        local player = Players[playerID]
        if player:GetNumCities() == 1 then
		    player:SetNumFreePolicies(1)
			player:SetNumFreePolicies(0)
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_HONOR"]) then
			player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_HONOR"], true)	
			end
		else
		    if player:HasPolicy(GameInfoTypes["POLICY_DUMMY_HONOR"]) then
		    player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_HONOR"], false)	
			for unit in player:Units() do
			if unit:IsHasPromotion(unitPromotionActiveID) then
				unit:SetHasPromotion(unitPromotionActiveID, false)
			end
			end
	        end
		end
end



function HonorFinisher(playerID, policyID)
	local player = Players[playerID]
		if (policyID == GameInfo.Policies["POLICY_DISCIPLINE"].ID and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID)) or (policyID == GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID and player:HasPolicy(GameInfo.Policies["POLICY_DISCIPLINE"].ID)) then
		   UpdateFinisher(playerID)
	    end
end

function HonorFinisherEndTurn(playerID)
	local player = Players[playerID]
		if player:HasPolicy(GameInfo.Policies["POLICY_DISCIPLINE"].ID) and player:HasPolicy(GameInfo.Policies["POLICY_MILITARY_TRADITION"].ID) then
		   UpdateFinisher(playerID)
	    end
end


GameEvents.PlayerAdoptPolicy.Add(HonorFinisher)
GameEvents.PlayerDoTurn.Add(HonorFinisherEndTurn)




