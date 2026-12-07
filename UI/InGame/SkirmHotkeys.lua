-------------------------------------------------
-- Skirm Hotkeys
--
-- In-game hotkey manager, ported from Snowve (upstream megawac1/snowve, UI/SnowveHotkeys.lua), which ported it from
-- Lekmod's OptionsMenu hotkey tab (EnormousApplePie/Lekmod, ImmoSS) as its own context so no UI file that EUI or
-- the base game also ships has to be overridden.
--
-- Rebinding goes through the DLL (INGAME_HOTKEY_MANAGER): PreGame.SetLeaderKey
-- with the top 4 bits of the player index set to 0001 updates one action's
-- hotkey in memory. Nothing is written to the game database, so the DB still
-- holds the defaults and Reset reads them straight from GameInfo.
--
-- Bindings are saved per user in the "SkirmHotkeyManager" user data, keyed
-- by category and action Type so they survive ID changes. Lekmod and Snowve
-- use their own stores ("IngameHotkeyManager", "SnowveHotkeyManager").
--
-- Loaded from InGame.lua. Saved bindings are applied when the context loads;
-- the screen is opened by LuaEvents.SkirmHotkeysOpen (button in the map options panel, MiniMapPanel).
--
-- Mod actions (CUSTOM_CAT, listed first as "Malros"): keys that another Skirm context reads itself, which the
-- DLL knows nothing about. Saved in the same store (hk_Skirm_<Type>); applying one sends
-- LuaEvents.SkirmCustomHotkeyChanged( Type, virtual key code (nil when unbound), ctrl, alt, shift, display text )
-- instead of calling the DLL. All of them are sent when this context loads and again on
-- LuaEvents.SkirmHotkeysRequestCustom, which a listener calls when it loads, so load order does not matter.
--   SKIRM_PLAYER_INDICATOR    city spot marks and arrows (UI/InGame/SkirmSettlePlans.lua), G by default
--   SKIRM_DISMISS_ALL         dismiss all notifications (UI/InGame/SkirmDismissAll.lua), Shift+D by default
--   SKIRM_UNIT_LIST           open or close the unit list (UI/InGame/SkirmUnitListKey.lua), Shift+F3 by default
--   SKIRM_TRAINING_PLANS      open or close the training plans (UI/Popups/AutoPromo/SkirmAutoPromoPopup.lua), Shift+T by default
--
-- Clash warning: confirming a key, or resetting an action to its default, when another action already has that key
-- (with the same modifiers) opens ClashPopup, which names the others and asks before binding (FindClashes).
-------------------------------------------------
include( "IconSupport" );

local g_HotkeyData = Modding.OpenUserData( "SkirmHotkeyManager", 1 );
local STORE_PREFIX = "hk_";
local SHOW_HIDDEN_KEY = "bShowHiddenActions";

-- Index = ActionSubTypes value in the DLL (ACTIONSUBTYPE_INTERFACEMODE = 0, ...)
local Categories = { [0] = "InterfaceModes", "Commands", "Builds", "UnitPromotions", "Specialists", "Controls", "Automates", "Missions" };
-- Not shown in the screen (same as Lekmod)
local HiddenCategories = { Specialists = true, Automates = true };

local CategoryText = {
	InterfaceModes = "TXT_KEY_SKIRM_HOTKEYS_CAT_INTERFACEMODES",
	Commands = "TXT_KEY_SKIRM_HOTKEYS_CAT_COMMANDS",
	Builds = "TXT_KEY_SKIRM_HOTKEYS_CAT_BUILDS",
	UnitPromotions = "TXT_KEY_SKIRM_HOTKEYS_CAT_UNITPROMOTIONS",
	Controls = "TXT_KEY_SKIRM_HOTKEYS_CAT_CONTROLS",
	Missions = "TXT_KEY_SKIRM_HOTKEYS_CAT_MISSIONS",
	Skirm = "TXT_KEY_SKIRM_HOTKEYS_CAT_SKIRM",
};

-- Mod actions (see the header). 8 is past the DLL's ActionSubTypes; ApplyHotkey never sends this category there.
-- Rows look like database rows (ID, Type, Description, Help, HotKey, CtrlDown, AltDown, ShiftDown), keyed by ID.
local CUSTOM_CAT = 8;
local CUSTOM_CATEGORY = "Skirm";
local g_CustomActions = {
	[0] = { ID = 0, Type = "SKIRM_PLAYER_INDICATOR", Description = "TXT_KEY_SKIRM_HOTKEYS_PLAYER_INDICATOR", Help = "TXT_KEY_SKIRM_HOTKEYS_PLAYER_INDICATOR_HELP",
		HotKey = "KB_G", CtrlDown = false, AltDown = false, ShiftDown = false, IconTexture = "SkirmPanelIcons.dds" },
	[1] = { ID = 1, Type = "SKIRM_DISMISS_ALL", Description = "TXT_KEY_SKIRM_HOTKEYS_DISMISS_ALL", Help = "TXT_KEY_SKIRM_HOTKEYS_DISMISS_ALL_HELP",
		HotKey = "KB_D", CtrlDown = false, AltDown = false, ShiftDown = true },
	[2] = { ID = 2, Type = "SKIRM_UNIT_LIST", Description = "TXT_KEY_SKIRM_HOTKEYS_UNIT_LIST", Help = "TXT_KEY_SKIRM_HOTKEYS_UNIT_LIST_HELP",
		HotKey = "KB_F3", CtrlDown = false, AltDown = false, ShiftDown = true },
	[3] = { ID = 3, Type = "SKIRM_TRAINING_PLANS", Description = "TXT_KEY_SKIRM_HOTKEYS_TRAINING_PLANS", Help = "TXT_KEY_SKIRM_HOTKEYS_TRAINING_PLANS_HELP",
		HotKey = "KB_T", CtrlDown = false, AltDown = false, ShiftDown = true },
};

