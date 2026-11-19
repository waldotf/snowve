-- Japan (Eisaku Sato), Bunkazai: the first time a city of Japan's completes a University (built or bought), a bonus
-- antiquity site appears near it. BUILDING_JAPAN_TRAIT_SITE has ResourceSpawn = RESOURCE_ARTIFACTS:
-- CvCity::SpawnResource puts the site on the city's first free tile in ring order, and since Japan's Education has
-- usually placed the world's sites by then, CvGame::PopulateLateDigSite gives it its artifact. The trait building
-- stays in the city, so a University rebuilt there (or a second one) gives no second site. A University the city got
-- for free (a wonder, a policy) or came with on capture doesn't count: CityConstructed only fires for one built or bought.
include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_MODERN_JAPAN"]
local iSiteBuilding = GameInfoTypes["BUILDING_JAPAN_TRAIT_SITE"]

local function IsUniversity(iBuilding)
	local tBuilding = GameInfo.Buildings[iBuilding]
	return tBuilding ~= nil and tBuilding.BuildingClass == "BUILDINGCLASS_UNIVERSITY"
end

if iCiv ~= nil and iSiteBuilding ~= nil and JFD_IsCivilisationActive(iCiv) then
	GameEvents.CityConstructed.Add(function(iPlayer, iCity, iBuilding, bGold, bFaith)
		local pPlayer = Players[iPlayer]
		if pPlayer == nil or pPlayer:GetCivilizationType() ~= iCiv or not IsUniversity(iBuilding) then
			return
		end
		local pCity = pPlayer:GetCityByID(iCity)
		if pCity ~= nil and pCity:GetNumRealBuilding(iSiteBuilding) == 0 then
			pCity:SetNumRealBuilding(iSiteBuilding, 1)
		end
	end)
end
