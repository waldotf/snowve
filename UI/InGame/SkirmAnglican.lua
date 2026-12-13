-- Skirm Anglican England (port of Snowve's anglican.lua). Runs inside the game core's events on every client, so it
-- must stay deterministic.
-- Canterbury Cathedral: once the player has built it (the effect stays if it is lost later), every city of the player
-- loses its Temples (any building of the Temple class, also free ones) and gets one hidden BUILDING_ANGLICAN_DISSOLVED
-- for it, and every city holds BUILDING_ANGLICAN_NO_TEMPLE, which locks Temples out (Building_LockedBuildingClasses).
-- Updated when Canterbury is built, on city founding and capture and at the start of the owner's turn. Las Vegas:
-- works for every player whose Grand Temple is Canterbury (GetEffectiveCivilizationBuilding).

local iCanterbury = GameInfoTypes.BUILDING_CANTERBURY;
local iCanterburyClass = iCanterbury and GameInfoTypes[ GameInfo.Buildings[ iCanterbury ].BuildingClass ];
local iDissolved = GameInfoTypes.BUILDING_ANGLICAN_DISSOLVED;
local iNoTemple = GameInfoTypes.BUILDING_ANGLICAN_NO_TEMPLE;

local tTemples = {};
for row in GameInfo.Buildings() do
	if row.BuildingClass == "BUILDINGCLASS_TEMPLE" then
		table.insert( tTemples, row.ID );
	end
end

local function HasCanterbury( pPlayer )
	return pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetEffectiveCivilizationBuilding( iCanterburyClass ) == iCanterbury;
end

local function HasDissolved( pPlayer )
	return pPlayer:CountNumBuildings( iCanterbury ) > 0 or pPlayer:CountNumBuildings( iNoTemple ) > 0;
end

local function UpdateCity( pCity )
	for _, iTemple in ipairs( tTemples ) do
		if pCity:GetNumRealBuilding( iTemple ) > 0 or pCity:GetNumFreeBuilding( iTemple ) > 0 then
			pCity:SetNumRealBuilding( iTemple, 0 );
			if pCity:GetNumFreeBuilding( iTemple ) > 0 then
				pCity:SetNumFreeBuilding( iTemple, 0 );
			end
			pCity:SetNumRealBuilding( iDissolved, 1 );
		end
	end
	if pCity:GetNumRealBuilding( iNoTemple ) == 0 then
		pCity:SetNumRealBuilding( iNoTemple, 1 );
	end
end

function SkirmAnglicanDoTurn( iPlayer )
	local pPlayer = Players[ iPlayer ];
	if HasCanterbury( pPlayer ) and HasDissolved( pPlayer ) then
		for pCity in pPlayer:Cities() do
			UpdateCity( pCity );
		end
	end
end

function SkirmAnglicanConstructed( iPlayer, iCity, iBuilding )
	if iBuilding == iCanterbury then
		SkirmAnglicanDoTurn( iPlayer );
	end
end

local function UpdateCityAt( iPlayer, iX, iY )
	local pPlayer = Players[ iPlayer ];
	if HasCanterbury( pPlayer ) and HasDissolved( pPlayer ) then
		local pCity = Map.GetPlot( iX, iY ):GetPlotCity();
		if pCity ~= nil then
			UpdateCity( pCity );
		end
	end
end

function SkirmAnglicanCityFounded( iPlayer, iX, iY )
	UpdateCityAt( iPlayer, iX, iY );
end

function SkirmAnglicanCityCaptured( iOldOwner, bCapital, iX, iY, iNewOwner )
	UpdateCityAt( iNewOwner, iX, iY );
end

if iCanterbury ~= nil and iDissolved ~= nil and iNoTemple ~= nil then
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if HasCanterbury( Players[ iPlayer ] ) then
			GameEvents.CityConstructed.Add( SkirmAnglicanConstructed );
			GameEvents.PlayerCityFounded.Add( SkirmAnglicanCityFounded );
			GameEvents.CityCaptureComplete.Add( SkirmAnglicanCityCaptured );
			GameEvents.PlayerDoTurn.Add( SkirmAnglicanDoTurn );
			break;
		end
	end
end
