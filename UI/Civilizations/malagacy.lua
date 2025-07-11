-- Madagascar faith from hills

local iCiv = GameInfoTypes["CIVILIZATION_MALAGASY"]
local bIsActive = JFD_IsCivilisationActive(iCiv)

if bIsActive then
  local malagacyFaithBuilding = GameInfoTypes["BUILDING_MALAGASY"]
  local faithBuildingTechReq = GameInfoTypes["TECH_THEOLOGY"]

  local malagacyReformation = GameInfoTypes["POLICY_DUMMY_REFORMATION"]

  GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
    print("working: malagasy ontechbonus")
    for playerID, player in pairs(Players) do
      local player = Players[playerID]
      if player:GetCivilizationType() == iCiv then
        if player:GetTeam() == iTeam then
          if iTech == faithBuildingTechReq then
            for pCity in player:Cities() do
              pCity:SetNumRealBuilding(malagacyFaithBuilding, 1)
            end
          end
        end
      end
    end
  end)

  GameEvents.PlayerCityFounded.Add(function(playerID, iX, iY)
    local pPlayer = Players[playerID]
    if pPlayer:GetCivilizationType() == iCiv and pPlayer:IsAlive() and Teams[pPlayer:GetTeam()]:IsHasTech(faithBuildingTechReq) then
      local pPlot = Map.GetPlot(iX, iY)
      local pCity = pPlot:GetPlotCity()
      pCity:SetNumRealBuilding(malagacyFaithBuilding, 1)
    end
  end)

  GameEvents.ReligionEnhanced.Add(function(iplayer)
    local pPlayer = Players[iplayer]
    if pPlayer:GetCivilizationType() == iCiv and pPlayer:IsAlive() then
      if not player:HasPolicy(malagacyReformation) then
        player:SetNumFreePolicies(1)
        player:SetNumFreePolicies(0)
        player:SetHasPolicy(malagacyReformation, true)
      end 
    end
  end)
end