-- map reveal options 
-- Author: Ashwin
-- Date: 11/15/24

include("snowveutilities.lua")

local bRevealSides = Game.IsOption("GAMEOPTION_REVEAL_SIDES")
resCount = {}
featCount = {}	-- tiles of each feature with no resource (forests a Lumbermill can go on), for UI/SnowveMapInfo.lua

function MapReveals()
	iMaxX = Map.GetWidth()
	iMaxY = Map.GetHeight()
	iTeam1 = Players[0]:GetTeam()
	iTeam2 = Players[1]:GetTeam()
	local pPlot
	for x = 0, iMaxX-1 do
		for y = 0, iMaxY-1 do
			pPlot = Map.GetPlot(x, y)
			if pPlot then
				if bRevealSides then
					revealPlot(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
					local resourceID = pPlot:GetResourceType(-1)
					if ( pPlot:GetTerrainType() ~= TerrainTypes.TERRAIN_SNOW and resourceID ~= -1 ) then
						resCount[resourceID] = ( resCount[resourceID] or 0 ) + 1
					end
					local featureID = pPlot:GetFeatureType()
					if ( pPlot:GetTerrainType() ~= TerrainTypes.TERRAIN_SNOW and resourceID == -1 and featureID ~= -1 ) then
						featCount[featureID] = ( featCount[featureID] or 0 ) + 1
					end
				end
			end
		end
	end
	-- SetRevealed only queues each plot's fog redraw (CvPlot::updateFog(true) -> CvMap::m_vDeferredFogPlots), and
	-- nothing flushes that queue until a unit is selected (CvGame::selectUnit). Without this, whatever the game had
	-- not drawn yet stayed black (resource icons over unlit hexes) until the player clicked a unit. Drawing only.
	Map.UpdateDeferredFog()
end

-- SequenceGameInitComplete fires on every load, and on a rejoin or resync only the machine that
-- reloads runs it. SetRevealed(team, true) on a plot that is already revealed still refreshes that
-- team's revealed owner, improvement, route and city, so only reveal plots that are still hidden.
-- After the first load this is a no-op, the same on every machine.
local function RevealOnce(pPlot, iTeam)
	if not pPlot:IsRevealed(iTeam, false) then
		pPlot:SetRevealed(iTeam, true)
	end
end

function revealPlot(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
	-- need a way to account for whether we have a diagonal split. Right now, only the Tongue option gives this diagonal split.
	if( Map.GetCustomOption(1) == 3 ) then
		if (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) < ( iMaxX + math.ceil(iMaxY / 2) ) / 2 ) then
			RevealOnce(pPlot, iTeam1)
		elseif (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) > ( iMaxX + math.ceil(iMaxY / 2 )) / 2 - 1) then
			RevealOnce(pPlot, iTeam2)
		end
	else
		if (pPlot:GetX() < ( iMaxX / 2 )) then 
			RevealOnce(pPlot, iTeam1)
		elseif (pPlot:GetX() > ( iMaxX / 2 - 1 )) then
			RevealOnce(pPlot, iTeam2)
		end
	end
end

-- Per-side counts (as the notifications give them) for UI/SnowveMapInfo.lua. The caller
-- passes a table to fill in, since Lua contexts share tables through LuaEvents.
function OnRevealCountsRequest(info)
	info.resources = {}
	for resourceID, count in pairs(resCount) do
		if count >=2 then
			info.resources[resourceID] = math.floor(count / 2)
		end
	end
	info.features = {}
	for featureID, count in pairs(featCount) do
		if count >=2 then
			info.features[featureID] = math.floor(count / 2)
		end
	end
end
LuaEvents.SnowveRevealCountsRequest.Add(OnRevealCountsRequest)

if (bRevealSides) then 
	Events.SequenceGameInitComplete.Add(MapReveals)
end