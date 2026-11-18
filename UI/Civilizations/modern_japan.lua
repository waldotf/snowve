-- Japan (Eisaku Sato), Bunkazai: on reaching Education, a bonus antiquity site in each of Japan's cities, as
-- india.lua (Cattle) and mongolia.lua (Horses) do at Chivalry. BUILDING_JAPAN_TRAIT_SITE has
-- ResourceSpawn = RESOURCE_ARTIFACTS: CvCity::SpawnResource puts the site on the first free tile in ring order. The
-- sites don't count toward the world's (CvGame::SpawnArchaeologySitesHistorically), and get an artifact even if the
-- world's sites were already placed (CvGame::PopulateLateDigSite). Only the cities Japan has at Education.
include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MODERN_JAPAN"]
local iEducation = GameInfoTypes["TECH_EDUCATION"]
local iSiteBuilding = GameInfoTypes["BUILDING_JAPAN_TRAIT_SITE"]

if iCiv ~= nil and iEducation ~= nil and iSiteBuilding ~= nil and JFD_IsCivilisationActive(iCiv) then
	GameEvents.TeamSetHasTech.Add(function(iTeam, iTech, bAdopted)
		if not bAdopted or iTech ~= iEducation then
			return
		end
		for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
			local pPlayer = Players[iPlayer]
			if pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetTeam() == iTeam and pPlayer:GetCivilizationType() == iCiv then
				for pCity in pPlayer:Cities() do
					pCity:SetNumRealBuilding(iSiteBuilding, 1)
				end
			end
		end
	end)
end
