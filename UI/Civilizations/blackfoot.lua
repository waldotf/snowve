include("skirmutilities.lua")


function ReplaceImprovementWithForest(playerID, plotX, plotY, improvementType)
    local plot = Map.GetPlot(plotX, plotY)
    if plot:GetImprovementType() == GameInfoTypes.IMPROVEMENT_FOREST then
        plot:SetImprovementType(-1)
        plot:SetFeatureType(GameInfoTypes.FEATURE_FOREST)
    end
end



function BlackfootOnSpread(playerID, religionID, plotX, plotY)
    local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SAS_BLACKFOOT"]) then 
        local city = Map.GetPlot(plotX, plotY):GetPlotCity()
		 if city:GetNumRealBuilding(GameInfoTypes["BUILDING_DUMMY_DEATH"]) == 0 then
            city:SetNumRealBuilding(GameInfoTypes["BUILDING_DUMMY_DEATH"], 1)
        end
	end
end

function BlackfootUA(playerID)
    local player = Players[playerID]
    if (player:IsAlive() and player:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SAS_BLACKFOOT"]) then 
        for city in player:Cities() do
            local religion = city:GetReligiousMajority()
            if religion > 0 then  
                city:SetNumRealBuilding(GameInfoTypes["BUILDING_DUMMY_GOLD"], 1)
                city:SetNumRealBuilding(GameInfoTypes["BUILDING_DUMMY_CULTURE"], 1)
            end
        end
    end
end


if JFD_IsCivilisationActive(GameInfoTypes["CIVILIZATION_SAS_BLACKFOOT"]) then
    GameEvents.BuildFinished.Add(ReplaceImprovementWithForest)
	GameEvents.PlayerDoTurn.Add(BlackfootUA)
	GameEvents.CityConvertsReligion.Add(BlackfootOnSpread)
end