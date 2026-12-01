-- Tech cost free cities (Advanced Options): each player's first N cities don't raise tech costs; every city beyond
-- them makes techs NumCitiesTechCostMod% (3%) more expensive. Read by the DLL in
-- CvGame::GetScienceCostFreeCitiesOption (CvTeamTechs::GetResearchCost).
-- GAMEOPTION_SCIENCE_COST_CITIES is an integer with no GameOptions row (that table's Default is a boolean), so until
-- it is set it reads nil here and 5 in the DLL. Not a prefix of another option's name (CvPreGame matches with strncmp).
-- Included by StagingRoom.lua after MPGameOptions, whose CanEditGameOptions, SendGameOptionChanged and
-- UpdateGameOptionsDisplay it uses.

local DEFAULT_SCIENCE_COST_CITIES = 5;

function GetScienceCostCitiesOption()
	local iCities = PreGame.GetGameOption("GAMEOPTION_SCIENCE_COST_CITIES");
	if(iCities == nil or iCities < 0) then
		iCities = DEFAULT_SCIENCE_COST_CITIES;
	end
	return iCities;
end

-- The host's empty box stays empty while they type; anyone else's box shows the current value.
function SkirmScienceCost_Refresh()
	local iCities = GetScienceCostCitiesOption();
	local text = Controls.ScienceCostCitiesEdit:GetText();
	if(tonumber(text) ~= iCities and not (text == "" and CanEditGameOptions())) then
		Controls.ScienceCostCitiesEdit:SetText( iCities );
	end
end

local BaseUpdateGameOptionsDisplay = UpdateGameOptionsDisplay;
function UpdateGameOptionsDisplay(...)
	BaseUpdateGameOptionsDisplay(...);
	SkirmScienceCost_Refresh();
end

-- An empty box changes nothing; 0 is allowed (every city raises tech costs).
function OnScienceCostCitiesEditBoxChange()
	if(not CanEditGameOptions()) then
		SkirmScienceCost_Refresh();
		return;
	end
	local iCities = tonumber( Controls.ScienceCostCitiesEdit:GetText() );
	if(iCities ~= nil and iCities >= 0 and iCities ~= PreGame.GetGameOption("GAMEOPTION_SCIENCE_COST_CITIES")) then
		PreGame.SetGameOption("GAMEOPTION_SCIENCE_COST_CITIES", iCities);
		SendGameOptionChanged();
	end
end
Controls.ScienceCostCitiesEdit:RegisterCallback( OnScienceCostCitiesEditBoxChange );
