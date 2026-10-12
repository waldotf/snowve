-------------------------------------------------
-- Snowve map info
--
-- A small window with what the player knows about the map: strategic resources
-- and luxuries on their side (cached by UI/RevealOptions.lua, and only shown when
-- the host turned on the matching count option) and how many players follow each
-- ideology. Loaded from UI/InGame.lua, so it works with any UI; it is opened by
-- LuaEvents.SnowveMapInfoOpen (minimap panel button).
-------------------------------------------------

local function GetIdeologyLines()
	local ideologies = {}
	local byBranch = {}
	for branch in GameInfo.PolicyBranchTypes() do
		if branch.PurchaseByLevel == true or branch.PurchaseByLevel == 1 then
			local entry = { name = Locale.ConvertTextKey(branch.Description), count = 0 }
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
		table.insert(lines, string.format("%s: %d", entry.name, entry.count))
	end
	table.insert(lines, string.format("No ideology: %d", numNone))
	return lines
end

local function GetResourceName(resourceID)
	local resource = GameInfo.Resources[resourceID]
	if resource == nil then
		return "?"
	end
	return resource.IconString .. " " .. Locale.ConvertTextKey(resource.Description)
end

local function GetStrategicLines(counts)
	if not counts.bStratCount then
		return { "Not revealed in this game." }
	end
	local lines = {}
	for _, strategic in ipairs(counts.strategics) do
		table.insert(lines, string.format("%s: %d", GetResourceName(strategic.ID), strategic.count))
	end
	return lines
end

local function GetLuxuryLines(counts)
	if not counts.bLuxuryCount then
		return { "Not revealed in this game." }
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

	local lines = { string.format("%d types", #luxuries) }
	for _, lux in ipairs(luxuries) do
		table.insert(lines, string.format("%s x%d", lux.name, lux.count))
	end
	return lines
end

local function AddSection(text, title, lines)
	if text ~= "" then
		text = text .. "[NEWLINE][NEWLINE]"
	end
	text = text .. "[COLOR_POSITIVE_TEXT]" .. title .. "[ENDCOLOR]"
	for _, line in ipairs(lines) do
		text = text .. "[NEWLINE]  " .. line
	end
	return text
end

local function Refresh()
	-- RevealOptions fills this in; Lua contexts share tables through LuaEvents.
	local counts = { bLuxuryCount = false, bStratCount = false, luxuries = {}, strategics = {} }
	LuaEvents.SnowveRevealCountsRequest(counts)

	local text = ""
	text = AddSection(text, "Strategic resources on your side", GetStrategicLines(counts))
	text = AddSection(text, "Luxuries on your side", GetLuxuryLines(counts))
	text = AddSection(text, "Players by ideology", GetIdeologyLines())
	Controls.InfoLabel:SetText(text)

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
