include("skirmutilities.lua")

-- Author: 404NotFound & EnormousApplePie
local this_civ = GameInfoTypes["CIVILIZATION_GEORGIA"]

------------------------------------------------------------------------------------------------------------------------
-- Georgia UU. Give Khevsur the Golden Age promotion if the player is in a Golden Age.
------------------------------------------------------------------------------------------------------------------------
function lekmod_georgia_uu_golden_age(player_id)

	local player = Players[player_id]
	
    for loop_unit in player:Units() do
        if loop_unit:GetUnitType() == GameInfoTypes["UNIT_GEORGIA_KHEVSUR"] and not loop_unit:IsDead() then
            if player:IsGoldenAge() and not loop_unit:IsHasPromotion(GameInfoTypes["PROMOTION_GEORGIA_KHEVSUR_GA"]) then
                loop_unit:SetHasPromotion(GameInfoTypes["PROMOTION_GEORGIA_KHEVSUR_GA"], true);
            elseif not player:IsGoldenAge() and loop_unit:IsHasPromotion(GameInfoTypes["PROMOTION_GEORGIA_KHEVSUR_GA"])then
                loop_unit:SetHasPromotion(GameInfoTypes["PROMOTION_GEORGIA_KHEVSUR_GA"], false);
            end
        end
    end

end

function GeorgiaPolicy(player)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_GEORGIA"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_GEORGIA"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_GEORGIA"], true)	
			end
		end
	end 
end



------------------------------------------------------------------------------------------------------------------------


if JFD_IsCivilisationActive(this_civ) then
GameEvents.PlayerDoTurn.Add(lekmod_georgia_uu_golden_age)
GameEvents.GreatPersonExpended.Add(lekmod_georgia_uu_golden_age)
Events.SequenceGameInitComplete.Add(GeorgiaPolicy)
end