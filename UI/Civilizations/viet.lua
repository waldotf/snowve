include("snowveutilities.lua")

local oldUnitID = GameInfo.Units.UNIT_WORKER.ID
local newUnitID = GameInfo.Units.UNIT_VIETNAM_WORKER.ID
local iCivId = GameInfo.Civilizations["CIVILIZATION_VIET"].ID
local iCiv = GameInfoTypes["CIVILIZATION_VIET"]
replaceUnitType(oldUnitID, newUnitID, iCiv, iCivId)

local bIsActive = JFD_IsCivilisationActive(iCiv)

function VietDummyPolicy(player)
	for playerID, loopPlayer in pairs(Players) do
		local loopPlayer = Players[playerID];
		if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_VIET"] then
			if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_VIETNAM"]) then
				loopPlayer:SetNumFreePolicies(1)
				loopPlayer:SetNumFreePolicies(0)
				loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_VIETNAM"], true)
			end
		end
	end
end

if bIsActive then
	Events.SequenceGameInitComplete.Add(VietDummyPolicy)
end



