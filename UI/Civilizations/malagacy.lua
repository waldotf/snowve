include("snowveutilities.lua")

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
      if not pPlayer:HasPolicy(malagacyReformation) then
        print("working: malagasy reformation")
        pPlayer:SetNumFreePolicies(1)
        pPlayer:SetNumFreePolicies(0)
        pPlayer:SetHasPolicy(malagacyReformation, true)
      end 
    end
  end)
end

local oldUnitID = GameInfo.Units.UNIT_INQUISITOR.ID
local newUnitID = GameInfo.Units.UNIT_MPIAMBINA.ID
local iCivType = GameInfo.Civilizations["CIVILIZATION_MALAGASY"].ID
replaceUnitType(oldUnitID, newUnitID, iCiv, iCivType)