include("skirmutilities.lua")

function EnglandPolicy(player)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_ENGLAND"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_ENGLAND"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_ENGLAND"], true)	
			end
		end
	end 
end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_ENGLAND"]) then
Events.SequenceGameInitComplete.Add(EnglandPolicy)
end