-------------------------------------------------
-- Snowve: what a Las Vegas player rolled at game start (Traits.RandomUA: a UA and two of a UU, UB and UI), as text.
-- Included by UI/GameMenu.lua (the civ icon's tooltip) and UI/SnowveVegasRoll.lua (the turn 0 popup), so both
-- list the same things.
-------------------------------------------------

-- One string per rolled item: the UA (its name, a line break, its description), then the unique unit, building and
-- improvements. Empty when the player rolled nothing (not Las Vegas) or the DLL is older than Las Vegas.
function SnowveGetVegasRolledLines( pPlayer )
	local lines = {};
	if pPlayer == nil or pPlayer.GetRandomGrantedTrait == nil then
		return lines;
	end

	local rolledTrait = GameInfo.Traits[ pPlayer:GetRandomGrantedTrait() ];
	local rolledUnit = GameInfo.Units[ pPlayer:GetRandomGrantedUUType() ];
	local rolledBuilding = GameInfo.Buildings[ pPlayer:GetRandomGrantedUBType() ];
	local rolledImprovementCiv = pPlayer.GetRandomGrantedUICivilization and GameInfo.Civilizations[ pPlayer:GetRandomGrantedUICivilization() ];
	local rolledImprovements = {};
	if rolledImprovementCiv then
		for row in GameInfo.Improvements{ CivilizationType = rolledImprovementCiv.Type } do
			if row.SpecificCivRequired and not row.ExcludeFromRandomUA then
				table.insert( rolledImprovements, Locale.ConvertTextKey( row.Description ) );
			end
		end
	end

	if rolledTrait then
		table.insert( lines, Locale.ConvertTextKey( rolledTrait.ShortDescription ) .. "[NEWLINE]" .. Locale.ConvertTextKey( rolledTrait.Description ) );
	end
	if rolledUnit then
		local unitClass = GameInfo.UnitClasses[ rolledUnit.Class ];
		local defaultUnit = unitClass and GameInfo.Units[ unitClass.DefaultUnit ];
		table.insert( lines, Locale.ConvertTextKey( "TXT_KEY_VEGAS_ROLLED_UNIT", rolledUnit.Description, defaultUnit and defaultUnit.Description or rolledUnit.Description ) );
	end
	if rolledBuilding then
		local buildingClass = GameInfo.BuildingClasses[ rolledBuilding.BuildingClass ];
		local defaultBuilding = buildingClass and GameInfo.Buildings[ buildingClass.DefaultBuilding ];
		table.insert( lines, Locale.ConvertTextKey( "TXT_KEY_VEGAS_ROLLED_BUILDING", rolledBuilding.Description, defaultBuilding and defaultBuilding.Description or rolledBuilding.Description ) );
	end
	if #rolledImprovements > 0 then
		table.insert( lines, Locale.ConvertTextKey( "TXT_KEY_VEGAS_ROLLED_IMPROVEMENT", table.concat( rolledImprovements, ", " ) ) );
	end
	return lines;
end
