include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_UC_CUBA_BATISTA"]
local bIsActive = SnowveIsTraitActive(iCiv)
local danceHall = GameInfoTypes.BUILDING_DANCE_HALL
-- Cuba, or a Las Vegas that rolled the Dance Hall
local bDanceHallActive = SnowveIsUniqueBuildingActive(iCiv, danceHall)

function DanceHallDo(iPlayer)
    local pPlayer = Players[iPlayer]
    if SnowvePlayerHasUniqueBuilding(pPlayer, danceHall) then
        for pCity in pPlayer:Cities() do
            if pCity:IsHasBuilding(GameInfoTypes.BUILDING_DANCE_HALL) then
                if pCity:GetNumGreatWorksInBuilding(GameInfoTypes.BUILDINGCLASS_OPERA_HOUSE) > 0 then
                    pCity:SetNumRealBuilding(GameInfoTypes.BUILDING_CUBA_TRAIT_UB, 1)
                else
                    pCity:SetNumRealBuilding(GameInfoTypes.BUILDING_CUBA_TRAIT_UB, 0)
                end
            end
        end
    end
end

function CubaCultureYoink(iPlayer)
    local player = Players[iPlayer]
    if SnowvePlayerHasTraitOf(player, GameInfoTypes["CIVILIZATION_UC_CUBA_BATISTA"]) then
        local capital = player:GetCapitalCity()
        if (capital ~= nil) then
            local iNumToSet = 0
            for i = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
                if (iPlayer ~= i) then
                    local pOtPlayer = Players[i]
                    if (pOtPlayer ~= nil) and pOtPlayer:IsEverAlive() and pOtPlayer:IsAlive() and (pOtPlayer:GetCapitalCity() ~= nil) and player:GetTeam() == pOtPlayer:GetTeam() then
                        local otherCapital = pOtPlayer:GetCapitalCity()
                        iNumToSet = (iNumToSet + math.floor(otherCapital:GetBaseJONSCulturePerTurn() * .34))
                    end
                end
            end
            capital:SetNumRealBuilding(GameInfoTypes.BUILDING_DUMMY_CULTURE, iNumToSet)
        end
    end
end

if bDanceHallActive then
    GameEvents.PlayerDoTurn.Add(DanceHallDo)
end

if bIsActive then
    GameEvents.PlayerDoTurn.Add(CubaCultureYoink)
end
