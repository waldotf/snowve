include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_IRELAND"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function IrelandDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_IRELAND"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_IRELAND"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_IRELAND"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(IrelandDummyPolicy)
end
