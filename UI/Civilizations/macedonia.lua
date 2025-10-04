-- Author: EnormousApplePie


include("skirmutilities.lua")


-------------------------------------------------------------------------------------------------------------------------
-- Macedonia UU: Hetairoi scaling with Era
-------------------------------------------------------------------------------------------------------------------------
function lekmod_macedonia_hetairoi_era_scaling(player_id)
    local player = Players[player_id]

    local current_era = player:GetCurrentEra()
    local era_types = {
        [GameInfoTypes["ERA_ANCIENT"]] = 12,
        [GameInfoTypes["ERA_CLASSICAL"]] = 15,
        [GameInfoTypes["ERA_MEDIEVAL"]] = 23,
        [GameInfoTypes["ERA_RENAISSANCE"]] = 30,
        [GameInfoTypes["ERA_INDUSTRIAL"]] = 40,
        [GameInfoTypes["ERA_MODERN"]] = 65,
        [GameInfoTypes["ERA_POSTMODERN"]] = 80,
        [GameInfoTypes["ERA_FUTURE"]] = 100
    }

    for unit in player:Units() do
        if unit:GetUnitType() == GameInfoTypes["UNIT_HETAIROI"] then
            -- Update all bonuses when era changes
            unit:SetBaseCombatStrength(era_types[current_era])
   

        end
    end
end

function lekmod_macedonia_hetairoi_created(player_id, unit_id)
    local player = Players[player_id]
    
    local unit = player:GetUnitByID(unit_id)
    if not unit or unit:GetUnitType() ~= GameInfoTypes["UNIT_HETAIROI"] then return end

    local current_era = player:GetCurrentEra()
    
    -- Set initial combat strength based on era
    local era_types = {
        [GameInfoTypes["ERA_ANCIENT"]] = {strength = 12, xp = 0},
        [GameInfoTypes["ERA_CLASSICAL"]] = {strength = 15, xp = 0},
        [GameInfoTypes["ERA_MEDIEVAL"]] = {strength = 23, xp = 15},
        [GameInfoTypes["ERA_RENAISSANCE"]] = {strength = 30, xp = 30},
        [GameInfoTypes["ERA_INDUSTRIAL"]] = {strength = 40, xp = 30},
        [GameInfoTypes["ERA_MODERN"]] = {strength = 65, xp = 30},
        [GameInfoTypes["ERA_POSTMODERN"]] = {strength = 80, xp = 30},
        [GameInfoTypes["ERA_FUTURE"]] = {strength = 100, xp = 60}
    }


    unit:SetBaseCombatStrength(era_types[current_era].strength)
    unit:ChangeExperience(era_types[current_era].xp)


 
end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_MACEDON"]) then
GameEvents.PlayerDoTurn.Add(lekmod_macedonia_hetairoi_era_scaling)
GameEvents.UnitCreated.Add(lekmod_macedonia_hetairoi_created)
GameEvents.TeamSetEra.Add(lekmod_macedonia_hetairoi_era_scaling)
end