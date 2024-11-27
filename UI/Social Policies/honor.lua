-- Author: Fuckyoself
--------------------------------------------------------------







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
	if (policyID == GameInfo.Policies["POLICY_DISCIPLINE"].ID) then
		UpdateDiscipline(playerID)
	end
    end
end

function Discipline_PlayerDoTurn(playerID)

	local player = Players[playerID]
	if (player:IsEverAlive()) then
	if player:HasPolicy(GameInfo.Policies["POLICY_DISCIPLINE"].ID) then
		UpdateDiscipline(playerID)
	end
    end
end

GameEvents.PlayerAdoptPolicy.Add(Discipline_OnPolicyAdopted)
GameEvents.PlayerDoTurn.Add(Discipline_PlayerDoTurn)
