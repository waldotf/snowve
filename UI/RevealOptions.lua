-- map reveal options 
-- Author: Ashwin
-- Date: 11/15/24

include("snowveutilities.lua")

local bRevealSides = Game.IsOption("GAMEOPTION_REVEAL_SIDES")
resCount = {}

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
				end
			end
		end
	end
end

function revealPlot(pPlot, iTeam1, iTeam2, iMaxX, iMaxY)
	-- need a way to account for whether we have a diagonal split. Right now, only the Tongue option gives this diagonal split.
	if( Map.GetCustomOption(1) == 3 ) then
		if (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) < ( iMaxX + math.ceil(iMaxY / 2) ) / 2 ) then
			pPlot:SetRevealed(iTeam1, true)
		elseif (pPlot:GetX() + math.ceil( pPlot:GetY() / 2 ) > ( iMaxX + math.ceil(iMaxY / 2 )) / 2 - 1) then
			pPlot:SetRevealed(iTeam2, true)
		end
	else
		if (pPlot:GetX() < ( iMaxX / 2 )) then 
			pPlot:SetRevealed(iTeam1, true)
		elseif (pPlot:GetX() > ( iMaxX / 2 - 1 )) then
			pPlot:SetRevealed(iTeam2, true)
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
end
LuaEvents.SnowveRevealCountsRequest.Add(OnRevealCountsRequest)

if (bRevealSides) then 
	Events.SequenceGameInitComplete.Add(MapReveals)
end