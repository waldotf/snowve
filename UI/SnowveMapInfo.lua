-------------------------------------------------
-- Snowve map info
--
-- A small window with what the player knows about the map: strategic resources
-- and luxuries on their side (cached by UI/RevealOptions.lua, and only shown when
-- the host turned on the matching count option) and how many players follow each
-- ideology. Loaded from UI/InGame.lua, so it works with any UI; it is opened by
-- LuaEvents.SnowveMapInfoOpen (minimap panel button).
-------------------------------------------------

-- Each line is a { name, count } pair: the name sits on the left and the count is
-- right-aligned in its own column, so the numbers line up.

local function GetIdeologyLines()
	local ideologies = {}
	local byBranch = {}
	for branch in GameInfo.PolicyBranchTypes() do
		if branch.PurchaseByLevel == true or branch.PurchaseByLevel == 1 then
			-- POLICY_BRANCH_FREEDOM -> [ICON_IDEOLOGY_FREEDOM]
			local icon = "[ICON_IDEOLOGY_" .. string.gsub(branch.Type, "^POLICY_BRANCH_", "") .. "] "
			local entry = { name = icon .. Locale.ConvertTextKey(branch.Description), count = 0 }
			table.insert(ideologies, entry)
			byBranch[branch.ID] = entry
		end
	end

	local numNone = 0
	for playerID = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local player = Players[playerID]
		if player ~= nil and player:IsAlive() and not player:IsMinorCiv() then
			local entry = byBranch[player:GetLateGamePolicyTree()]
			if entry ~= nil then
				entry.count = entry.count + 1
			else
				numNone = numNone + 1
			end
		end
	end

	local lines = {}
	for _, entry in ipairs(ideologies) do
		table.insert(lines, { entry.name, tostring(entry.count) })
	end
	table.insert(lines, { "No ideology", tostring(numNone) })
	local bAnyAdopted = false
	for _, entry in ipairs(ideologies) do
		if entry.count > 0 then
			bAnyAdopted = true
		end
	end
	return lines, bAnyAdopted
end

local function GetResourceName(resourceID)
	local resource = GameInfo.Resources[resourceID]
	if resource == nil then
		return "?"
	end
	return resource.IconString .. " " .. Locale.ConvertTextKey(resource.Description)
end

local NOT_REVEALED = { { "Not revealed in this game.", "" } }

local function GetStrategicLines(counts)
	if not counts.bStratCount then
		return NOT_REVEALED
	end
	local lines = {}
	for _, strategic in ipairs(counts.strategics) do
		table.insert(lines, { GetResourceName(strategic.ID), tostring(strategic.count) })
	end
	return lines
end

local function GetLuxuryLines(counts)
	if not counts.bLuxuryCount then
		return NOT_REVEALED
	end
	local luxuries = {}
	for resourceID, count in pairs(counts.luxuries) do
		table.insert(luxuries, { name = GetResourceName(resourceID), count = count })
	end
	-- Most copies first, then by name
	table.sort(luxuries, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return Locale.Compare(a.name, b.name) == -1
	end)

	local lines = { { "Types", tostring(#luxuries) } }
	for _, lux in ipairs(luxuries) do
		table.insert(lines, { lux.name, "x" .. lux.count })
	end
	return lines
end

local function AddLine(name, count)
	local instance = {}
	ContextPtr:BuildInstanceForControl( "InfoLine", instance, Controls.InfoStack )
	instance.NameLabel:SetText( name )
	instance.CountLabel:SetText( count )
end

local function AddSection(title, lines, bFirst)
	if not bFirst then
		ContextPtr:BuildInstanceForControl( "SectionGap", {}, Controls.InfoStack )
	end
	AddLine( "[COLOR_POSITIVE_TEXT]" .. title .. "[ENDCOLOR]", "" )
	for _, line in ipairs(lines) do
		AddLine( "  " .. line[1], line[2] )
	end
end

local function Refresh()
	-- RevealOptions fills this in; Lua contexts share tables through LuaEvents.
	local counts = { bLuxuryCount = false, bStratCount = false, luxuries = {}, strategics = {} }
	LuaEvents.SnowveRevealCountsRequest(counts)

	Controls.InfoStack:DestroyAllChildren()
	-- Ideologies go first once any player has adopted one
	local ideologyLines, bAnyAdopted = GetIdeologyLines()
	if bAnyAdopted then
		AddSection("Players by ideology", ideologyLines, true)
	end
	AddSection("Strategic resources on your side", GetStrategicLines(counts), not bAnyAdopted)
	AddSection("Luxuries on your side", GetLuxuryLines(counts))
	if not bAnyAdopted then
		AddSection("Players by ideology", ideologyLines)
	end
	-- Room below the last line so it is not flush with the bottom of the scroll area
	ContextPtr:BuildInstanceForControl( "SectionGap", {}, Controls.InfoStack )

	Controls.InfoStack:CalculateSize()
	Controls.InfoStack:ReprocessAnchoring()
	Controls.ScrollPanel:CalculateInternalSize()
	Controls.ScrollPanel:SetScrollValue(0)
end

-------------------------------------------------
-- Popup
-------------------------------------------------
local function OnClose()
	UIManager:DequeuePopup( ContextPtr );
end
Controls.CloseButton:RegisterCallback( Mouse.eLClick, OnClose );

LuaEvents.SnowveMapInfoOpen.Add( function()
	UIManager:QueuePopup( ContextPtr, PopupPriority.OptionsMenu );
end );

ContextPtr:SetShowHideHandler( function( bIsHide, bIsInit )
	if not bIsHide and not bIsInit then
		Refresh();
	end
end );

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		OnClose();
	end
	-- Modal while open
	return true;
end );

ContextPtr:SetHide( true );
