-- JFD_Civs_BelgiumLeopoldII_Functions
-- Author: JFD
-- DateCreated: 5/4/2014 12:54:31 AM
--==========================================================================================================================
-- INCLUDES
--==========================================================================================================================
------------------------------------------------------------------------------------------------------------------------
include("FLuaVector.lua")
include("PlotIterators.lua")
--==========================================================================================================================
-- GLOBALS
--==========================================================================================================================
----------------------------------------------------------------------------------------------------------------------------
local g_ConvertTextKey  = Locale.ConvertTextKey
local g_MapGetDistance	= Map.GetDistance
local g_MapGetPlot		= Map.GetPlot
local g_MathCeil		= math.ceil
local g_MathFloor		= math.floor
local g_MathMax			= math.max
local g_MathMin			= math.min
				
local Players 			= Players
local HexToWorld 		= HexToWorld
local ToHexFromGrid 	= ToHexFromGrid
local Teams 			= Teams

local activePlayerID	= Game.GetActivePlayer()
local activePlayer		= Players[activePlayerID]
local activeTeamID		= activePlayer:GetTeam()
local activeTeam		= Teams[activeTeamID]
--==========================================================================================================================
-- UTILITIES
--==========================================================================================================================


-- Author: ChatGPT
-- DateCreated: 08/15/2024



-- Utility function to check if a civilization is active in the game
function JFD_IsCivilisationActive(civilizationID)
    local iPracticalNumCivs = GameDefines.MAX_MAJOR_CIVS - 1
    for iSlot = 0, iPracticalNumCivs, 1 do
        local slotStatus = PreGame.GetSlotStatus(iSlot)
        if (slotStatus == SlotStatus["SS_TAKEN"] or slotStatus == SlotStatus["SS_COMPUTER"]) then
            if PreGame.GetCivilization(iSlot) == civilizationID then
                return true
            end
        end
    end
    return false
end


--Game_GetRound (from JFD)
function Game_GetRound(num, idp)
    local mult = 10^(idp or 0)
    return g_MathFloor(num * mult + 0.5) / mult
end
local g_GetRound = Game_GetRound
