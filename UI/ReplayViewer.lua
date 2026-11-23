include("InstanceManager");
include("IconSupport");
include("GameCalendarUtilities.lua");
include("SupportFunctions");

-------------------------------------------------------------------
-- Color Utilities
-------------------------------------------------------------------
local function ColorIsWhite(color)
	return color.Red == 1 and color.Blue == 1 and color.Green == 1;
end

local function ColorIsBlack(color)
	return color.Red == 0 and color.Blue == 0 and color.Green == 0;
end

local function GetBrightness(c)
	local r = c.Red;
	if(r <= 0.03928) then
		r = r / 12.92;
	else
		r = ((r + 0.055) / 1.055)^2.4;
	end
	
	r = r * 0.2126;
	
	local g = c.Green
	if(g <= 0.03928) then
		g = g / 12.92;
	else
		g = ((g + 0.055) / 1.055)^2.4;
	end
	
	g = g * 0.7152;
	
	local b = c.Blue;
	if(b <= 0.03928) then
		b = b / 12.92;
	else
		b = ((b + 0.055) / 1.055)^2.4;
	end
	
	b = b * 0.0722;
	
	return r + g + b;

end

local function HSLFromColor(r,g,b)
		
	local h,s,l;
	
	local minV = math.min(r,g,b);
	local maxV = math.max(r,g,b);

	l = (maxV + minV) / 2;

	if(minV == maxV) then
		h = 0;
		s = 0;
	else
		if(l < 0.5) then
			s = (maxV - minV) / (maxV + minV);
		else
			s = (maxV - minV) / (2 - maxV - minV); 
		end
		
		if(r == maxV) then
			h = (g - b)/(maxV - minV);
		elseif(g == maxV) then
			h = 2 + (b - r)/(maxV - minV);
		elseif(b == maxV) then
			h = 4 + (r - g)/(maxV - minV);
		end
	end
	
	return h,s,l;
end

local function ColorFromHSL(hue, sat, lum)
	local function Clamp(value, minValue, maxValue)
		if (value < minValue) then return minValue;
		elseif(value > maxValue) then return maxValue;
		else return value;
		end
	end

	hue = Clamp(hue, 0, 1.0);
	sat = Clamp(sat, 0, 1.0);
	lum = Clamp(lum, 0, 1.0);

    local r = 0;
    local g = 0
    local b = 0;
  
  
    if (lum == 0) then
        r = 0;
        g = 0;
        b = 0;
        
    elseif (sat == 0) then
        r = lum;
        g = lum;
        b = lum;
        
	else
        local temp1;
        if(lum < 0.5) then 
			temp1 = lum * (1 + sat) 
		else 
			temp1 = lum + sat - lum * sat; 
		end
        
        local temp2 = 2.0 * lum - temp1;

        local t3 = { hue + 1 / 3, hue, hue - 1 / 3 };
        local clr = {0, 0, 0};
        for i, t in ipairs(t3) do
        
            if (t < 0) then
                t = t + 1;
            end
            
            if (t > 1) then
                t = t - 1;
            end

            if (6 * t < 1) then
                clr[i] = temp2 + (temp1 - temp2) * t * 6;
            elseif (2 * t < 1) then
                clr[i] = temp1;
            elseif (3 * t < 2) then
                clr[i] = (temp2 + (temp1 - temp2) * ((2 / 3) - t) * 6);
            else
                clr[i] = temp2;
            end
        end
        
        r = clr[1];
        g = clr[2];
        b = clr[3];
    end
    
    return {Red = r, Green = g, Blue = b, Alpha = 1};
end

---------------------------------------------------------------
-- Globals
----------------------------------------------------------------
g_bIsEndGame = (ContextPtr:GetID() == "EndGameReplay"); 
-- Snowve: the Team Graphs tab of Victory Progress (UI/VictoryProgress.xml). Like the end game, built from the
-- current game when shown, but only the graphs, and only the active player's team (everyone for an observer):
-- no messages, no map, nothing from other teams.
g_bIsTeamGraphs = (ContextPtr:GetID() == "TeamGraphs");
-- MainPanel's offset from the screen center there: its top 4px under the Victory Progress tabs (frame top at
-- 20 - 690/2 = -325, tab bar bottom at -325 + 76 = -249, MainPanel 440 high). Goes with FRAME_HEIGHT_GRAPHS in
-- UI/VictoryProgress.lua, which brings the frame's bottom up to the graphs.
local TEAM_GRAPHS_OFFSET_Y = -25;

g_GraphVerticalMarkers = {
	Controls.VerticalLabel1,
	Controls.VerticalLabel2,
	Controls.VerticalLabel3,
	Controls.VerticalLabel4,
	Controls.VerticalLabel5
};

g_GraphHorizontalMarkers = {
	Controls.HorizontalLabel1,
	Controls.HorizontalLabel2,
	Controls.HorizontalLabel3,
	Controls.HorizontalLabel4,
	Controls.HorizontalLabel5
};

g_ReplayMessageInstanceManager = InstanceManager:new("ReplayMessageInstance", "Base", Controls.ReplayMessageStack);
g_GraphLegendInstanceManager = InstanceManager:new("GraphLegendInstance", "GraphLegend", Controls.GraphLegendStack);
g_GraphHoverInstanceManager = InstanceManager:new("GraphHoverEntryInstance", "GraphHoverEntry", Controls.GraphHoverStack);
g_LineSegmentInstanceManager = InstanceManager:new("GraphLineInstance","LineSegment", Controls.GraphCanvas);

g_ReplayInfo = {};

-- Team graphs draw each team's line on one of its members. When set, this maps those members' playerInfo
-- indices to the team's name, and the legend and hover box leave out the other members (nil: one line per player).
g_GraphLineLabels = nil;

