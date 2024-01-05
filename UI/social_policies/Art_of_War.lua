-- Cultural Centers production
-- Author: Kuba
-- DatCreated: 3.01.2024

function CulturalCentersProduction(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_CULTURAL_CENTERS"].ID) then
		local pCity = player:GetCapitalCity();
        pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CULTURAL_CENTERS"], 1)
	end
end
GameEvents.PlayerAdoptPolicy.Add(CulturalCentersProduction);

-- Scriptorium at Epic Training
-- Author: Kuba
-- DatCreated: 2.01.2024

function ScriptoriumAtEpicTraining(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_EPIC_TRAINING"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_SCRIPTORIUM"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(ScriptoriumAtEpicTraining);

-- National Epic extra flanking
-- Author: Kuba
-- DatCreated: 5.01.2024

function NationalEpicFlanking(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_EPIC_TRAINING"].ID) then
		for loopCity in player:Cities() do
			if (GameEvents.CityConstructed(playerID, loopCity, GameInfoTypes["BUILDING_NATIONAL_EPIC"])) then
				loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_NATIONAL_EPIC_FLANKING"], 1)
			end
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(NationalEpicFlanking);

-- Conservatory at Rallying Cry
-- Author: Kuba
-- DatCreated: 2.01.2024

function ConservatoryAtRallyingCry(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_RALLYING_CRY"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_CONSERVATORY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(ConservatoryAtRallyingCry);

-- Gallery at War Heroes
-- Author: Kuba
-- DatCreated: 2.01.2024

function GalleryAtWarHeroes(playerID, policyID)
	local player = Players[playerID]

	if	(policyID==GameInfo.Policies["POLICY_WAR_HEROES"].ID) then
		for loopCity in player:Cities() do
			loopCity:SetNumRealBuilding(GameInfoTypes["BUILDING_GALLERY"], 1)
		end
	end
end
GameEvents.PlayerAdoptPolicy.Add(GalleryAtWarHeroes);