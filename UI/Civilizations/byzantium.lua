include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_BYZANTIUM"]
local bIsActive = SnowveIsTraitActive(iCiv)

function ByzantiumGreatPeopleTrait(playerID, unitID)
    local GeneralID = GameInfoTypes["UNIT_GREAT_GENERAL"]
    local player = Players[playerID]
    local isGeneral = (unitID == GeneralID)
    if SnowvePlayerHasTraitOf(player, iCiv) then
        if not isGeneral then
            local pCity = player:GetCapitalCity()
            local numBuildings = pCity:GetNumBuilding(GameInfoTypes["BUILDING_BYZANTIUM_TRAIT"])
            pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BYZANTIUM_TRAIT"], numBuildings + 1)
        end
    end
end

if bIsActive then
    GameEvents.GreatPersonExpended.Add(ByzantiumGreatPeopleTrait)
end
