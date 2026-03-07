include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_KOREA"]
local koreaIsActive = JFD_IsCivilisationActive(iCiv)
local bIsActive = JFD_IsCivilisationActive(iCiv)

function KoreaUA(iTeam, iTech, bAdopted)
    for playerID, player in pairs(Players) do
        local player = Players[playerID]
        if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_KOREA"] and player:IsAlive() then
            if player:GetTeam() == iTeam then
                local pCity = player:GetCapitalCity()
                if (iTech == GameInfoTypes["TECH_DRAMA"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MONUMENT"], 1)
                elseif (iTech == GameInfoTypes["TECH_PHILOSOPHY"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_LIBRARY"], 1)
                elseif (iTech == GameInfoTypes["TECH_BRONZE_WORKING"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BARRACKS"], 1)
                elseif (iTech == GameInfoTypes["TECH_THEOLOGY"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_TEMPLE"], 1)
                elseif (iTech == GameInfoTypes["TECH_MACHINERY"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_WORKSHOP"], 1)
                elseif (iTech == GameInfoTypes["TECH_EDUCATION"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_UNIVERSITY"], 1)
                elseif (iTech == GameInfoTypes["TECH_INDUSTRIALIZATION"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_FACTORY"], 1)
                elseif (iTech == GameInfoTypes["TECH_GUILDS"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_MARKET"], 1)
                elseif (iTech == GameInfoTypes["TECH_ARCHITECTURE"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_OPERA_HOUSE"], 1)
                elseif (iTech == GameInfoTypes["TECH_HORSEBACK_RIDING"]) then
                    pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_COLOSSEUM"], 1)
                end
            end
        end
    end
end

function KoreaDummyPolicy(player)
    for playerID, loopPlayer in pairs(Players) do
        local loopPlayer = Players[playerID]
        if loopPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_KOREA"] then
            if not loopPlayer:HasPolicy(GameInfoTypes["POLICY_DUMMY_KOREA"]) then
                loopPlayer:SetNumFreePolicies(1)
                loopPlayer:SetNumFreePolicies(0)
                loopPlayer:SetHasPolicy(GameInfoTypes["POLICY_DUMMY_KOREA"], true)
            end
        end
    end
end

if koreaIsActive then
    GameEvents.TeamSetHasTech.Add(KoreaUA)
end

if bIsActive then
    Events.SequenceGameInitComplete.Add(KoreaDummyPolicy)
end
