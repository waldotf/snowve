-------------------------------------------------
-- Snowve map info
--
-- A small window with what the player knows about the map: strategic resources,
-- luxuries and pantheon tiles on their side (cached by UI/RevealOptions.lua, and only
-- shown when the host turned on the Reveal Sides option) and how many players
-- follow each ideology. Each section is a dropdown, closed at first: click its title to open it.
-- Loaded from UI/InGame.lua, so it works with any UI; it is opened by
-- LuaEvents.SnowveMapInfoOpen (minimap panel button).
-------------------------------------------------

local function isLuxury(resourceID)
	return ( GameInfo.Resources[resourceID] ~= nil and GameInfo.Resources[resourceID].ResourceUsage == 2 )
end

local pantheonRes = {}
-- Features a pantheon's improvement can go on without a resource (Improvement_ValidFeatures): Spirit Trees' Lumbermills
-- on every forest, not only Hardwood. Their tiles with no resource count too (UI/RevealOptions.lua's info.features).
local pantheonFeat = {}

for belief in GameInfo.Beliefs("Pantheon = 1") do
	local beliefFeatures = {}
	for row in GameInfo.Belief_ImprovementYieldChanges{ BeliefType = belief.Type } do
		for vf in GameInfo.Improvement_ValidFeatures{ ImprovementType = row.ImprovementType } do
			beliefFeatures[GameInfo.Features[vf.FeatureType].ID] = true
		end
	end
	if (next(beliefFeatures)) then
		pantheonFeat[belief.Type] = beliefFeatures
	end
end

for belief in GameInfo.Beliefs("Pantheon = 1") do
	local beliefResources = {}
	for row in GameInfo.Belief_ResourceYieldChanges{ BeliefType = belief.Type } do
		beliefResources[GameInfo.Resources[row.ResourceType].ID] = true
	end
	for row in GameInfo.Belief_ImprovementYieldChanges{ BeliefType = belief.Type } do
		for ir in GameInfo.Improvement_ResourceTypes{ ImprovementType = row.ImprovementType } do
			beliefResources[GameInfo.Resources[ir.ResourceType].ID] = true
		end
	end
	if (next(beliefResources)) then
		pantheonRes[belief.Type] = beliefResources
	end
end

local earthMother = pantheonRes["BELIEF_EARTH_MOTHER"]
if earthMother then
	local ironID = GameInfo.Resources["RESOURCE_IRON"].ID
	for resourceID in pairs(earthMother) do
		if not (isLuxury(resourceID) or resourceID == ironID) then
			earthMother[resourceID] = nil
		end
	end
end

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


local function GetTeamSize()
	return Teams[Players[0]:GetTeam()]:GetNumMembers()
end

local function GetLuxuryCountSummary(resources)

	local numSingles = 0
	local numDupes = 0
	local numTrips = 0
	local numQuads = 0
	for resourceID, count in pairs(resources) do
		if isLuxury(resourceID) then
			if count ~= 0 then 
				if count == 1 then
					numSingles = numSingles + 1
				elseif count == 2 then
					numDupes = numDupes + 1
				elseif count == 3 then 
					numTrips = numTrips + 1
				elseif count >= 4 then 
					numQuads = numQuads + 1
				end
			end
		end
	end

	return {
		teamSize = GetTeamSize(),
		numLuxes = numSingles + numDupes + numTrips + numQuads,
		numAtLeast2 = numDupes + numTrips + numQuads,
		numAtLeast3 = numTrips + numQuads,
		numAtLeast4 = numQuads,
	}
end


local function GetResourceName(resourceID)
	local resource = GameInfo.Resources[resourceID]
	if resource == nil then
		return "?"
	end
	return resource.IconString .. " " .. Locale.ConvertTextKey(resource.Description)
end

local NOT_REVEALED = { { "Not revealed in this game.", "" } }

local STRATEGICS = { "RESOURCE_IRON", "RESOURCE_HORSE" }

local function GetStrategicLines(counts)
	local lines = {}
	for _, strategic in ipairs(STRATEGICS) do
		local id = GameInfo.Resources[strategic].ID
		table.insert(lines, { GetResourceName(id), tostring(counts.resources[id] or 0 ) })
	end
	return lines
end

local function GetLuxuryLines(counts)
	local luxuries = {}
	for resourceID, count in pairs(counts.resources) do
		if isLuxury(resourceID) then
			table.insert(luxuries, { name = GetResourceName(resourceID), count = count })
		end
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

-- Copies of each luxury per side, as the Luxury Count notification gives them:
-- larger teams care about more copies.
local function GetLuxuryCountLines(counts)
	local summary = GetLuxuryCountSummary(counts.resources)
	local lines = { { "Uniques", tostring(summary.numLuxes) } }
	if summary.teamSize >= 2 then
		table.insert(lines, { "At least 2", tostring(summary.numAtLeast2) })
	end
	if summary.teamSize >= 3 then
		table.insert(lines, { "At least 3", tostring(summary.numAtLeast3) })
	end
	if summary.teamSize >= 4 then
		table.insert(lines, { "At least 4", tostring(summary.numAtLeast4) })
	end
	return lines
end


-- Every pantheon with yields on your side, alphabetically, each with the icon of its
-- most common resource
local function GetPantheonLines(counts)
	local entries = {}
	for belief in GameInfo.Beliefs("Pantheon = 1") do
		local resourceSet = pantheonRes[belief.Type] or {}
		local total = 0
		local topID, topCount = nil, 0
		for resourceID in pairs(resourceSet) do
			local count = counts.resources[resourceID] or 0
			total = total + count
			if count > topCount or (count == topCount and topID ~= nil and resourceID < topID) then
				topID, topCount = resourceID, count
			end
		end
		for featureID in pairs(pantheonFeat[belief.Type] or {}) do
			total = total + ((counts.features or {})[featureID] or 0)
		end
		if total > 0 then
			local name = Locale.ConvertTextKey(belief.ShortDescription)
			table.insert(entries, { name = name, total = total, topID = topID })
		end
	end
	table.sort(entries, function(a, b)
		return Locale.Compare(a.name, b.name) == -1
	end)

	local lines = {}
	for _, entry in ipairs(entries) do
		local icon = entry.topID ~= nil and (GameInfo.Resources[entry.topID].IconString .. " ") or ""
		table.insert(lines, { icon .. entry.name, tostring(entry.total) })
	end
	return lines
end

-- Expanded sections by title; every section starts collapsed. Kept while the game is
-- open, so a section stays expanded the next time the window is opened.
local expanded = {}

local function RecalculateSize()
	Controls.InfoStack:CalculateSize()
	Controls.InfoStack:ReprocessAnchoring()
	Controls.ScrollPanel:CalculateInternalSize()
end

local function AddSection(title, lines, bFirst)
	if not bFirst then
		ContextPtr:BuildInstanceForControl( "SectionGap", {}, Controls.InfoStack )
	end
	local header = {}
	ContextPtr:BuildInstanceForControl( "SectionHeader", header, Controls.InfoStack )
	local body = {}
	ContextPtr:BuildInstanceForControl( "SectionBody", body, Controls.InfoStack )
	for _, line in ipairs(lines) do
		local instance = {}
		ContextPtr:BuildInstanceForControl( "InfoLine", instance, body.Root )
		instance.NameLabel:SetText( "  " .. line[1] )
		instance.CountLabel:SetText( line[2] )
	end
	body.Root:CalculateSize()

	local function Update()
		local icon = expanded[title] and "[ICON_MINUS] " or "[ICON_PLUS] "
		header.TitleLabel:SetText( icon .. "[COLOR_POSITIVE_TEXT]" .. title .. "[ENDCOLOR]" )
		body.Root:SetHide( not expanded[title] )
	end
	Update()
	header.Root:RegisterCallback( Mouse.eLClick, function()
		expanded[title] = not expanded[title]
		Update()
		RecalculateSize()
	end )
end

local function Refresh()
	local counts = { resources = {} }
	LuaEvents.SnowveRevealCountsRequest(counts)

	Controls.InfoStack:DestroyAllChildren()
	-- Ideologies go first once any player has adopted one
	local ideologyLines, bAnyAdopted = GetIdeologyLines()
	local bCounted = (next(counts.resources) ~= nil)
	if bAnyAdopted then
		AddSection("Ideology Count", ideologyLines, true)
	end
	if bCounted then 
		AddSection("Luxury Count", GetLuxuryCountLines(counts), not bAnyAdopted)
		AddSection("Pantheon Count", GetPantheonLines(counts))
		AddSection("Strategics Count", GetStrategicLines(counts))
		AddSection("Total Luxuries", GetLuxuryLines(counts))
	else
		AddSection("Resource Counts", NOT_REVEALED, not bAnyAdopted)
	end
	if not bAnyAdopted then
		AddSection("Ideology Count", ideologyLines)
	end
	-- Room below the last line so it is not flush with the bottom of the scroll area
	ContextPtr:BuildInstanceForControl( "SectionGap", {}, Controls.InfoStack )

	RecalculateSize()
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