include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_VATICAN"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

function VaticanGreatLeachTrait(playerID, unitID)
    local player = Players[playerID]
    local civ = player:GetCivilizationType()
    if civ ~= GameInfoTypes["CIVILIZATION_VATICAN"] then
        local numTeammates = Teams[player:GetTeam()]:GetNumMembers()
        for otherPlayerID, otherPlayer in pairs(Players) do
            if otherPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_VATICAN"] and otherPlayer:GetTeam() == player:GetTeam() then
                local buildingType = nil
                if unitID == GameInfoTypes["UNIT_PROPHET"] or unitID == GameInfoTypes["UNIT_COG_PROPHET"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_PROPHET"
                elseif unitID == GameInfoTypes["UNIT_SCIENTIST"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_SCIENTIST"
                elseif unitID == GameInfoTypes["UNIT_MERCHANT"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_MERCHANT"
                elseif unitID == GameInfoTypes["UNIT_ENGINEER"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_ENGINEER"
                elseif unitID == GameInfoTypes["UNIT_WRITER"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_WRITER"
                elseif unitID == GameInfoTypes["UNIT_ARTIST"] or unitID == GameInfoTypes["UNIT_ITALARTIST"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_ARTIST"
                elseif unitID == GameInfoTypes["UNIT_MUSICIAN"] or unitID == GameInfoTypes["UNIT_LEU_COMPARSA_FOLKLORICA"] then
                    buildingType = "BUILDING_VATICAN_TRAIT_MUSICIAN"
                end

                if buildingType ~= nil then
                    for pCity in otherPlayer:Cities() do
                        local numBuildings = pCity:GetNumBuilding(GameInfoTypes[buildingType])
                        local buildingsToSet = math.min(numBuildings + 1, numTeammates - 1)
                        pCity:SetNumRealBuilding(GameInfoTypes[buildingType], buildingsToSet)
                    end
                end
            end
        end
    end
end

if bIsActive then
    GameEvents.GreatPersonExpended.Add(VaticanGreatLeachTrait)
end
