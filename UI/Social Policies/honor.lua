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





-- Define constants for policy IDs
local POLICY_FORTIFIED_CITIES = GameInfoTypes.POLICY_MILITARY_CASTE
local POLICY_SETTLER_PRODUCTION_BOOST = GameInfoTypes.POLICY_DUMMY_FORTIFIED_CITIES

-- Function to check if the player has picked the Fortified Cities policy
function OnPolicyAdopted(playerID, policyID)
    local player = Players[playerID]

    if policyID == POLICY_FORTIFIED_CITIES then
        if player:IsAlive() and not player:HasPolicy(POLICY_SETTLER_PRODUCTION_BOOST) then
            -- Grant the dummy policy to boost settler production
            player:SetHasPolicy(POLICY_SETTLER_PRODUCTION_BOOST, true)
        end
    end
end
GameEvents.PlayerAdoptPolicy.Add(OnPolicyAdopted)

-- Function to monitor when a settler is completed in the capital
function honorOnUnitCreated(playerID, unitID)
    local player = Players[playerID]

    if not player:IsAlive() then return end

    local unit = player:GetUnitByID(unitID)

    -- Check if the unit is a settler
    if unit:GetUnitType() == GameInfoTypes.UNIT_SETTLER then
        local capital = player:GetCapitalCity()

        if unit:GetPlot() == capital:Plot() then
            -- Remove the dummy policy if the settler was built in the capital
            if player:HasPolicy(POLICY_SETTLER_PRODUCTION_BOOST) then
                player:SetHasPolicy(POLICY_SETTLER_PRODUCTION_BOOST, false)
            end
        end
    end
end
Events.SerialEventUnitCreated.Add(honorOnUnitCreated)

