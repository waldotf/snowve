include("skirmutilities.lua")


function lekmod_maori_ua(playerID)

   local maori_promotion_id = GameInfoTypes["PROMOTION_MAORI"]
   local maori_promotion_civilian_id = GameInfoTypes["PROMOTION_MAORI_CIVILIAN"]

	local player = Players[playerID]
	local game_turn = Game.GetGameTurn()

	if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MAORI"]) then 

	    for unit in player:Units() do

		    if game_turn < 38 then -- skip
		    elseif unit:IsHasPromotion(maori_promotion_id) then
		       unit:SetHasPromotion(maori_promotion_id, false)
			elseif unit:IsHasPromotion(maori_promotion_civilian_id) then
			unit:SetHasPromotion(maori_promotion_civilian_id, false)
		    end

	    end
	end
end

function DummyPolicyMaori(player)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MAORI"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_MAORI"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_MAORI"], true)	
			end
		end
	end 
end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_MAORI"]) then
Events.SequenceGameInitComplete.Add(DummyPolicyMaori)
GameEvents.PlayerDoTurn.Add(lekmod_maori_ua);
end