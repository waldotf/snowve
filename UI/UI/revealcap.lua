include("PlotIterators.lua")

local processedPlayers = {}

function RevealStartingArea(playerID)
local player = Players[playerID]
    
    if not processedPlayers[playerID] then
        local playerStartPlot = player:GetStartingPlot();
        for adjacentPlot in PlotAreaSweepIterator(playerStartPlot, 3, SECTOR_NORTH, DIRECTION_CLOCKWISE, DIRECTION_OUTWARDS, CENTRE_EXCLUDE) do
            adjacentPlot:SetRevealed(player:GetTeam(), true)
        end
	    processedPlayers[playerID] = true
	end
end

Events.SerialEventUnitCreated.Add(RevealStartingArea)