-- Names shown in this screen for actions whose database name is missing or misleading (Snowve renames them in its
-- CIV5Controls.xml; skirm keeps the game's tables, so only this screen uses the better names)
local g_NameOverrides = {
	MISSION_SWAP_UNITS = "TXT_KEY_SKIRM_HOTKEYS_MISSION_SWAP_UNITS",
	MISSION_AIR_SWEEP = "TXT_KEY_SKIRM_HOTKEYS_MISSION_AIR_SWEEP",
	MISSION_REBASE = "TXT_KEY_SKIRM_HOTKEYS_MISSION_REBASE",
	MISSION_RANGE_ATTACK = "TXT_KEY_SKIRM_HOTKEYS_MISSION_RANGE_ATTACK",
	MISSION_LEAD = "TXT_KEY_SKIRM_HOTKEYS_MISSION_LEAD",
	MISSION_DIE_ANIMATION = "TXT_KEY_SKIRM_HOTKEYS_MISSION_DIE_ANIMATION",
	CONTROL_CIVILOPEDIA = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_CIVILOPEDIA",
	CONTROL_FOREIGN_SCREEN = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_DIPLOMACY",
	CONTROL_MILITARY_SCREEN = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_MILITARY",
	CONTROL_TECH_CHOOSER = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_TECH_TREE",
	CONTROL_TURN_LOG = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_NOTIFICATION_LOG",
	CONTROL_DOMESTIC_SCREEN = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_ECONOMIC",
	CONTROL_VICTORY_SCREEN = "TXT_KEY_SKIRM_HOTKEYS_CONTROL_VICTORY",
};

local function CategoryName( cat )
	if cat == CUSTOM_CAT then
		return CUSTOM_CATEGORY;
	end
	return Categories[cat];
end

-- The action's row (a GameInfo row, or one of g_CustomActions) by ID or by Type
local function GetActionRow( cat, id )
	if cat == CUSTOM_CAT then
		if type( id ) == "string" then
			for _, row in pairs( g_CustomActions ) do
				if row.Type == id then
					return row;
				end
			end
			return nil;
		end
		return g_CustomActions[id];
	end
	local category = Categories[cat];
	return category and GameInfo[category][id];
end

-- Every category, mod actions first
local function GetCategoryList()
	local cats = { CUSTOM_CAT };
	for cat = 0, #Categories do
		table.insert( cats, cat );
	end
	return cats;
end

local function GetActionRows( cat )
	local rows = {};
	if cat == CUSTOM_CAT then
		for _, row in pairs( g_CustomActions ) do
			table.insert( rows, row );
		end
	else
		for row in GameInfo[Categories[cat]]() do
			table.insert( rows, row );
		end
	end
	return rows;
end

-- Plain text: some descriptions carry their own color (e.g. unique improvements) for other screens
local function ActionName( row )
	local name = Locale.ConvertTextKey( g_NameOverrides[row.Type] or row.Description or row.Type or "??" );
	return ( string.gsub( string.gsub( name, "%[COLOR_[%w_]+%]", "" ), "%[ENDCOLOR%]", "" ) );
end

local IsHiddenAction;	-- defined with the list below; FindClashes needs it first

local g_StackChildren = {};		-- [cat][id] = KeyEntry instance
local g_CategoryStacks = {};	-- [cat] = CategoryStackInstance
local g_CurrentEditable = nil;	-- KeyEntry instance being edited
local g_ListenInput = false;
local g_InputSeq = { false, false, false, "" };	-- ctrl, alt, shift, KB_ key name
local g_bShowHidden = ( g_HotkeyData.GetValue( SHOW_HIDDEN_KEY ) == 1 );

-- Map from the game's KB_ hotkey names to { virtual key code, VK name, display text }
-- Keys the DLL can't map to a key code are left empty, so the screen never captures them
local g_KeyMap = {
	KB_MOUSE_LBUTTON = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_MOUSE_RBUTTON = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_CANCEL = {},
	KB_MOUSE_MIDDLEBUTTON = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_MOUSE_XBUTTON1 = {}, --//not used
	KB_MOUSE_XBUTTON2 = {}, --//not used
	KB_UNUSED_07 = {}, --//not used
	KB_BACKSPACE = {8, "VK_BACK", "Backspace"},
	KB_TAB = {9, "VK_TAB", "TAB"},
	KB_UNUSED_0A = {},
	KB_UNUSED_0B = {},
	KB_CLEAR = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_RETURN = {13, "VK_RETURN", "Enter"},
	KB_UNUSED_0E = {},
	KB_UNUSED_0F = {},
	KB_SHIFT = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_CTRL = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_ALT = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_PAUSE = {19, "VK_PAUSE", "Pause Break"},
	KB_CAPSLOCK = {20, "VK_CAPITAL", "Caps Lock"},
	KB_KANA = {}, --//language key
	KB_UNUSED_16 = {},
	KB_JUNJA = {}, --//Language key
	KB_FINAL = {}, --//Language key
	KB_HANJA = {},  --//Language key
	KB_UNUSED_1A = {},
	KB_ESCAPE = {27, "VK_ESCAPE", "Esc"},
	KB_CONVERT = {}, --//language key
	KB_NONCONVERT = {}, --//language key
	KB_ACCEPT = {}, --//language key
	KB_MODECHANGE = {}, --//language key
	KB_SPACE = {32, "VK_SPACE", "Spacebar"},
	KB_PGUP = {33, "VK_PRIOR", "Page Up"},
	KB_PGDN = {34, "VK_NEXT", "Page Down"},
	KB_END = {35, "VK_END", "End"},
	KB_HOME = {36, "VK_HOME", "Home"},
	KB_LEFT = {37, "VK_LEFT", "Left Arrow"},
	KB_UP = {38, "VK_UP", "Up Arrow"},
	KB_RIGHT = {39, "VK_RIGHT", "Right Arrow"},
	KB_DOWN = {40, "VK_DOWN", "Down Arrow"},
	KB_SELECT = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_PRINT = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_EXECUTE = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_PRINTSCRN = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_INSERT = {45, "VK_INSERT", "Insert"},
	KB_DELETE = {46, "VK_DELETE", "Delete"},
	KB_HELP = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_0 = {48, "0", "0"},
	KB_1 = {49, "1", "1"},
	KB_2 = {50, "2", "2"},
	KB_3 = {51, "3", "3"},
	KB_4 = {52, "4", "4"},
	KB_5 = {53, "5", "5"},
	KB_6 = {54, "6", "6"},
	KB_7 = {55, "7", "7"},
	KB_8 = {56, "8", "8"},
	KB_9 = {57, "9", "9"},
	KB_UNUSED_3A = {},
	KB_UNUSED_3B = {},
	KB_UNUSED_3C = {},
	KB_UNUSED_3D = {},
	KB_UNUSED_3E = {},
	KB_UNUSED_3F = {},
	KB_UNUSED_40 = {},
	KB_A = {65, "A", "A"},
	KB_B = {66, "B", "B"},
	KB_C = {67, "C", "C"},
	KB_D = {68, "D", "D"},
	KB_E = {69, "E", "E"},
	KB_F = {70, "F", "F"},
	KB_G = {71, "G", "G"},
	KB_H = {72, "H", "H"},
	KB_I = {73, "I", "I"},
	KB_J = {74, "J", "J"},
	KB_K = {75, "K", "K"},
	KB_L = {76, "L", "L"},
	KB_M = {77, "M", "M"},
	KB_N = {78, "N", "N"},
	KB_O = {79, "O", "O"},
	KB_P = {80, "P", "P"},
	KB_Q = {81, "Q", "Q"},
	KB_R = {82, "R", "R"},
	KB_S = {83, "S", "S"},
	KB_T = {84, "T", "T"},
	KB_U = {85, "U", "U"},
	KB_V = {86, "V", "V"},
	KB_W = {87, "W", "W"},
	KB_X = {88, "X", "X"},
	KB_Y = {89, "Y", "Y"},
	KB_Z = {90, "Z", "Z"},
	KB_LWIN = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_RWIN = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_APPS = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_UNUSED_5E = {},
	KB_SLEEP = {},
	KB_NUMPAD0 = {96, "VK_NUMPAD0", "NUMPAD 0"},
	KB_NUMPAD1 = {97, "VK_NUMPAD1", "NUMPAD 1"},
	KB_NUMPAD2 = {98, "VK_NUMPAD2", "NUMPAD 2"},
	KB_NUMPAD3 = {99, "VK_NUMPAD3", "NUMPAD 3"},
	KB_NUMPAD4 = {100, "VK_NUMPAD4", "NUMPAD 4"},
	KB_NUMPAD5 = {101, "VK_NUMPAD5", "NUMPAD 5"},
	KB_NUMPAD6 = {102, "VK_NUMPAD6", "NUMPAD 6"},
	KB_NUMPAD7 = {103, "VK_NUMPAD7", "NUMPAD 7"},
	KB_NUMPAD8 = {104, "VK_NUMPAD8", "NUMPAD 8"},
	KB_NUMPAD9 = {105, "VK_NUMPAD9", "NUMPAD 9"},
	KB_NUMPADSTAR = {106, "VK_MULTIPLY", "NUMPAD *"},
	KB_NUMPADPLUS = {107, "VK_ADD", "NUMPAD +"},
	KB_SEPERATOR = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_NUMPADMINUS = {109, "VK_SUBTRACT", "NUMPAD -"},
	KB_NUMPADPERIOD = {110, "VK_DECIMAL", "[COLOR_GREY]NUMPAD ."},
	KB_NUMPADSLASH = {111, "VK_DIVIDE", "[COLOR_GREY]NUMPAD /"},
	KB_F1 = {112, "VK_F1", "F1"},
	KB_F2 = {113, "VK_F2", "F2"},
	KB_F3 = {114, "VK_F3", "F3"},
	KB_F4 = {115, "VK_F4", "F4"},
	KB_F5 = {116, "VK_F5", "F5"},
	KB_F6 = {117, "VK_F6", "F6"},
	KB_F7 = {118, "VK_F7", "F7"},
	KB_F8 = {119, "VK_F8", "F8"},
	KB_F9 = {120, "VK_F9", "F9"},
	KB_F10 = {121, "VK_F10", "F10"},
	KB_F11 = {122, "VK_F11", "F11"},
	KB_F12 = {123, "VK_F12", "F12"},
	KB_F13 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F14 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F15 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F16 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F17 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F18 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F19 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F20 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F21 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F22 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F23 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_F24 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_UNUSED_88 = {},
	KB_UNUSED_89 = {},
	KB_UNUSED_8A = {},
	KB_UNUSED_8B = {},
	KB_UNUSED_8C = {},
	KB_UNUSED_8D = {},
	KB_UNUSED_8E = {},
	KB_UNUSED_8F = {},
	KB_NUMLOCK = {144, "VK_NUMLOCK", "Num Lock"},
	KB_SCROLL = {145, "VK_SCROLL", "Scroll Lock"},
	KB_UNUSED_92_OEM = {},
	KB_UNUSED_93_OEM = {},
	KB_UNUSED_94_OEM = {},
	KB_UNUSED_95_OEM = {},
	KB_UNUSED_96_OEM = {},
	KB_UNUSED_97 = {},
	KB_UNUSED_98 = {},
	KB_UNUSED_99 = {},
	KB_UNUSED_9A = {},
	KB_UNUSED_9B = {},
	KB_UNUSED_9C = {},
	KB_UNUSED_9D = {},
	KB_UNUSED_9E = {},
	KB_UNUSED_9F = {},
	KB_LSHIFT = {160, "VK_LSHIFT", "[COLOR_GREY]L SHIFT"},
	KB_RSHIFT = {161, "VK_RSHIFT", "[COLOR_GREY]R SHIFT"},
	KB_LCTRL = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_RCTRL = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_LMENU = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_RMENU = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_BACK = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_FORWARD = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_REFRESH = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_STOP = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_SEARCH = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_FAVORITES = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_BROWSER_HOME = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_VOLUME_MUTE = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_VOLUMEDOWN = {174, "VK_VOLUME_DOWN", "VOLUME DOWN"},
	KB_VOLUMEUP = {175, "VK_VOLUME_UP", "VOLUME UP"},
	KB_MEDIA_NEXT_TRACK = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_MEDIA_PREV_TRACK = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_MEDIA_STOP = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_MEDIA_PLAY = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_LAUNCH_MAIL = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_LAUNCH_MEDIA_SELECT = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_LAUNCH_APP1 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_LAUNCH_APP2 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound
	KB_UNUSED_B8 = {},
	KB_UNUSED_B9 = {},
	KB_SEMICOLON = {186, "VK_OEM_1", ";"}, --//semicolon for US keyboards
	KB_EQUALS = {187, "VK_OEM_PLUS", "="}, --//plus key in US
	KB_COMMA = {188, "VK_OEM_COMMA", ","}, --//comma key in US
	KB_MINUS = {189, "VK_OEM_MINUS", "-"}, --//minus key in US
	KB_PERIOD = {190, "VK_OEM_PERIOD", "."}, --//period key in US
	KB_SLASH = {191, "VK_OEM_2", "/"}, --//question mark key in US
	KB_GRAVE = {192, "VK_OEM_3", "~"}, --//tidle key in US

	KB_LBRACKET = {219, "VK_OEM_4", "{"}, --//left bracket
	KB_BACKSLASH = {220, "VK_OEM_5", "\\"}, --//backslash
	KB_RBRACKET = {221, "VK_OEM_6", "}"}, --//right bracket
	KB_APOSTROPHE = {222, "VK_OEM_7", "\'"}, --//quotation key
	KB_OEM_8 = {}, --//not in the DLL's key table (CvHotKeyInfo::GetHotKeyInt), so it can't be bound

	KB_LASTINPUT = {},
};

-------------------------------------------------
-- Display
-------------------------------------------------
local function KeySequenceToString( key, bCtrl, bAlt, bShift )
	local str = "";
	if bCtrl then
		str = str .. "Ctrl + ";
	end
	if bAlt then
		str = str .. "Alt + ";
	end
	if bShift then
		str = str .. "Shift + ";
	end
	local keyText = key and g_KeyMap[key] and g_KeyMap[key][3];
	return str .. ( keyText or "--" );
end

local function HotkeyToString( HK )
	return KeySequenceToString( HK.HotKey, HK.CtrlDown, HK.AltDown, HK.ShiftDown );
end

-------------------------------------------------
-- Defaults and saved bindings
-------------------------------------------------
-- The game database is never changed, so GameInfo always has the default
local function GetDefaultHotkey( cat, id )
	local row = GetActionRow( cat, id );
	if row == nil then
		return {};
	end
	return { HotKey = row.HotKey, CtrlDown = row.CtrlDown == true, AltDown = row.AltDown == true, ShiftDown = row.ShiftDown == true };
end

local function StoreName( cat, actionType )
	return STORE_PREFIX .. CategoryName( cat ) .. "_" .. actionType;
end

-- Value format: KEY|ctrl|alt|shift, e.g. "KB_F|1|0|0"
local function EncodeHotkey( key, bCtrl, bAlt, bShift )
	return string.format( "%s|%d|%d|%d", key or "", bCtrl and 1 or 0, bAlt and 1 or 0, bShift and 1 or 0 );
end

local function DecodeHotkey( value )
	if type( value ) ~= "string" then
		return nil;
	end
	local key, ctrl, alt, shift = string.match( value, "^([^|]*)|(%d)|(%d)|(%d)$" );
	if ctrl == nil then
		return nil;
	end
	return { HotKey = key, CtrlDown = ctrl == "1", AltDown = alt == "1", ShiftDown = shift == "1" };
end

-- returns cat, actionType for a store name, or nil
local function ParseStoreName( name )
	local customPrefix = STORE_PREFIX .. CUSTOM_CATEGORY .. "_";
	if string.sub( name, 1, #customPrefix ) == customPrefix then
		return CUSTOM_CAT, string.sub( name, #customPrefix + 1 );
	end
	for cat, category in pairs( Categories ) do
		local prefix = STORE_PREFIX .. category .. "_";
		if string.sub( name, 1, #prefix ) == prefix then
			return cat, string.sub( name, #prefix + 1 );
		end
	end
	return nil;
end

local function GetSavedHotkey( cat, id )
	local row = GetActionRow( cat, id );
	if row == nil then
		return nil;
	end
	return DecodeHotkey( g_HotkeyData.GetValue( StoreName( cat, row.Type ) ) );
end

local function GetHotkey( cat, id )
	return GetSavedHotkey( cat, id ) or GetDefaultHotkey( cat, id );
end

local function SaveHotkey( cat, id, HK )
	local row = GetActionRow( cat, id );
	if row ~= nil then
		g_HotkeyData.SetValue( StoreName( cat, row.Type ), EncodeHotkey( HK.HotKey, HK.CtrlDown, HK.AltDown, HK.ShiftDown ) );
	end
end

local function DeleteSavedHotkey( name )
	for _ in g_HotkeyData.Query( string.format( "DELETE FROM SimpleValues WHERE Name = '%s'", string.gsub( name, "'", "''" ) ) ) do
	end
end

-- Pack the arguments into one integer and send them to the DLL through PreGame.SetLeaderKey:
-- bits 28-31 = 0001 (hotkey channel), 24-27 = category, 8-23 = action ID, 6 = Ctrl, 5 = Alt, 4 = Shift
local function ApplyHotkey( cat, id, HK )
	if cat == CUSTOM_CAT then
		local row = g_CustomActions[id];
		if row ~= nil then
			local keyInfo = HK.HotKey and g_KeyMap[HK.HotKey];
			LuaEvents.SkirmCustomHotkeyChanged( row.Type, keyInfo and keyInfo[1], HK.CtrlDown == true, HK.AltDown == true, HK.ShiftDown == true, HotkeyToString( HK ) );
		end
		return;
	end
	if cat < 0 or cat > 15 or id < 0 or id > 65535 then
		print( "SkirmHotkeys: action out of range", cat, id );
		return;
	end
	local packed = ( 2 ^ 28 ) + ( cat * 2 ^ 24 ) + ( id * 2 ^ 8 ) + ( ( HK.CtrlDown and 1 or 0 ) * 2 ^ 6 ) + ( ( HK.AltDown and 1 or 0 ) * 2 ^ 5 ) + ( ( HK.ShiftDown and 1 or 0 ) * 2 ^ 4 );
	PreGame.SetLeaderKey( packed, HK.HotKey or "" );
end

-- Send every saved binding to the DLL
local function ApplySavedHotkeys()
	local applied = 0;
	for row in g_HotkeyData.Query( "SELECT Name, Value FROM SimpleValues WHERE Name LIKE '" .. STORE_PREFIX .. "%'" ) do
		local cat, actionType = ParseStoreName( row.Name );
		local HK = DecodeHotkey( row.Value );
		local info = cat and GetActionRow( cat, actionType );
		if info ~= nil and HK ~= nil then
			ApplyHotkey( cat, info.ID, HK );
			applied = applied + 1;
		end
	end
	print( string.format( "SkirmHotkeys: applied %d saved binding(s)", applied ) );
end

-- Send every mod action's binding, saved or default, to the contexts that read it
local function SendCustomHotkeys()
	for id in pairs( g_CustomActions ) do
		ApplyHotkey( CUSTOM_CAT, id, GetHotkey( CUSTOM_CAT, id ) );
	end
end
LuaEvents.SkirmHotkeysRequestCustom.Add( SendCustomHotkeys );

-------------------------------------------------
-- Linked actions
-------------------------------------------------
-- Actions that share one key and are never available at the same time.
-- Rebinding or resetting one of them moves the rest of its group too.
local g_LinkedGroups = {
	-- F: a unit can sleep, fortify or garrison, and the same key wakes it again
	{ { 7, "MISSION_SLEEP" }, { 7, "MISSION_FORTIFY" }, { 7, "MISSION_GARRISON" }, { 1, "COMMAND_WAKE" } },
};

-- Builds that show the same name with the same default key are one action
-- for different civs or units (e.g. the Fishing Boats variants)
do
	local byName = {};
	for row in GameInfo.Builds() do
		if row.HotKey ~= nil and row.Description ~= nil then
			local name = row.Description .. "|" .. EncodeHotkey( row.HotKey, row.CtrlDown, row.AltDown, row.ShiftDown );
			byName[name] = byName[name] or {};
			table.insert( byName[name], { 2, row.Type } );
		end
	end
	for _, group in pairs( byName ) do
		if #group > 1 then
			table.insert( g_LinkedGroups, group );
		end
	end
end

local g_LinkedActions = {};		-- [cat][id] = list of { cat, id }, including itself
for _, group in ipairs( g_LinkedGroups ) do
	local members = {};
	for _, member in ipairs( group ) do
		local row = GameInfo[Categories[member[1]]][member[2]];
		if row ~= nil then
			table.insert( members, { member[1], row.ID } );
		end
	end
	for _, member in ipairs( members ) do
		g_LinkedActions[member[1]] = g_LinkedActions[member[1]] or {};
		g_LinkedActions[member[1]][member[2]] = members;
	end
end

local function GetLinkedActions( cat, id )
	return ( g_LinkedActions[cat] and g_LinkedActions[cat][id] ) or { { cat, id } };
end

local function ShowEntryHotkey( cat, id, HK )
	local entry = g_StackChildren[cat] and g_StackChildren[cat][id];
	if entry ~= nil then
		entry.HotkeyEditFrontLabel:SetText( HotkeyToString( HK ) );
	end
end

-------------------------------------------------
-- Clash warning
-------------------------------------------------
local function SameHotkey( a, b )
	return a.HotKey == b.HotKey and ( a.CtrlDown == true ) == ( b.CtrlDown == true ) and ( a.AltDown == true ) == ( b.AltDown == true )
		and ( a.ShiftDown == true ) == ( b.ShiftDown == true );
end

-- Names of the other actions that already have HK, the key cat/id is about to get. Left out: no clash when cat/id
-- already has HK, or HK is no key; its linked actions (they move with it); actions hidden from the list (internal ones,
-- promotions no unit can choose); and an action whose default is HK when HK is cat/id's default too, since the game
-- ships those on one key on purpose (never available together, e.g. a Worker's build and a warship's mission).
local MAX_CLASH_NAMES = 6;
local function FindClashes( cat, id, HK )
	local names = {};
	if HK.HotKey == nil or HK.HotKey == "" or SameHotkey( GetHotkey( cat, id ), HK ) then
		return names;
	end
	local skip = {};
	for _, member in ipairs( GetLinkedActions( cat, id ) ) do
		skip[member[1] .. ":" .. member[2]] = true;
	end
	local bToDefault = SameHotkey( GetDefaultHotkey( cat, id ), HK );
	-- One query instead of one per action
	local saved = {};
	for row in g_HotkeyData.Query( "SELECT Name, Value FROM SimpleValues WHERE Name LIKE '" .. STORE_PREFIX .. "%'" ) do
		saved[row.Name] = DecodeHotkey( row.Value );
	end
	local seen = {};
	for _, c in ipairs( GetCategoryList() ) do
		local category = CategoryName( c );
		for _, row in ipairs( GetActionRows( c ) ) do
			if not skip[c .. ":" .. row.ID] and not IsHiddenAction( category, row ) then
				local default = GetDefaultHotkey( c, row.ID );
				local current = saved[StoreName( c, row.Type )] or default;
				if SameHotkey( current, HK ) and not ( bToDefault and SameHotkey( default, HK ) ) then
					local name = ActionName( row );
					if not seen[name] then
						seen[name] = true;
						table.insert( names, name );
					end
				end
			end
		end
	end
	return names;
end

local g_ClashYes, g_ClashNo = nil, nil;	-- what Yes and No do

local function ShowClashWarning( cat, id, HK, clashes, fnYes, fnNo )
	local shown = {};
	for i = 1, math.min( #clashes, MAX_CLASH_NAMES ) do
		shown[i] = clashes[i];
	end
	local list = table.concat( shown, ", " );
	if #clashes > MAX_CLASH_NAMES then
		list = list .. " " .. Locale.ConvertTextKey( "TXT_KEY_SKIRM_HOTKEYS_CLASH_MORE", #clashes - MAX_CLASH_NAMES );
	end
	Controls.ClashText:SetText( Locale.ConvertTextKey( "TXT_KEY_SKIRM_HOTKEYS_CLASH", HotkeyToString( HK ), list, ActionName( GetActionRow( cat, id ) ) ) );
	g_ClashYes, g_ClashNo = fnYes, fnNo;
	Controls.ClashPopup:SetHide( false );
end

local function CloseClashWarning( bYes )
	local fn = bYes and g_ClashYes or g_ClashNo;
	g_ClashYes, g_ClashNo = nil, nil;
	Controls.ClashPopup:SetHide( true );
	if fn ~= nil then
		fn();
	end
end
Controls.ClashYes:RegisterCallback( Mouse.eLClick, function() CloseClashWarning( true ); end );
Controls.ClashNo:RegisterCallback( Mouse.eLClick, function() CloseClashWarning( false ); end );

-- Closing the screen drops the question: nothing is bound
local function DropClashWarning()
	g_ClashYes, g_ClashNo = nil, nil;
	Controls.ClashPopup:SetHide( true );
end

-------------------------------------------------
-- Editing
-------------------------------------------------
local function ShowEntryIdle( entry, HK )
	entry.HotkeyEditFrontLabel:SetText( HotkeyToString( HK ) );
	entry.HotkeyEditButtonsBox:SetHide( true );
	entry.HotkeyOuterBox:SetColorVal( 255/255, 255/255, 200/255, 255/255 );	-- COLOR_BEIGE
end

local function StopEditing()
	g_ListenInput = false;
	if g_CurrentEditable ~= nil then
		local cat = g_CurrentEditable.HotkeyEditButton:GetVoid1();
		local id = g_CurrentEditable.HotkeyEditButton:GetVoid2();
		ShowEntryIdle( g_CurrentEditable, GetHotkey( cat, id ) );
		g_CurrentEditable = nil;
	end
end

function OnHotkeyEditMode( cat, id )
	StopEditing();
	g_InputSeq = { false, false, false, "" };
	local entry = g_StackChildren[cat][id];
	entry.HotkeyEditFrontLabel:LocalizeAndSetText( "TXT_KEY_SKIRM_HOTKEYS_EDIT_MODE" );
	entry.HotkeyEditButtonsBox:SetHide( false );
	entry.HotkeyOuterBox:SetColorVal( 231/255, 213/255, 0/255, 255/255 );	-- COLOR_YIELD_GOLD
	g_CurrentEditable = entry;
	g_ListenInput = true;
end

local function ApplyEdit( cat, id, HK )
	for _, member in ipairs( GetLinkedActions( cat, id ) ) do
		ApplyHotkey( member[1], member[2], HK );
		SaveHotkey( member[1], member[2], HK );
		ShowEntryHotkey( member[1], member[2], HK );
	end
	if g_CurrentEditable ~= nil then
		ShowEntryIdle( g_CurrentEditable, HK );
		g_CurrentEditable = nil;
	end
end

function OnConfirmEditClick( cat, id )
	g_ListenInput = false;
	if g_CurrentEditable ~= nil then
		local HK = { HotKey = g_InputSeq[4], CtrlDown = g_InputSeq[1], AltDown = g_InputSeq[2], ShiftDown = g_InputSeq[3] };
		local clashes = FindClashes( cat, id, HK );
		if #clashes == 0 then
			ApplyEdit( cat, id, HK );
		else
			-- No: back to waiting for a key
			ShowClashWarning( cat, id, HK, clashes, function() ApplyEdit( cat, id, HK ); end, function() OnHotkeyEditMode( cat, id ); end );
		end
	end
end

function OnCancelEditClick( cat, id )
	StopEditing();
end

local function ApplyReset( cat, id )
	for _, member in ipairs( GetLinkedActions( cat, id ) ) do
		local row = GetActionRow( member[1], member[2] );
		if row ~= nil then
			DeleteSavedHotkey( StoreName( member[1], row.Type ) );
		end
		local memberHK = GetDefaultHotkey( member[1], member[2] );
		ApplyHotkey( member[1], member[2], memberHK );
		ShowEntryHotkey( member[1], member[2], memberHK );
	end
	local HK = GetDefaultHotkey( cat, id );
	if g_CurrentEditable ~= nil then
		ShowEntryIdle( g_CurrentEditable, HK );
		g_CurrentEditable = nil;
	end
end

function OnResetHotkeyClick( cat, id )
	g_ListenInput = false;
	local HK = GetDefaultHotkey( cat, id );
	local clashes = FindClashes( cat, id, HK );
	if #clashes == 0 then
		ApplyReset( cat, id );
	else
		ShowClashWarning( cat, id, HK, clashes, function() ApplyReset( cat, id ); end, StopEditing );
	end
end

function OnResetAllHotkeysClick()
	StopEditing();
	local names = {};
	for row in g_HotkeyData.Query( "SELECT Name FROM SimpleValues WHERE Name LIKE '" .. STORE_PREFIX .. "%'" ) do
		table.insert( names, row.Name );
	end
	for _, name in ipairs( names ) do
		DeleteSavedHotkey( name );
		local cat, actionType = ParseStoreName( name );
		local info = cat and GetActionRow( cat, actionType );
		if info ~= nil then
			local HK = GetDefaultHotkey( cat, info.ID );
			ApplyHotkey( cat, info.ID, HK );
			if g_StackChildren[cat] ~= nil and g_StackChildren[cat][info.ID] ~= nil then
				ShowEntryIdle( g_StackChildren[cat][info.ID], HK );
			end
		end
	end
	Controls.ConfirmResetAllHotkeysPopup:SetHide( true );
end
Controls.ResetAllHotkeysButton:RegisterCallback( Mouse.eLClick, function()
	StopEditing();
	Controls.ConfirmResetAllHotkeysPopup:SetHide( false );
end );
Controls.ConfirmResetAllHotkeysYes:RegisterCallback( Mouse.eLClick, OnResetAllHotkeysClick );
Controls.ConfirmResetAllHotkeysNo:RegisterCallback( Mouse.eLClick, function()
	Controls.ConfirmResetAllHotkeysPopup:SetHide( true );
end );

-------------------------------------------------
-- List
-------------------------------------------------
-- Promotions with no UnitPromotions_UnitCombats row can never be picked on level-up
-- (the DLL checks the unit's combat class), so they are only ever granted for free
local g_ChoosablePromotions = {};
for row in GameInfo.UnitPromotions_UnitCombats() do
	g_ChoosablePromotions[row.PromotionType] = true;
end

-- Hidden from this list regardless of what the database says
local g_UnlistedActions = {
	PROMOTION_INSTA_HEAL = true,			-- no unit can choose it
	INTERFACEMODE_MOVE_TO_TYPE = true,		-- unused
	INTERFACEMODE_MOVE_TO_ALL = true,		-- unused
	CONTROL_NEXTUNIT = true,			-- has no name text
	CONTROL_PREVUNIT = true,			-- has no name text
	CONTROL_SELECT_HEALTHY = true,		-- does nothing
	MISSION_LEAD = true,				-- no unit can lead
	MISSION_DIE_ANIMATION = true,		-- only plays an animation
	MISSION_GARRISON = true,			-- not functional since BNW
};

-- Internal actions, promotions that can't be chosen and abilities are hidden unless "Show Hidden Actions" is on
function IsHiddenAction( category, row )
	if g_UnlistedActions[row.Type] then
		return true;
	elseif category == "UnitPromotions" then
		return row.CannotBeChosen or row.IconAtlas == "ABILITY_ATLAS" or not g_ChoosablePromotions[row.Type];
	elseif category ~= "Builds" and category ~= "Controls" then
		return row.Visible == false;
	end
	return false;
end

local function RefreshLayout()
	for _, stackInstance in pairs( g_CategoryStacks ) do
		stackInstance.CategoryStack2:CalculateSize();
		stackInstance.CategoryStack2:ReprocessAnchoring();
		stackInstance.Root:SetSizeY( stackInstance.CategoryStack2:GetSizeY() );
	end
	Controls.HotkeysStack:CalculateSize();
	Controls.HotkeysStack:ReprocessAnchoring();
	Controls.ScrollPanel:CalculateInternalSize();
end

function OnShowHiddenCheckbox( bIsChecked )
	g_bShowHidden = bIsChecked;
	g_HotkeyData.SetValue( SHOW_HIDDEN_KEY, bIsChecked and 1 or 0 );
	for cat, entries in pairs( g_StackChildren ) do
		local category = CategoryName( cat );
		for id, entry in pairs( entries ) do
			if IsHiddenAction( category, GetActionRow( cat, id ) ) then
				entry.Root:SetHide( not bIsChecked );
			end
		end
	end
	RefreshLayout();
end
Controls.ShowInvalidHotkeysCheckbox:RegisterCheckHandler( OnShowHiddenCheckbox );

function OnCategoryButtonClick( cat )
	g_CategoryStacks[cat].Root:SetHide( not g_CategoryStacks[cat].Root:IsHidden() );
	RefreshLayout();
end

local function SetActionIcon( instance, category, row )
	-- Only mod actions (g_CustomActions) have IconTexture; asking a GameInfo row for a column it lacks logs "Cannot find
	-- key", and the game's Lua has no rawget.
	local iconTexture = category == CUSTOM_CATEGORY and row.IconTexture or nil;
	if iconTexture ~= nil then	-- Mod actions: the 32px icon at the top left of the texture
		instance.HotkeyDescriptionIcon32:SetTexture( iconTexture );
		instance.HotkeyDescriptionIcon32:SetTextureOffsetVal( 0, 0 );
		instance.HotkeyDescriptionIcon:SetHide( true );
		instance.HotkeyDescriptionIcon32:SetHide( false );
	elseif category == "Controls" then
		instance.HotkeyDescriptionIcon:SetHide( true );
	elseif category == "UnitPromotions" then
		if row.PortraitIndex ~= -1 then
			if row.IconAtlas == "ABILITY_ATLAS" then	-- no size 45 icons in this atlas
				IconHookup( row.PortraitIndex, 32, row.IconAtlas, instance.HotkeyDescriptionIcon32 );
				instance.HotkeyDescriptionIcon:SetHide( true );
				instance.HotkeyDescriptionIcon32:SetHide( false );
			else
				IconHookup( row.PortraitIndex, 45, row.IconAtlas, instance.HotkeyDescriptionIcon );
			end
		else
			instance.HotkeyDescriptionIcon:SetHide( true );
		end
	elseif row.Type == "MISSION_FOUND" then
		instance.HotkeyDescriptionIcon:SetTextureAndResize( "Assets/UI/Art/Icons/BuildCity36.dds" );
		instance.HotkeyDescriptionIcon:SetOffsetVal( instance.HotkeyDescriptionIcon:GetOffsetX() + 5, instance.HotkeyDescriptionIcon:GetOffsetY() );
	elseif row.IconIndex ~= nil and row.IconIndex ~= -1 then
		IconHookup( row.IconIndex, 45, row.IconAtlas, instance.HotkeyDescriptionIcon );
	else
		instance.HotkeyDescriptionIcon:SetHide( true );
	end
end

local function BuildHotkeyList()
	for _, cat in ipairs( GetCategoryList() ) do
		local category = CategoryName( cat );
		if not HiddenCategories[category] then
			local separator = {};
			ContextPtr:BuildInstanceForControl( "CategorySeparator", separator, Controls.HotkeysStack );
			separator.ControlCategoryText:LocalizeAndSetText( CategoryText[category] );
			separator.CategoryButton:SetVoid1( cat );
			separator.CategoryButton:RegisterCallback( Mouse.eLClick, OnCategoryButtonClick );

			local stackInstance = {};
			ContextPtr:BuildInstanceForControl( "CategoryStackInstance", stackInstance, Controls.HotkeysStack );
			g_CategoryStacks[cat] = stackInstance;
			g_StackChildren[cat] = {};

			local rows = GetActionRows( cat );
			table.sort( rows, function( a, b ) return a.ID < b.ID; end );

			for _, row in ipairs( rows ) do
				local id = row.ID;
				local instance = {};
				ContextPtr:BuildInstanceForControl( "KeyEntry", instance, stackInstance.CategoryStack2 );

				local tooltip = row.Help or ( category == "Builds" and row.Recommendation ) or "";
				instance.HotkeyDescriptionLabel:SetText( ActionName( row ) );
				instance.HotkeyDescriptionLabel:LocalizeAndSetToolTip( tooltip );
				instance.HotkeyDescriptionIcon:LocalizeAndSetToolTip( tooltip );
				instance.HotkeyDescriptionIcon32:LocalizeAndSetToolTip( tooltip );
				SetActionIcon( instance, category, row );

				instance.HotkeyEditFrontLabel:SetText( HotkeyToString( GetHotkey( cat, id ) ) );

				instance.HotkeyEditButton:SetVoids( cat, id );
				instance.HotkeyEditButton:RegisterCallback( Mouse.eLClick, OnHotkeyEditMode );
				instance.HotkeyEditCancelButton:SetVoids( cat, id );
				instance.HotkeyEditCancelButton:RegisterCallback( Mouse.eLClick, OnCancelEditClick );
				instance.HotkeyEditConfirmButton:SetVoids( cat, id );
				instance.HotkeyEditConfirmButton:RegisterCallback( Mouse.eLClick, OnConfirmEditClick );
				instance.HotkeyEditResetButton:SetVoids( cat, id );
				instance.HotkeyEditResetButton:RegisterCallback( Mouse.eLClick, OnResetHotkeyClick );

				if not g_bShowHidden and IsHiddenAction( category, row ) then
					instance.Root:SetHide( true );
				end
				g_StackChildren[cat][id] = instance;
			end
		end
	end
	ContextPtr:BuildInstanceForControl( "ScrollFinisher", {}, Controls.HotkeysStack );
	Controls.ShowInvalidHotkeysCheckbox:SetCheck( g_bShowHidden );
	RefreshLayout();
end

-------------------------------------------------
-- Popup
-------------------------------------------------
local function OnClose()
	StopEditing();
	DropClashWarning();
	Controls.ConfirmResetAllHotkeysPopup:SetHide( true );
	UIManager:DequeuePopup( ContextPtr );
end
Controls.CloseButton:RegisterCallback( Mouse.eLClick, OnClose );

LuaEvents.SkirmHotkeysOpen.Add( function()
	UIManager:QueuePopup( ContextPtr, PopupPriority.OptionsMenu );
end );

ContextPtr:SetShowHideHandler( function( bIsHide, bIsInit )
	if bIsHide then
		StopEditing();
		DropClashWarning();
	end
end );

local VK_SHIFT, VK_CONTROL, VK_MENU = 16, 17, 18;
local WM_SYSKEYDOWN = 260;	-- key down while Alt is held

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if g_ListenInput and g_CurrentEditable ~= nil then
		if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
			StopEditing();
		elseif uiMsg == KeyEvents.KeyDown or uiMsg == WM_SYSKEYDOWN then
			g_InputSeq[1] = UIManager:GetControl();
			g_InputSeq[2] = UIManager:GetAlt();
			g_InputSeq[3] = UIManager:GetShift();
			if wParam ~= VK_SHIFT and wParam ~= VK_CONTROL and wParam ~= VK_MENU then
				for name, info in pairs( g_KeyMap ) do
					if info[1] == wParam then
						g_InputSeq[4] = name;
					end
				end
			end
			local text = KeySequenceToString( g_InputSeq[4] ~= "" and g_InputSeq[4] or nil, g_InputSeq[1], g_InputSeq[2], g_InputSeq[3] );
			g_CurrentEditable.HotkeyEditFrontLabel:SetText( text );
		end
	elseif uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_RETURN and not Controls.ClashPopup:IsHidden() then
		CloseClashWarning( true );
	elseif uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		if not Controls.ClashPopup:IsHidden() then
			CloseClashWarning( false );
		elseif not Controls.ConfirmResetAllHotkeysPopup:IsHidden() then
			Controls.ConfirmResetAllHotkeysPopup:SetHide( true );
		else
			OnClose();
		end
	end
	-- Modal while open
	return true;
end );

-------------------------------------------------
-- Init
-------------------------------------------------
ApplySavedHotkeys();
SendCustomHotkeys();
BuildHotkeyList();
ContextPtr:SetHide( true );
