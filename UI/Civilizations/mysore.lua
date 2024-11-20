include("skirmutilities.lua")



function DummyPolicy(player)
	print("working - Mysore")
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_MYSORE"] then
			if not player:HasPolicy(GameInfoTypes["POLICY_DUMMY_MYSORE"]) then
				
				player:SetNumFreePolicies(1)
				player:SetNumFreePolicies(0)
				player:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_MYSORE"], true)	
			end
		end
	end 
end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_MYSORE"]) then
Events.SequenceGameInitComplete.Add(DummyPolicy)
end