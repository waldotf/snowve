include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_LEXICO"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function LexicoDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_LEXICO"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_LEXICO"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_LEXICO"], true)
            end
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_MEXICO"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_MEXICO"], true)
            end
        end
    end
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(LexicoDummyPolicy)
end


