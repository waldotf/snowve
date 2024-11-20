include("skirmutilities.lua")


function IsPersonExpended(iPlayer, iUnit)
	print("working: Bolivia")
	
	local pPlayer = Players[iPlayer];
	local pCity = pPlayer:GetCapitalCity();
    if (pPlayer:IsEverAlive()) then
		print("found a civ")
        if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_BOLIVIA"] then
			print("found Bolivia")
			local ArtUnitID = GameInfoTypes["UNIT_ARTIST"]
			local iMusician = GameInfoTypes["UNIT_LEU_COMPARSA_FOLKLORICA"]
			if (iUnit == ArtUnitID or iUnit == iMusician) then
				print("found the Unit -> Artist or Musician")
				pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_PRODUCTION"], 1);
				pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_FOOD"], 0);
				if pPlayer:IsHuman() and pPlayer:GetCivilizationType() == iCiv and Game.GetActivePlayer() == iPlayer then
				Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_THP_BOLIVIA_BUTTON_TITLE_RIGHT"))
				end
			end
			local iWriter = GameInfoTypes["UNIT_WRITER"]
			if (iUnit == iWriter) then
				print("found the Unit -> Writer")
				pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_FOOD"], 1);
				pCity:SetNumRealBuilding(GameInfoTypes["BUILDING_BOLIVIA_TRAIT_PRODUCTION"], 0);
				if (pPlayer:IsHuman() and pPlayer:GetCivilizationType() == iCiv and Game.GetActivePlayer() == iPlayer) then
				Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_THP_BOLIVIA_BUTTON_TITLE_LEFT"))
				end
			end
		end
	end
end



if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_BOLIVIA"]) then
GameEvents.GreatPersonExpended.Add(IsPersonExpended)
end