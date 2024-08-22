include("skirmutilities.lua")




local iCivBohemia = GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"]
local iPromotionLogistics = GameInfoTypes["PROMOTION_LOGISTICS"]
local iPromotionTabor = GameInfoTypes["PROMOTION_TABOR"]

-- Bohemia: Logistics Promotion with Tabor Support
function ManageLogisticsPromotion(playerID)
    local player = Players[playerID]
	if (player:IsEverAlive()) then

    for unit in player:Units() do
        if unit:IsCombatUnit() and unit:IsRanged() then
            local hasTaborSupport = false
            local plot = unit:GetPlot()

            -- Check if there is a Tabor unit on the same plot
            for i = 0, plot:GetNumUnits() - 1 do
                local otherUnit = plot:GetUnit(i)
                if otherUnit ~= unit and otherUnit:GetOwner() == unit:GetOwner() and otherUnit:IsHasPromotion(iPromotionTabor) then
                    hasTaborSupport = true
                    break
                end
            end

            -- Grant or remove the Logistics promotion based on Tabor support
            unit:SetHasPromotion(iPromotionLogistics, hasTaborSupport)
        end
    end
	end
end



function BohemiaUA(iTeam, iTech, bAdopted)
	for playerID, player in pairs(Players) do
		local player = Players[playerID];
		if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"] and player:IsAlive() then
			if player:GetTeam() == iTeam then 
				local pCity = player:GetCapitalCity();
				if (iTech == GameInfoTypes["TECH_HORSEBACK_RIDING"]) then 
				player:InitUnit(GameInfoTypes.UNIT_HORSEMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_MATHEMATICS"]) then 
				player:InitUnit(GameInfoTypes.UNIT_CATAPULT, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_IRON_WORKING"]) then 
				player:InitUnit(GameInfoTypes.UNIT_SWORDSMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_MACHINERY"]) then 
				player:InitUnit(GameInfoTypes.UNIT_CROSSBOWMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_CONSTRUCTION"]) then
				player:InitUnit(GameInfoTypes.UNIT_COMPOSITE_BOWMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_INDUSTRIALIZATION"]) then
				player:InitUnit(GameInfoTypes.UNIT_GATLINGGUN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_CIVIL_SERVICE"]) then
				player:InitUnit(GameInfoTypes.UNIT_PIKEMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_CHIVALRY"]) then
				player:InitUnit(GameInfoTypes.UNIT_KNIGHT, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_STEEL"]) then
				player:InitUnit(GameInfoTypes.UNIT_LONGSWORDSMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_PHYSICS"]) then
				player:InitUnit(GameInfoTypes.UNIT_TREBUCHET, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_GUNPOWDER"]) then
				player:InitUnit(GameInfoTypes.UNIT_MUSKETMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_RIFLING"]) then
				player:InitUnit(GameInfoTypes.UNIT_RIFLEMAN, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_MILITARY_SERVICE"]) then
				player:InitUnit(GameInfoTypes.UNIT_CAVALRY, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_METALLURGY"]) then
				player:InitUnit(GameInfoTypes.UNIT_LANCER, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_CHEMISTRY"]) then
				player:InitUnit(GameInfoTypes.UNIT_CANNON, pCity:GetX(), pCity:GetY())
				elseif (iTech == GameInfoTypes["TECH_DYNAMITE"]) then
				player:InitUnit(GameInfoTypes.UNIT_ARILLERY, pCity:GetX(), pCity:GetY())
				end
			end
		end
	end
end

-- Function to update the production bonus based on the number of specialists
function UpdateSpecialistProductionBonus(iPlayer)
    local player = Players[iPlayer]
    if player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_JFD_BOHEMIA_VACLAV_II"] and player:IsAlive() then
    -- Loop through all cities of the player
    for city in player:Cities() do
        local iSpecialistCount = 0
        
        -- Count the number of specialists being worked in the city
        for iSpecialistType in GameInfo.Specialists() do
            iSpecialistCount = iSpecialistCount + city:GetSpecialistCount(iSpecialistType.ID)
        end
        
        -- Set the dummy building's production modifier
        city:SetNumRealBuilding(GameInfoTypes.BUILDING_BOHEMIA_MIL_PRODUCTION, iSpecialistCount)
    end
end

-- Add the functions to the appropriate events
if JFD_IsCivilisationActive(iCivBohemia) then
    GameEvents.PlayerDoTurn.Add(UpdateSpecialistProductionBonus)
	GameEvents.PlayerDoTurn.Add(ManageLogisticsPromotion)
	GameEvents.TeamSetHasTech.Add(BohemiaUA)
end