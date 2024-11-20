include("skirmutilities.lua")


function DanceHallDo(iPlayer)
    local pPlayer = Players[iPlayer]
    if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CUBA"] then
        for pCity in pPlayer:Cities() do
            if pCity:IsHasBuilding(GameInfoTypes.BUILDING_DANCE_HALL) then
                if pCity:GetNumGreatWorksInBuilding(GameInfoTypes.BUILDINGCLASS_AMPHITHEATER) > 0 then
                    pCity:SetNumRealBuilding(GameInfoTypes.BUILDING_CUBA_TRAIT_UB, 1)
                else
                    pCity:SetNumRealBuilding(GameInfoTypes.BUILDING_CUBA_TRAIT_UB, 0)
                end
            end
        end
    end
end

function CubaCultureYoink(player_id)

   local player = Players[player_id]
   if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_CUBA"]) then 
      local capital = player:GetCapitalCity()
      if not capital then return end
      local number_to_add = 0
      for i = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
         if (player_id ~= i) then
            local other_player = Players[i]
            if other_player ~= nil
            and other_player:GetCapitalCity() ~= nil
            and Teams[player:GetTeam()]:IsHasMet(other_player:GetTeam())
            then
               print(number_to_add)
               local other_capital = other_player:GetCapitalCity()
               number_to_add = (number_to_add + math.floor(other_capital:GetBaseJONSCulturePerTurn() * .20) )
               print(number_to_add)
            end
         end

      end
      capital:SetNumRealBuilding(GameInfoTypes["BUILDING_DUMMY_CULTURE1"], number_to_add)
   end

end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_CUBA"]) then
	 GameEvents.PlayerDoTurn.Add(DanceHallDo)
	 GameEvents.PlayerDoTurn.Add(CubaCultureYoink)
end