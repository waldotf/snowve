include("skirmutilities.lua")



local unitPromotionVoivodeID = GameInfoTypes["PROMOTION_JFD_VOIVODE_GROWTH"]
local iCivPoland = GameInfoTypes["CIVILIZATION_POLAND"]
local unitVoivodeID = GameInfoTypes["UNIT_JFD_VOIVODE"]
local mathCeil = math.ceil
local buildingVoivodeGrowthID = GameInfoTypes["BUILDING_JFD_POLAND_VOIVODE_GROWTH"]


function JFD_VoivodeCultureBoost(playerID, unitID)
    local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == iCivPoland) then 
		local unit = player:GetUnitByID(unitID)
       	if unit:GetUnitType() == unitVoivodeID then 
			if not (unit:IsHasPromotion(unitPromotionVoivodeID)) then
				local cultureBoost = mathCeil(player:GetTotalJONSCulturePerTurn() * 2)
				player:ChangeJONSCulture(cultureBoost)
				Events.AddPopupTextEvent(HexToWorld(ToHexFromGrid(Vector2(unit:GetX(), unit:GetY()))), Locale.ConvertTextKey("[COLOR_CULTURE_STORED]+{1_Num}[ENDCOLOR] [ICON_CULTURE]", cultureBoost), 0)
				unit:SetHasPromotion(unitPromotionVoivodeID, true)
			end
		end
    end
end


function JFD_VoivodeGrowthGarrison(playerID)
	local player = Players[playerID]
	if player:IsEverAlive()then
		for city in player:Cities() do
			local voivodeIsHere = false
			for city in player:Cities() do
				local plot = city:Plot()
				for i = 0, plot:GetNumUnits() - 1, 1 do
					if plot:GetUnit(i):GetUnitType() == unitVoivodeID then
						voivodeIsHere = true
						break
					end
				end
					
				if voivodeIsHere then
					if not city:IsHasBuilding(buildingVoivodeGrowthID) then
						city:SetNumRealBuilding(buildingVoivodeGrowthID, 1)
					end
				else
					if city:IsHasBuilding(buildingVoivodeGrowthID) then
						city:SetNumRealBuilding(buildingVoivodeGrowthID, 0)
					end
				end
			end
		end
	end	
end


if JFD_IsCivilisationActive(iCivPoland) then
GameEvents.PlayerDoTurn.Add(JFD_VoivodeGrowthGarrison)
Events.SerialEventUnitCreated.Add(JFD_VoivodeCultureBoost)
end