Panels = {
	{
		Title = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_MESSAGES_TITLE"),
		Tooltip = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_MESSAGES_TT"),
		Panel = Controls.MessagesPanel,
		Refresh = function(panel)
		
			-- First, determine the best player colors to use.
			-- Certain players use dark player colors and as such we can't use that as the text color on 
			-- a black background :(				
			local function MakeColorVector(c) 
				return {
					x = c.Red,
					y = c.Green,
					z = c.Blue,
					w = 1.0
				};
			end
			
			local defaultColor = {
				Red = 1.0,
				Green = 1.0,
				Blue = 200/255,
			};
			
			local defaultColorVector = MakeColorVector(defaultColor);
					
			local function DetermineBestMessageColor(primaryColor, secondaryColor)
						
				local usedColor = secondaryColor;
				if(ColorIsWhite(usedColor) or ColorIsBlack(usedColor)) then
					usedColor = primaryColor;
				end
				
				local h,s,l = HSLFromColor(usedColor.Red, usedColor.Green, usedColor.Blue);
				
				print(l);
				if(l < 0.4) then
					--usedColor = ColorFromHSL(h, s, 0.5);
					--print("CONVERT");
					--print(usedColor.Red);
					--print(usedColor.Blue);
					--print(usedColor.Green);
				end
				
				
				return usedColor;
			end		
					
			local playerColorVectors = {};
			for i, player in ipairs(g_ReplayInfo.PlayerInfo) do
				local playerColor = GameInfo.PlayerColors[player.PlayerColor];
				if(playerColor ~= nil) then
					
					local primaryColor = GameInfo.Colors[playerColor.PrimaryColor];
					local secondaryColor = GameInfo.Colors[playerColor.SecondaryColor];
				
					local color = DetermineBestMessageColor(primaryColor, secondaryColor);
					playerColorVectors[i] = MakeColorVector(color);
					
				end	
			end		

			g_ReplayMessageInstanceManager:ResetInstances();
			for i,message in ipairs(g_ReplayInfo.Messages) do
				if(message.Text ~= nil and #message.Text > 0) then
					local messageInstance = g_ReplayMessageInstanceManager:GetInstance();
				
					messageInstance.MessageText2:SetHide(true);
				
					local text = tostring(message.Turn) .. " - " .. message.Text;
										
					if(message.Player > -1) then					
						local playerInfo = g_ReplayInfo.PlayerInfo[message.Player];
						if(playerInfo ~= nil) then
							local colorVector = playerColorVectors[message.Player];							
							
								local h,s,l = HSLFromColor(colorVector.x, colorVector.y, colorVector.z);
				
							--	print(l);
								if(l < 0.4) then
									--usedColor = ColorFromHSL(h, s, 0.5);
									--print("CONVERT");
									--print(usedColor.Red);
									--print(usedColor.Blue);
									--print(usedColor.Green);
									messageInstance.MessageText2:SetHide(false);
								end
											
							
							messageInstance.MessageText:SetColor(colorVector, 0);						
						else
							messageInstance.MessageText:SetColor(defaultColorVector, 0);
						
						end
					end
					
					messageInstance.MessageText:SetText(text);
					messageInstance.MessageText2:SetText(text);
					
					local baseWidth, baseHeight = messageInstance.Base:GetSizeVal();
					local msgWidth, msgHeight = messageInstance.MessageText:GetSizeVal();
					
					messageInstance.LineLeft:SetHide(false);
					messageInstance.LineRight:SetHide(false);
			
					
					local newHeight = msgHeight + 10;	
					messageInstance.Base:SetSizeVal(baseWidth, newHeight);
				end				
			end
			
			-- Add empty text to padd the bottom.
			local bottomPadding = g_ReplayMessageInstanceManager:GetInstance();
			bottomPadding.MessageText:SetText(" ");
			
			bottomPadding.LineLeft:SetHide(true);
			bottomPadding.LineRight:SetHide(true);
			
			Controls.ReplayMessageStack:CalculateSize();
			Controls.ReplayMessageStack:ReprocessAnchoring();
			Controls.ReplayMessageScrollPanel:CalculateInternalSize();
		end
	},
	
	{
		Title = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_GRAPHS_TITLE"),
		Tooltip = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_GRAPHS_TT"),
		Panel = Controls.GraphsPanel,
		CurrentGraphDataSetIndex = nil,		
		SegmentsByPlayer = {},
		GraphLegendsByPlayer = {},
		PlayerGraphColors = {},
		XRangeBoundsMin = nil,
		XRangeBoundsMax = nil,
		XRangeMinTurn = nil,
		XRangeMaxTurn = nil,
		SuppressRangeSliderCallbacks = false,

		UpdateRangeControls = function(panel)
			local minBound = panel.XRangeBoundsMin;
			local maxBound = panel.XRangeBoundsMax;
			local minTurn = panel.XRangeMinTurn;
			local maxTurn = panel.XRangeMaxTurn;

			if(minBound == nil or maxBound == nil or minTurn == nil or maxTurn == nil) then
				return;
			end

			Controls.GraphStartTurnLabel:SetText("Start: " .. Locale.ConvertTextKey("TXT_KEY_TP_TURN_COUNTER", minTurn));
			Controls.GraphEndTurnLabel:SetText("End: " .. Locale.ConvertTextKey("TXT_KEY_TP_TURN_COUNTER", maxTurn));

			local turnRange = maxBound - minBound;
			panel.SuppressRangeSliderCallbacks = true;
			if(turnRange > 0) then
				Controls.GraphStartTurnSlider:SetValue((minTurn - minBound) / turnRange);
				Controls.GraphEndTurnSlider:SetValue((maxTurn - minBound) / turnRange);
			else
				Controls.GraphStartTurnSlider:SetValue(0);
				Controls.GraphEndTurnSlider:SetValue(1);
			end
			panel.SuppressRangeSliderCallbacks = false;
		end,
		
		
		-- This method will pad the horizontal values if they are too small so that they show up correctly
		PadHorizontalValues = function(minTurn, maxTurn)
			local range = maxTurn - minTurn;
			local numHorizontalMarkers = #g_GraphHorizontalMarkers - 1;
			if(range < numHorizontalMarkers) then
				return (minTurn - (numHorizontalMarkers - range)), maxTurn;
			else
				return minTurn, maxTurn;
			end
		end,
		
		CreateUpdateHandler = function(panel)

			--Calculate the graph's bounding rect in absolute coords (kinda a hack since this sasumes the con)
			local screenX, screenY = UIManager:GetScreenSizeVal();
			
			local xAbsoluteOffset = (screenX * 0.5) - (Controls.MainPanel:GetSizeX() * 0.5) + Controls.MainPanel:GetOffsetX();
			xAbsoluteOffset = xAbsoluteOffset + Controls.GraphsPanel:GetOffsetX() + Controls.GraphDisplay:GetOffsetX();
			
			local yAbsoluteOffset = (screenY * 0.5) - (Controls.MainPanel:GetSizeY() * 0.5) + Controls.MainPanel:GetOffsetY();
			yAbsoluteOffset = yAbsoluteOffset + Controls.GraphsPanel:GetOffsetY() + Controls.GraphDisplay:GetOffsetY();

			local graphsPanel = Controls.GraphsPanel;

			local graphDisplayWidth = Controls.GraphDisplay:GetSizeX();
			local graphDisplayHeight = Controls.GraphDisplay:GetSizeY();
			
			local horizontalMouseGuideEnd = graphDisplayWidth + 8;
			local verticalMouseGuideEnd = graphDisplayHeight + 8;
			
			local horizontalMouseCrosshair = Controls.HorizontalMouseCrosshair;
			local verticalMouseCrosshair = Controls.VerticalMouseCrosshair;
			
			local verticalMouseGuide = Controls.VerticalMouseGuide;
			local horizontalMouseGuide = Controls.HorizontalMouseGuide;
			local graphHoverPopup = Controls.GraphHoverPopup;
			local graphHoverTurnLabel = Controls.GraphHoverTurnLabel;
			local graphHoverStack = Controls.GraphHoverStack;
			
			local uiManager = UIManager;
			
			-- Shows each visible civ's recorded value for the turn under the cursor
			local function UpdateHoverPopup(xRelative, yRelative)
				local graphMinTurn = panel.XRangeMinTurn;
				local graphMaxTurn = panel.XRangeMaxTurn;
				local scoreType = panel.CurrentGraphDataSetIndex;
				
				if(graphMinTurn == nil or graphMaxTurn == nil or scoreType == nil) then
					graphHoverPopup:SetHide(true);
					return;
				end
				
				local turn = graphMinTurn;
				local turnRange = graphMaxTurn - graphMinTurn;
				if(turnRange > 0) then
					turn = graphMinTurn + (xRelative / graphDisplayWidth) * turnRange;
				end
				turn = math.floor(turn + 0.5);
				
				graphHoverTurnLabel:SetText(Locale.ConvertTextKey("TXT_KEY_TP_TURN_COUNTER", turn));
				
				g_GraphHoverInstanceManager:ResetInstances();
				for i, playerInfo in ipairs(g_ReplayInfo.PlayerInfo) do
					local civ = GameInfo.Civilizations[playerInfo.Civilization];
					if(civ ~= nil and civ.Type ~= "CIVILIZATION_MINOR") then
						local graphLegend = panel.GraphLegendsByPlayer[i];
						local lineLabel = g_GraphLineLabels and g_GraphLineLabels[i];
						if((g_GraphLineLabels == nil or lineLabel ~= nil) and (graphLegend == nil or graphLegend.ShowHide:IsChecked())) then
							local hoverEntry = g_GraphHoverInstanceManager:GetInstance();
							IconHookup(civ.PortraitIndex, 32, civ.IconAtlas, hoverEntry.HoverIcon);
							
							local civName;
							if(lineLabel ~= nil) then
								civName = lineLabel;
							elseif(playerInfo.CivShortDescription ~= nil) then
								civName = Locale.Lookup(playerInfo.CivShortDescription);
							else
								civName = Locale.Lookup(civ.ShortDescription);
							end
							
							local turnScores = playerInfo.Scores[turn];
							local value = turnScores and turnScores[scoreType];
							if(value ~= nil) then
								if(g_GraphFixedTop ~= nil) then
									hoverEntry.HoverText:SetText(civName .. ": " .. string.format("%.3f", value));
								elseif(g_GraphFractional) then
									hoverEntry.HoverText:SetText(civName .. ": " .. string.format("%.2f", value));
								else
									hoverEntry.HoverText:SetText(civName .. ": " .. Locale.ToNumber(value, "#,###,###,###"));
								end
							else
								hoverEntry.HoverText:SetText(civName .. ": -");
							end
						end
					end
				end
				
				graphHoverStack:CalculateSize();
				graphHoverStack:ReprocessAnchoring();
				
				local _, stackHeight = graphHoverStack:GetSizeVal();
				local popupWidth = 240;
				local popupHeight = stackHeight + 36;
				graphHoverPopup:SetSizeVal(popupWidth, popupHeight);
				
				local popupX = xRelative + 12;
				local popupY = yRelative - 10;
				
				if(popupX + popupWidth > graphDisplayWidth) then
					popupX = xRelative - popupWidth - 12;
				end
				
				if(popupY + popupHeight > graphDisplayHeight) then
					popupY = graphDisplayHeight - popupHeight;
				end
				
				if(popupY < 0) then
					popupY = 0;
				end
				
				graphHoverPopup:SetOffsetVal(popupX, popupY);
				graphHoverPopup:SetHide(false);
			end
			
			local GetMousePos = function()
				return uiManager:GetMousePos();
			end
			
			local DrawCursor = function(x, y) 
				horizontalMouseCrosshair:SetStartVal(0, y); 
				horizontalMouseCrosshair:SetEndVal(graphDisplayWidth, y);
		 
				verticalMouseCrosshair:SetStartVal(x, 0);
				verticalMouseCrosshair:SetEndVal(x, graphDisplayHeight);
			
				horizontalMouseGuide:SetStartVal(graphDisplayWidth, y); 
				horizontalMouseGuide:SetEndVal(horizontalMouseGuideEnd, y);
		 
				verticalMouseGuide:SetStartVal(x, graphDisplayHeight);
				verticalMouseGuide:SetEndVal(x, verticalMouseGuideEnd);
			end	
			
			local ToggleHideLines = function(bHide)
				horizontalMouseCrosshair:SetHide(bHide);
				verticalMouseCrosshair:SetHide(bHide);
				
				horizontalMouseGuide:SetHide(bHide);
				verticalMouseGuide:SetHide(bHide);
			end
			
			return function()
				if(not graphsPanel:IsHidden()) then
					local x,y = GetMousePos();
					
					local xRelative = x - xAbsoluteOffset;
					local yRelative = y - yAbsoluteOffset;
					
					if(xRelative > 0 and xRelative < graphDisplayWidth and
					   yRelative > 0 and yRelative < graphDisplayHeight) then
						DrawCursor(xRelative, yRelative);
						UpdateHoverPopup(xRelative, yRelative);
						ToggleHideLines(false);
					else
						ToggleHideLines(true);
						graphHoverPopup:SetHide(true);
					end
				else
					ToggleHideLines(true);
					graphHoverPopup:SetHide(true);
				end
			end
		end,
		
		DrawGraph = function(panel)
				
			local graphWidth, graphHeight = Controls.GraphCanvas:GetSizeVal();
			local initialTurn = g_ReplayInfo.InitialTurn;
			local finalTurn = g_ReplayInfo.FinalTurn;
			
			local playerInfos = g_ReplayInfo.PlayerInfo;
			local indexName = panel.CurrentGraphDataSetIndex;
			
			g_LineSegmentInstanceManager:ResetInstances();
			panel.SegmentsByPlayer = {};
		
			local function RefreshVerticalScales(minValue, maxValue)
				
				local numVerticalMarkers = #g_GraphVerticalMarkers;
				
				local increments = (maxValue - minValue) / (numVerticalMarkers - 1);
							
				for i,v in ipairs(g_GraphVerticalMarkers) do
					if(g_GraphFractional) then
						v:SetText(string.format("%.2f", minValue + (i - 1) * increments));
					elseif(i == 1) then
						v:SetText(minValue);
					elseif(i == numVerticalMarkers) then
						v:SetText(maxValue);
					else
						local scoreIncrement = math.floor((i - 1) * increments) + minValue;
						v:SetText(scoreIncrement);
					end
				end	
			end

			local function RefreshHorizontalScales(minTurn, maxTurn)
				
				local turnIncrements = (maxTurn - minTurn) / (#g_GraphHorizontalMarkers - 1);
								
				for i,v in ipairs(g_GraphHorizontalMarkers) do
					if(i == #g_GraphHorizontalMarkers) then
						--v:SetText(GetShortDateString(finalTurn, calendarType, gameSpeedType, startYear));
						v:SetText(Locale.ConvertTextKey("TXT_KEY_TP_TURN_COUNTER", maxTurn));
					else
						local turnIncrement = math.floor((i - 1) * turnIncrements) + minTurn;
						if(turnIncrement < initialTurn) then
							v:SetText("");	
						else
							--v:SetText(GetShortDateString(turnIncrement, calendarType, gameSpeedType, startYear));
							v:SetText(Locale.ConvertTextKey("TXT_KEY_TP_TURN_COUNTER", turnIncrement));
						end
					end
				end
			end
						
			local numSegments = 100;
			local numVerts = numSegments + 1;
			
			function DrawGraph(playerInfo, color, scoreType, graphWidth, minX, maxX, yScale, yOffset)
				if(color == nil) then
					return
				end
								
				
				local lineSegments = {};
				
				function CreateLineSegment(startX, startY)
					local lineSegment = g_LineSegmentInstanceManager:GetInstance();
					table.insert(lineSegments, lineSegment);
					
					lineSegment.LineSegment:SetStartVal(startX, startY);
					lineSegment.LineSegment:SetColorVal(color.Red, color.Green, color.Blue, color.Alpha);
					lineSegment.LineSegment:SetHide(false);	
					
					return lineSegment;
				end
				
				-- First, gather only the data we require and adjust the turn.
				local turnData = {};
				for i, v in pairs(playerInfo.Scores) do
					local value = v[scoreType];
					if(value ~= nil and i <= maxX and i >= minX) then
						turnData[i - minX] = value;			
					end
				end
								
				-- Second, reduce set down to fixed increments by lerping
				function lerp(y1,y2,x)
					return y1 + (y2-y1)*x;
				end
				
					
				local incrementData = {}
				incrementData[0] = turnData[0];
				
				for i = 1, numVerts, 1 do
					local increment = (i - 1)/(numVerts - 1);
					
					local turn = (increment * (maxX - minX));
					local beforeTurn = math.floor(turn);
					local afterTurn = math.floor(turn);
					
					local beforeValue = turnData[beforeTurn];
					local afterValue = turnData[afterTurn];
					
					if(beforeValue ~= nil and afterValue ~= nil) then
						incrementData[i] = lerp(beforeValue, afterValue, turn - beforeTurn);
					end	
				end
				
				-- Third, draw line segments!				
				for i = 1, numSegments, 1 do
					local y1 = incrementData[i];
					local y2 = incrementData[i+1];
					
					if(y1 ~= nil and y2 ~= nil) then
					
						local startX = math.floor(((i - 1)/(numVerts-1)) * graphWidth);
						local startY = math.floor((y1 - yOffset) * yScale)
					
						startY = graphHeight - startY;
					
						local lineSegment = CreateLineSegment(startX, startY);
						
						local endX = math.floor((i/(numVerts-1)) * graphWidth);
						local endY = math.floor((y2 - yOffset) * yScale);		
					
						-- inverse Y
						endY = graphHeight - endY;
					
						lineSegment.LineSegment:SetEndVal(endX, endY);
					end
				end
								
				return lineSegments;
			end	
			
			-- Determine the maximum score for all players
			local maxScore = 0;
			local minScore = nil;
			for i,v in ipairs(playerInfos) do
				for turn, score in pairs(v.Scores) do
					local s = score[indexName];
					if(s) then
						if(s > maxScore) then
							maxScore = s;
						end
					
						if(minScore == nil or s < minScore) then
							minScore = s;
						end
					end
				end
			end

			local minTurn = finalTurn
			local maxTurn = initialTurn
			for i,v in ipairs(playerInfos) do
				for turn, score in pairs(v.Scores) do
					local s = score[indexName];
					if(s) then
						if(s ~= 0) then
							if turn < minTurn then
								minTurn = turn;
							end
							if turn > maxTurn then
								maxTurn = turn;
							end
						end
					end
				end
			end

			if minTurn > maxTurn then
				minTurn = initialTurn;
				maxTurn = finalTurn;
				print("min and max turn set to default values")
			end

			minTurn = 0;

			panel.XRangeBoundsMin = minTurn;
			panel.XRangeBoundsMax = maxTurn;

			if(panel.XRangeMinTurn == nil or panel.XRangeMaxTurn == nil) then
				panel.XRangeMinTurn = minTurn;
				panel.XRangeMaxTurn = maxTurn;
			end

			if(panel.XRangeMinTurn < minTurn) then
				panel.XRangeMinTurn = minTurn;
			end

			if(panel.XRangeMaxTurn > maxTurn) then
				panel.XRangeMaxTurn = maxTurn;
			end

			if(panel.XRangeMinTurn > panel.XRangeMaxTurn) then
				panel.XRangeMinTurn = minTurn;
				panel.XRangeMaxTurn = maxTurn;
			end

			if(panel.XRangeMaxTurn == panel.XRangeMinTurn and maxTurn > minTurn) then
				panel.XRangeMaxTurn = panel.XRangeMinTurn + 1;
			end

			local graphMinTurn = panel.XRangeMinTurn;
			local graphMaxTurn = panel.XRangeMaxTurn;

			RefreshHorizontalScales(graphMinTurn, graphMaxTurn)
			panel:UpdateRangeControls();

			-- Recalculate min/max score for only the visible turn range
			if(graphMinTurn ~= minTurn or graphMaxTurn ~= maxTurn) then
				local rangeMaxScore = 0;
				local rangeMinScore = nil;
				for i,v in ipairs(playerInfos) do
					for turn, score in pairs(v.Scores) do
						if(turn >= graphMinTurn and turn <= graphMaxTurn) then
							local s = score[indexName];
							if(s) then
								if(s > rangeMaxScore) then
									rangeMaxScore = s;
								end
								if(rangeMinScore == nil or s < rangeMinScore) then
									rangeMinScore = s;
								end
							end
						end
					end
				end
				if(rangeMinScore ~= nil) then
					minScore = rangeMinScore;
					maxScore = rangeMaxScore;
				end
			end

			if(minScore ~= nil) then	-- this usually means that there were no values for that dataset.
				
				Controls.NoGraphData:SetHide(true);
				
				if(g_GraphFixedTop ~= nil) then
					-- Fractional graph (religion comparison): fixed top, bottom rounded down to a tenth
					-- (angles: axis from 0, top raised past pi/2 only if a negative component pushes an angle above it)
					maxScore = math.max(g_GraphFixedTop, maxScore);
					if(g_GraphFixedBottom ~= nil) then
						minScore = g_GraphFixedBottom;
					else
						minScore = math.min(math.floor(minScore * 10) / 10, maxScore - 0.1);
					end
				elseif(g_GraphFractional) then
					-- Fractional graph (religion yields in hundredths): 5% buffer above the peak, no integer rounding
					maxScore = maxScore + (maxScore - minScore) * 0.05;
					if(maxScore <= minScore) then
						maxScore = minScore + 1;
					end
				else
				-- Add 5% buffer above the peak and below the minimum
				local buffer = (maxScore - minScore) * 0.05;
				maxScore = math.ceil(maxScore + buffer);
				-- minScore = math.floor(minScore - buffer);
				
				--We want a value that is nicely divisible by the number of vertical markers
				local numSegments = #g_GraphVerticalMarkers - 1;
				local range = maxScore - minScore;
				local newRange = range + numSegments - range % numSegments;		
								
				maxScore = newRange + minScore;
				end
				
				local YScale = graphHeight / (maxScore - minScore);
				
				RefreshVerticalScales(minScore, maxScore);
				
				for i,v in ipairs(playerInfos) do
					local graphLegend = panel.GraphLegendsByPlayer[i];
					local isHidden = false;
					if graphLegend then
						isHidden = not graphLegend.ShowHide:IsChecked();
					end

					panel.SegmentsByPlayer[i] = DrawGraph(v, panel.PlayerGraphColors[i], indexName, graphWidth, graphMinTurn, graphMaxTurn, YScale, minScore); 
					if(isHidden == true) then
						for _, instance in ipairs(panel.SegmentsByPlayer[i]) do
							instance.LineSegment:SetHide(true);                    
						end
					end
				end
				
				
			else
				for i,v in ipairs(g_GraphVerticalMarkers) do
					Controls.NoGraphData:SetHide(false);
					v:SetText("");
				end
			end
		end,
		
		Refresh = function(panel) 
		
			local graphWidth, graphHeight = Controls.GraphCanvas:GetSizeVal();
			local initialTurn = g_ReplayInfo.InitialTurn;
			local finalTurn = g_ReplayInfo.FinalTurn;
			local startYear = g_ReplayInfo.StartYear;
			local calendarType = GameInfo.Calendars[g_ReplayInfo.Calendar].Type;
			local gameSpeedType = GameInfo.GameSpeeds[g_ReplayInfo.GameSpeed].Type;
			
			function RefreshCivilizations()
			
				local colorDistances = {};
				local pow = math.pow;
				function ColorDistance(color1, color2)
					local distance = nil;
					local colorDistanceTable = colorDistances[color1.Type];
					if(colorDistanceTable == nil) then
						colorDistanceTable = {
							[color1.Type] = 0;	--We can assume the distance of a color to itself is 0.
						};
						
						colorDistances[color1.Type] = colorDistanceTable
					end
					
					local distance = colorDistanceTable[color2.Type];
					if(distance == nil) then
						local r2 = pow((color1.Red - color2.Red)*255, 2);
						local g2 = pow((color1.Green - color2.Green)*255, 2);
						local b2 = pow((color1.Blue - color2.Blue)*255, 2);	
						local a2 = pow((color1.Alpha - color2.Alpha)*255, 2);
						
						distance = r2 + g2 + b2 + a2;
						colorDistanceTable[color2.Type] = distance;
					end
					
					return distance;
				end
				
				local colorNotUnique = {};
				local colorBlack = {Type = "COLOR_BLACK", Red = 0, Green = 0, Blue = 0, Alpha = 1,};
				function IsUniqueColor(color)
					if(colorNotUnique[color.Type]) then
						return false;
					end
					
					local blackThreshold = 5000;
					local differenceThreshold = 3000;
					
					local distanceAgainstBlack = ColorDistance(color, colorBlack);
					if(distanceAgainstBlack > blackThreshold) then
						for i, v in pairs(panel.PlayerGraphColors) do
							local distanceAgainstOtherPlayer = ColorDistance(color, v);
							if(distanceAgainstOtherPlayer < differenceThreshold) then
								colorNotUnique[color.Type] = true;
								return false;
							end
						end
						
						return true;
					end
					
					colorNotUnique[color.Type] = true;
					return false;
				end

				function DetermineGraphColor(i)
					local playernum = i;
					local hue = 0;
					if i % 2 == 0 then
						hue = ((30 * i/2 ) % 360)/360;
					else
						hue = ((180 + 45 * (i-1)/2) % 360) / 360;
					end
					return ColorFromHSL(hue, 1, .6);
				end

				panel.PlayerGraphColors = {};
				g_GraphLegendInstanceManager:ResetInstances();
				for i, player in ipairs(g_ReplayInfo.PlayerInfo) do
					local civ = GameInfo.Civilizations[player.Civilization];
					
					if (civ.Type ~= "CIVILIZATION_MINOR") then
					local graphLegendInstance = g_GraphLegendInstanceManager:GetInstance();
					
					IconHookup( civ.PortraitIndex, 32, civ.IconAtlas, graphLegendInstance.LegendIcon );
					
					--local color = DetermineGraphColor(GameInfo.PlayerColors[player.PlayerColor]);
					local color = DetermineGraphColor(i);
					panel.PlayerGraphColors[i] = color;
									
					graphLegendInstance.LegendLine:SetColorVal(color.Red, color.Green, color.Blue, color.Alpha);
					
					if(player.CivShortDescription ~= nil) then
						graphLegendInstance.LegendName:LocalizeAndSetText(player.CivShortDescription);
					else
						graphLegendInstance.LegendName:LocalizeAndSetText(civ.ShortDescription);
					end	
					
					-- Default city states to be unchecked.
					local checked = civ.Type ~= "CIVILIZATION_MINOR";
					graphLegendInstance.ShowHide:SetCheck(checked);
					
					graphLegendInstance.ShowHide:RegisterCheckHandler( function(bCheck)
						local segments = panel.SegmentsByPlayer[i];
						if(segments) then
							for i,v in ipairs(segments) do
								v.LineSegment:SetHide(not bCheck);
							end
						end
					end);
					
					panel.GraphLegendsByPlayer[i] = graphLegendInstance;
					end
				end
				
				panel.OnUpdate = panel:CreateUpdateHandler();
			end
			
			RefreshCivilizations();
			
			Controls.GraphLegendStack:CalculateSize();
			Controls.GraphLegendStack:ReprocessAnchoring();
			Controls.GraphLegendScrollPanel:CalculateInternalSize();

		end,
	},
	
	{
		Title = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_MAP_TITLE"),
		Tooltip = Locale.Lookup("TXT_KEY_REPLAY_VIEWER_MAP_TT"),
		Panel = Controls.MapPanel,
		IsAnimating = false,
		CurrentTurn = nil,
		CreateSetCurrentTurnFunction = function(panel, replayInfo)
		
			local mapWidth = replayInfo.MapWidth;
			local mapHeight = replayInfo.MapHeight;
			local initialTurn = replayInfo.InitialTurn;
			local finalTurn = replayInfo.FinalTurn;
			
			local defaultColor = {
				Red = 0, Green = 0, Blue = 0, Alpha = 0
			};
			
			-- Cache the player colors in a more usable structure.
			local playerColors = {};
			local minorCiv = GameInfo.Civilizations["CIVILIZATION_MINOR"];
			
			for i, player in ipairs(replayInfo.PlayerInfo) do
				local playerColor = GameInfo.PlayerColors[player.PlayerColor];
				
				local primaryColor = GameInfo.Colors[playerColor.PrimaryColor];
				local secondaryColor = GameInfo.Colors[playerColor.SecondaryColor];
				
				-- Reverse colors for minor civs.
				local civ = GameInfo.Civilizations[player.Civilization];
				if(civ.Type == minorCiv.Type) then
					local temp = primaryColor;
					primaryColor = secondaryColor;
					secondaryColor = temp;
				end
				
				
				playerColors[i] = {
					Primary = {
						Red = primaryColor.Red,
						Green = primaryColor.Green,
						Blue = primaryColor.Blue,
						Alpha = 0.8
					},
					Secondary = {
						Red = secondaryColor.Red,
						Green = secondaryColor.Green,
						Blue = secondaryColor.Blue,
						Alpha = 1.0
					},
				}
			end
			
			local IceColor = {
				Red = 189/255,
				Green = 242/255,
				Blue = 1,
				Alpha = 0.7,
			};
			
			local ClearColor = {
				Red = 0,
				Green = 0,
				Blue = 0,
				Alpha = 0
			};
			
			local IceFeatureID = GameInfo.Features["FEATURE_ICE"].ID
			
			-- We've got 3 tables here, terrain, culture, and cities.
			-- Each one is populated with values that will ultimately
			-- determine the map tile color.
			local featureColors = {};
			local cultureColors = {};
			local cityColors = {};
			
			-- Gather and organize how plot colors are stored so that they can be quickly accessed.
			local plotColors = {};
			for turn = initialTurn, finalTurn, 1 do
				plotColors[turn] = {};
				cultureColors[turn] = {};
				cityColors[turn] = {};
			end
					
			-- Create a single table of just the TerrainType.
			-- The data structure supports the plotstate changing per turn but
			-- for now we only care about the first found state.
			
			-- Also assign a ice blue color overlay for tiles w/ ICE on them.
			local plotTerrains = {};
			for i, plot in pairs(replayInfo.Plots) do
				for turn, plotStateAtTurn in pairs(plot) do
					plotTerrains[i - 1] = plotStateAtTurn.TerrainType;
			
					if(plotStateAtTurn.FeatureType == IceFeatureID) then
						featureColors[i - 1] = IceColor;
					end
					
					break;
				end
			end

			local REPLAY_MESSAGE_CITY_FOUNDED = 1;
			local REPLAY_MESSAGE_PLOT_OWNER_CHANGE = 2;
			local REPLAY_MESSAGE_CITY_CAPTURED = 3;
			local REPLAY_MESSAGE_CITY_DESTROYED = 4;

			for i, message in ipairs(replayInfo.Messages) do
				
				if(	message.Type == REPLAY_MESSAGE_CITY_FOUNDED or 
				    message.Type == REPLAY_MESSAGE_CITY_CAPTURED) then
										
					local cityColorsForTurn = cityColors[message.Turn];
					if(cityColorsForTurn == nil) then
						cityColorsForTurn = {};
						cityColors[message.Turn] = cityColorsForTurn;
					end
			
					for _, plot in ipairs(message.Plots) do
						local playerColor = playerColors[message.Player];
						if(playerColor ~= nil) then					
							local idx = plot.Y * mapWidth + plot.X;
							cityColorsForTurn[idx] = playerColor.Primary;
						end
					end	
											
				elseif(message.Type == REPLAY_MESSAGE_CITY_DESTROYED) then
					
					local cityColorsForTurn = cityColors[message.Turn];
					if(cityColorsForTurn == nil) then
						cityColorsForTurn = {};
						cityColors[message.Turn] = cityColorsForTurn;
					end
					
					for _, plot in ipairs(message.Plots) do
						local idx = plot.Y * mapWidth + plot.X;
						cityColorsForTurn[idx] = ClearColor;
					end	
					
				elseif(message.Type == REPLAY_MESSAGE_PLOT_OWNER_CHANGE) then
					
					local cultureColorsForTurn = cultureColors[message.Turn];
					if(cultureColorsForTurn == nil) then
						cultureColorsForTurn = {};
						cultureColors[message.Turn] = cultureColorsForTurn;
					end
				
					for _, plot in ipairs(message.Plots) do
					
						local playerColor = playerColors[message.Player];
						local idx = plot.Y * mapWidth + plot.X;
						if(playerColor ~= nil) then
							cultureColorsForTurn[idx] = playerColor.Secondary;
						else
							cultureColorsForTurn[idx] = ClearColor;
						end
					end		
				end				
			end
			
			-- These new datasets are nice but still not as fast as we'd like since we must
			-- iterate backwards to obtain the plot colors for all plots.
			-- Let's populate the list further so that no iteration is necessary later.
			for y = 0, mapHeight - 1, 1 do	
				for x = 0, mapWidth - 1, 1 do
					local idx = x + (y * mapWidth);
					
					local cityColor;
					local cultureColor;
					
					for turn = initialTurn, finalTurn, 1 do
						local cultureColorsAtTurn = cultureColors[turn];
						local cityColorsAtTurn = cityColors[turn];
				
						local cityColorAtTurn = cityColorsAtTurn[idx];
						if(cityColorAtTurn ~= nil) then
							cityColor = cityColorAtTurn;
						else
							cityColorsAtTurn[idx] = cityColor;
						end
						
						local cultureColorAtTurn = cultureColorsAtTurn[idx];
						if(cultureColorAtTurn ~= nil) then
							cultureColor = cultureColorAtTurn;
						else
							cultureColorsAtTurn[idx] = cultureColor;
						end
					end		
				end
			end
			
			-- Just a nice utility function to get the color based on a priority.
			local function GetPlotColor(turn, plotIdx) 
				local cultureColorsAtTurn = cultureColors[turn];
				local cityColorsAtTurn = cityColors[turn];
				
				local cityColor = (cityColorsAtTurn ~= nil) and cityColorsAtTurn[plotIdx] or nil;
				local cultureColor = (cultureColorsAtTurn ~= nil) and cultureColorsAtTurn[plotIdx] or nil;
				local featureColor = featureColors[plotIdx];
				
				if(cityColor ~= nil and cityColor.Alpha > 0) then
					return cityColor;
				elseif(cultureColor ~= nil and cultureColor.Alpha > 0) then
					return cultureColor;
				elseif(featureColor ~= nil) then
					return featureColor;
				else
					return ClearColor;
				end
			end
			
			-- Populate the plotColors table
			for y = 0, mapHeight - 1, 1 do	
				for x = 0, mapWidth - 1, 1 do
					local idx = x + (y * mapWidth);
					
					for turn = initialTurn, finalTurn, 1 do
						local plotColorsAtTurn = plotColors[turn];
						plotColorsAtTurn[idx] = GetPlotColor(turn, idx);
					end
				end
			end
			
			local turnLabel = Controls.TurnLabel;
			local turnSlider = Controls.TurnSlider;
		
			return function(panel, currentTurn)
				-- Up Values
				-- defaultColor
				-- plotTerrains
				-- plotColors
				-- mapWidth
				-- mapHeight
				-- turnLabel
				
				print("Drawing Map at Turn " .. currentTurn);
				
				turnLabel:LocalizeAndSetText("TXT_KEY_TP_TURN_COUNTER", currentTurn);
				
				local sliderValue = (currentTurn - initialTurn)/(finalTurn - initialTurn);
				
				turnSlider:SetValue(sliderValue);
				
				panel.CurrentTurn = currentTurn;
				
				local replayMapControl = Controls.ReplayMap;
				
				local plotColorsAtTurn = plotColors[currentTurn];
				
				for y = 0, mapHeight - 1, 1 do	
					for x = 0, mapWidth - 1, 1 do
						local idx = x + (y * mapWidth);
						local terrainType = plotTerrains[idx];
						
						local plotColor = defaultColor;
						if(plotColorsAtTurn ~= nil) then
							local plotColorAtTurn = plotColorsAtTurn[idx];
							if(plotColorAtTurn ~= nil) then
								plotColor = plotColorAtTurn;
							end
						end
						
						replayMapControl:SetPlot(x, y, terrainType, plotColor.Red, plotColor.Green, plotColor.Blue, plotColor.Alpha);
					end
				end
			end
		end,
		
		CreateUpdateFunction = function(panel, replayInfo)
			local turnDelay = 0.25; -- seconds per turn.
			local currentDelay = turnDelay;
			
			return function(panel, dTime)
				if(panel.IsAnimating == true) then
					currentDelay = currentDelay - dTime;
					if(currentDelay <= 0) then
						currentDelay = turnDelay;
						local newTurn = panel.CurrentTurn + 1;
						if(newTurn > replayInfo.FinalTurn) then
							newTurn = replayInfo.InitialTurn;
						end
						panel:SetCurrentTurn(newTurn);
					end
				end
			end
		end,
		
		Refresh = function(panel) 
			local mapWidth = g_ReplayInfo.MapWidth;
			local mapHeight = g_ReplayInfo.MapHeight;
			
			Controls.ReplayMap:SetMapSize(mapWidth, mapHeight, 0, -1);
			
			-- Generate a new SetCurrentTurn function that has many items pre-cached
			panel.SetCurrentTurn = panel:CreateSetCurrentTurnFunction(g_ReplayInfo);
			panel.OnUpdate = panel:CreateUpdateFunction(g_ReplayInfo);
			
			if(panel.CurrentTurn == nil) then
				panel.CurrentTurn = g_ReplayInfo.InitialTurn;
			end
			
			panel:SetCurrentTurn(panel.CurrentTurn);
		end,
	},
};

CurrentPanelIndex = 1;

----------------------------------------------------------------
----------------------------------------------------------------
function OnBack()
	UIManager:SetUICursor(1);
	Modding.DeactivateMods();
	UIManager:SetUICursor(0);
    UIManager:DequeuePopup( ContextPtr );
end
Controls.BackButton:RegisterCallback(Mouse.eLClick, OnBack);

----------------------------------------------------------------
function InputHandler(uiMsg, wParam, lParam)
    if(uiMsg == KeyEvents.KeyDown) then
        if(wParam == Keys.VK_ESCAPE or wParam == Keys.VK_RETURN) then
			OnBack();
        end
		return true;
    end
   
end

-- Not in Team Graphs either: Victory Progress handles the keys there (OnBack here deactivates mods)
if(not g_bIsEndGame and not g_bIsTeamGraphs) then
	ContextPtr:SetInputHandler(InputHandler);
end

----------------------------------------------------------------
function SetCurrentPanel(panelIndex)
	for i,v in pairs(Panels) do
		v.Panel:SetHide(true);
	end
	
	local p = Panels[panelIndex];
	p.Panel:SetHide(false);
	
	local replayInfoPulldownButton = Controls.ReplayInfoPulldown:GetButton();
	replayInfoPulldownButton:SetText(p.Title);
	replayInfoPulldownButton:SetToolTipString(p.ToolTip);
	
	CurrentPanelIndex = panelIndex;
end

-------------------------------------------------
-- Religion Yield Comparison (see plans/religion-yields.md)
-- Each player records its discounted religion yield vector (REPLAYDATASET_RELIGION_*, times 100) and its team.
-- Vectors are compared with <x,y> = x^T A y, A = diag(c_i^2), c_i = the yield's worth in Food.
-------------------------------------------------
-- Religion comparison graphs and the suffix of the yield datasets each one reads
local RELIGION_COMPARE_DATASETS = {
	REPLAYDATASET_RELIGIONCOMPARE = "",			-- cumulative (discounted)
	REPLAYDATASET_RELIGIONCOMPARE_TURN = "_TURN",	-- per turn
};
local g_ReligionCompareDataSet = "REPLAYDATASET_RELIGIONCOMPARE";
local RELIGION_COMPARE_SCORE = "RELIGIONCOMPARE_SCORE";	-- computed values are stored in Scores under this key

-- true: plot cos(theta), from -1 to 1; false: plot theta in radians (Dissimilarity), from 0 to pi/2 (higher if a vector has a negative component)
local RELIGION_COMPARE_SHOW_COSINE = false;

local g_ReligionYields = {
	{ DataSet = "REPLAYDATASET_RELIGION_HAPPINESS",  Name = "Happiness [ICON_HAPPINESS_1]",  Rate = 2 },
	{ DataSet = "REPLAYDATASET_RELIGION_FOOD",       Name = "Food [ICON_FOOD]",       Rate = 1 },
	{ DataSet = "REPLAYDATASET_RELIGION_PRODUCTION", Name = "Production [ICON_PRODUCTION] (Unmodified)", Rate = 1,
	  -- Also offered with every modifier (policies, buildings, what the city is building), as a single yield only
	  Modified = { DataSet = "REPLAYDATASET_RELIGION_PRODUCTION_MODIFIED", Name = "Production [ICON_PRODUCTION] (Modified)" } },
	{ DataSet = "REPLAYDATASET_RELIGION_CULTURE",    Name = "Culture [ICON_CULTURE]",    Rate = 1/2 },
	{ DataSet = "REPLAYDATASET_RELIGION_GOLD",       Name = "Gold [ICON_GOLD]",       Rate = 1/3 },
	{ DataSet = "REPLAYDATASET_RELIGION_FAITH",      Name = "Faith [ICON_PEACE]",      Rate = 1/4 },
	{ DataSet = "REPLAYDATASET_RELIGION_SCIENCE",    Name = "Science [ICON_RESEARCH]",    Rate = 1 },
};
local RELIGION_TEAM_DATASET = "REPLAYDATASET_RELIGION_TEAM";

-- Yields pulldown: Dissimilarity compares directions (the angle between them, in radians); a single yield plots that raw yield (to the hundredth)
local g_ReligionYieldChoices = {
	{ Name = "Dissimilarity" },
};
for i, yield in ipairs(g_ReligionYields) do
	table.insert(g_ReligionYieldChoices, { Name = yield.Name, Single = i });
	if(yield.Modified ~= nil) then
		-- DataSet: read that dataset directly instead of the yield vector
		table.insert(g_ReligionYieldChoices, { Name = yield.Modified.Name, Single = i, DataSet = yield.Modified.DataSet });
	end
end

local g_ReligionYieldChoice = 1;
local g_ReligionCompareRef = nil;	-- { Player = playerInfo index } or { Team = team ID }
local g_CurrentGraphDataSetType = nil;
-- End game only: what was on screen when the end game screen was closed (Close Menu),
-- put back when View Summary reopens it. Same game, so player indices still match.
local g_EndGameRestore = nil;

-- Religion vector in Food-equivalents (C x), or nil if the turn has no data
local function GetReligionVector(turnScores)
	if(turnScores == nil) then
		return nil;
	end
	local v = {};
	for i, yield in ipairs(g_ReligionYields) do
		local x = turnScores[yield.DataSet .. RELIGION_COMPARE_DATASETS[g_ReligionCompareDataSet]];
		if(x == nil) then
			return nil;
		end
		v[i] = x * yield.Rate / 100;
	end
	return v;
end

-- Compare u and v: cos(theta) or theta in radians; nil if either is zero
local function CompareReligionVectors(u, v)
	local uu, vv = 0, 0;
	for i = 1, #g_ReligionYields do
		uu = uu + u[i] * u[i];
		vv = vv + v[i] * v[i];
	end
	if(uu <= 0 or vv <= 0) then
		return nil;
	end
	local nu, nv = math.sqrt(uu), math.sqrt(vv);

	-- theta = 2 atan2(|u/|u| - v/|v||, |u/|u| + v/|v||) stays accurate near 0 and pi, unlike acos
	local dot, diff, sum = 0, 0, 0;
	for i = 1, #g_ReligionYields do
		local a, b = u[i] / nu, v[i] / nv;
		dot = dot + a * b;
		diff = diff + (a - b) * (a - b);
		sum = sum + (a + b) * (a + b);
	end

	if(RELIGION_COMPARE_SHOW_COSINE) then
		return math.max(-1, math.min(1, dot));
	end
	return 2 * math.atan2(math.sqrt(diff), math.sqrt(sum));
end

local function IsMajorPlayerInfo(playerInfo)
	local civ = GameInfo.Civilizations[playerInfo.Civilization];
	return civ ~= nil and civ.Type ~= "CIVILIZATION_MINOR";
end

local function GetPlayerInfoName(playerInfo)
	if(playerInfo.CivShortDescription ~= nil) then
		return Locale.Lookup(playerInfo.CivShortDescription);
	end
	return Locale.Lookup(GameInfo.Civilizations[playerInfo.Civilization].ShortDescription);
end

-- Teams by ID, each with its members (playerInfo indices, ascending); a team's line is drawn on its first member
local function GetReligionTeams()
	local teams = {};
	local teamIDs = {};
	for i, playerInfo in ipairs(g_ReplayInfo.PlayerInfo) do
		if(IsMajorPlayerInfo(playerInfo)) then
			local team = nil;
			for turn, turnScores in pairs(playerInfo.Scores) do
				if(turnScores[RELIGION_TEAM_DATASET] ~= nil) then
					team = turnScores[RELIGION_TEAM_DATASET];
					break;
				end
			end
			if(team ~= nil) then
				if(teams[team] == nil) then
					teams[team] = {};
					table.insert(teamIDs, team);
				end
				table.insert(teams[team], i);
			end
		end
	end
	table.sort(teamIDs);
	return teams, teamIDs;
end

-- "Team 2 (Rome, Inca, Aztec)"
local function GetTeamLabel(team, members)
	local names = {};
	for _, i in ipairs(members) do
		table.insert(names, GetPlayerInfoName(g_ReplayInfo.PlayerInfo[i]));
	end
	return "Team " .. (team + 1) .. " (" .. table.concat(names, ", ") .. ")";
end

-- True when some team has more than one major player
local function IsTeamGame()
	local teams, teamIDs = GetReligionTeams();
	for _, team in ipairs(teamIDs) do
		if(#teams[team] > 1) then
			return true;
		end
	end
	return false;
end

-- True for a team game with exactly two teams, which gets a single "Team vs Team" comparison
local function IsTwoTeamGame()
	local teams, teamIDs = GetReligionTeams();
	return #teamIDs == 2 and IsTeamGame();
end

-- Fill Scores[turn][RELIGION_COMPARE_SCORE] for the current reference and yield choice
local function ComputeReligionComparison()
	local playerInfos = g_ReplayInfo.PlayerInfo;
	local choice = g_ReligionYieldChoices[g_ReligionYieldChoice];
	local ref = g_ReligionCompareRef;
	local teams, teamIDs = GetReligionTeams();

	for i, playerInfo in ipairs(playerInfos) do
		for turn, turnScores in pairs(playerInfo.Scores) do
			turnScores[RELIGION_COMPARE_SCORE] = nil;
		end
	end

	-- The lines being drawn: players, or teams (sum of members) when comparing against a team.
	-- Single yields hide the reference pulldown and always draw one line per player.
	local lines = {};
	local labels = nil;
	local refMembers = nil;
	if(ref ~= nil and ref.TeamVsTeam ~= nil and choice.Single == nil and #teamIDs == 2) then
		-- One line, drawn on the second team's first member, comparing the two teams' summed vectors
		local first, second = teams[teamIDs[1]], teams[teamIDs[2]];
		table.insert(lines, { Members = second, Owner = second[1] });
		refMembers = first;
		labels = { [second[1]] = "Team " .. (teamIDs[1] + 1) .. " vs Team " .. (teamIDs[2] + 1) };
	elseif(ref ~= nil and ref.Team ~= nil and choice.Single == nil) then
		labels = {};
		for _, team in ipairs(teamIDs) do
			table.insert(lines, { Team = team, Members = teams[team], Owner = teams[team][1] });
			labels[teams[team][1]] = GetTeamLabel(team, teams[team]);
		end
	else
		for i, playerInfo in ipairs(playerInfos) do
			if(IsMajorPlayerInfo(playerInfo)) then
				table.insert(lines, { Members = { i }, Owner = i });
			end
		end
	end

	local function LineVector(members, turn)
		local sum = nil;
		for _, i in ipairs(members) do
			local v = GetReligionVector(playerInfos[i].Scores[turn]);
			if(v ~= nil) then
				if(sum == nil) then
					sum = v;
				else
					for k = 1, #v do
						sum[k] = sum[k] + v[k];
					end
				end
			end
		end
		return sum;
	end

	-- Sum of one dataset over the members (divided by 100), or nil if none has data
	local function LineDataSetValue(members, turn, dataSet)
		local sum = nil;
		for _, i in ipairs(members) do
			local scores = playerInfos[i].Scores[turn];
			local x = scores and scores[dataSet .. RELIGION_COMPARE_DATASETS[g_ReligionCompareDataSet]];
			if(x ~= nil) then
				sum = (sum or 0) + x / 100;
			end
		end
		return sum;
	end

	if(refMembers ~= nil) then
		-- Team vs Team, set above
	elseif(ref ~= nil and ref.Team ~= nil) then
		refMembers = teams[ref.Team];
	elseif(ref ~= nil and ref.Player ~= nil) then
		refMembers = { ref.Player };
	end

	for _, line in ipairs(lines) do
		local isReference = (ref ~= nil) and ((ref.Team ~= nil and line.Team == ref.Team) or (ref.Player ~= nil and line.Owner == ref.Player));
		for turn, turnScores in pairs(playerInfos[line.Owner].Scores) do
			local v = nil;
			if(choice.DataSet ~= nil) then
				turnScores[RELIGION_COMPARE_SCORE] = LineDataSetValue(line.Members, turn, choice.DataSet);
			else
				v = LineVector(line.Members, turn);
			end
			if(v ~= nil) then
				if(choice.Single ~= nil) then
					turnScores[RELIGION_COMPARE_SCORE] = v[choice.Single] / g_ReligionYields[choice.Single].Rate;
				elseif(not isReference and refMembers ~= nil) then
					local w = LineVector(refMembers, turn);
					if(w ~= nil) then
						turnScores[RELIGION_COMPARE_SCORE] = CompareReligionVectors(v, w);
					end
				end
			end
		end
	end
	return labels;
end

local function GetReligionCompareRefName(ref)
	if(ref == nil) then
		return "";
	end
	if(ref.TeamVsTeam ~= nil) then
		return "Team vs Team";
	end
	if(ref.Team ~= nil) then
		local teams = GetReligionTeams();
		return "vs " .. GetTeamLabel(ref.Team, teams[ref.Team]);
	end
	local name = "vs " .. GetPlayerInfoName(g_ReplayInfo.PlayerInfo[ref.Player]);
	local teams, teamIDs = GetReligionTeams();
	for _, team in ipairs(teamIDs) do
		for _, i in ipairs(teams[team]) do
			if(i == ref.Player) then
				return name .. " (Team " .. (team + 1) .. ")";
			end
		end
	end
	return name;
end

-- Sets a pulldown button's text, cropped with "..." to fit the box
local function SetPulldownButtonText(button, width, text)
	TruncateString(button:GetTextControl(), width - 40, text);
end

local function RefreshReligionComparePulldowns()
	-- Default reference: Team vs Team in two-team games; in other team games the active player's team (else the first team).
	-- Otherwise the active player, else the first major player.
	local active = g_ReplayInfo.ActivePlayer;
	if(g_ReligionCompareRef == nil and IsTwoTeamGame()) then
		g_ReligionCompareRef = { TeamVsTeam = true };
	end
	if(g_ReligionCompareRef == nil and IsTeamGame()) then
		local teams, teamIDs = GetReligionTeams();
		g_ReligionCompareRef = { Team = teamIDs[1] };
		for _, team in ipairs(teamIDs) do
			for _, i in ipairs(teams[team]) do
				if(i == active) then
					g_ReligionCompareRef = { Team = team };
				end
			end
		end
	end
	if(g_ReligionCompareRef == nil) then
		if(active ~= nil and g_ReplayInfo.PlayerInfo[active] ~= nil and IsMajorPlayerInfo(g_ReplayInfo.PlayerInfo[active])) then
			g_ReligionCompareRef = { Player = active };
		else
			for i, playerInfo in ipairs(g_ReplayInfo.PlayerInfo) do
				if(IsMajorPlayerInfo(playerInfo)) then
					g_ReligionCompareRef = { Player = i };
					break;
				end
			end
		end
	end

	local comparePulldown = Controls.ReligionComparePulldown;
	comparePulldown:ClearEntries();
	-- Teams first in team games; two-team games get one Team vs Team entry instead of one per team
	local entries = {};
	local teams, teamIDs = GetReligionTeams();
	if(IsTwoTeamGame()) then
		table.insert(entries, { TeamVsTeam = true });
	elseif(IsTeamGame()) then
		for _, team in ipairs(teamIDs) do
			table.insert(entries, { Team = team });
		end
	end
	for i, playerInfo in ipairs(g_ReplayInfo.PlayerInfo) do
		if(IsMajorPlayerInfo(playerInfo)) then
			table.insert(entries, { Player = i });
		end
	end
	if(not IsTeamGame()) then
		for _, team in ipairs(teamIDs) do
			table.insert(entries, { Team = team });
		end
	end
	for _, ref in ipairs(entries) do
		local controlTable = {};
		comparePulldown:BuildEntry( "InstanceOne", controlTable );
		SetPulldownButtonText(controlTable.Button, comparePulldown:GetSizeX(), GetReligionCompareRefName(ref));
		controlTable.Button:RegisterCallback(Mouse.eLClick, function()
			g_ReligionCompareRef = ref;
			SetCurrentGraphDataSet(g_ReligionCompareDataSet);
		end);
	end
	comparePulldown:CalculateInternals();
	SetPulldownButtonText(comparePulldown:GetButton(), comparePulldown:GetSizeX(), GetReligionCompareRefName(g_ReligionCompareRef));

	local yieldsPulldown = Controls.ReligionYieldsPulldown;
	yieldsPulldown:ClearEntries();
	for i, choice in ipairs(g_ReligionYieldChoices) do
		local controlTable = {};
		yieldsPulldown:BuildEntry( "InstanceOne", controlTable );
		SetPulldownButtonText(controlTable.Button, yieldsPulldown:GetSizeX(), choice.Name);
		controlTable.Button:RegisterCallback(Mouse.eLClick, function()
			g_ReligionYieldChoice = i;
			SetCurrentGraphDataSet(g_ReligionCompareDataSet);
		end);
	end
	yieldsPulldown:CalculateInternals();
	SetPulldownButtonText(yieldsPulldown:GetButton(), yieldsPulldown:GetSizeX(), g_ReligionYieldChoices[g_ReligionYieldChoice].Name);
end

-- Graph names without icons or other [] markup, for sorting
local function GetGraphSortName(name)
	return (name:gsub("%[[^%]]*%]", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""));
end

local function IsGraphNameBefore(a, b)
	return Locale.Compare(GetGraphSortName(a), GetGraphSortName(b)) == -1;
end

-- Graphs that bundle several datasets behind one entry, picked with the graph group pulldown.
-- Members with a Type are named after their dataset. Every pulldown is sorted by name; Default marks
-- the entry shown first.
local g_GraphGroups = {
	REPLAYDATASET_HAPPINESSGROUP = {
		Members = {
			{ Type = "REPLAYDATASET_EXCESSHAPINESS", Default = true },
			{ Type = "REPLAYDATASET_HAPPINESSFROMLUXURIES" },
			{ Type = "REPLAYDATASET_HAPPINESS" },
			{ Type = "REPLAYDATASET_UNHAPPINESS" },
		},
	},
	REPLAYDATASET_COMBATGROUP = {
		Members = {
			{ Type = "REPLAYDATASET_DAMAGEDEALTTOUNITS", Default = true },
			{ Type = "REPLAYDATASET_DAMAGEDEALTTOCITIES" },
			{ Type = "REPLAYDATASET_DAMAGETAKENBYUNITS" },
			{ Type = "REPLAYDATASET_DAMAGETAKENBYCITIES" },
			{ Type = "REPLAYDATASET_UNITSDAMAGEHEALED" },
			{ Type = "REPLAYDATASET_NUMKILLEDUNITS" },
			{ Type = "REPLAYDATASET_NUMLOSTUNITS" },
			{ Type = "REPLAYDATASET_FIGHTINGABILITY" },
			{ Type = "REPLAYDATASET_NUKEDAMAGEDEALT" },
			{ Type = "REPLAYDATASET_NUKEUNITSKILLED" },
			{ Type = "REPLAYDATASET_PROMOTIONDAMAGE" },
		},
	},
	REPLAYDATASET_GOLDGROUP = {
		Members = {
			{ Type = "REPLAYDATASET_GOLDPERTURN", Default = true },
			{ Type = "REPLAYDATASET_TOTALGOLD" },
			{ Type = "REPLAYDATASET_TOTALGOLDGENERATED" },
			{ Type = "REPLAYDATASET_GPTCITYCONNECTIONS" },
			{ Type = "REPLAYDATASET_IMPROVEMENTMAINTENANCE" },
			{ Type = "REPLAYDATASET_GOLDSPENTBUYS" },
		},
	},
	REPLAYDATASET_UNITSGROUP = {
		Members = {
			{ Type = "REPLAYDATASET_NUMTRAINEDUNITS", Default = true },
			{ Type = "REPLAYDATASET_UNITHAMMERSSPENT" },
			{ Type = "REPLAYDATASET_GOLDSPENTUPGRADES" },
			{ Type = "REPLAYDATASET_UNITMAINTENANCE" },
			{ Type = "REPLAYDATASET_MILITARYMIGHT" },
		},
	},
	-- Two pulldowns: the Great Person type, then the kind (dataset = kind Prefix .. member Key).
	-- There is no Born dataset for Prophets, so that pair shows no data.
	REPLAYDATASET_GREATPEOPLEGROUP = {
		Members = {
			{ Key = "SCIENTISTS", Name = "Scientists", Default = true },
			{ Key = "ENGINEERS",  Name = "Engineers" },
			{ Key = "MERCHANTS",  Name = "Merchants" },
			{ Key = "WRITERS",    Name = "Writers" },
			{ Key = "ARTISTS",    Name = "Artists" },
			{ Key = "MUSICIANS",  Name = "Musicians" },
			{ Key = "GENERALS",   Name = "Generals" },
			{ Key = "ADMIRALS",   Name = "Admirals" },
			{ Key = "PROPHETS",   Name = "Prophets" },
		},
		Kinds = {
			{ Prefix = "REPLAYDATASET_TOTALNUMOF",  Name = "Total", Default = true },
			{ Prefix = "REPLAYDATASET_NUMOFBOUGHT", Name = "Bought" },
			{ Prefix = "REPLAYDATASET_NUMOFBORN",   Name = "Born" },
		},
	},
};

-- Sort entries by name and return the index of the Default one
local function SortGraphGroupEntries(entries)
	table.sort(entries, function(a, b) return IsGraphNameBefore(a.Name, b.Name); end);
	for i, entry in ipairs(entries) do
		if(entry.Default) then
			return i;
		end
	end
	return 1;
end

for _, group in pairs(g_GraphGroups) do
	for _, member in ipairs(group.Members) do
		if(member.Name == nil) then
			member.Name = Locale.ConvertTextKey(GameInfo.ReplayDataSets[member.Type].Description);
		end
	end
	group.Choice = SortGraphGroupEntries(group.Members);
	if(group.Kinds ~= nil) then
		group.KindChoice = SortGraphGroupEntries(group.Kinds);
	end
end

-- Dataset type of a graph group's member (and kind, for two-pulldown groups)
local function GetGraphGroupDataSet(group, choice, kindChoice)
	if(group.Kinds ~= nil) then
		return group.Kinds[kindChoice].Prefix .. group.Members[choice].Key;
	end
	return group.Members[choice].Type;
end

-- Team-wide graphs: one line per team, drawn from the team's last player
local g_TeamLastPlayerDataSets = {
	REPLAYDATASET_TECHSKNOWN = true,
};
local TEAM_LAST_PLAYER_SCORE = "TEAMLASTPLAYER_SCORE";	-- computed values are stored in Scores under this key

-- Copy dataSetType into Scores[turn][TEAM_LAST_PLAYER_SCORE] for each team's last player only.
-- Returns the team line labels, or nil when the replay has no team data (recorded before REPLAYDATASET_RELIGION_TEAM existed).
local function ComputeTeamLastPlayerScores(dataSetType)
	local playerInfos = g_ReplayInfo.PlayerInfo;
	for i, playerInfo in ipairs(playerInfos) do
		for turn, turnScores in pairs(playerInfo.Scores) do
			turnScores[TEAM_LAST_PLAYER_SCORE] = nil;
		end
	end

	local teams, teamIDs = GetReligionTeams();
	if(#teamIDs == 0) then
		return nil;
	end
	local labels = {};
	for _, team in ipairs(teamIDs) do
		local members = teams[team];
		local last = members[#members];
		labels[last] = GetTeamLabel(team, members);
		for turn, turnScores in pairs(playerInfos[last].Scores) do
			turnScores[TEAM_LAST_PLAYER_SCORE] = turnScores[dataSetType];
		end
	end
	return labels;
end

-- Snowve: Team Totals checkbox under the legend. When ticked, every graph not already drawn per team shows one line
-- per team, on its first member: the sum of its members' values each turn (members with no value that turn, such as
-- a dead player, add nothing). A few graphs combine differently (g_TeamTotalCombine). Kept while the context lives.
g_bTeamTotals = false;
local TEAM_TOTAL_SCORE = "TEAMTOTAL_SCORE";	-- computed values are stored in Scores under this key
local g_TeamTotalCombine = {
	REPLAYDATASET_FIGHTINGABILITY = "average",	-- a ratio score (CvPlayer::GetFightingAbility), not an amount
	REPLAYDATASET_NUMREVEALEDTILES = "max",		-- tiles revealed to the team: every member records the same count
};

-- Fill Scores[turn][TEAM_TOTAL_SCORE] on each team's first member from dataSetType, combined over the members.
-- Returns the team line labels, or nil without team data (replays recorded before REPLAYDATASET_RELIGION_TEAM).
local function ComputeTeamTotalScores(dataSetType, combine)
	local playerInfos = g_ReplayInfo.PlayerInfo;
	for i, playerInfo in ipairs(playerInfos) do
		for turn, turnScores in pairs(playerInfo.Scores) do
			turnScores[TEAM_TOTAL_SCORE] = nil;
		end
	end

	local teams, teamIDs = GetReligionTeams();
	if(#teamIDs == 0) then
		return nil;
	end
	local labels = {};
	for _, team in ipairs(teamIDs) do
		local members = teams[team];
		local first = members[1];
		labels[first] = GetTeamLabel(team, members);
		local totals = {};
		local counts = {};
		for _, i in ipairs(members) do
			for turn, turnScores in pairs(playerInfos[i].Scores) do
				local value = turnScores[dataSetType];
				if(value ~= nil) then
					if(totals[turn] == nil) then
						totals[turn] = value;
						counts[turn] = 1;
					else
						if(combine == "max") then
							totals[turn] = math.max(totals[turn], value);
						else
							totals[turn] = totals[turn] + value;
						end
						counts[turn] = counts[turn] + 1;
					end
				end
			end
		end
		local firstScores = playerInfos[first].Scores;
		for turn, total in pairs(totals) do
			if(combine == "average") then
				total = math.floor(total / counts[turn] + 0.5);
			end
			if(firstScores[turn] == nil) then
				firstScores[turn] = {};
			end
			firstScores[turn][TEAM_TOTAL_SCORE] = total;
		end
	end
	return labels;
end

-- Name the legend entries after g_GraphLineLabels (team names), hiding members whose team line is drawn elsewhere
local function ApplyGraphLineLabels()
	for i, graphLegend in pairs(Panels[2].GraphLegendsByPlayer) do
		local playerInfo = g_ReplayInfo.PlayerInfo[i];
		local label = g_GraphLineLabels and g_GraphLineLabels[i];
		graphLegend.GraphLegend:SetHide(g_GraphLineLabels ~= nil and label == nil);
		graphLegend.LegendName:SetText(label or GetPlayerInfoName(playerInfo));
	end
	Controls.GraphLegendStack:CalculateSize();
	Controls.GraphLegendStack:ReprocessAnchoring();
	Controls.GraphLegendScrollPanel:CalculateInternalSize();
end

-- Fill a pulldown with the names in entries; onPick(i) runs when entry i is clicked
local function FillGraphGroupPulldown(pulldown, entries, current, onPick)
	pulldown:ClearEntries();
	for i, entry in ipairs(entries) do
		local controlTable = {};
		pulldown:BuildEntry( "InstanceOne", controlTable );
		SetPulldownButtonText(controlTable.Button, pulldown:GetSizeX(), entry.Name);
		controlTable.Button:RegisterCallback(Mouse.eLClick, function()
			onPick(i);
		end);
	end
	pulldown:CalculateInternals();
	SetPulldownButtonText(pulldown:GetButton(), pulldown:GetSizeX(), entries[current].Name);
end

local function RefreshGraphGroupPulldowns(groupType, group)
	-- Groups with one pulldown use the wide one, which spans the rest of the row
	local pulldown = (group.Kinds ~= nil) and Controls.GraphGroupPulldown or Controls.GraphGroupPulldownWide;
	FillGraphGroupPulldown(pulldown, group.Members, group.Choice, function(i)
		group.Choice = i;
		SetCurrentGraphDataSet(groupType);
	end);
	if(group.Kinds ~= nil) then
		FillGraphGroupPulldown(Controls.GraphGroupKindPulldown, group.Kinds, group.KindChoice, function(i)
			group.KindChoice = i;
			SetCurrentGraphDataSet(groupType);
		end);
	end
end

function SetCurrentGraphDataSet(dataSetIndex)

	local ds = GameInfo.ReplayDataSets[dataSetIndex];
	g_CurrentGraphDataSetType = ds.Type;
	local isReligionCompare = (RELIGION_COMPARE_DATASETS[ds.Type] ~= nil);
	if(isReligionCompare) then
		g_ReligionCompareDataSet = ds.Type;
	end
	local group = g_GraphGroups[ds.Type];

	-- The graph name box shares its row with extra pulldowns only on the religion and grouped graphs
	local hasExtraPulldowns = isReligionCompare or (group ~= nil);
	Controls.GraphDataSetPulldown:SetHide(hasExtraPulldowns);
	Controls.GraphDataSetPulldownNarrow:SetHide(not hasExtraPulldowns);
	for _, pulldown in ipairs({ Controls.GraphDataSetPulldown, Controls.GraphDataSetPulldownNarrow }) do
		SetPulldownButtonText(pulldown:GetButton(), pulldown:GetSizeX(), Locale.ConvertTextKey(ds.Description));
	end
	
	local graphPanel = Panels[2];
	-- The reference pulldown only matters when comparing directions (Dissimilarity)
	Controls.ReligionComparePulldown:SetHide(not isReligionCompare or g_ReligionYieldChoices[g_ReligionYieldChoice].Single ~= nil);
	Controls.ReligionYieldsPulldown:SetHide(not isReligionCompare);
	Controls.GraphGroupPulldown:SetHide(group == nil or group.Kinds == nil);
	Controls.GraphGroupPulldownWide:SetHide(group == nil or group.Kinds ~= nil);
	Controls.GraphGroupKindPulldown:SetHide(group == nil or group.Kinds == nil);
	-- Fractional axis with a fixed top for the cosine (or angle); integer axis otherwise
	g_GraphFixedTop = nil;
	g_GraphFixedBottom = nil;
	g_GraphFractional = isReligionCompare;	-- religion values are cosines or yields in hundredths
	if(isReligionCompare and g_ReligionYieldChoices[g_ReligionYieldChoice].Single == nil) then
		g_GraphFixedTop = RELIGION_COMPARE_SHOW_COSINE and 1 or math.pi / 2;
		g_GraphFixedBottom = (not RELIGION_COMPARE_SHOW_COSINE) and 0 or nil;
	end
	g_GraphLineLabels = nil;
	if(isReligionCompare) then
		RefreshReligionComparePulldowns();
		g_GraphLineLabels = ComputeReligionComparison();
		graphPanel.CurrentGraphDataSetIndex = RELIGION_COMPARE_SCORE;
	elseif(group ~= nil) then
		RefreshGraphGroupPulldowns(ds.Type, group);
		graphPanel.CurrentGraphDataSetIndex = GetGraphGroupDataSet(group, group.Choice, group.KindChoice);
	elseif(g_TeamLastPlayerDataSets[ds.Type]) then
		g_GraphLineLabels = ComputeTeamLastPlayerScores(ds.Type);
		graphPanel.CurrentGraphDataSetIndex = g_GraphLineLabels and TEAM_LAST_PLAYER_SCORE or dataSetIndex;
	else
		graphPanel.CurrentGraphDataSetIndex = dataSetIndex;
	end
	-- Snowve: Team Totals, for graphs that aren't per team already (the religion comparison is per team in team games)
	local canTeamTotal = not isReligionCompare and not g_TeamLastPlayerDataSets[ds.Type] and IsTeamGame();
	Controls.TeamTotalsCheck:SetHide(not canTeamTotal);
	if(canTeamTotal and g_bTeamTotals) then
		local scoreType = graphPanel.CurrentGraphDataSetIndex;
		local labels = ComputeTeamTotalScores(scoreType, g_TeamTotalCombine[scoreType]);
		if(labels ~= nil) then
			g_GraphLineLabels = labels;
			graphPanel.CurrentGraphDataSetIndex = TEAM_TOTAL_SCORE;
		end
	end
	ApplyGraphLineLabels();
	graphPanel:DrawGraph();
end

Controls.TeamTotalsCheck:RegisterCheckHandler(function(bCheck)
	g_bTeamTotals = bCheck;
	if(g_CurrentGraphDataSetType ~= nil) then
		SetCurrentGraphDataSet(g_CurrentGraphDataSetType);
	end
end);

function Refresh()
	print("Refreshing Replay Viewer");

	-- Player indices differ between replays
	g_ReligionCompareRef = nil;

	local graphPanel = Panels[2];
	graphPanel.XRangeBoundsMin = nil;
	graphPanel.XRangeBoundsMax = nil;
	graphPanel.XRangeMinTurn = nil;
	graphPanel.XRangeMaxTurn = nil;
	
	for i,v in ipairs(Panels) do
		-- Team Graphs has no messages or map
		if(not g_bIsTeamGraphs or v.Panel == Controls.GraphsPanel) then
			v:Refresh();
		end
	end
	
	local restore = g_EndGameRestore;
	g_EndGameRestore = nil;
	if(restore ~= nil) then
		g_ReligionCompareRef = restore.ReligionCompareRef;
		graphPanel.XRangeMinTurn = restore.XRangeMinTurn;
		graphPanel.XRangeMaxTurn = restore.XRangeMaxTurn;
		for i, checked in pairs(restore.LegendChecks) do
			local graphLegend = graphPanel.GraphLegendsByPlayer[i];
			if(graphLegend ~= nil) then
				graphLegend.ShowHide:SetCheck(checked);
			end
		end
		SetCurrentPanel(restore.PanelIndex);
		SetCurrentGraphDataSet(restore.GraphDataSetType);
		return;
	end

	SetCurrentPanel(g_bIsTeamGraphs and 2 or 1);

	-- Get First Dataset Type
	local firstDataSet;
	for row in GameInfo.ReplayDataSets() do
		firstDataSet = row.Type;
		break;
	end
	
	SetCurrentGraphDataSet(firstDataSet);
end

function OnUpdate(dTime)
	local panel = Panels[CurrentPanelIndex];
	if(panel.OnUpdate ~= nil) then
		panel:OnUpdate(dTime);
	end
end
ContextPtr:SetUpdate(OnUpdate);

-------------------------------------------------
-------------------------------------------------
function ShowHideHandler( bIsHide )
	if(not bIsHide) then
		if(g_bIsEndGame or g_bIsTeamGraphs) then
			-- Team Graphs: what was on screen is only put back for the same player (hot seat changes it)
			if(g_EndGameRestore ~= nil and g_EndGameRestore.ActivePlayer ~= Game.GetActivePlayer()) then
				g_EndGameRestore = nil;
			end
			GenerateReplayInfoFromCurrentGame();
			Refresh();
		end
	else
		if((g_bIsEndGame or g_bIsTeamGraphs) and g_ReplayInfo ~= nil and g_CurrentGraphDataSetType ~= nil) then
			local graphPanel = Panels[2];
			local legendChecks = {};
			for i, graphLegend in pairs(graphPanel.GraphLegendsByPlayer) do
				legendChecks[i] = graphLegend.ShowHide:IsChecked();
			end
			g_EndGameRestore = {
				PanelIndex = CurrentPanelIndex,
				GraphDataSetType = g_CurrentGraphDataSetType,
				XRangeMinTurn = graphPanel.XRangeMinTurn,
				-- A range that ran to the last turn keeps running to it if the game went on (DrawGraph clamps it)
				XRangeMaxTurn = (graphPanel.XRangeMaxTurn ~= nil and graphPanel.XRangeMaxTurn == graphPanel.XRangeBoundsMax) and math.huge or graphPanel.XRangeMaxTurn,
				ReligionCompareRef = g_ReligionCompareRef,
				LegendChecks = legendChecks,
				ActivePlayer = Game.GetActivePlayer(),
			};
		end

		-- Dispose of temporary data.
		-- NOTE: This is all hard-coded here but could probably be better architected.
		-- Free Instances
		g_ReplayMessageInstanceManager:ResetInstances();
		g_GraphLegendInstanceManager:ResetInstances();
		g_GraphHoverInstanceManager:ResetInstances();
		g_LineSegmentInstanceManager:ResetInstances();
		
		-- Graph Panel
		local graphPanel = Panels[2];
		graphPanel.CurrentGraphDataSetIndex = nil;		
		graphPanel.SegmentsByPlayer = {};
		graphPanel.PlayerGraphColors = {};	
		graphPanel.GraphLegendsByPlayer = {};			
		graphPanel.XRangeBoundsMin = nil;
		graphPanel.XRangeBoundsMax = nil;
		graphPanel.XRangeMinTurn = nil;
		graphPanel.XRangeMaxTurn = nil;
		graphPanel.SuppressRangeSliderCallbacks = false;
		graphPanel.OnUpdate = nil;
		
		-- Map Panel
		local mapPanel = Panels[3];
		mapPanel.IsAnimating = false;
		mapPanel.CurrentTurn = nil;
		mapPanel.SetCurrentTurn = nil;
		mapPanel.OnUpdate = nil;
		
		-- Replay Info
		g_ReplayInfo = nil;
	end
end
ContextPtr:SetShowHideHandler( ShowHideHandler );

function OnPausePlay()
	local mapPanel = Panels[3];
	mapPanel.IsAnimating = not mapPanel.IsAnimating;
end
Controls.PlayPauseButton:RegisterCallback(Mouse.eLClick, OnPausePlay);

function OnTurnSliderValueChanged(newValue)
	local initialTurn = g_ReplayInfo.InitialTurn;
	local finalTurn = g_ReplayInfo.FinalTurn;
	local currentTurn = math.floor(newValue * (finalTurn - initialTurn)) + initialTurn;

	local mapPanel = Panels[3];
	mapPanel:SetCurrentTurn(currentTurn);
	
end
Controls.TurnSlider:RegisterSliderCallback(OnTurnSliderValueChanged);

function OnGraphStartTurnSliderValueChanged(newValue)
	local graphPanel = Panels[2];
	if(graphPanel.SuppressRangeSliderCallbacks) then
		return;
	end

	local minBound = graphPanel.XRangeBoundsMin;
	local maxBound = graphPanel.XRangeBoundsMax;
	if(minBound == nil or maxBound == nil) then
		return;
	end

	if(graphPanel.XRangeMaxTurn == nil) then
		graphPanel.XRangeMaxTurn = maxBound;
	end

	if(maxBound <= minBound) then
		graphPanel.XRangeMinTurn = minBound;
		graphPanel.XRangeMaxTurn = maxBound;
		graphPanel:DrawGraph();
		return;
	end

	local turn = math.floor(newValue * (maxBound - minBound)) + minBound;
	if(turn >= graphPanel.XRangeMaxTurn) then
		turn = graphPanel.XRangeMaxTurn - 1;
	end

	graphPanel.XRangeMinTurn = math.max(minBound, turn);
	graphPanel:DrawGraph();
end
Controls.GraphStartTurnSlider:RegisterSliderCallback(OnGraphStartTurnSliderValueChanged);

function OnGraphEndTurnSliderValueChanged(newValue)
	local graphPanel = Panels[2];
	if(graphPanel.SuppressRangeSliderCallbacks) then
		return;
	end

	local minBound = graphPanel.XRangeBoundsMin;
	local maxBound = graphPanel.XRangeBoundsMax;
	if(minBound == nil or maxBound == nil) then
		return;
	end

	if(graphPanel.XRangeMinTurn == nil) then
		graphPanel.XRangeMinTurn = minBound;
	end

	if(maxBound <= minBound) then
		graphPanel.XRangeMinTurn = minBound;
		graphPanel.XRangeMaxTurn = maxBound;
		graphPanel:DrawGraph();
		return;
	end

	local turn = math.floor(newValue * (maxBound - minBound)) + minBound;
	if(turn <= graphPanel.XRangeMinTurn) then
		turn = graphPanel.XRangeMinTurn + 1;
	end

	graphPanel.XRangeMaxTurn = math.min(maxBound, turn);
	graphPanel:DrawGraph();
end
Controls.GraphEndTurnSlider:RegisterSliderCallback(OnGraphEndTurnSliderValueChanged);

----------------------------------------------------------------
-- Static Initialization
----------------------------------------------------------------
local replayInfoPulldown = Controls.ReplayInfoPulldown;
replayInfoPulldown:ClearEntries();
for i, v in ipairs(Panels) do
	local controlTable = {};
	replayInfoPulldown:BuildEntry( "InstanceOne", controlTable );
	controlTable.Button:SetText(v.Title);
	controlTable.Button:SetToolTipString(v.ToolTip);
	
	controlTable.Button:RegisterCallback(Mouse.eLClick, function()
		SetCurrentPanel(i);
	end);
end
replayInfoPulldown:CalculateInternals();

function RefreshGraphDataSets()		
	
	-- Datasets still recorded but not offered as graphs
	local hiddenDataSets = {
		REPLAYDATASET_GPTDEALS = true,
	};
	-- Members of a graph group are reached through the group's entry
	for _, group in pairs(g_GraphGroups) do
		for i = 1, #group.Members do
			for k = 1, (group.Kinds ~= nil and #group.Kinds or 1) do
				hiddenDataSets[GetGraphGroupDataSet(group, i, k)] = true;
			end
		end
	end

	local graphEntries = {};
	for row in GameInfo.ReplayDataSets() do
		if(not hiddenDataSets[row.Type]) then
			table.insert(graphEntries, {Locale.Lookup(row.Description), row.Type});
		end
	end

	-- Alphabetical by name, ignoring icons
	table.sort(graphEntries, function(a,b)
		return IsGraphNameBefore(a[1], b[1]);
	end);
	
	for _, graphDataSetPulldown in ipairs({ Controls.GraphDataSetPulldown, Controls.GraphDataSetPulldownNarrow }) do
		graphDataSetPulldown:ClearEntries();
		for i,v in ipairs(graphEntries) do
			local controlTable = {};
			graphDataSetPulldown:BuildEntry( "InstanceOne", controlTable );
			SetPulldownButtonText(controlTable.Button, graphDataSetPulldown:GetSizeX(), v[1]);

			controlTable.Button:RegisterCallback(Mouse.eLClick, function()
				SetCurrentGraphDataSet(v[2]);
			end);
		end
		graphDataSetPulldown:CalculateInternals();
	end
	
end

RefreshGraphDataSets();
	
LuaEvents.ReplayViewer_LoadReplay.Add(function(file)
	print("Loading Replay - " .. file);
	g_ReplayInfo = UI.GetReplayInfo(file);
	Refresh();
end);


function GenerateReplayInfoFromCurrentGame()
	
	local mapWidth, mapHeight = Map.GetGridSize();
	local finalTurn = Game.GetGameTurn();
	g_ReplayInfo = {
		--Populate Generic Info
		
		--MapScriptName =
		--WorldSize = 
		--Climate =
		--SeaLevel = 
		Era = Game.GetStartEra(),
		GameSpeed = Game.GetGameSpeedType(),
		--VictoryType = 
		--NormalizedScore =
		
		Calendar = Game.GetCalendar(),
		InitialTurn = Game.GetStartTurn(),
		FinalTurn = finalTurn,
		StartYear = Game.GetStartYear(),
		--GameType = nil,
		--FinalDate = nil,
		
		MapWidth = mapWidth,
		MapHeight= mapHeight,
	};
	
	-- Populate Player Info
	local playerInfos = {};	
	local playerMap = { [-1] = -1};
	local playerInfosIndex = 1;
	-- Team Graphs: only the active team, unless watching as an observer (on no team of its own)
	local iOnlyTeam = nil;
	if(g_bIsTeamGraphs and not Players[Game.GetActivePlayer()]:IsObserver()) then
		iOnlyTeam = Game.GetActiveTeam();
	end
	for player_num = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local player = Players[player_num];
		if(player and player:IsEverAlive() and (iOnlyTeam == nil or player:GetTeam() == iOnlyTeam)) then
		
			local playerInfo = {
				Civilization = GameInfo.Civilizations[player:GetCivilizationType()].Type,
				Leader = GameInfo.Leaders[player:GetLeaderType()].Type,
				PlayerColor = GameInfo.PlayerColors[player:GetPlayerColor()].Type,
				Difficulty = GameInfo.HandicapInfos[player:GetHandicapType()].Type,
				LeaderName = player:GetName(),
				CivDescription = player:GetCivilizationDescription(),
				CivShortDescription = player:GetCivilizationShortDescription(),
				CivAdjective = player:GetCivilizationAdjective(),
				Scores = {},	
			};
			
			-- Player:GetReplayData returns table[dataset][turn] = value
			-- We need to convert this to scores[turn][dataset] = value
			local scores = {};
			local playerScores = player:GetReplayData();	
			for ds,v in pairs(playerScores) do
				for turn, value in pairs(v) do
					if(scores[turn] == nil) then
						scores[turn] = {};
					end
					
					local turnData = scores[turn];
					turnData[ds] = value;
				end
			end
			
			playerInfo.Scores = scores;
			
			playerInfos[playerInfosIndex] = playerInfo;
			playerMap[player_num] = playerInfosIndex;
			
			playerInfosIndex = playerInfosIndex + 1;
		end	
	end
	
	g_ReplayInfo.PlayerInfo = playerInfos;
	g_ReplayInfo.ActivePlayer = playerMap[Game.GetActivePlayer()];
	
	-- Team Graphs shows neither (messages would name other teams' events)
	if(g_bIsTeamGraphs) then
		g_ReplayInfo.Messages = {};
		g_ReplayInfo.Plots = {};
		return;
	end
	
	-- Populate Messages	
	-- Grab messages and sort by their turn.
	local replayMessages = {};
	local messages = Game.GetReplayMessages();
	-- table.sort(messages, function(a, b) return a.Turn < b.Turn end);
	for i,message in ipairs(messages) do
		table.insert(replayMessages, {Turn = message.Turn, Text = message.Text, Type = message.Type, Player = playerMap[message.Player], Plots = message.Plots});
	end
	g_ReplayInfo.Messages = replayMessages;
	
	-- Populate Plots
	local plots = {};
	for i = 0, Map.GetNumPlots() - 1, 1 do
		local plot = Map.GetPlotByIndex(i);
		
		plots[i + 1] = {
			-- Only record final turn for now
			[finalTurn] = {
				TerrainType = plot:GetTerrainType(),
				FeatureType = plot:GetFeatureType(),
			}
		}
	end
	g_ReplayInfo.Plots = plots;
	
end

if(g_bIsEndGame or g_bIsTeamGraphs) then
	Controls.FrontEndReplayViewer:SetHide(true);
end
if(g_bIsTeamGraphs) then
	Controls.ReplayInfoPulldown:SetHide(true);
	Controls.MainPanel:SetOffsetVal(0, TEAM_GRAPHS_OFFSET_Y);
end

