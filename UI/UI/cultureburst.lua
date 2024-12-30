function CultureBurst(playerID)
local player = Players[playerID]
    if Game.GetGameTurn() == 35 then
        player:ChangeJONSCulturePerTurnForFree(70)
	else
	    if Game.GetGameTurn() == 36 then
		    player:ChangeJONSCulturePerTurnForFree(-70)
		end
	end
end

-- Hook into the PlayerDoTurn event
GameEvents.PlayerDoTurn.Add(CultureBurst)