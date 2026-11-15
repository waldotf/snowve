-------------------------------------------------
-- Snowve settle plans (city spot marks)
--
-- Ported from the skirm branch (UI/InGame/SkirmSettlePlans.lua).
--
-- G (the Player Indicator key; G unless rebound, see below) on an empty tile sets a city spot for you. A mark you set stays active for ACTIVE_SECONDS after each press: G on
-- it while active steps it to the next living teammate in player order (after the last one it is removed), and
-- each step starts the window again. G on a mark that is no longer active (stale) removes it. So a quick run of
-- presses picks the target (team of 3: 1 you, 2 teammate A, 3 teammate B, 4 removed), and a single press later
-- clears it. The window is kept only on the setter's machine (os.clock, not sent), so a mark from before a reload
-- or one of yours received in a sync is stale. G on a mark a teammate set clears it; the next press starts your own
-- cycle. A mark outlines the tile in gold, gives it an almost transparent white fill and
-- shows the target's civ symbol at a fixed screen size; when the setter is someone else, the setter's civ symbol is
-- shown small in the bottom left corner. Each player can have at most MAX_OWN_MARKS marks that they set.
--
-- Arrows: hold G on a tile, drag the mouse to another tile and release G: an arrow is drawn from the first tile to
-- the last, in the drawing player's color (a preview follows the mouse while G is held). An arrow can be at most
-- MAX_ARROW_TILES tiles long: past that the preview disappears and releasing G draws nothing (with a message). G tapped on a tile where an
-- arrow starts or ends clears every arrow that starts or ends there (anyone's) and the mark on that tile, if any;
-- only a tap on a tile with no arrow end steps the mark cycle above. Each player can have at most MAX_OWN_ARROWS
-- arrows. An arrow is a chain of dots placed in world space (a dark dot under a colored one, so the line has a clean
-- outline) with a triangle of dots as its head; built in world space, the head always lines up with the shaft
-- whatever the camera tilt. The dots keep their screen size (Scaling="False"), so zoomed far in the line can show
-- small gaps. Texture: UI/Art/SnowveArrowDot.dds (white disc at 0,0 for the colored dot, dark disc at 32,0).
--
-- The marks are no game state: they travel as team chat lines that end in a {SKP...} code, which every client of the
-- team reads here. So they cannot cause a desync, and players of other teams never receive them. Codes:
--   {SKP+x,y,t}                  the sender set the mark on x,y to target player t ({SKP+x,y}: t = the sender)
--   {SKP-x,y}                    the sender removed the mark on x,y
--   {SKP?}                       the sender (re)joined a running game and asks for the marks
--   {SKP=x,y,s,t;x,y,s,t;...}    answer to {SKP?}: the marks the sender knows, s = setter, t = target
--                                (an entry x,y,s means t = s)
--   {SKP*p}                      the sender cleared every mark and arrow that player p set (the panel's Clear button)
--   {SKP>x1,y1,x2,y2}            the sender drew an arrow from x1,y1 to x2,y2
--   {SKP<x1,y1,x2,y2}            the sender removed the arrow from x1,y1 to x2,y2
--   {SKP#x1,y1,x2,y2,s;...}      answer to {SKP?} for arrows, s = the player who drew it
-- The chat panel does not show these lines and does not ding for them: UI/DiploCorner.lua (a copy of the BNW
-- file) skips any line with a {SKP code. A mark goes away by itself when a player of the
-- team founds a city within 2 tiles of it. Marks are not saved: after loading a game they are gone, and a player who
-- rejoins gets them back from the teammates.
--
-- Player Indicators panel (top left of the screen): a header row with an icon over each count column, then one row per
-- player of the team with their civ symbol, name, the number of city spot marks and of arrows they set, a Clear
-- button that clears both for the whole team, and an eye. Clicking the eye takes that player's marks and arrows off
-- your own screen only (the eye and the name turn grey); clicking it again brings them back (white). Nothing is sent:
-- they stay in tMarks/tArrows (still counted, kept in sync, still sent to a rejoining teammate). Not saved: after a
-- reload everyone is shown. G treats a hidden mark or arrow end as an empty tile, so a press never removes something
-- you cannot see (a press on a hidden mark sets your own mark there, replacing it for the team). It is toggled by the "Player Indicators panel"
-- checkbox in the map options panel (MiniMapPanel.lua, LuaEvents.SnowveSettlePlanPanelToggled); the setting is saved per
-- machine in the "SnowveData" user data as bEnabledSettlePlanPanel and is on unless switched off. The panel is
-- hidden while there are no marks or arrows and while the city screen is open.
--
-- Differences from the skirm version:
-- - Hex highlight styles: SnowveSettlePlan (gold outline) and SnowveSettlePlanFill (white fill, about 10% opaque)
--   in UI/Highlights.xml, a copy of EUI's file plus these two styles. Colors and opacity are set THERE: tested in
--   game, a FilledHex style is drawn in its own color and the color/alpha passed from Lua is ignored (a 0.10 Lua
--   alpha on an opaque white style gave a solid white tile; the black stock SampleFilledHex darkened tiles).
--   Lua passes matching colors anyway. Do not switch to the "" style: InGame.lua and WorldView.lua clear it.
--   Skirm colors the tile per player; here the outline is gold for everyone and the civ symbols show who it is for.
-- - The key is G by default (skirm uses Ctrl+K), and repeated presses cycle through the teammates (skirm only
--   toggles). No action in the game database uses G with any modifier; the grid toggle, which was plain G in
--   InGame.lua, is Ctrl+G instead. Players can rebind it as "Player Indicator" in the Snowve hotkey screen
--   (UI/SnowveHotkeys.lua), which sends it with LuaEvents.SnowveCustomHotkeyChanged; this context asks for it on
--   load with LuaEvents.SnowveHotkeysRequestCustom and keeps G until it hears back. Only that key with exactly its
--   modifiers counts. Bound to a key a game action also uses, this context gets the key first. Texts that name the
--   key take it as a parameter (sMarkKeyText).
--
-- Loaded from UI/InGame.xml (a copy of the BNW file) inside WorldViewControls, right after the resource icons, so
-- the marks draw just above the map: under unit flags, city banners, panels, chat and popups. Do not load it from
-- InGame.lua with LoadNewContext: that makes it the last child of InGame, drawn over everything. The Player Indicators
-- panel must not stay that low (it would sit under WorldView's panels), so MovePanelUp moves it into InGame.xml's
-- SnowvePanels container, right after WorldView: over the HUD panels, under the popups and the top bar.
-------------------------------------------------
include( "IconSupport" );

local CODE_PATTERN = "{SKP([%+%-%?=%*<>#])([%d,;]*)}";
local MAX_CODE_LENGTH = 200;
local CITY_CLEAR_DISTANCE = 2;

-- The Player Indicator key (see the header); iMarkKey = nil when the player left it unbound
local iMarkKey = Keys.G;
local bMarkCtrl, bMarkAlt, bMarkShift = false, false, false;
local sMarkKeyText = "G";
local WM_SYSKEYDOWN, WM_SYSKEYUP = 260, 261;	-- key messages while Alt is held
local MAX_OWN_MARKS = 40;
local ACTIVE_SECONDS = 5;		-- how long after a press G on your mark steps it instead of removing it
local OUTLINE_STYLE = "SnowveSettlePlan";
local FILL_STYLE = "SnowveSettlePlanFill";
-- The real colors are in UI/Highlights.xml (see above); these only match them
local OUTLINE_COLOR = Vector4( 231 / 255, 213 / 255, 0, 1 );	-- gold (COLOR_YIELD_GOLD)
local FILL_COLOR = Vector4( 1, 1, 1, 1 );
local MAX_OWN_ARROWS = 4;
local MAX_ARROW_TILES = 6;		-- longest arrow, in tiles from start to end (Map.PlotDistance)
local ARROW_DOTS_PER_HEX = 5;		-- dot spacing along the shaft: 1/5 of the distance between two hex centers
local ARROW_HEAD_LENGTH = 0.8;		-- in hex steps
local ARROW_HEAD_HALF_WIDTH = 0.42;	-- in hex steps
local ARROW_HEAD_DENSITY = 0.8;		-- head dot spacing as a fraction of the shaft's, so the head reads as solid
local ARROW_PREVIEW_ALPHA = 0.6;

local tMarks = {};		-- [ "x,y" ] = { X, Y, Setter, Target, Instance, Visible, ActiveUntil }; ActiveUntil (os.clock) is
				-- set only by your own presses, see the top of the file
local tFreeInstances = {};
local tArrows = {};		-- [ "x1,y1,x2,y2" ] = { X1, Y1, X2, Y2, Setter, Graphic }; Graphic is nil while hidden
local tHiddenSetters = {};	-- [ iPlayer ] = true: hidden with the panel's eye, on this machine only
local tFreeShadowDots = {};
local tFreeFillDots = {};
local bKeyHeld = false;
local pDragStart = nil;		-- plot where G went down
local sPreviewEnd = nil;	-- "x,y" of the tile the preview arrow points to
local tPreview = nil;		-- graphic of the preview arrow
local bCityScreenOpen = false;
local RefreshPanel;		-- the Player Indicators panel, defined below the mark functions

local function GetKey( iX, iY )
	return iX .. "," .. iY;
end

local function IsTeammate( iPlayer )
	local pPlayer = Players[ iPlayer ];
	return pPlayer ~= nil and pPlayer:GetTeam() == Game.GetActiveTeam();
end

local function GetPlayerName( iPlayer )
	local pPlayer = Players[ iPlayer ];
	local sName = pPlayer:GetNickName();
	if sName == nil or sName == "" then
		sName = pPlayer:GetName();
	end
	return sName;
end

-- The order G steps through: the active player first, then the living teammates by player ID.
local function GetCycleOrder()
	local iActive = Game.GetActivePlayer();
	local tOrder = { iActive };
	for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local pPlayer = Players[ iPlayer ];
		if iPlayer ~= iActive and pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetTeam() == Game.GetActiveTeam() then
			table.insert( tOrder, iPlayer );
		end
	end
	return tOrder;
end

-- The target after the mark's current one, or nil when the next step removes the mark.
local function GetNextTarget( tMark )
	local tOrder = GetCycleOrder();
	if tMark == nil then
		return tOrder[ 1 ];
	end
	for i, iPlayer in ipairs( tOrder ) do
		if iPlayer == tMark.Target then
			return tOrder[ i + 1 ];
		end
	end
	-- The target is no longer a living teammate
	return nil;
end

local function SendCode( sTextKey, sCode )
	if Game.IsNetworkMultiPlayer() and Teams[ Game.GetActiveTeam() ]:GetNumMembers() > 1 then
		Network.SendChat( Locale.ConvertTextKey( sTextKey ) .. " " .. sCode, Game.GetActiveTeam(), -1 );
	end
end

local function HighlightMark( tMark, bOn )
	if bOn and bCityScreenOpen then
		return;
	end
	local vHex = ToHexFromGrid( Vector2( tMark.X, tMark.Y ) );
	Events.SerialEventHexHighlight( vHex, bOn, OUTLINE_COLOR, OUTLINE_STYLE );
	Events.SerialEventHexHighlight( vHex, bOn, FILL_COLOR, FILL_STYLE );
end

-- The city screen has its own highlights, so the marks leave the map while it is open.
local function HighlightAllMarks( bOn )
	bCityScreenOpen = not bOn;
	if bOn then
		for _, tMark in pairs( tMarks ) do
			if tMark.Visible then
				HighlightMark( tMark, true );
			end
		end
	else
		Events.ClearHexHighlightStyle( OUTLINE_STYLE );
		Events.ClearHexHighlightStyle( FILL_STYLE );
	end
	Controls.MarkStore:SetHide( not bOn );
	RefreshPanel();
end

local function CountMarks( iPlayer )
	local iCount = 0;
	for _, tMark in pairs( tMarks ) do
		if tMark.Setter == iPlayer then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

-- Puts a mark on the map or takes it off (the panel's eye); the mark itself is kept either way.
local function SetMarkVisible( tMark, bVisible )
	if tMark.Visible == bVisible then
		return;
	end
	tMark.Visible = bVisible;
	tMark.Instance.Anchor:SetHide( not bVisible );
	HighlightMark( tMark, bVisible );
end

local function ShowMark( iX, iY, iSetter, iTarget )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark == nil then
		local tInstance = table.remove( tFreeInstances );
		if tInstance == nil then
			tInstance = {};
			ContextPtr:BuildInstanceForControl( "MarkInstance", tInstance, Controls.MarkStore );
		end
		local a, b, c = GridToWorld( iX, iY );
		tInstance.Anchor:SetWorldPositionVal( a, b, c );
		tInstance.Anchor:SetHide( true );
		tMark = { X = iX, Y = iY, Instance = tInstance, Visible = false };
		tMarks[ sKey ] = tMark;
	end
	tMark.Setter = iSetter;
	tMark.Target = iTarget;
	SetMarkVisible( tMark, not tHiddenSetters[ iSetter ] );
	local tInstance = tMark.Instance;
	CivIconHookup( iTarget, 64, tInstance.CivIcon, tInstance.CivIconBG, tInstance.CivIconShadow, true, true, tInstance.CivIconHighlight );
	local sToolTip;
	if iSetter == iTarget then
		tInstance.SetterIndicator:SetHide( true );
		sToolTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_TT", GetPlayerName( iTarget ) );
	else
		CivIconHookup( iSetter, 32, tInstance.SetterIcon, tInstance.SetterIconBG, tInstance.SetterIconShadow, true, true );
		tInstance.SetterIndicator:SetHide( false );
		sToolTip = Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_FOR_TT", GetPlayerName( iTarget ), GetPlayerName( iSetter ) );
	end
	-- What G does here for the viewer: step your own mark, clear someone else's
	if iSetter == Game.GetActivePlayer() then
		sToolTip = sToolTip .. "[NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_HINT_NEXT", ACTIVE_SECONDS, sMarkKeyText );
	else
		sToolTip = sToolTip .. "[NEWLINE]" .. Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_HINT_CLEAR", sMarkKeyText );
	end
	tInstance.Mark:SetToolTipString( sToolTip );
	RefreshPanel();
end

local function HideMark( iX, iY )
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	if tMark ~= nil then
		if tMark.Visible then
			HighlightMark( tMark, false );
		end
		tMark.Instance.Anchor:SetHide( true );
		table.insert( tFreeInstances, tMark.Instance );
		tMarks[ sKey ] = nil;
		RefreshPanel();
	end
end

-- Clears every mark iSetter set (ClearIndicatorsOf below also clears their arrows).
local function ClearMarksOf( iSetter, bSend )
	local tCleared = {};
	for _, tMark in pairs( tMarks ) do
		if tMark.Setter == iSetter then
			table.insert( tCleared, tMark );
		end
	end
	for _, tMark in ipairs( tCleared ) do
		HideMark( tMark.X, tMark.Y );
	end
end

-------------------------------------------------
-- Arrows (see the top of the file)
-------------------------------------------------
local function GetArrowKey( iX1, iY1, iX2, iY2 )
	return iX1 .. "," .. iY1 .. "," .. iX2 .. "," .. iY2;
end

local function GetPlayerColor( iPlayer )
	if EUI ~= nil and EUI.PrimaryColors ~= nil and EUI.PrimaryColors[ iPlayer ] ~= nil then
		return EUI.PrimaryColors[ iPlayer ];
	end
	local pPlayer = Players[ iPlayer ];
	local vPrimary = pPlayer ~= nil and pPlayer:GetPlayerColors() or nil;
	return vPrimary or Vector4( 1, 1, 1, 1 );
end

-- World distance between two neighboring hex centers
local fHexStep = nil;
local function GetHexStep()
	if fHexStep == nil then
		local ax, ay = GridToWorld( 0, 0 );
		local bx, by = GridToWorld( 1, 0 );
		fHexStep = math.sqrt( ( bx - ax ) ^ 2 + ( by - ay ) ^ 2 );
	end
	return fHexStep;
end

-- World positions of the dots of an arrow from the center of x1,y1 to the center of x2,y2: the shaft, then the head.
local function GetArrowDots( iX1, iY1, iX2, iY2 )
	local ax, ay, az = GridToWorld( iX1, iY1 );
	local bx, by, bz = GridToWorld( iX2, iY2 );
	local dx, dy = bx - ax, by - ay;
	local fLength = math.sqrt( dx * dx + dy * dy );
	local tDots = {};
	if fLength <= 0 then
		return tDots;
	end
	local ux, uy = dx / fLength, dy / fLength;		-- along the arrow
	local px, py = -uy, ux;							-- across it
	local fStep = GetHexStep();
	local fSpacing = fStep / ARROW_DOTS_PER_HEX;
	local fHead = math.min( ARROW_HEAD_LENGTH * fStep, fLength * 0.6 );
	local fHalfWidth = ARROW_HEAD_HALF_WIDTH * fStep;
	-- Shaft, from the start to the base of the head
	local fShaft = fLength - fHead;
	local iShaftDots = math.max( 1, math.ceil( fShaft / fSpacing ) );
	for i = 0, iShaftDots do
		local t = ( fShaft * i / iShaftDots ) / fLength;
		table.insert( tDots, { ax + dx * t, ay + dy * t, az + ( bz - az ) * t } );
	end
	-- Head: rows across the arrow from the base to the tip, each narrower than the last
	local fHeadSpacing = fSpacing * ARROW_HEAD_DENSITY;
	local iRows = math.max( 1, math.ceil( fHead / fHeadSpacing ) );
	for r = 0, iRows do
		local f = r / iRows;
		local fAlong = fShaft + fHead * f;
		local cx, cy, cz = ax + ux * fAlong, ay + uy * fAlong, az + ( bz - az ) * ( fAlong / fLength );
		local fHalf = fHalfWidth * ( 1 - f );
		local iAcross = math.floor( fHalf / fHeadSpacing );
		for j = -iAcross, iAcross do
			local fOff = ( iAcross > 0 ) and ( fHalf * j / iAcross ) or 0;
			table.insert( tDots, { cx + px * fOff, cy + py * fOff, cz } );
		end
	end
	return tDots;
end

-- A graphic is the dot instances of one arrow: { Shadows = {...}, Fills = {...} }
local function ReleaseGraphic( tGraphic )
	if tGraphic == nil then
		return;
	end
	for _, tDot in ipairs( tGraphic.Shadows ) do
		tDot.Anchor:SetHide( true );
		table.insert( tFreeShadowDots, tDot );
	end
	for _, tDot in ipairs( tGraphic.Fills ) do
		tDot.Anchor:SetHide( true );
		table.insert( tFreeFillDots, tDot );
	end
end

local function BuildGraphic( iX1, iY1, iX2, iY2, iPlayer, fAlpha )
	local tGraphic = { Shadows = {}, Fills = {} };
	local vColor = GetPlayerColor( iPlayer );
	local vFill = Vector4( vColor.x, vColor.y, vColor.z, fAlpha );
	local vShadow = Vector4( 1, 1, 1, fAlpha );
	for _, tPos in ipairs( GetArrowDots( iX1, iY1, iX2, iY2 ) ) do
		local tShadow = table.remove( tFreeShadowDots );
		if tShadow == nil then
			tShadow = {};
			ContextPtr:BuildInstanceForControl( "ArrowShadowInstance", tShadow, Controls.ArrowShadowStore );
		end
		local tFill = table.remove( tFreeFillDots );
		if tFill == nil then
			tFill = {};
			ContextPtr:BuildInstanceForControl( "ArrowFillInstance", tFill, Controls.ArrowFillStore );
		end
		tShadow.Anchor:SetWorldPositionVal( tPos[ 1 ], tPos[ 2 ], tPos[ 3 ] );
		tShadow.Dot:SetColor( vShadow );
		tShadow.Anchor:SetHide( false );
		tFill.Anchor:SetWorldPositionVal( tPos[ 1 ], tPos[ 2 ], tPos[ 3 ] );
		tFill.Dot:SetColor( vFill );
		tFill.Anchor:SetHide( false );
		table.insert( tGraphic.Shadows, tShadow );
		table.insert( tGraphic.Fills, tFill );
	end
	return tGraphic;
end

local function IsArrowTooLong( iX1, iY1, iX2, iY2 )
	return Map.PlotDistance( iX1, iY1, iX2, iY2 ) > MAX_ARROW_TILES;
end

local function ShowArrow( iX1, iY1, iX2, iY2, iSetter )
	local sKey = GetArrowKey( iX1, iY1, iX2, iY2 );
	if tArrows[ sKey ] ~= nil or ( iX1 == iX2 and iY1 == iY2 ) or IsArrowTooLong( iX1, iY1, iX2, iY2 ) then
		return;
	end
	local tGraphic = nil;
	if not tHiddenSetters[ iSetter ] then
		tGraphic = BuildGraphic( iX1, iY1, iX2, iY2, iSetter, 1 );
	end
	tArrows[ sKey ] = { X1 = iX1, Y1 = iY1, X2 = iX2, Y2 = iY2, Setter = iSetter, Graphic = tGraphic };
	RefreshPanel();
end

local function HideArrow( sKey )
	local tArrow = tArrows[ sKey ];
	if tArrow ~= nil then
		ReleaseGraphic( tArrow.Graphic );
		tArrows[ sKey ] = nil;
		RefreshPanel();
	end
end

local function CountArrows( iPlayer )
	local iCount = 0;
	for _, tArrow in pairs( tArrows ) do
		if tArrow.Setter == iPlayer then
			iCount = iCount + 1;
		end
	end
	return iCount;
end

-- Keys of the arrows on your screen (not hidden) that start or end on x,y
local function GetArrowsAt( iX, iY )
	local tKeys = {};
	for sKey, tArrow in pairs( tArrows ) do
		if tArrow.Graphic ~= nil and ( ( tArrow.X1 == iX and tArrow.Y1 == iY ) or ( tArrow.X2 == iX and tArrow.Y2 == iY ) ) then
			table.insert( tKeys, sKey );
		end
	end
	return tKeys;
end

-- Clears every arrow iSetter drew; ClearMarksOf calls it for the panel's Clear button.
local function ClearArrowsOf( iSetter )
	local tCleared = {};
	for sKey, tArrow in pairs( tArrows ) do
		if tArrow.Setter == iSetter then
			table.insert( tCleared, sKey );
		end
	end
	for _, sKey in ipairs( tCleared ) do
		HideArrow( sKey );
	end
end

-- Clears every mark and arrow iSetter set; bSend tells the rest of the team (the panel's Clear button).
local function ClearIndicatorsOf( iSetter, bSend )
	ClearMarksOf( iSetter );
	ClearArrowsOf( iSetter );
	if bSend then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_CLEAR", "{SKP*" .. iSetter .. "}" );
	end
end

-- The panel's eye: takes every mark and arrow iSetter set off your screen, or puts them back. Local only.
local function SetSetterHidden( iSetter, bHidden )
	tHiddenSetters[ iSetter ] = bHidden or nil;
	for _, tMark in pairs( tMarks ) do
		if tMark.Setter == iSetter then
			SetMarkVisible( tMark, not bHidden );
		end
	end
	for _, tArrow in pairs( tArrows ) do
		if tArrow.Setter == iSetter then
			if bHidden then
				ReleaseGraphic( tArrow.Graphic );
				tArrow.Graphic = nil;
			elseif tArrow.Graphic == nil then
				tArrow.Graphic = BuildGraphic( tArrow.X1, tArrow.Y1, tArrow.X2, tArrow.Y2, iSetter, 1 );
			end
		end
	end
	RefreshPanel();
end

local function HidePreview()
	ReleaseGraphic( tPreview );
	tPreview = nil;
	sPreviewEnd = nil;
end

-------------------------------------------------
-- Player Indicators panel (see the top of the file)
-------------------------------------------------
local PANEL_PAD_Y = 34;		-- header row above the rows plus the bottom margin, see SnowveSettlePlans.xml
local EYE_SHOWN_COLOR = Vector4( 1, 1, 1, 1 );			-- the eye and the clear X are drawn white in SnowvePanelIcons.dds
local EYE_HIDDEN_COLOR = Vector4( 0.45, 0.45, 0.45, 1 );	-- also the X with nothing to clear
local g_PanelUserData = Modding.OpenUserData( "SnowveData", 1 );
local bPanelEnabled = g_PanelUserData.GetValue( "bEnabledSettlePlanPanel" ) ~= 0;
local tPanelRows = {};		-- [ iPlayer ] = SpotRowInstance; built once per player and reused, never destroyed
local bPanelMoved = false;

-- SnowvePanels is declared in InGame.xml after this context, so it does not exist yet while this file loads: move the
-- panel on first use instead.
local function MovePanelUp()
	if bPanelMoved then
		return;
	end
	local pContainer = ContextPtr:LookUpControl( "/InGame/SnowvePanels" );
	if pContainer ~= nil then
		Controls.SpotPanel:ChangeParent( pContainer );
		bPanelMoved = true;
	end
end

-- You, then the living teammates (the G cycle order), then anyone else who still has marks or arrows, e.g. a teammate
-- who died.
local function GetPanelPlayers()
	local tPlayers = GetCycleOrder();
	local tListed = {};
	for _, iPlayer in ipairs( tPlayers ) do
		tListed[ iPlayer ] = true;
	end
	local tOthers = {};
	for _, tList in ipairs( { tMarks, tArrows } ) do
		for _, tItem in pairs( tList ) do
			if not tListed[ tItem.Setter ] then
				tListed[ tItem.Setter ] = true;
				table.insert( tOthers, tItem.Setter );
			end
		end
	end
	table.sort( tOthers );
	for _, iPlayer in ipairs( tOthers ) do
		table.insert( tPlayers, iPlayer );
	end
	return tPlayers;
end

local function GetPanelRow( iPlayer )
	local tRow = tPanelRows[ iPlayer ];
	if tRow == nil then
		tRow = {};
		ContextPtr:BuildInstanceForControl( "SpotRowInstance", tRow, Controls.SpotPanelStack );
		CivIconHookup( iPlayer, 32, tRow.CivIcon, tRow.CivIconBG, tRow.CivIconShadow, true, true );
		tRow.ClearButton:RegisterCallback( Mouse.eLClick, function() ClearIndicatorsOf( iPlayer, true ); end );
		tRow.HideButton:RegisterCallback( Mouse.eLClick, function() SetSetterHidden( iPlayer, not tHiddenSetters[ iPlayer ] ); end );
		tPanelRows[ iPlayer ] = tRow;
	end
	return tRow;
end

RefreshPanel = function()
	MovePanelUp();
	local bAnyMarks = next( tMarks ) ~= nil or next( tArrows ) ~= nil;
	local bShow = bPanelEnabled and bAnyMarks and not bCityScreenOpen;
	Controls.SpotPanel:SetHide( not bShow );
	if not bShow then
		return;
	end
	for _, tRow in pairs( tPanelRows ) do
		tRow.Row:SetHide( true );
	end
	for _, iPlayer in ipairs( GetPanelPlayers() ) do
		local tRow = GetPanelRow( iPlayer );
		local iSpots, iArrows = CountMarks( iPlayer ), CountArrows( iPlayer );
		local sName = GetPlayerName( iPlayer );
		local bHidden = tHiddenSetters[ iPlayer ] == true;
		tRow.Row:SetHide( false );
		if bHidden then
			tRow.Name:SetText( "[COLOR_GREY]" .. sName .. "[ENDCOLOR]" );
		else
			tRow.Name:SetText( sName );
		end
		tRow.SpotCount:SetText( tostring( iSpots ) );
		tRow.ArrowCount:SetText( tostring( iArrows ) );
		tRow.ClearButton:SetDisabled( iSpots + iArrows == 0 );
		tRow.ClearX:SetColor( iSpots + iArrows == 0 and EYE_HIDDEN_COLOR or EYE_SHOWN_COLOR );
		tRow.ClearButton:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_CLEAR_TT", sName ) );
		tRow.HideEye:SetColor( bHidden and EYE_HIDDEN_COLOR or EYE_SHOWN_COLOR );
		tRow.HideButton:SetToolTipString( Locale.ConvertTextKey( bHidden and "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_SHOW_TT" or "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_HIDE_TT", sName ) );
	end
	Controls.SpotPanelStack:CalculateSize();
	Controls.SpotPanelStack:ReprocessAnchoring();
	Controls.SpotPanel:SetSizeY( Controls.SpotPanelStack:GetSizeY() + PANEL_PAD_Y );
end

LuaEvents.SnowveSettlePlanPanelToggled.Add( function( bEnabled )
	bPanelEnabled = bEnabled;
	RefreshPanel();
end );
-- A teammate may have died since the last refresh
Events.ActivePlayerTurnStart.Add( function() RefreshPanel(); end );

-- One press of G on a tile: the next step of the cycle (see the top of the file).
local function CycleMark( pPlot )
	local iX, iY = pPlot:GetX(), pPlot:GetY();
	local sKey = GetKey( iX, iY );
	local tMark = tMarks[ sKey ];
	local iActive = Game.GetActivePlayer();
	-- A mark you hid (the panel's eye) is not on your screen: the press acts as on an empty tile, so it sets your
	-- own mark there instead of removing one you cannot see
	if tMark ~= nil and not tMark.Visible then
		tMark = nil;
	end
	-- Someone else's mark, or your own once it is stale: the press only clears it
	local iNextTarget = nil;
	if tMark == nil or ( tMark.Setter == iActive and tMark.ActiveUntil ~= nil and os.clock() < tMark.ActiveUntil ) then
		iNextTarget = GetNextTarget( tMark );
	end
	if iNextTarget == nil then
		HideMark( iX, iY );
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_REMOVE", "{SKP-" .. sKey .. "}" );
	elseif tMark == nil and CountMarks( iActive ) >= MAX_OWN_MARKS then
		-- This press would add a mark to the ones you set
		Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_LIMIT", MAX_OWN_MARKS, sMarkKeyText ) );
	else
		ShowMark( iX, iY, iActive, iNextTarget );
		tMarks[ sKey ].ActiveUntil = os.clock() + ACTIVE_SECONDS;
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ADD", "{SKP+" .. sKey .. "," .. iNextTarget .. "}" );
	end
end

-- G pressed and released on the same tile. Arrow ends there: clear those arrows and the tile's mark. Otherwise the cycle.
local function TapTile( pPlot )
	local iX, iY = pPlot:GetX(), pPlot:GetY();
	local tKeys = GetArrowsAt( iX, iY );
	if #tKeys == 0 then
		CycleMark( pPlot );
		return;
	end
	for _, sKey in ipairs( tKeys ) do
		HideArrow( sKey );
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ARROW_REMOVE", "{SKP<" .. sKey .. "}" );
	end
	local sKey = GetKey( iX, iY );
	if tMarks[ sKey ] ~= nil then
		HideMark( iX, iY );
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_REMOVE", "{SKP-" .. sKey .. "}" );
	end
end

-- G pressed on one tile and released on another
local function DrawArrow( pStart, pEnd )
	local iX1, iY1, iX2, iY2 = pStart:GetX(), pStart:GetY(), pEnd:GetX(), pEnd:GetY();
	local sKey = GetArrowKey( iX1, iY1, iX2, iY2 );
	local iActive = Game.GetActivePlayer();
	if tArrows[ sKey ] ~= nil then
		return;
	elseif IsArrowTooLong( iX1, iY1, iX2, iY2 ) then
		Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_ARROW_TOO_LONG", MAX_ARROW_TILES ) );
		return;
	elseif CountArrows( iActive ) >= MAX_OWN_ARROWS then
		Events.GameplayAlertMessage( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_ARROW_LIMIT", MAX_OWN_ARROWS, sMarkKeyText ) );
		return;
	end
	ShowArrow( iX1, iY1, iX2, iY2, iActive );
	SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ARROW_ADD", "{SKP>" .. sKey .. "}" );
end

-- Answer to {SKP?}, split into several lines if there are many marks.
local function SendAllMarks()
	local sData = "";
	for _, tMark in pairs( tMarks ) do
		local sEntry = tMark.X .. "," .. tMark.Y .. "," .. tMark.Setter .. "," .. tMark.Target;
		if sData ~= "" and #sData + #sEntry + 7 > MAX_CODE_LENGTH then
			SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
			sData = "";
		end
		if sData == "" then
			sData = sEntry;
		else
			sData = sData .. ";" .. sEntry;
		end
	end
	if sData ~= "" then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_SYNC", "{SKP=" .. sData .. "}" );
	end
	sData = "";
	for sKey, tArrow in pairs( tArrows ) do
		local sEntry = sKey .. "," .. tArrow.Setter;
		if sData ~= "" and #sData + #sEntry + 7 > MAX_CODE_LENGTH then
			SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ARROW_SYNC", "{SKP#" .. sData .. "}" );
			sData = "";
		end
		if sData == "" then
			sData = sEntry;
		else
			sData = sData .. ";" .. sEntry;
		end
	end
	if sData ~= "" then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_ARROW_SYNC", "{SKP#" .. sData .. "}" );
	end
end

local function OnChat( iFromPlayer, iToPlayer, sText, eTargetType )
	-- The sender already changed its own marks; skip its echo.
	if iFromPlayer == Game.GetActivePlayer() or not IsTeammate( iFromPlayer ) or sText == nil then
		return;
	end
	local sType, sData = string.match( sText, CODE_PATTERN );
	if sType == "+" then
		local sX, sY, sTarget = string.match( sData, "^(%d+),(%d+),?(%d*)$" );
		local iX, iY, iTarget = tonumber( sX ), tonumber( sY ), tonumber( sTarget ) or iFromPlayer;
		if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil and IsTeammate( iTarget ) then
			ShowMark( iX, iY, iFromPlayer, iTarget );
		end
	elseif sType == "-" then
		local sX, sY = string.match( sData, "^(%d+),(%d+)$" );
		local iX, iY = tonumber( sX ), tonumber( sY );
		if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil then
			HideMark( iX, iY );
		end
	elseif sType == "?" then
		SendAllMarks();
	elseif sType == "=" then
		for sEntry in string.gmatch( sData, "[^;]+" ) do
			local sX, sY, sSetter, sTarget = string.match( sEntry, "^(%d+),(%d+),(%d+),?(%d*)$" );
			local iX, iY, iSetter = tonumber( sX ), tonumber( sY ), tonumber( sSetter );
			local iTarget = tonumber( sTarget ) or iSetter;
			if iX ~= nil and Map.GetPlot( iX, iY ) ~= nil and IsTeammate( iSetter ) and IsTeammate( iTarget )
					and tMarks[ GetKey( iX, iY ) ] == nil then
				ShowMark( iX, iY, iSetter, iTarget );
			end
		end
	elseif sType == "*" then
		local iSetter = tonumber( string.match( sData, "^(%d+)$" ) );
		if iSetter ~= nil then
			ClearIndicatorsOf( iSetter, false );
		end
	elseif sType == ">" or sType == "<" then
		local sX1, sY1, sX2, sY2 = string.match( sData, "^(%d+),(%d+),(%d+),(%d+)$" );
		local iX1, iY1, iX2, iY2 = tonumber( sX1 ), tonumber( sY1 ), tonumber( sX2 ), tonumber( sY2 );
		if iX1 ~= nil and Map.GetPlot( iX1, iY1 ) ~= nil and Map.GetPlot( iX2, iY2 ) ~= nil then
			if sType == ">" then
				ShowArrow( iX1, iY1, iX2, iY2, iFromPlayer );
			else
				HideArrow( GetArrowKey( iX1, iY1, iX2, iY2 ) );
			end
		end
	elseif sType == "#" then
		for sEntry in string.gmatch( sData, "[^;]+" ) do
			local sX1, sY1, sX2, sY2, sSetter = string.match( sEntry, "^(%d+),(%d+),(%d+),(%d+),(%d+)$" );
			local iX1, iY1, iX2, iY2 = tonumber( sX1 ), tonumber( sY1 ), tonumber( sX2 ), tonumber( sY2 );
			local iSetter = tonumber( sSetter );
			if iX1 ~= nil and Map.GetPlot( iX1, iY1 ) ~= nil and Map.GetPlot( iX2, iY2 ) ~= nil and IsTeammate( iSetter ) then
				ShowArrow( iX1, iY1, iX2, iY2, iSetter );
			end
		end
	end
end
Events.GameMessageChat.Add( OnChat );

local function OnCityCreated( vHexPos, iPlayer, iCityID )
	if not IsTeammate( iPlayer ) then
		return;
	end
	local pCity = Players[ iPlayer ]:GetCityByID( iCityID );
	if pCity == nil then
		return;
	end
	local iCityX, iCityY = pCity:GetX(), pCity:GetY();
	for _, tMark in pairs( tMarks ) do
		if Map.PlotDistance( iCityX, iCityY, tMark.X, tMark.Y ) <= CITY_CLEAR_DISTANCE then
			HideMark( tMark.X, tMark.Y );
		end
	end
end
Events.SerialEventCityCreated.Add( OnCityCreated );

-- A player who rejoins (or loads a running game) asks the teammates for their marks.
local function OnGameInitComplete()
	MovePanelUp();
	if Game.GetElapsedGameTurns() > 0 then
		SendCode( "TXT_KEY_SNOWVE_SETTLE_PLAN_CHAT_REQUEST", "{SKP?}" );
	end
end
Events.SequenceGameInitComplete.Add( OnGameInitComplete );

Events.SerialEventEnterCityScreen.Add( function() HighlightAllMarks( false ); end );
Events.SerialEventExitCityScreen.Add( function() HighlightAllMarks( true ); end );

-- G goes down: remember the tile. G comes up: same tile -> TapTile, another tile -> DrawArrow.
-- Holding the key repeats KeyDown; only the first one starts the drag. If a KeyUp is ever missed (focus lost while
-- G was held), the next press only ends the old drag, and the press after that works normally.
local function InputHandler( uiMsg, wParam, lParam )
	if iMarkKey == nil or wParam ~= iMarkKey then
		return false;
	end
	-- Modifiers are not checked on release: one may already be up
	if uiMsg == KeyEvents.KeyUp or uiMsg == WM_SYSKEYUP then
		if bKeyHeld then
			bKeyHeld = false;
			HidePreview();
			local pStart = pDragStart;
			pDragStart = nil;
			local pEnd = Map.GetPlot( UI.GetMouseOverHex() );
			if pStart ~= nil and pEnd ~= nil then
				if pStart:GetX() == pEnd:GetX() and pStart:GetY() == pEnd:GetY() then
					TapTile( pStart );
				else
					DrawArrow( pStart, pEnd );
				end
			end
		end
		return false;
	end
	-- Exactly the bound modifiers: with the default plain G, Ctrl+G stays the grid toggle (InGame.lua)
	if ( uiMsg == KeyEvents.KeyDown or uiMsg == WM_SYSKEYDOWN ) and ( UIManager:GetControl() == true ) == bMarkCtrl
		and ( UIManager:GetAlt() == true ) == bMarkAlt and ( UIManager:GetShift() == true ) == bMarkShift then
		if not bKeyHeld then
			bKeyHeld = true;
			pDragStart = Map.GetPlot( UI.GetMouseOverHex() );
		end
		return true;
	end
	return false;
end
ContextPtr:SetInputHandler( InputHandler );

-- Texts that name the Player Indicator key: the panel's column icons and every mark's tooltip
local function RefreshKeyTexts()
	Controls.SpotsHeaderIcon:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_SPOTS_TT", sMarkKeyText ) );
	Controls.ArrowsHeaderIcon:SetToolTipString( Locale.ConvertTextKey( "TXT_KEY_SNOWVE_SETTLE_PLAN_PANEL_ARROWS_TT", sMarkKeyText ) );
	for _, tMark in pairs( tMarks ) do
		ShowMark( tMark.X, tMark.Y, tMark.Setter, tMark.Target );
	end
end

-- The Player Indicator key from the Snowve hotkey screen: sent when that context loads, when the player rebinds it,
-- and in answer to LuaEvents.SnowveHotkeysRequestCustom (sent at the end of this file, for when this context loads last)
LuaEvents.SnowveCustomHotkeyChanged.Add( function( sType, iKey, bCtrl, bAlt, bShift, sText )
	if sType ~= "SNOWVE_PLAYER_INDICATOR" then
		return;
	end
	bCtrl, bAlt, bShift = bCtrl == true, bAlt == true, bShift == true;
	if iKey == iMarkKey and bCtrl == bMarkCtrl and bAlt == bMarkAlt and bShift == bMarkShift then
		return;
	end
	-- A drag in progress would wait forever for the old key to come up
	if bKeyHeld then
		bKeyHeld = false;
		pDragStart = nil;
		HidePreview();
	end
	iMarkKey = iKey;
	bMarkCtrl, bMarkAlt, bMarkShift = bCtrl, bAlt, bShift;
	sMarkKeyText = sText or "--";
	RefreshKeyTexts();
end );

-- While G is held, the preview arrow follows the mouse from tile to tile.
ContextPtr:SetUpdate( function()
	if not bKeyHeld or pDragStart == nil then
		return;
	end
	local pPlot = Map.GetPlot( UI.GetMouseOverHex() );
	if pPlot == nil then
		return;
	end
	local iX, iY = pPlot:GetX(), pPlot:GetY();
	local sEnd = GetKey( iX, iY );
	if sEnd == sPreviewEnd then
		return;
	end
	HidePreview();
	if ( iX ~= pDragStart:GetX() or iY ~= pDragStart:GetY() ) and not IsArrowTooLong( pDragStart:GetX(), pDragStart:GetY(), iX, iY ) then
		tPreview = BuildGraphic( pDragStart:GetX(), pDragStart:GetY(), iX, iY, Game.GetActivePlayer(), ARROW_PREVIEW_ALPHA );
	end
	sPreviewEnd = sEnd;
end );
RefreshPanel();
RefreshKeyTexts();
LuaEvents.SnowveHotkeysRequestCustom();
