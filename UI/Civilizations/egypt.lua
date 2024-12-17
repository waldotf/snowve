-- egypt obelisk border expansion
-- author: Ashwin
-- date: 12/16/2024

include("snowveutilities.lua")

local iCiv = GameInfoTypes["CIVILIZATION_EGYPT"]
local bIsActive = JFD_IsCivilisationActive(iCiv)
local obeliskID = GameInfoTypes["BUILDING_BURIAL_TOMB"]
local iNumGrows = 2

function ObeliskBorderGrow(playerID, cityID, buildingID)
	local player = Players[playerID]
	local city = player:GetCityByID(cityID)
	if buildingID == obeliskID then
        local cultureStored = city:GetJONSCultureStored()
		for count = 1, iNumGrows do
            city:DoJONSCultureLevelIncrease()
		end
        city:ChangeJONSCultureStored(-1 * city:GetJONSCultureStored() + cultureStored)
	end
end

if bIsActive then
	GameEvents.CityConstructed.Add(ObeliskBorderGrow)
end