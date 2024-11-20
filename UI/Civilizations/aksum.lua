include("skirmutilities.lua")

function lekmod_aksum_ua_follow_religion(player_id, founded_city, religion_id)

   --local religion_id = arg["eReligion"]
   local player = Players[player_id]
   if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_AKSUM"]) then 
   for city in player:Cities() do
      if city and city:GetID() ~= founded_city then
            city:AdoptReligionFully(religion_id)
      end
   end
   end

end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_AKSUM"]) then
  GameEvents.ReligionFounded.Add(lekmod_aksum_ua_follow_religion)
end