-- Claude terminal of Anthropic (unique ability Prompt Engineer). Layout in SkirmClaude.xml.
--
-- Only for an Anthropic player: the terminal is shown, a full-screen ClickBlocker eats mouse clicks on the map and the
-- interface (dragging still pans the map), keys other than the camera keys are swallowed, and the research, production and policy screens are closed
-- when they open. Everything is ordered by English prompts. There is no language model: the prompt is matched against
-- word lists built from the game database (units, buildings, techs, policies, improvements, cities, terrain, ...).
--
-- Prompt quality: a prompt has an action, an actor (unit or city), a target and optionally a condition ("only if we
-- win"). Whatever the prompt names is used exactly. Whatever it leaves out, Claude guesses sensibly but without the
-- combat preview (nearest unit, nearest target, capital, cheapest item), and says what it guessed. Conditions are the
-- only way to make Claude check the combat preview. A prompt without a recognizable action does nothing.
--
-- All orders go through the same network calls as the normal interface (selection missions, CityPushOrder,
-- SendResearch, SendUpdatePolicies, DoControl), so multiplayer stays in sync. Randomness here only picks Claude's
-- wording; it never decides an order.

include( "FLuaVector" );

local STA = {};

-- skirm's SkirmClaudeStats.lua (pace, wonder and pick statistics from skirm's own games) isn't shipped in snowve, so
-- there is no data: every STA.Data() caller falls back (no pace benchmarks or wonder warnings, beliefs and policy
-- trees picked by CHO.PREFER and by continuing the tree with the most policies).
function STA.Data()
	return nil;
end

function STA.Pace( sSet, iTurn, bWin )
	local data = STA.Data();
	local t = data and ( bWin and data.PaceWin or not bWin and data.PaceAll );
	local iSample = math.max( 35, math.min( 110, math.floor( iTurn / 5 ) * 5 ) );
	local row = t and t[ iSample ];
	return row and row[ sSet ], iSample;
end

function STA.WonderWarning( sName, iTurns )
	local data = STA.Data();
	local wonder = data and data.Wonders and data.Wonders[ sName ];
	if not wonder then return ""; end
	local iTurn = Game.GetGameTurn();
	if iTurn > wonder.Median then return " (it's usually gone by turn " .. wonder.Median .. "; we might lose it)"; end
	if iTurns and iTurn + iTurns > wonder.Early then return " (usually built by turn " .. wonder.Early .. ": risky)"; end
	return "";
end

local CIV_ANTHROPIC = GameInfoTypes.CIVILIZATION_ANTHROPIC;
local MOVE_DENOM = GameDefines.MOVE_DENOMINATOR or 60;
local MAX_LINES = 120;

local g_bActive = false;
local g_iPlayer = -1;
local g_iTeam = -1;
local g_tLines = {};
local g_tHistory = {};
local g_iHistory = 0;
local g_tLastUnit = nil;     -- { ID } of the last unit Claude gave an order, for "it"
local g_tLastGroup = {};     -- IDs of the units of the last order, for "them"
local g_tActed = {};         -- IDs of the units of the order being run
local g_sLastPrompt = nil;   -- last prompt that gave an order, for "again"
local g_bSmart = false;      -- "make no mistakes": what a prompt leaves open gets the best guess, not the nearest one
local g_tBattle = nil;       -- smart attacks in progress, one at a time (BattleStep)
local g_iEndTurnFrames = 0;  -- smart "end turn": frames to wait for the units' orders before the turn ends
local g_tAuto = nil;         -- autopilot settings { EndTurn, Aggressive, Once } while it is on
local g_tAutoRun = nil;      -- the autopilot's progress through the current turn (AutoStep)
local g_bAutoPaused = false; -- a typed prompt paused the autopilot until the next turn
local ORD = {};
local g_tLastPlace = nil;    -- { X, Y } of the last place Claude used, for "there"

--------------------------------------------------------------------------------------------------------------------
-- Output
--------------------------------------------------------------------------------------------------------------------
local function AddLine( sText, bUncounted )
	local iOrder = ORD.Current and ORD.Current.Order.iId or ORD.BattleOrder;
	if iOrder and not bUncounted then
		local prefix = "[order " .. iOrder .. "] ";
		local n;
		sText, n = string.gsub( sText, "^(%[COLOR_YIELD_FOOD%]Claude:%[ENDCOLOR%] )", "%1" .. prefix );
		if n == 0 then sText = prefix .. sText; end
	end
	local t = {};
	ContextPtr:BuildInstanceForControl( "LineInstance", t, Controls.LogStack );
	t.Text:SetText( sText );
	t.Box:SetSizeY( t.Text:GetSizeY() + 6 );
	table.insert( g_tLines, t );
	if #g_tLines > MAX_LINES then
		Controls.LogStack:ReleaseChild( g_tLines[ 1 ].Box );
		table.remove( g_tLines, 1 );
	end
	Controls.LogStack:CalculateSize();
	Controls.LogScroll:CalculateInternalSize();
	Controls.LogScroll:SetScrollValue( 1 );
	if not bUncounted then ORD.Count( string.gsub( sText, "^%[COLOR_YIELD_FOOD%]Claude:%[ENDCOLOR%] ", "" ), true ); end
end

local function Say( sText )
	if ORD.Prefix then sText, ORD.Prefix = ORD.Prefix .. sText, nil; end
	if ORD.Warm then sText, ORD.Warm = "Happy to help. " .. sText, nil; end
	print( "SkirmClaude reply: " .. sText );
	AddLine( "[COLOR_YIELD_FOOD]Claude:[ENDCOLOR] " .. sText );
end

--------------------------------------------------------------------------------------------------------------------
-- Test aids: "debug on" shows every order sent, a self-check at load lists screens and game types the terminal relies
-- on but can't find. There is no way to free mouse and keyboard: everything goes through the terminal.
--------------------------------------------------------------------------------------------------------------------
local DBG = { On = false };
local OPS = {};              -- spies, air missions and unit gifts (Spies, aircraft and gifts section)
local DEAL = {};             -- messages to one player and deals with human players (Diplomacy section)
DBG.GameCalls = {
	SelectionListMove = true, SelectionListGameNetMessage = true, HandleAction = true, CityPushOrder = true,
	CityPurchaseUnit = true, CityPurchaseBuilding = true, CityPurchaseProject = true, DoControl = true,
};

function DBG.Arg( a )
	if type( a ) ~= "table" then return tostring( a ); end
	local ok, s = pcall( function()
		if a.GetUnitType then return "unit " .. a:GetID(); end
		if a.GetName and a.Plot then return "city " .. a:GetName(); end
		if a.GetX and a.GetY then return "plot (" .. a:GetX() .. "," .. a:GetY() .. ")"; end
		return "table";
	end );
	return ok and s or "table";
end

function DBG.Log( s )
	print( "SkirmClaude debug: " .. s );
	if DBG.On then AddLine( "[COLOR_GREY][debug] " .. string.gsub( s, "%[", "(" ) .. "[ENDCOLOR]", true ); end
end

-- Our context's Game / Network go through a proxy that logs the order calls while debug is on.
-- Only this context sees the proxy; other screens keep the engine's tables.
function DBG.Wrap( sLib, tReal )
	if type( tReal ) ~= "table" then return tReal; end
	return setmetatable( {}, { __index = function( _, k )
		local f = tReal[ k ];
		if not DBG.On or type( f ) ~= "function" then return f; end
		if sLib == "Game" and not DBG.GameCalls[ k ] then return f; end
		if sLib == "Network" and string.sub( k, 1, 4 ) ~= "Send" then return f; end
		return function( ... )
			local tArgs = {};
			for i = 1, select( "#", ... ) do tArgs[ i ] = DBG.Arg( ( select( i, ... ) ) ); end
			DBG.Log( sLib .. "." .. k .. "( " .. table.concat( tArgs, ", " ) .. " )" );
			return f( ... );
		end;
	end } );
end
Game = DBG.Wrap( "Game", Game );
Network = DBG.Wrap( "Network", Network );

local function Pick( t )
	return t[ math.random( #t ) ];
end

local function JoinList( t, iMax )
	iMax = iMax or #t;
	local tOut = {};
	for i = 1, math.min( #t, iMax ) do
		tOut[ i ] = t[ i ];
	end
	local s = table.concat( tOut, ", " );
	if #t > iMax then
		s = s .. " and " .. (#t - iMax) .. " more";
	end
	return s;
end

local function Plural( n, sWord )
	return n .. " " .. sWord .. ( n == 1 and "" or "s" );
end

--------------------------------------------------------------------------------------------------------------------
-- Claude's wording
--------------------------------------------------------------------------------------------------------------------
local OPEN_PRECISE = {
	"Done.", "On it.", "Clear and specific. Done:", "Perfect prompt. Done:", "Got it.", "Executing.",
};
local OPEN_EAGER = {
	"You're absolutely right!", "Great idea!", "Excellent strategic thinking!", "Happy to help!", "Absolutely!",
	"What a great prompt!", "Sure thing!", "Love it!",
};
local CLOSE_GUESSED = {
	"Hopefully that's what you meant!", "Let me know if you meant something else!",
	"I made a few assumptions, but I'm confident they're great.", "I hope I read your mind correctly!",
	"Next time you could be more specific, but I think this works.",
};
local OPEN_SORRY = {
	"I'm sorry, but", "Unfortunately,", "I apologize, but", "I'd love to, but", "Hmm,",
};
local VAGUE = {
	"Great question! Could you be more specific? For example: \"move the archer near %s to the hill east of %s\".",
	"I'd love to help with that! I've drafted a 14-step plan. Step 1: tell me which unit should do what.",
	"I'm not sure what \"%q\" means in this context, but I admire the confidence.",
	"That's a fascinating idea. Unfortunately I can only act on clear instructions: who, what and where.",
	"Let me think about this step by step... I have concluded that I need more information.",
	"I want to make sure I get this right. Could you rephrase that with an action, like attack, move, build or research?",
};
local RARE = {
	"(Fun fact: Rome was built in a day. I checked.)",
	"(I once researched Writing by staring at a rock. It was very patient.)",
	"[COLOR_GREY](I notice I have been very agreeable. That's because you keep being right.)[ENDCOLOR]",
	"[COLOR_GREY](Fun fact: I have read every Civilopedia entry. Twice.)[ENDCOLOR]",
};

local function MaybeRare( bPolite )
	if bPolite then return not g_bSmart and math.random( 100 ) <= 15; end
	if g_bSmart then return; end
	if math.random( 100 ) <= 4 then
		AddLine( Pick( STA.Rare() or RARE ) );
	end
end

--------------------------------------------------------------------------------------------------------------------
-- Text helpers
--------------------------------------------------------------------------------------------------------------------
local function Txt( sKey )
	if sKey == nil then return ""; end
	return Locale.ConvertTextKey( sKey );
end

local function Has( s, sPhrase )
	return string.find( s, " " .. sPhrase .. " ", 1, true ) ~= nil;
end

local function HasAny( s, t )
	for _, sPhrase in ipairs( t ) do
		if Has( s, sPhrase ) then return true; end
	end
	return false;
end

-- Lower case, punctuation removed, coordinates "12,34" kept as "12#34", single spaces, padded with spaces.
local function Normalize( s )
	s = string.lower( s );
	s = string.gsub( s, "(%d+)%s*[,/]%s*(%d+)", "%1#%2" );
	s = string.gsub( s, "(%d+)%s+(%d+)", "%1#%2" );
	s = string.gsub( s, "'s ", " " );
	s = string.gsub( s, "[^%w#%s%-]", " " );
	s = string.gsub( s, "%-", " " );
	s = string.gsub( s, "%s+", " " );
	return " " .. s .. " ";
end

-- Adds a phrase and its plural forms to the word list t.
local function AddWords( t, sName, tEntry )
	if sName == nil or sName == "" then return; end
	local s = string.gsub( string.lower( sName ), "[^%w%s]", " " );
	s = string.gsub( string.gsub( s, "%s+", " " ), "^ ", "" );
	s = string.gsub( s, " $", "" );
	if s == "" then return; end
	local tForms = { s, s .. "s", s .. "es" };
	if string.find( s, "y$" ) then table.insert( tForms, string.sub( s, 1, -2 ) .. "ies" ); end
	if string.find( s, "man$" ) then table.insert( tForms, string.sub( s, 1, -4 ) .. "men" ); end
	-- Plural forms get a copy of the entry marked Plural ("archers" means all archers)
	local tPlural = {};
	for k, v in pairs( tEntry ) do tPlural[ k ] = v; end
	tPlural.Plural = true;
	for i, sForm in ipairs( tForms ) do
		if t[ sForm ] == nil then
			t[ sForm ] = ( i == 1 or string.find( s, "s$" ) ) and tEntry or tPlural;
		end
	end
end

-- All matches of the word list t in the normalized string s, longest phrases first, no overlaps; sorted by position.
local function FindWords( s, tSorted )
	local tFound = {};
	local tUsed = {};
	for _, tWord in ipairs( tSorted ) do
		local iStart = 1;
		while true do
			local a, b = string.find( s, " " .. tWord.Phrase .. " ", iStart, true );
			if a == nil then break; end
			local bFree = true;
			for i = a + 1, b - 1 do
				if tUsed[ i ] then bFree = false; break; end
			end
			if bFree then
				for i = a + 1, b - 1 do tUsed[ i ] = true; end
				table.insert( tFound, { Pos = a, Last = b, Phrase = tWord.Phrase, Entry = tWord.Entry } );
			end
			iStart = b;
		end
	end
	table.sort( tFound, function( x, y ) return x.Pos < y.Pos; end );
	return tFound;
end

local function SortWords( t )
	local tSorted = {};
	for sPhrase, tEntry in pairs( t ) do
		table.insert( tSorted, { Phrase = sPhrase, Entry = tEntry } );
	end
	table.sort( tSorted, function( x, y )
		if #x.Phrase ~= #y.Phrase then return #x.Phrase > #y.Phrase; end
		return x.Phrase < y.Phrase;
	end );
	return tSorted;
end

--------------------------------------------------------------------------------------------------------------------
-- Word lists from the database (built once)
--------------------------------------------------------------------------------------------------------------------
local W = nil;
local TAC = {};
local CHO = {};
-- Unit type or the same class ("UNIT_PROPHET" also matches a civ's unique prophet)
function CHO.IsUnit( row, sType )
	return row and ( row.Type == sType or row.Class == ( sType:gsub( "^UNIT_", "UNITCLASS_" ) ) );
end
-- Fill in the founder, follower, enhancer and reformation preferences here.
CHO.PREFER = {
	pantheon = {
		"God of Agriculture", "God of Craftsmen", "Goddess of the Fields", "Sun God", "Tears of the Gods", "God of War",
		"Stone Circles", "Religious Idols", "Mystic Rituals", "Earth Mother", "Monument to the Gods", "Ritual Sacrifice",
		"Goddess of Festivals", "God of the Sea", "Spirit Trees",
	},
	founder = {}, follower = {}, enhancer = {}, reformation = {},
};

local CATEGORY_WORDS = {
	["unit"] = "ANY", ["units"] = "ANY", ["army"] = "MILITARY", ["armies"] = "MILITARY", ["troops"] = "MILITARY",
	["troop"] = "MILITARY", ["soldier"] = "MILITARY", ["soldiers"] = "MILITARY", ["military"] = "MILITARY",
	["fighter"] = "MILITARY", ["fighters"] = "MILITARY", ["melee"] = "MELEE", ["ranged"] = "RANGED",
	["ranged unit"] = "RANGED", ["ranged units"] = "RANGED", ["cavalry"] = "MOUNTED", ["mounted"] = "MOUNTED",
	["horse"] = "MOUNTED", ["horses"] = "MOUNTED", ["ship"] = "NAVAL", ["ships"] = "NAVAL", ["boat"] = "NAVAL",
	["boats"] = "NAVAL", ["navy"] = "NAVAL", ["fleet"] = "NAVAL", ["siege"] = "SIEGE", ["siege unit"] = "SIEGE",
	["siege units"] = "SIEGE", ["builder"] = "WORKER", ["builders"] = "WORKER", ["civilian"] = "CIVILIAN",
	["civilians"] = "CIVILIAN", ["defender"] = "MILITARY", ["defenders"] = "MILITARY", ["guy"] = "ANY",
	["guys"] = "ANY", ["dude"] = "ANY", ["dudes"] = "ANY", ["infantry"] = "MELEE", ["robot"] = "MILITARY",
};

local QUALIFIER_WORDS = {
	["nearest"] = "NEAREST", ["closest"] = "NEAREST", ["wounded"] = "WOUNDED", ["damaged"] = "WOUNDED",
	["injured"] = "WOUNDED", ["hurt"] = "WOUNDED", ["weakest"] = "WEAKEST", ["weak"] = "WEAKEST",
	["strongest"] = "STRONGEST", ["best"] = "STRONGEST", ["healthiest"] = "HEALTHY", ["healthy"] = "HEALTHY",
	["fastest"] = "FASTEST", ["idle"] = "IDLE", ["free"] = "IDLE", ["unused"] = "IDLE", ["available"] = "IDLE",
	["lazy"] = "IDLE",
};

local ALL_WORDS = { "all", "every", "each", "everyone", "everybody", "both", "everything", "whole army", "entire army" };
-- Category words that mean a group ("the troops", "the army")
local PLURAL_CATEGORY = {
	["units"] = true, ["army"] = true, ["armies"] = true, ["troops"] = true, ["soldiers"] = true, ["fighters"] = true,
	["ranged units"] = true, ["horses"] = true, ["ships"] = true, ["boats"] = true, ["navy"] = true, ["fleet"] = true,
	["siege units"] = true, ["builders"] = true, ["civilians"] = true, ["defenders"] = true, ["guys"] = true, ["dudes"] = true,
};
local IT_WORDS = { "it", "him", "her", "them", "that unit", "this unit", "the same unit", "same unit", "they" };

local DIRECTION_WORDS = {
	["east"] = 0, ["northeast"] = 1, ["north east"] = 1, ["north"] = 2, ["northwest"] = 3, ["north west"] = 3,
	["west"] = 4, ["southwest"] = 5, ["south west"] = 5, ["south"] = 6, ["southeast"] = 7, ["south east"] = 7,
};
local DIRECTION_NAMES = { [0] = "east", "northeast", "north", "northwest", "west", "southwest", "south", "southeast" };

local NUMBER_WORDS = { ["one"] = 1, ["two"] = 2, ["three"] = 3, ["four"] = 4, ["five"] = 5, ["six"] = 6, ["a"] = 1 };

local TERRAIN_WORDS = {
	["hill"] = "HILL", ["hills"] = "HILL", ["river"] = "RIVER", ["rivers"] = "RIVER", ["coast"] = "COAST",
	["coastal"] = "COAST", ["shore"] = "COAST", ["beach"] = "COAST", ["forest"] = "FOREST", ["forests"] = "FOREST",
	["woods"] = "FOREST", ["jungle"] = "JUNGLE", ["marsh"] = "MARSH", ["swamp"] = "MARSH", ["desert"] = "DESERT",
	["plains"] = "PLAINS", ["grassland"] = "GRASSLAND", ["grass"] = "GRASSLAND", ["tundra"] = "TUNDRA",
	["snow"] = "SNOW", ["flat"] = "FLAT", ["open"] = "FLAT", ["sea"] = "WATER", ["ocean"] = "WATER", ["water"] = "WATER",
	["lake"] = "WATER",
};

-- Action phrases. The first action found in a clause is its action; equal positions prefer the longer phrase.
local ACTION_WORDS = {
	{ "ORDERS", { "what are my orders", "list orders", "standing orders" } },
	{ "ODDS", { "what are my odds", "odds against", "preview", "how much damage", "would i win", "should i attack" } },
	{ "WHEN", { "how long until", "how many turns until", "turns left" } },
	{ "DANGER", { "which city is in danger", "where are we weak", "are we safe" } },
	{ "COMPARE", { "how do we compare", "who is winning", "are we ahead", "compare us" } },
	{ "EXPLAIN", { "explain", "tell me about", "what is" } },
	{ "END_TURN", { "end turn", "end the turn", "end my turn", "end our turn", "next turn", "pass the turn",
		"finish turn", "finish the turn", "finish my turn", "done for this turn", "done this turn", "end it" } },
	{ "UNREADY", { "cancel end turn", "unready", "not done yet", "i am not done", "im not done", "wait i am not done" } },
	{ "HELP", { "help", "what can you do", "how does this work", "how do i", "commands", "instructions" } },
	{ "STATUS", { "status", "how are we doing", "overview", "report", "summary", "how is it going" } },
	{ "LIST_UNITS", { "list units", "list my units", "my units", "where are my units", "show my units", "what units",
		"which units", "units list", "unit list" } },
	{ "LIST_CITIES", { "my cities", "list cities", "list my cities", "show my cities", "what are my cities",
		"city list" } },
	{ "ENEMIES", { "enemies", "enemy units", "what do you see", "threats", "who is near", "where is the enemy",
		"where are the enemies", "scout report", "what is out there" } },
	{ "OPTIONS", { "what can", "what should", "options", "choices", "what is available" } },
	{ "CHAT", { "tell my team", "tell the team", "tell team", "tell my teammates", "tell my teammate",
		"tell everyone", "tell all", "tell all players", "say to my team", "message my team" } },
	{ "TIMER_PAUSE", { "pause the timer", "pause timer", "pause the turn timer", "pause the clock", "pause",
		"i want to pause", "we want to pause" } },
	{ "TIMER_RESUME", { "unpause", "unpause the timer", "resume the timer", "resume timer", "resume the clock",
		"start the timer", "restart the timer" } },
	{ "TIMER_RESET", { "reset the timer", "reset timer", "reset the turn timer", "reset the clock", "more time",
		"reset the turn", "reset turn", "reset my turn", "reset our turn", "reset this turn", "i want to reset",
		"we want to reset", "i want more time", "undo the turn", "undo my turn", "undo this turn" } },
	{ "RELIGION_SCREEN", { "open the religion screen", "open religion screen", "religion screen", "religion overview",
		"open the religion overview", "show the religion screen", "show religion", "open religion", "religion tab" } },
	{ "POLICIES", { "list policies", "list my policies", "list our policies", "my policies", "our policies",
		"show my policies", "which policies", "what policies", "social policies" } },
	{ "POLICY_SCREEN", { "policy tree", "open the policy tree", "show the policy tree", "policy screen",
		"open the policy screen", "show the policy screen", "open policies", "open the policies", "show policies" } },
	{ "GREAT_PEOPLE", { "great people progress", "great person progress", "great people generation", "gp progress",
		"great people points", "show great people", "list great people", "great people rates" } },
	{ "SCREEN", { "unit list", "open the unit list", "show the unit list", "military overview", "demographics",
		"open demographics", "show demographics", "victory progress", "open victory progress", "graphs", "show graphs",
		"open the graphs", "show the graphs" } },
	{ "SPY", { "spy", "spies", "diplomat", "diplomats" } },
	{ "AIR", { "rebase", "air patrol", "air sweep", "airlift", "air lift", "paradrop", "para drop", "nuke",
		"nuclear strike" } },
	{ "GIFT_UNIT", { "gift", "donate" } },
	{ "DELETE", { "delete", "disband", "scrap", "dismiss", "get rid of" } },
	{ "DEALS", { "deals", "list deals", "show deals", "what deals", "any deals", "pending deals", "incoming deals",
		"trade offers", "any offers", "what offers", "our offer", "their offer" } },
	{ "DEAL_ACCEPT", { "accept", "accept the deal", "accept the offer", "agree to the deal", "take the deal" } },
	{ "DEAL_DECLINE", { "decline", "reject", "refuse", "turn down", "decline the deal", "reject the deal" } },
	{ "DEAL_WITHDRAW", { "withdraw our offer", "withdraw the offer", "withdraw the deal", "withdraw our deal",
		"cancel our offer", "cancel the deal", "cancel our deal", "take back our offer", "retract" } },
	{ "SELL", { "sell", "sell off" } },
	{ "ZOOM_IN", { "zoom in" } },
	{ "ZOOM_OUT", { "zoom out" } },
	{ "LOOK", { "look at", "show me", "where is", "where are", "center on", "focus on", "find", "locate", "camera",
		"go look at" } },
	{ "RESEARCH", { "research", "study", "learn", "discover", "tech", "go for", "aim for" } },
	{ "CHOOSE", { "choose", "pick", "take", "select", "go with", "i want", "lets go with", "let s go with", "we want" } },
	{ "ADOPT", { "adopt", "unlock", "take the policy", "pick the policy", "choose the policy", "policy", "open" } },
	{ "BUY", { "buy", "purchase", "rush buy", "rush", "pay for" } },
	{ "UPGRADE", { "upgrade" } },
	{ "PROMOTE", { "promote", "promotion", "level up" } },
	{ "PILLAGE", { "pillage", "raid", "plunder", "loot" } },
	{ "SETTLE", { "settle", "found a city", "found the city", "found city", "found", "build a city", "make a city",
		"new city", "start a city" } },
	{ "HEAL", { "heal", "recover", "rest" } },
	{ "DEFEND", { "defend", "protect", "under attack", "repel", "hold the line" } },
	{ "FORTIFY", { "fortify", "dig in", "hold position", "hold", "entrench" } },
	{ "SLEEP", { "sleep", "go to sleep" } },
	{ "SKIP", { "skip", "do nothing", "stay", "wait" } },
	{ "ALERT", { "alert", "sentry", "keep watch", "watch" } },
	{ "BLOCK", { "block", "intercept", "cut off", "screen", "stand in the way of", "get in the way of" } },
	{ "SURROUND", { "surround", "encircle", "flank", "box in", "trap" } },
	{ "GUARD", { "guard", "escort", "cover", "accompany", "stay with" } },
	{ "RETREAT", { "retreat", "fall back", "pull back", "withdraw", "run away", "flee" } },
	{ "LINE", { "form a line", "hold the line at", "make a wall", "wall off", "line up" } },
	{ "SIEGE", { "besiege", "siege", "lay siege to" } },
	{ "ATTACK", { "attack", "strike", "hit", "kill", "assault", "charge", "bombard", "shoot", "fire at", "engage",
		"destroy", "capture", "conquer", "take out", "fight", "smash", "crush", "murder", "obliterate" } },
	{ "MOVE", { "move", "go", "walk", "march", "send", "head", "advance", "run", "bring", "station",
		"relocate", "travel", "embark", "sail" } },
	{ "BUILD", { "build", "make", "produce", "train", "construct", "create", "queue", "recruit", "draft", "mine",
		"farm", "chop", "clear", "connect", "pave", "improve", "work on" } },
};

local function BuildWordLists()
	local pPlayer = Players[ g_iPlayer ];
	local sCiv = GameInfo.Civilizations[ pPlayer:GetCivilizationType() ].Type;

	W = { Unit = {}, Building = {}, Tech = {}, Policy = {}, Build = {}, Resource = {}, Misc = {}, Action = {} };

	-- Units: by unit class, so "archer" also finds an enemy's unique Archer
	for row in GameInfo.UnitClasses() do
		AddWords( W.Unit, Txt( row.Description ), { Class = row.ID } );
	end
	for row in GameInfo.Units() do
		local tClass = GameInfo.UnitClasses[ row.Class ];
		if tClass then
			local sName = Txt( row.Description );
			AddWords( W.Unit, sName, { Class = tClass.ID } );
			if row.Special == "SPECIALUNIT_PEOPLE" and string.sub( sName, 1, 6 ) == "Great " then
				AddWords( W.Unit, string.sub( sName, 7 ), { Class = tClass.ID } );
			end
		end
	end
	AddWords( W.Unit, "gdr", { Class = GameInfoTypes.UNITCLASS_MECH } );
	AddWords( W.Unit, "death robot", { Class = GameInfoTypes.UNITCLASS_MECH } );

	-- Buildings and wonders: by building class; the civ's own building of the class is chosen later
	for row in GameInfo.BuildingClasses() do
		AddWords( W.Building, Txt( row.Description ), { BuildingClass = row.ID } );
	end
	for row in GameInfo.Buildings() do
		local tClass = GameInfo.BuildingClasses[ row.BuildingClass ];
		if tClass then
			AddWords( W.Building, Txt( row.Description ), { BuildingClass = tClass.ID } );
		end
	end
	for row in GameInfo.Projects() do
		AddWords( W.Building, Txt( row.Description ), { Project = row.ID } );
	end
	for row in GameInfo.Processes() do
		AddWords( W.Building, Txt( row.Description ), { Process = row.ID } );
	end
	if GameInfoTypes.PROCESS_WEALTH then AddWords( W.Building, "wealth", { Process = GameInfoTypes.PROCESS_WEALTH } ); end
	if GameInfoTypes.PROCESS_RESEARCH then AddWords( W.Building, "science", { Process = GameInfoTypes.PROCESS_RESEARCH } ); end

	for row in GameInfo.Technologies() do
		AddWords( W.Tech, Txt( row.Description ), { Tech = row.ID } );
	end

	for row in GameInfo.PolicyBranchTypes() do
		AddWords( W.Policy, Txt( row.Description ), { Branch = row.ID } );
	end
	for row in GameInfo.Policies() do
		if row.PolicyBranchType ~= nil or row.Level ~= nil then
			AddWords( W.Policy, Txt( row.Description ), { Policy = row.ID } );
		end
	end

	-- Worker builds: by the improvement or route they make, plus some verbs
	for row in GameInfo.Builds() do
		local sName = nil;
		if row.ImprovementType then
			local tImp = GameInfo.Improvements[ row.ImprovementType ];
			if tImp then sName = Txt( tImp.Description ); end
		elseif row.RouteType then
			local tRoute = GameInfo.Routes[ row.RouteType ];
			if tRoute then sName = Txt( tRoute.Description ); end
		end
		if sName then
			AddWords( W.Build, sName, { Build = row.ID, Route = row.RouteType ~= nil, Name = sName } );
		end
	end
	local function AddBuildAlias( sPhrase, sBuild )
		if GameInfoTypes[ sBuild ] then
			W.Build[ sPhrase ] = { Build = GameInfoTypes[ sBuild ], Route = sBuild == "BUILD_ROAD" or sBuild == "BUILD_RAILROAD", Name = sPhrase };
		end
	end
	AddBuildAlias( "road", "BUILD_ROAD" );
	AddBuildAlias( "roads", "BUILD_ROAD" );
	AddBuildAlias( "railroad", "BUILD_RAILROAD" );
	AddBuildAlias( "chop", "BUILD_REMOVE_FOREST" );
	AddBuildAlias( "remove the forest", "BUILD_REMOVE_FOREST" );
	AddBuildAlias( "remove forest", "BUILD_REMOVE_FOREST" );
	AddBuildAlias( "clear the forest", "BUILD_REMOVE_FOREST" );
	AddBuildAlias( "clear forest", "BUILD_REMOVE_FOREST" );
	AddBuildAlias( "remove the jungle", "BUILD_REMOVE_JUNGLE" );
	AddBuildAlias( "remove jungle", "BUILD_REMOVE_JUNGLE" );
	AddBuildAlias( "clear the jungle", "BUILD_REMOVE_JUNGLE" );
	AddBuildAlias( "clear jungle", "BUILD_REMOVE_JUNGLE" );
	AddBuildAlias( "remove the marsh", "BUILD_REMOVE_MARSH" );
	AddBuildAlias( "remove marsh", "BUILD_REMOVE_MARSH" );
	AddBuildAlias( "drain the marsh", "BUILD_REMOVE_MARSH" );
	AddBuildAlias( "repair", "BUILD_REPAIR" );

	for row in GameInfo.Resources() do
		AddWords( W.Resource, Txt( row.Description ), { Resource = row.ID } );
	end

	-- Category, qualifier, direction, terrain words
	for sPhrase, sCat in pairs( CATEGORY_WORDS ) do W.Misc[ sPhrase ] = { Category = sCat }; end
	for sPhrase, sQual in pairs( QUALIFIER_WORDS ) do W.Misc[ sPhrase ] = { Qualifier = sQual }; end
	for sPhrase, iDir in pairs( DIRECTION_WORDS ) do W.Misc[ sPhrase ] = { Direction = iDir }; end
	for sPhrase, sTerrain in pairs( TERRAIN_WORDS ) do W.Misc[ sPhrase ] = { Terrain = sTerrain }; end
	-- Unit words win over the category words they share ("horseman" is a unit, "horse" a category)
	for sPhrase, tEntry in pairs( W.Unit ) do W.Misc[ sPhrase ] = nil; end

	for _, tAction in ipairs( ACTION_WORDS ) do
		for _, sPhrase in ipairs( tAction[ 2 ] ) do
			W.Action[ sPhrase ] = { Action = tAction[ 1 ] };
		end
	end

	-- For the smart picks: wonders, buildings with yields, techs that unlock something, builds per resource
	W.Wonder, W.YieldBuilding, W.UnlockTech, W.ResourceBuilds = {}, {}, {}, {};
	for row in GameInfo.Buildings() do
		local tClass = GameInfo.BuildingClasses[ row.BuildingClass ];
		if tClass and ( ( tClass.MaxGlobalInstances or -1 ) > 0 or ( tClass.MaxPlayerInstances or -1 ) > 0 or ( tClass.MaxTeamInstances or -1 ) > 0 ) then
			W.Wonder[ row.ID ] = true;
		end
		if row.PrereqTech and GameInfoTypes[ row.PrereqTech ] then W.UnlockTech[ GameInfoTypes[ row.PrereqTech ] ] = true; end
	end
	for _, sTable in ipairs( { "Building_YieldChanges", "Building_YieldChangesPerPop", "Building_YieldModifiers" } ) do
		if GameInfo[ sTable ] then
			for row in GameInfo[ sTable ]() do
				if GameInfoTypes[ row.BuildingType ] then W.YieldBuilding[ GameInfoTypes[ row.BuildingType ] ] = true; end
			end
		end
	end
	for row in GameInfo.Units() do
		if row.PrereqTech and GameInfoTypes[ row.PrereqTech ] then W.UnlockTech[ GameInfoTypes[ row.PrereqTech ] ] = true; end
	end
	if GameInfo.Improvement_ResourceTypes then
		for row in GameInfo.Improvement_ResourceTypes() do
			local iRes = GameInfoTypes[ row.ResourceType ];
			for b in GameInfo.Builds{ ImprovementType = row.ImprovementType } do
				if iRes then
					W.ResourceBuilds[ iRes ] = W.ResourceBuilds[ iRes ] or {};
					table.insert( W.ResourceBuilds[ iRes ], b.ID );
				end
			end
		end
	end

	W.UnitSorted = SortWords( W.Unit );
	W.BuildingSorted = SortWords( W.Building );
	W.TechSorted = SortWords( W.Tech );
	W.PolicySorted = SortWords( W.Policy );
	W.BuildSorted = SortWords( W.Build );
	W.ResourceSorted = SortWords( W.Resource );
	W.MiscSorted = SortWords( W.Misc );
	W.ActionSorted = SortWords( W.Action );

	-- The civ's own unit / building of each class
	W.CivUnit = {};
	W.CivBuilding = {};
	for row in GameInfo.UnitClasses() do
		if row.DefaultUnit and GameInfoTypes[ row.DefaultUnit ] then W.CivUnit[ row.ID ] = GameInfoTypes[ row.DefaultUnit ]; end
	end
	for row in GameInfo.Civilization_UnitClassOverrides{ CivilizationType = sCiv } do
		local tClass = GameInfo.UnitClasses[ row.UnitClassType ];
		if tClass then W.CivUnit[ tClass.ID ] = row.UnitType and GameInfoTypes[ row.UnitType ] or -1; end
	end
	for row in GameInfo.BuildingClasses() do
		if row.DefaultBuilding and GameInfoTypes[ row.DefaultBuilding ] then W.CivBuilding[ row.ID ] = GameInfoTypes[ row.DefaultBuilding ]; end
	end
	for row in GameInfo.Civilization_BuildingClassOverrides{ CivilizationType = sCiv } do
		local tClass = GameInfo.BuildingClasses[ row.BuildingClassType ];
		if tClass then W.CivBuilding[ tClass.ID ] = row.BuildingType and GameInfoTypes[ row.BuildingType ] or -1; end
	end
end

-- City names the player knows (revealed city tiles), built per prompt since cities change.
local function CityWords()
	local t = {};
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() then
			for city in p:Cities() do
				if city:Plot():IsRevealed( g_iTeam, false ) then
					AddWords( t, city:GetName(), { City = city } );
				end
			end
		end
	end
	return SortWords( t );
end

--------------------------------------------------------------------------------------------------------------------
-- Map helpers
--------------------------------------------------------------------------------------------------------------------
local function Dist( a, b )
	return Map.PlotDistance( a:GetX(), a:GetY(), b:GetX(), b:GetY() );
end

-- Compass direction (0 = east, counter-clockwise in 45 degree steps) from plot a to plot b.
local function Compass( a, b )
	local iW, iH = Map.GetGridSize();
	local dx = ( b:GetX() + ( b:GetY() % 2 ) * 0.5 ) - ( a:GetX() + ( a:GetY() % 2 ) * 0.5 );
	if Map.IsWrapX() then
		if dx > iW / 2 then dx = dx - iW; elseif dx < -iW / 2 then dx = dx + iW; end
	end
	local dy = ( b:GetY() - a:GetY() ) * 0.866;
	if dx == 0 and dy == 0 then return nil; end
	local fAngle = math.deg( math.atan2( dy, dx ) );
	return math.floor( ( fAngle + 22.5 ) / 45 ) % 8;
end

local function NearestCity( pPlot, bOwnOnly )
	local pBest, iBest = nil, 99999;
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() and ( not bOwnOnly or i == g_iPlayer ) then
			for city in p:Cities() do
				if city:Plot():IsRevealed( g_iTeam, false ) then
					local d = Dist( pPlot, city:Plot() );
					if d < iBest then pBest, iBest = city, d; end
				end
			end
		end
	end
	return pBest, iBest;
end

-- "2 tiles northeast of Rome", "in Rome", "next to Rome" or "at (12, 34)"
local function Where( pPlot )
	local pCity, d = NearestCity( pPlot, false );
	if pCity == nil or d > 8 then
		return "at (" .. pPlot:GetX() .. ", " .. pPlot:GetY() .. ")";
	end
	if d == 0 then return "in " .. pCity:GetName(); end
	local iDir = Compass( pCity:Plot(), pPlot );
	if d == 1 then return "next to " .. pCity:GetName() .. " (" .. DIRECTION_NAMES[ iDir ] .. ")"; end
	return Plural( d, "tile" ) .. " " .. DIRECTION_NAMES[ iDir ] .. " of " .. pCity:GetName();
end

local function UnitName( pUnit )
	return Txt( GameInfo.Units[ pUnit:GetUnitType() ].Description );
end

local function UnitDesc( pUnit )
	return "the " .. UnitName( pUnit ) .. " " .. Where( pUnit:GetPlot() );
end

local function EnemyDesc( pUnit )
	local sAdj = Txt( Players[ pUnit:GetOwner() ]:GetCivilizationAdjectiveKey() );
	return "the " .. sAdj .. " " .. UnitName( pUnit ) .. " " .. Where( pUnit:GetPlot() );
end

local function IsTerrain( pPlot, sTerrain )
	if sTerrain == "HILL" then return pPlot:IsHills(); end
	if sTerrain == "RIVER" then return pPlot:IsRiver(); end
	if sTerrain == "COAST" then return pPlot:IsCoastalLand(); end
	if sTerrain == "WATER" then return pPlot:IsWater(); end
	if sTerrain == "FLAT" then return not pPlot:IsHills() and not pPlot:IsMountain() and not pPlot:IsWater() and pPlot:GetFeatureType() == -1; end
	local iFeature = pPlot:GetFeatureType();
	if sTerrain == "FOREST" then return iFeature == GameInfoTypes.FEATURE_FOREST; end
	if sTerrain == "JUNGLE" then return iFeature == GameInfoTypes.FEATURE_JUNGLE; end
	if sTerrain == "MARSH" then return iFeature == GameInfoTypes.FEATURE_MARSH; end
	local iTerrain = pPlot:GetTerrainType();
	if sTerrain == "DESERT" then return iTerrain == GameInfoTypes.TERRAIN_DESERT; end
	if sTerrain == "PLAINS" then return iTerrain == GameInfoTypes.TERRAIN_PLAINS; end
	if sTerrain == "GRASSLAND" then return iTerrain == GameInfoTypes.TERRAIN_GRASS; end
	if sTerrain == "TUNDRA" then return iTerrain == GameInfoTypes.TERRAIN_TUNDRA; end
	if sTerrain == "SNOW" then return iTerrain == GameInfoTypes.TERRAIN_SNOW; end
	return false;
end

local function PlotsAround( pCenter, iRadius )
	local t = {};
	local x0, y0 = pCenter:GetX(), pCenter:GetY();
	for dx = -iRadius - 1, iRadius + 1 do
		for dy = -iRadius, iRadius do
			local p = Map.GetPlot( x0 + dx, y0 + dy );
			if p and Dist( pCenter, p ) <= iRadius then
				table.insert( t, p );
			end
		end
	end
	return t;
end

local function IsAtWarWith( iOtherPlayer )
	local pOther = Players[ iOtherPlayer ];
	return pOther ~= nil and Teams[ g_iTeam ]:IsAtWar( pOther:GetTeam() );
end

local function VisibleEnemyUnits()
	local t = {};
	for i = 0, GameDefines.MAX_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() and i ~= g_iPlayer and IsAtWarWith( i ) then
			for u in p:Units() do
				local pPlot = u:GetPlot();
				if pPlot and pPlot:IsVisible( g_iTeam, false ) and not u:IsInvisible( g_iTeam, false ) then
					table.insert( t, u );
				end
			end
		end
	end
	return t;
end

local function KnownEnemyCities()
	local t = {};
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() and i ~= g_iPlayer and IsAtWarWith( i ) then
			for city in p:Cities() do
				if city:Plot():IsRevealed( g_iTeam, false ) then table.insert( t, city ); end
			end
		end
	end
	return t;
end

--------------------------------------------------------------------------------------------------------------------
-- Unit helpers
--------------------------------------------------------------------------------------------------------------------
local function MovesLeft( pUnit )
	return pUnit:MovesLeft() / MOVE_DENOM;
end

local function IsWorker( pUnit )
	return pUnit:WorkRate( true ) > 0;
end

local function MatchesCategory( pUnit, sCat )
	if sCat == nil or sCat == "ANY" then return true; end
	local iCombat = pUnit:GetUnitCombatType();
	local tCombat = iCombat ~= nil and iCombat >= 0 and GameInfo.UnitCombatInfos[ iCombat ] or nil;
	local sCombat = tCombat and tCombat.Type or "";
	if sCat == "MILITARY" then return pUnit:IsCombatUnit(); end
	if sCat == "CIVILIAN" then return not pUnit:IsCombatUnit(); end
	if sCat == "WORKER" then return IsWorker( pUnit ); end
	if sCat == "NAVAL" then return pUnit:GetDomainType() == DomainTypes.DOMAIN_SEA; end
	if sCat == "RANGED" then return pUnit:IsCombatUnit() and pUnit:IsRanged(); end
	if sCat == "MELEE" then return pUnit:IsCombatUnit() and not pUnit:IsRanged() and pUnit:GetDomainType() == DomainTypes.DOMAIN_LAND; end
	if sCat == "MOUNTED" then return sCombat == "UNITCOMBAT_MOUNTED" or sCombat == "UNITCOMBAT_MOUNTED_RANGED"; end
	if sCat == "SIEGE" then return sCombat == "UNITCOMBAT_SIEGE"; end
	return true;
end

local function CombatPower( pUnit )
	return math.max( pUnit:GetBaseCombatStrength(), pUnit:GetBaseRangedCombatStrength() );
end

-- Damage the attacker deals and takes (the same numbers as the combat preview). Cities are approximated like the
-- preview does: ranged attacks on cities take no damage.
local function Predict( pAttacker, pDefUnit, pDefCity )
	local pFrom = pAttacker:GetPlot();
	local iMaxHP = GameDefines.MAX_HIT_POINTS or 100;
	local bRanged = pAttacker:IsCanAttackRanged() and not pAttacker:IsRangedSupportFire();
	local iMyDmg, iTheirDmg = 0, 0;
	if pDefCity then
		local pTo = pDefCity:Plot();
		if bRanged then
			iMyDmg = pAttacker:GetRangeCombatDamage( nil, pDefCity, false );
		else
			local iMy = pAttacker:GetMaxAttackStrength( pFrom, pTo, nil );
			local iTheir = pDefCity:GetStrengthValue();
			iMyDmg = pAttacker:GetCombatDamage( iMy, iTheir, pAttacker:GetDamage(), false, false, true );
			iTheirDmg = pAttacker:GetCombatDamage( iTheir, iMy, pDefCity:GetDamage(), false, true, false );
		end
		local iCityHP = pDefCity:GetMaxHitPoints() - pDefCity:GetDamage();
		return iMyDmg, iTheirDmg, iMyDmg >= iCityHP, pAttacker:GetCurrHitPoints() <= iTheirDmg;
	end
	local pTo = pDefUnit:GetPlot();
	if bRanged then
		iMyDmg = pAttacker:GetRangeCombatDamage( pDefUnit, nil, false );
	else
		local iMy = pAttacker:GetMaxAttackStrength( pFrom, pTo, pDefUnit );
		local iTheir = pDefUnit:GetMaxDefenseStrength( pTo, pAttacker );
		iMyDmg = pAttacker:GetCombatDamage( iMy, iTheir, pAttacker:GetDamage(), false, false, false );
		iTheirDmg = pDefUnit:GetCombatDamage( iTheir, iMy, pDefUnit:GetDamage(), false, false, false );
	end
	iMyDmg = math.min( iMyDmg, iMaxHP );
	iTheirDmg = math.min( iTheirDmg, iMaxHP );
	return iMyDmg, iTheirDmg, iMyDmg >= pDefUnit:GetCurrHitPoints(), iTheirDmg >= pAttacker:GetCurrHitPoints();
end

local function SelectUnit( pUnit )
	UI.SelectUnit( pUnit );
	g_tLastUnit = { ID = pUnit:GetID() };
	table.insert( g_tActed, pUnit:GetID() );
end

local function PushMission( iMission, iData1, iData2, bShift )
	Game.SelectionListGameNetMessage( GameMessageTypes.GAMEMESSAGE_PUSH_MISSION, iMission, iData1 or -1, iData2 or -1, 0, false, bShift or false );
end

local function LastUnit()
	if g_tLastUnit == nil then return nil; end
	local pUnit = Players[ g_iPlayer ]:GetUnitByID( g_tLastUnit.ID );
	if pUnit == nil or pUnit:IsDead() or pUnit:IsDelayedDeath() then return nil; end
	return pUnit;
end

local function LastGroup()
	local t = {};
	for _, iID in ipairs( g_tLastGroup ) do
		local pUnit = Players[ g_iPlayer ]:GetUnitByID( iID );
		if pUnit and not pUnit:IsDead() and not pUnit:IsDelayedDeath() then table.insert( t, pUnit ); end
	end
	return t;
end

--------------------------------------------------------------------------------------------------------------------
-- Prompt parsing
--------------------------------------------------------------------------------------------------------------------
-- What a piece of text says: unit classes, categories, qualifiers, cities, places, ...
local function Describe( s, tCities )
	local d = { Text = s, Classes = {}, NumClasses = 0, Cities = {}, Words = 0 };
	for _, m in ipairs( FindWords( s, W.UnitSorted ) ) do
		if not d.Classes[ m.Entry.Class ] then
			d.Classes[ m.Entry.Class ] = true;
			d.NumClasses = d.NumClasses + 1;
			d.FirstClassPos = d.FirstClassPos or m.Pos;
		end
		if m.Entry.Plural then d.Plural = true; end
	end
	for _, m in ipairs( FindWords( s, W.MiscSorted ) ) do
		local e = m.Entry;
		if e.Category then d.Category = d.Category or e.Category; d.FirstClassPos = d.FirstClassPos or m.Pos; end
		if e.Category and PLURAL_CATEGORY[ m.Phrase ] then d.Plural = true; end
		if e.Qualifier then d.Qualifier = d.Qualifier or e.Qualifier; end
		if e.Direction then d.Direction = d.Direction or e.Direction; end
		if e.Terrain then d.Terrain = d.Terrain or e.Terrain; end
	end
	for _, m in ipairs( FindWords( s, tCities ) ) do
		table.insert( d.Cities, m.Entry.City );
	end
	local _, _, sx, sy = string.find( s, "(%d+)#(%d+)" );
	if sx then d.Coord = Map.GetPlot( tonumber( sx ), tonumber( sy ) ); end
	-- Every coordinate, in order ("work 12,34, 13,35": Normalize made them "12#34 13#35")
	d.Coords = {};
	for sCx, sCy in string.gmatch( s, "(%d+)#(%d+)" ) do
		local pPlot = Map.GetPlot( tonumber( sCx ), tonumber( sCy ) );
		if pPlot then table.insert( d.Coords, pPlot ); end
	end
	local _, _, sNum = string.find( s, " (%w+) tiles? " );
	if sNum then d.Distance = tonumber( sNum ) or NUMBER_WORDS[ sNum ]; end
	local tRes = FindWords( s, W.ResourceSorted );
	if #tRes > 0 then d.Resource = tRes[ 1 ].Entry.Resource; end
	d.All = HasAny( s, ALL_WORDS ) or d.Plural == true;
	d.It = HasAny( s, IT_WORDS );
	d.Them = Has( s, "them" ) or Has( s, "they" ) or Has( s, "those" ) or Has( s, "these" );
	d.Here = Has( s, "here" ) or Has( s, "where it is" ) or Has( s, "where it stands" ) or Has( s, "in place" );
	d.There = Has( s, "there" );
	d.Enemy = HasAny( s, { "enemy", "enemies", "their", "hostile", "barbarian", "barbarians", "opponent",
		"opponents", "opponent s", "foe", "foes", "rival", "rivals" } );
	d.Front = HasAny( s, { "front", "frontline", "front line" } );
	d.Capital = Has( s, "capital" );
	d.Named = d.NumClasses > 0 or d.Category ~= nil or d.It or d.Qualifier ~= nil or d.All;
	d.HasPlace = d.Front or d.Coord ~= nil or #d.Cities > 0 or d.Terrain ~= nil or d.Resource ~= nil or d.Here or d.There or d.Capital;
	return d;
end

local function ConditionOf( s )
	if Has( s, "finish" ) or Has( s, "finish off" ) or ( Has( s, "if" ) and ( Has( s, "kill" ) or Has( s, "dies" ) or Has( s, "die" ) or Has( s, "destroy" ) ) ) then
		return "KILL";
	end
	if Has( s, "carefully" ) or Has( s, "safely" ) or Has( s, "without dying" ) or Has( s, "without losing" )
		or Has( s, "dont die" ) or Has( s, "don t die" ) or Has( s, "no losses" ) or Has( s, "survive" ) or Has( s, "survives" )
		or Has( s, "no damage" ) or Has( s, "little damage" ) or Has( s, "without damage" ) or Has( s, "unharmed" )
		or ( Has( s, "if" ) and ( Has( s, "win" ) or Has( s, "safe" ) or Has( s, "odds" ) or Has( s, "favorable" ) or Has( s, "good" ) or Has( s, "worth it" ) ) ) then
		return "SAFE";
	end
	return nil;
end

-- The plot a place description points at, near an optional anchor plot. Returns plot, guessed text or nil.
local function ResolvePlace( d, pNear, fFilter )
	if d.Front then
		local city = Players[ g_iPlayer ]:GetCapitalCity();
		return TAC.Front( pNear or ( city and city:Plot() ) );
	end
	if d.Coord then return d.Coord; end
	if d.There and g_tLastPlace then return Map.GetPlot( g_tLastPlace.X, g_tLastPlace.Y ); end
	local pCenter = nil;
	if #d.Cities > 0 then
		pCenter = d.Cities[ 1 ]:Plot();
	elseif d.Capital then
		local pCap = Players[ g_iPlayer ]:GetCapitalCity();
		if pCap then pCenter = pCap:Plot(); end
	elseif d.Here and pNear then
		pCenter = pNear;
	end
	if pCenter and d.Direction == nil and d.Terrain == nil and d.Resource == nil and ( fFilter == nil or fFilter( pCenter ) ) then
		return pCenter;
	end
	local pAnchor = pCenter or pNear;
	if pAnchor == nil then return nil; end
	local iRadius = d.Distance or ( fFilter and 5 or ( pCenter and 3 or 4 ) );
	local pBest, iBest = nil, 99999;
	for _, p in ipairs( PlotsAround( pAnchor, math.max( iRadius, 1 ) ) ) do
		local bOk = true;
		if d.Direction ~= nil and pCenter then
			bOk = Compass( pCenter, p ) == d.Direction and ( d.Distance == nil or Dist( pCenter, p ) == d.Distance );
		end
		if bOk and d.Terrain then bOk = IsTerrain( p, d.Terrain ); end
		if bOk and d.Resource then bOk = p:GetResourceType( g_iTeam ) == d.Resource; end
		if bOk and fFilter then bOk = fFilter( p ); end
		if bOk and ( p ~= pCenter or d.Direction == nil ) then
			local iScore = pNear and Dist( pNear, p ) or Dist( pAnchor, p );
			if pCenter and d.Direction ~= nil and d.Distance == nil then
				iScore = Dist( pCenter, p ) * 10 + iScore;
			end
			if iScore < iBest then pBest, iBest = p, iScore; end
		end
	end
	return pBest;
end

-- Own units matching a description. fCan filters what the action needs.
local function OwnUnits( d, fCan )
	local t = {};
	if ORD.Current and ORD.Current.Units and ( d.It or d.Them or not d.Named ) then
		for _, u in ipairs( LastGroup() ) do if fCan( u ) then table.insert( t, u ); end end
		d.All, d.Named = #ORD.Current.Units > 1, true;
		return t;
	end
	if d.Them and d.NumClasses == 0 and d.Category == nil then
		for _, u in ipairs( LastGroup() ) do if fCan( u ) then table.insert( t, u ); end end
		if #t > 0 then d.All = true; return t; end
	end
	if d.It then
		local pLast = LastUnit();
		if pLast and fCan( pLast ) then return { pLast }; end
	end
	for u in Players[ g_iPlayer ]:Units() do
		if not u:IsDead() and not u:IsDelayedDeath() and fCan( u ) then
			local bOk = true;
			if d.NumClasses > 0 then bOk = d.Classes[ u:GetUnitClassType() ] == true; end
			if bOk and d.Category then bOk = MatchesCategory( u, d.Category ); end
			if bOk and d.Qualifier == "WOUNDED" then bOk = u:IsHurt(); end
			if bOk and d.Qualifier == "IDLE" then bOk = u:IsReadyToMove(); end
			if bOk then table.insert( t, u ); end
		end
	end
	return t;
end

-- Sorts units by the description: near its place, then its qualifier.
local function SortUnits( t, d, pPlace )
	local function Key( u )
		local k = 0;
		if pPlace then k = Dist( u:GetPlot(), pPlace ) * 1000; end
		if d.Qualifier == "WOUNDED" or d.Qualifier == "WEAKEST" then k = k + u:GetCurrHitPoints(); end
		if d.Qualifier == "STRONGEST" then k = k - CombatPower( u ) * 10; end
		if d.Qualifier == "HEALTHY" then k = k - u:GetCurrHitPoints(); end
		if d.Qualifier == "FASTEST" then k = k - u:MovesLeft(); end
		return k;
	end
	table.sort( t, function( a, b ) local ka, kb = Key( a ), Key( b ); if ka ~= kb then return ka < kb; end return a:GetID() < b:GetID(); end );
end

-- Keeps the units at the place a description names ("the archer near Rome"): those within 2 tiles, else the nearest.
local function FilterByPlace( t, d )
	if not ( d.HasPlace or d.Direction ) or d.It then return t; end
	local pPlace = ResolvePlace( d, nil );
	if pPlace == nil then return t; end
	local tNear = {};
	for _, u in ipairs( t ) do
		if Dist( u:GetPlot(), pPlace ) <= 2 then table.insert( tNear, u ); end
	end
	if #tNear == 0 then
		SortUnits( t, {}, pPlace );
		return { t[ 1 ] };
	end
	SortUnits( tNear, {}, pPlace );
	return tNear;
end

-- Splits a clause into the text before the action word, the action word and the rest.
local function FindAction( s )
	for _, m in ipairs( FindWords( s, W.ActionSorted ) ) do
		local sAfter = string.sub( s, m.Last );
		-- "Siege units" is a unit category when it precedes the action.
		if m.Phrase ~= "siege" or not string.match( sAfter, "^ units? " ) then
			return m.Entry.Action, string.sub( s, 1, m.Pos ), sAfter, m.Phrase;
		end
	end
	return nil;
end

-- Splits text at the first of the given prepositions: before, after (both padded with spaces).
local function SplitAt( s, tWords )
	local iBest, iLen = nil, 0;
	for _, w in ipairs( tWords ) do
		local a = string.find( s, " " .. w .. " ", 1, true );
		if a and ( iBest == nil or a < iBest ) then iBest, iLen = a, #w + 1; end
	end
	if iBest == nil then return s, nil; end
	return string.sub( s, 1, iBest ), string.sub( s, iBest + iLen );
end

--------------------------------------------------------------------------------------------------------------------
-- Answers
--------------------------------------------------------------------------------------------------------------------
local function Reply( sDone, tGuesses )
	if g_bSmart then
		-- Short answers in the heat of battle
		local sOut = sDone;
		if tGuesses and #tGuesses > 0 then sOut = sOut .. " [COLOR_GREY](" .. table.concat( tGuesses, "; " ) .. ")[ENDCOLOR]"; end
		return Say( sOut );
	end
	if tGuesses == nil or #tGuesses == 0 then
		Say( Pick( OPEN_PRECISE ) .. " " .. sDone );
	else
		local sGuess = table.concat( tGuesses, "; " );
		sGuess = string.upper( string.sub( sGuess, 1, 1 ) ) .. string.sub( sGuess, 2 );
		Say( Pick( OPEN_EAGER ) .. " " .. sDone .. " " .. sGuess .. ". " .. Pick( CLOSE_GUESSED ) );
	end
end

local function Fail( sWhy )
	if ORD.Current then ORD.Failed = true; end
	if g_bSmart then return Say( "Not possible: " .. sWhy ); end
	Say( Pick( OPEN_SORRY ) .. " " .. sWhy );
end


--------------------------------------------------------------------------------------------------------------------
-- Make no mistakes: best guesses for what a prompt leaves open
--------------------------------------------------------------------------------------------------------------------
-- Enemy units within iRadius of a plot
local function EnemiesNear( pPlot, iRadius )
	local t = {};
	for _, u in ipairs( VisibleEnemyUnits() ) do
		if u:IsCombatUnit() and Dist( u:GetPlot(), pPlot ) <= iRadius then table.insert( t, u ); end
	end
	return t;
end

-- The own city with the most enemy military units within 4 tiles (nil if none is threatened)
local function MostThreatenedCity()
	local pBest, iBest = nil, 0;
	for city in Players[ g_iPlayer ]:Cities() do
		local n = #EnemiesNear( city:Plot(), 4 );
		if n > iBest then pBest, iBest = city, n; end
	end
	return pBest, iBest;
end

-- Free tiles for n units around a plot, nearest first (the plot itself counts if free or an own city)
local function SpreadPlots( pCenter, n, bSea )
	local t = {};
	for r = 0, 3 do
		for _, p in ipairs( PlotsAround( pCenter, r ) ) do
			if #t < n and Dist( p, pCenter ) == r then
				local bOwnCity = p:IsCity() and p:GetOwner() == g_iPlayer;
				if p:IsWater() == bSea and not p:IsMountain() and ( p:GetNumUnits() == 0 or bOwnCity ) and ( bOwnCity or not p:IsCity() ) then
					table.insert( t, p );
				end
			end
		end
	end
	return t;
end

-- A tile 2 to 3 tiles in front of the known enemy city nearest to pFrom, and that city
local function FrontPlot( pFrom )
	local pCity, iBest = nil, 99999;
	for _, city in ipairs( KnownEnemyCities() ) do
		local d = Dist( pFrom, city:Plot() );
		if d < iBest then pCity, iBest = city, d; end
	end
	if pCity == nil then return nil; end
	local pBest, iScore = nil, 99999;
	for _, p in ipairs( PlotsAround( pCity:Plot(), 3 ) ) do
		local d = Dist( p, pCity:Plot() );
		if d >= 2 and not p:IsWater() and not p:IsMountain() then
			local iS = Dist( pFrom, p ) + ( d == 3 and 1 or 0 );
			if iS < iScore then pBest, iScore = p, iS; end
		end
	end
	return pBest, pCity;
end

-- Units waiting for orders hold their position: wounded ones heal, military ones fortify (or sleep), civilians sleep
-- if bCivilians. Only units within iRadius of pCenter when given. Returns fortified, healing, sleeping.
local function SmartHoldPosition( pCenter, iRadius, bCivilians, tSkip )
	local nF, nH, nS = 0, 0, 0;
	for u in Players[ g_iPlayer ]:Units() do
		if u:IsReadyToMove() and ( pCenter == nil or Dist( u:GetPlot(), pCenter ) <= iRadius ) and ( bCivilians or u:IsCombatUnit() )
			and not ( tSkip and tSkip[ u:GetID() ] ) then
			local p = u:GetPlot();
			SelectUnit( u );
			if u:IsCombatUnit() and u:GetCurrHitPoints() < u:GetMaxHitPoints() / 2 and u:CanStartMission( GameInfoTypes.MISSION_HEAL, -1, -1, p, 0 ) then
				PushMission( GameInfoTypes.MISSION_HEAL ); nH = nH + 1;
			elseif u:IsCombatUnit() and u:CanStartMission( GameInfoTypes.MISSION_FORTIFY, -1, -1, p, 0 ) then
				PushMission( GameInfoTypes.MISSION_FORTIFY ); nF = nF + 1;
			elseif u:CanStartMission( GameInfoTypes.MISSION_SLEEP, -1, -1, p, 0 ) then
				PushMission( GameInfoTypes.MISSION_SLEEP ); nS = nS + 1;
			else
				PushMission( GameInfoTypes.MISSION_SKIP ); nS = nS + 1;
			end
		end
	end
	return nF, nH, nS;
end

local function TargetKey( t )
	if t.City then return "c" .. t.City:GetOwner() .. ":" .. t.City:GetID(); end
	return "u" .. t.Unit:GetOwner() .. ":" .. t.Unit:GetID();
end

local function TargetHP( t )
	if t.City then return t.City:GetMaxHitPoints() - t.City:GetDamage(); end
	return t.Unit:GetCurrHitPoints();
end

local function CanAttackNow( u )
	return u:IsCombatUnit() and u:MovesLeft() > 0 and not u:IsOutOfAttacks() and u:IsCanAttack();
end

-- The best attack still worth making, from the current state (nil if none), and the number of units that could
-- still attack. Order of preference: a kill (taking a city above all), then hits on targets the remaining units can
-- kill this turn (ranged first, so melee units finish them), then plain good trades. Never a fight the preview says
-- we lose, no melee attack that leaves the unit under 30 HP without a kill, no melee attack on a city except to take it.
local function SmartPick( b )
	local pPlayer = Players[ g_iPlayer ];
	local tActors = {};
	for _, iID in ipairs( b.Actors ) do
		local u = pPlayer:GetUnitByID( iID );
		if u and not u:IsDead() and not u:IsDelayedDeath() and not b.Skip[ iID ] and CanAttackNow( u ) then table.insert( tActors, u ); end
	end
	if #tActors == 0 then return nil, 0; end
	local tTargets = {};
	for _, e in ipairs( VisibleEnemyUnits() ) do
		local t = { Unit = e, Plot = e:GetPlot() };
		if b.Filter == nil or b.Filter( t ) then table.insert( tTargets, t ); end
	end
	for _, city in ipairs( KnownEnemyCities() ) do
		local t = { City = city, Plot = city:Plot() };
		if b.Filter == nil or b.Filter( t ) then table.insert( tTargets, t ); end
	end
	local tFights, tSum = {}, {};
	for _, u in ipairs( tActors ) do
		local bRanged = u:IsCanAttackRanged();
		for _, t in ipairs( tTargets ) do
			local bOk;
			if bRanged then
				bOk = u:CanRangeStrikeAt( t.Plot:GetX(), t.Plot:GetY(), true, false );
			else
				-- Without a path search, a melee unit attacks only targets it surely reaches: adjacent, or with one
				-- Movement point to spare for terrain, so it never ends its turn next to the enemy without attacking
				local iDist = Dist( u:GetPlot(), t.Plot );
				bOk = ( iDist <= 1 or iDist <= MovesLeft( u ) - 1 ) and not u:IsOnlyDefensive()
					and u:GetDomainType() == ( t.Plot:IsWater() and DomainTypes.DOMAIN_SEA or DomainTypes.DOMAIN_LAND );
			end
			if bOk then
				local iMy, iTheir, bKills, bDies = Predict( u, t.Unit, t.City );
				local k = TargetKey( t );
				tSum[ k ] = ( tSum[ k ] or 0 ) + iMy;
				table.insert( tFights, { Unit = u, Target = t, My = iMy, Their = iTheir, Kills = bKills, Dies = bDies, Ranged = bRanged, Key = k } );
			end
		end
	end
	local tBest, iBest = nil, nil;
	for _, fi in ipairs( tFights ) do
		local u, t = fi.Unit, fi.Target;
		local iHP = TargetHP( t );
		local bOk = not fi.Dies;
		if b.Cond == "SAFE" then bOk = bOk and fi.My >= fi.Their; end
		if b.Cond == "KILL" then bOk = bOk and fi.Kills; end
		if bOk and not fi.Ranged and not fi.Kills and u:GetCurrHitPoints() - fi.Their < 30 then bOk = false; end
		if bOk and t.City and not fi.Ranged and not fi.Kills then bOk = false; end
		if bOk then
			local iValue = t.City and 300 or ( CombatPower( t.Unit ) * ( t.Unit:IsRanged() and 2 or 1 ) );
			local iScore;
			if fi.Kills then
				iScore = 3000 + iValue + ( ( t.City and not fi.Ranged ) and 3000 or 0 ) - fi.Their;
			elseif tSum[ fi.Key ] >= iHP then
				iScore = 1500 + iValue - iHP + ( fi.Ranged and 200 or 0 ) - fi.Their;
			else
				iScore = fi.My - fi.Their + ( fi.Ranged and 30 or 0 );
				if iScore < 15 then bOk = false; end
			end
			if bOk and ( iBest == nil or iScore > iBest ) then tBest, iBest = fi, iScore; end
		end
	end
	return tBest, #tActors;
end

local function FinishBattle()
	local b = g_tBattle;
	g_tBattle = nil;
	if b == nil then return; end
	if b.Attacks == 0 then
		Say( "No attack was worth making, so nobody attacked." );
	else
		local sOut = Plural( b.Attacks, "attack" ) .. ", " .. Plural( b.Kills, "kill" );
		if #b.Captured > 0 then sOut = sOut .. ", captured " .. JoinList( b.Captured ); end
		if b.Held > 0 then sOut = sOut .. ". " .. Plural( b.Held, "unit" ) .. " held back (no good fight)"; end
		Say( "Battle done: " .. sOut .. "." );
	end
	if b.OnFinish then b.OnFinish( b ); end
end

-- Smart attacks run one at a time: plan the best attack, send it, wait until the fight is over, plan again with the
-- real result. tActors may attack once each; fFilter limits the targets; iMax limits the attacks.
local function StartBattle( tActors, fFilter, sCond, iMax, fOnFinish )
	if g_tBattle then return Say( "Still busy with the last fight, one moment." ); end
	local b = { Actors = {}, Filter = fFilter, Cond = sCond, Max = iMax or 60, Skip = {}, Attacks = 0, Kills = 0, Captured = {}, Held = 0, OnFinish = fOnFinish };
	for _, u in ipairs( tActors ) do table.insert( b.Actors, u:GetID() ); end
	b.Order = ORD.Current and ORD.Current.Order.iId;
	g_tBattle = b;
end

-- Called every frame while a battle runs
local function BattleStep()
	local b = g_tBattle;
	if b == nil then return; end
	local pPlayer = Players[ g_iPlayer ];
	if not pPlayer:IsTurnActive() then return FinishBattle(); end
	local p = b.Pending;
	if p then
		p.Frames = p.Frames + 1;
		local u = pPlayer:GetUnitByID( p.UnitID );
		local bGone = u == nil or u:IsDead() or u:IsDelayedDeath();
		local bStarted = bGone or u:IsOutOfAttacks() or u:MovesLeft() < p.Moves;
		if not bStarted then
			if p.Frames < 150 then return; end
			-- The order didn't go through: don't pick this unit again
			b.Skip[ p.UnitID ] = true;
			b.Pending = nil;
			b.Attacks = b.Attacks - 1;
			return;
		end
		local bBusy = Game.IsProcessingMessages() or ( not bGone and u:IsInCombat() ) or p.Plot:IsFighting();
		if p.Frames < 8 or ( bBusy and p.Frames < 900 ) then return; end
		local sResult = "done";
		if p.EnemyOwner then
			local e = Players[ p.EnemyOwner ]:GetUnitByID( p.EnemyID );
			if e == nil or e:IsDead() or e:IsDelayedDeath() then
				sResult = "killed";
				b.Kills = b.Kills + 1;
			else
				sResult = e:GetCurrHitPoints() .. " HP left";
			end
		else
			local city = p.Plot:GetPlotCity();
			if city and city:GetOwner() == g_iPlayer then
				sResult = "captured";
				table.insert( b.Captured, city:GetName() );
			elseif city then
				sResult = ( city:GetMaxHitPoints() - city:GetDamage() ) .. " HP left";
			end
		end
		if bGone then sResult = sResult .. ", our " .. p.Name .. " fell"; end
		AddLine( "  [ICON_BULLET]" .. p.Name .. " -> " .. p.TargetName .. ": " .. sResult );
		b.Skip[ p.UnitID ] = true;
		b.Pending = nil;
		return;
	end
	if b.Attacks >= b.Max then return FinishBattle(); end
	local fi, iActors = SmartPick( b );
	if fi == nil then
		b.Held = iActors or 0;
		return FinishBattle();
	end
	local u, t = fi.Unit, fi.Target;
	local sTarget = t.City and t.City:GetName() or ( Txt( Players[ t.Unit:GetOwner() ]:GetCivilizationAdjectiveKey() ) .. " " .. UnitName( t.Unit ) );
	b.Pending = { UnitID = u:GetID(), Moves = u:MovesLeft(), Frames = 0, Plot = t.Plot, Name = UnitName( u ), TargetName = sTarget,
		EnemyOwner = t.Unit and t.Unit:GetOwner() or nil, EnemyID = t.Unit and t.Unit:GetID() or nil };
	b.Attacks = b.Attacks + 1;
	SelectUnit( u );
	if fi.Ranged then
		PushMission( MissionTypes.MISSION_RANGE_ATTACK, t.Plot:GetX(), t.Plot:GetY() );
	else
		Game.SelectionListMove( t.Plot, false, false, false );
	end
end

-- Best city spot near a settler: river, coast, hills and nearby resources, minus distance
local function SettleScore( p, pFrom )
	local iScore = -2 * Dist( p, pFrom );
	if p:IsRiver() then iScore = iScore + 4; end
	if p:IsCoastalLand() then iScore = iScore + 2; end
	if p:IsHills() then iScore = iScore + 2; end
	for _, q in ipairs( PlotsAround( p, 1 ) ) do
		if q ~= p and q:GetResourceType( g_iTeam ) ~= nil and q:GetResourceType( g_iTeam ) >= 0 then iScore = iScore + 2; end
	end
	return iScore;
end

-- What a city should build when the prompt doesn't say: the strongest land unit with enemies near, else the
-- cheapest building that adds yields, else the cheapest item. Returns order, id, name, reason.
local function SmartItem( city, fCheapest )
	if #EnemiesNear( city:Plot(), 5 ) > 0 then
		local iBest, iPow, iCost = nil, -1, 0;
		for row in GameInfo.Units() do
			local iP = math.max( row.Combat or 0, row.RangedCombat or 0 );
			if iP > 0 and row.Domain == "DOMAIN_LAND" and city:CanTrain( row.ID, 0 ) and ( iP > iPow or ( iP == iPow and row.Cost < iCost ) ) then
				iBest, iPow, iCost = row.ID, iP, row.Cost;
			end
		end
		if iBest then
			return OrderTypes.ORDER_TRAIN, iBest, Txt( GameInfo.Units[ iBest ].Description ), "enemies are near " .. city:GetName() .. ", so I picked the strongest unit it can train";
		end
	end
	local iBest, iCost = nil, 999999;
	for row in GameInfo.Buildings() do
		if W.YieldBuilding[ row.ID ] and not W.Wonder[ row.ID ] and row.Cost > 0 and row.Cost < iCost and city:CanConstruct( row.ID ) then
			iBest, iCost = row.ID, row.Cost;
		end
	end
	if iBest then
		return OrderTypes.ORDER_CONSTRUCT, iBest, Txt( GameInfo.Buildings[ iBest ].Description ), "I picked the cheapest building that adds yields";
	end
	local iOrder, iID, sName = fCheapest( city, false );
	if iOrder == nil then return nil; end
	return iOrder, iID, sName, "I picked " .. sName .. ", it was the cheapest";
end

-- The best tile near a worker for an improvement ("improve the land"): unimproved own tiles, a resource first, then
-- tiles that are worked; the build is the resource's improvement, a mine on hills or a farm. Returns plot, build.
local function SmartImproveTile( u, tTaken )
	local pFrom = u:GetPlot();
	local pBest, iBuildBest, iBest = nil, nil, nil;
	for _, p in ipairs( PlotsAround( pFrom, 4 ) ) do
		if p:GetOwner() == g_iPlayer and not p:IsCity() and p:GetImprovementType() == -1 and not tTaken[ p ] then
			local tTry = {};
			local iRes = p:GetResourceType( g_iTeam );
			if iRes and iRes >= 0 and W.ResourceBuilds[ iRes ] then
				for _, iB in ipairs( W.ResourceBuilds[ iRes ] ) do table.insert( tTry, iB ); end
			end
			if p:IsHills() and GameInfoTypes.BUILD_MINE then table.insert( tTry, GameInfoTypes.BUILD_MINE ); end
			if GameInfoTypes.BUILD_FARM then table.insert( tTry, GameInfoTypes.BUILD_FARM ); end
			for _, iB in ipairs( tTry ) do
				if u:CanBuild( p, iB, 0, 1 ) then
					local iScore = -Dist( pFrom, p ) + ( ( iRes and iRes >= 0 ) and 5 or 0 ) + ( p:IsBeingWorked() and 3 or 0 );
					if iBest == nil or iScore > iBest then pBest, iBuildBest, iBest = p, iB, iScore; end
					break;
				end
			end
		end
	end
	return pBest, iBuildBest;
end

-- Prompts without an action: a concrete suggestion from the situation
local function Suggest()
	local pPlayer = Players[ g_iPlayer ];
	local tIDs = {};
	for u in pPlayer:Units() do if CanAttackNow( u ) then table.insert( tIDs, u:GetID() ); end end
	local fi = SmartPick( { Actors = tIDs, Skip = {} } );
	if fi then
		local t = fi.Target;
		local sTarget = t.City and t.City:GetName() or EnemyDesc( t.Unit );
		return Say( "Suggestion: " .. UnitName( fi.Unit ) .. " can attack " .. sTarget .. ( fi.Kills and " and should win" or "" ) .. ". Say \"attack\"." );
	end
	for city in pPlayer:Cities() do
		if not city:IsProduction() then return Say( "Suggestion: " .. city:GetName() .. " has nothing to build. Say \"build something in " .. city:GetName() .. "\"." ); end
	end
	local iTech = pPlayer:GetCurrentResearch();
	if ( iTech == nil or iTech < 0 ) and pPlayer:GetNumCities() > 0 then return Say( "Suggestion: we aren't researching anything. Say \"research\"." ); end
	for row in GameInfo.Policies() do
		if pPlayer:CanAdoptPolicy( row.ID ) and not pPlayer:HasPolicy( row.ID ) then return Say( "Suggestion: we can adopt a policy. Say \"adopt\"." ); end
	end
	for u in pPlayer:Units() do
		if u:IsPromotionReady() then return Say( "Suggestion: units can be promoted. Say \"promote all\"." ); end
	end
	local iReady = 0;
	for u in pPlayer:Units() do if u:IsReadyToMove() then iReady = iReady + 1; end end
	if iReady > 0 then return Say( "Suggestion: " .. Plural( iReady, "unit" ) .. " wait for orders. Say \"fortify\", \"move the army\" or \"improve\" for workers." ); end
	return Say( "Everything is in order. Say \"end turn\"." );
end

--------------------------------------------------------------------------------------------------------------------
-- Actions
--------------------------------------------------------------------------------------------------------------------
local A = {};

-- Group attack ("all archers attack", "attack with everything"): every unit attacks once, ranged units first.
-- The damage already sent at a target is counted, so no unit attacks a target that should be dead by then.
-- Without a condition each unit takes its nearest target (the weakest when equally near); with one, only fights that
-- meet it, best first.
local function GroupAttack( tPairs, sCond, bTargetNamed )
	local tByUnit, tUnits = {}, {};
	for _, p in ipairs( tPairs ) do
		local iID = p.Unit:GetID();
		if tByUnit[ iID ] == nil then tByUnit[ iID ] = {}; table.insert( tUnits, p.Unit ); end
		table.insert( tByUnit[ iID ], p );
	end
	table.sort( tUnits, function( a, b )
		local ra, rb = a:IsCanAttackRanged(), b:IsCanAttackRanged();
		if ra ~= rb then return ra; end
		return a:GetID() < b:GetID();
	end );
	local function Key( t )
		if t.City then return "c" .. t.City:GetOwner() .. ":" .. t.City:GetID(); end
		return "u" .. t.Unit:GetOwner() .. ":" .. t.Unit:GetID();
	end
	local function HP( t )
		if t.City then return t.City:GetMaxHitPoints() - t.City:GetDamage(); end
		return t.Unit:GetCurrHitPoints();
	end
	local tDealt, tCount, tNames = {}, {}, {};
	local iAttacks, iHeld = 0, 0;
	for _, u in ipairs( tUnits ) do
		local tBest, iBest, iDmg = nil, nil, 0;
		for _, p in ipairs( tByUnit[ u:GetID() ] ) do
			local iLeft = HP( p.Target ) - ( tDealt[ Key( p.Target ) ] or 0 );
			if iLeft > 0 then
				local iMy, iTheir, _, bDies = Predict( u, p.Target.Unit, p.Target.City );
				local bKills = iMy >= iLeft;
				local bOk = true;
				if sCond then bOk = not bDies and ( sCond ~= "SAFE" or iMy >= iTheir ) and ( sCond ~= "KILL" or bKills ); end
				if bOk then
					local iScore = sCond and ( iMy - iTheir + ( bKills and 50 or 0 ) ) or ( -p.Dist * 1000 - iLeft );
					if iBest == nil or iScore > iBest then tBest, iBest, iDmg = p, iScore, iMy; end
				end
			end
		end
		if tBest then
			local t = tBest.Target;
			local k = Key( t );
			tDealt[ k ] = ( tDealt[ k ] or 0 ) + iDmg;
			if tCount[ k ] == nil then
				tCount[ k ] = 0;
				table.insert( tNames, k );
				tNames[ k ] = t.City and t.City:GetName() or EnemyDesc( t.Unit );
			end
			tCount[ k ] = tCount[ k ] + 1;
			SelectUnit( u );
			if tBest.Ranged then
				PushMission( MissionTypes.MISSION_RANGE_ATTACK, t.Plot:GetX(), t.Plot:GetY() );
			else
				Game.SelectionListMove( t.Plot, false, false, false );
			end
			iAttacks = iAttacks + 1;
		else
			iHeld = iHeld + 1;
		end
	end
	if iAttacks == 0 then
		if sCond then return Say( "I checked every unit and no fight meets your condition, so everyone held back. Good thing you asked me to be careful!" ); end
		return Fail( "every target in reach should already be dead. Overkill is not my style." );
	end
	local tParts = {};
	for _, k in ipairs( tNames ) do table.insert( tParts, tCount[ k ] .. "x " .. tNames[ k ] ); end
	local tGuesses = {};
	if not bTargetNamed then table.insert( tGuesses, "you didn't say what to attack, so each unit went for its nearest target" ); end
	if not sCond then table.insert( tGuesses, "I didn't check the odds, I only made sure nobody hits a target that should already be dead" ); end
	local sHeld = "";
	if iHeld > 0 then sHeld = " " .. Plural( iHeld, "unit" ) .. ( sCond and " held back because the odds were bad." or " had nothing left to attack." ); end
	Reply( Plural( iAttacks, "attack" ) .. ": " .. table.concat( tParts, "; " ) .. "." .. sHeld, tGuesses );
end

function TAC.EnemyTargets( dTarget, pNear )
	if ORD.Current and ORD.Current.Enemies and ( dTarget.It or dTarget.Them or not dTarget.Named and not dTarget.HasPlace ) then
		local t = {};
		for _, e in ipairs( ORD.Current.Enemies ) do
			local u = Players[ e.Owner ]:GetUnitByID( e.ID );
			if u and not u:IsDead() and not u:IsDelayedDeath() then table.insert( t, { Unit = u, Plot = u:GetPlot() } ); end
		end
		return t, true;
	end
	-- Targets: enemy units and cities matching the target description
	local tTargets = {};
	local bTargetNamed = dTarget.NumClasses > 0 or dTarget.Category ~= nil or #dTarget.Cities > 0 or dTarget.Coord ~= nil or dTarget.Qualifier ~= nil or dTarget.Capital;
	local pTargetPlace = ( dTarget.Direction or dTarget.Terrain ) and ResolvePlace( { Cities = dTarget.Cities, Direction = dTarget.Direction, Terrain = dTarget.Terrain, Distance = dTarget.Distance } ) or nil;
	local bCityWord = Has( dTarget.Text, "city" ) or Has( dTarget.Text, "cities" ) or dTarget.Capital;
	local bOnlyCities = ( #dTarget.Cities > 0 or bCityWord ) and dTarget.NumClasses == 0 and dTarget.Category == nil and dTarget.Direction == nil and not pNear;
	if not bOnlyCities then
		for _, u in ipairs( VisibleEnemyUnits() ) do
			local bOk = true;
			if dTarget.NumClasses > 0 then bOk = dTarget.Classes[ u:GetUnitClassType() ] == true; end
			if bOk and dTarget.Category then bOk = MatchesCategory( u, dTarget.Category ); end
			if bOk and dTarget.Coord then bOk = u:GetPlot() == dTarget.Coord; end
			if bOk and dTarget.Qualifier == "WOUNDED" then bOk = u:IsHurt(); end
			if bOk and pNear then bOk = Dist( u:GetPlot(), pNear ) <= 3; end
			if bOk and pTargetPlace then bOk = Dist( u:GetPlot(), pTargetPlace ) <= 1; end
			if bOk and #dTarget.Cities > 0 and not pTargetPlace then bOk = Dist( u:GetPlot(), dTarget.Cities[ 1 ]:Plot() ) <= 3; end
			if bOk then table.insert( tTargets, { Unit = u, Plot = u:GetPlot() } ); end
		end
	end
	if dTarget.NumClasses == 0 and dTarget.Category == nil and dTarget.Qualifier == nil then
		for _, city in ipairs( KnownEnemyCities() ) do
			local bOk = true;
			if #dTarget.Cities > 0 then
				bOk = false;
				for _, c2 in ipairs( dTarget.Cities ) do if c2 == city then bOk = true; end end
			end
			if bOk and pNear then bOk = Dist( city:Plot(), pNear ) <= 3; end
			if bOk and dTarget.Capital then bOk = city:IsCapital(); end
			if bOk and dTarget.Coord then bOk = city:Plot() == dTarget.Coord; end
			if bOk then table.insert( tTargets, { City = city, Plot = city:Plot() } ); end
		end
	end
	return tTargets, bTargetNamed;
end

--------------------------------------------------------------------------------------------------------------------
-- Tactical movement
--------------------------------------------------------------------------------------------------------------------
function TAC.Threats()
	local t = {};
	for _, u in ipairs( VisibleEnemyUnits() ) do
		if u:IsCombatUnit() then
			local p = u:GetPlot();
			local _, d = NearestCity( p, true );
			if d <= 6 then table.insert( t, { Unit = u, Plot = p } ); end
		end
	end
	return t;
end

-- Average in hex-map coordinates, unwrapping around the first unit at the map seam.
function TAC.Centroid( t )
	local w, h = Map.GetGridSize();
	local pFirst = t[ 1 ].Plot;
	local x0, y0 = pFirst:GetX(), pFirst:GetY();
	local x, y = 0, 0;
	for _, target in ipairs( t ) do
		local px, py = target.Plot:GetX(), target.Plot:GetY();
		if Map.IsWrapX() then px = x0 + ( px - x0 + w / 2 ) % w - w / 2; end
		if Map.IsWrapY() then py = y0 + ( py - y0 + h / 2 ) % h - h / 2; end
		x, y = x + px + ( py % 2 ) / 2, y + py;
	end
	return x / #t, y / #t;
end

function TAC.CenterDistance( p, x, y )
	local w, h = Map.GetGridSize();
	local dx, dy = p:GetX() + ( p:GetY() % 2 ) / 2 - x, p:GetY() - y;
	if Map.IsWrapX() then dx = ( dx + w / 2 ) % w - w / 2; end
	if Map.IsWrapY() then dy = ( dy + h / 2 ) % h - h / 2; end
	return dx * dx + dy * dy * 0.75;
end

function TAC.Front( pFrom )
	local t = TAC.Threats();
	if #t > 0 then
		local x, y = TAC.Centroid( t );
		local city, iCity = nil, math.huge;
		for c in Players[ g_iPlayer ]:Cities() do
			local d = TAC.CenterDistance( c:Plot(), x, y );
			if d < iCity then city, iCity = c, d; end
		end
		local pBest, iBest = nil, math.huge;
		for _, target in ipairs( t ) do
			for _, p in ipairs( PlotsAround( target.Plot, 2 ) ) do
				if Dist( p, target.Plot ) == 2 and not p:IsWater() and not p:IsMountain()
					and not ( p:IsCity() and IsAtWarWith( p:GetOwner() ) )
					and Dist( p, city:Plot() ) < Dist( target.Plot, city:Plot() ) then
					local bClear = true;
					for _, enemy in ipairs( t ) do
						if Dist( p, enemy.Plot ) < 2 then bClear = false; break; end
					end
					local d = TAC.CenterDistance( p, x, y );
					if bClear and d < iBest then pBest, iBest = p, d; end
				end
			end
		end
		if pBest then return pBest, "the front near " .. city:GetName(); end
	end
	local pAnchor = pFrom;
	if not pAnchor then
		local capital = Players[ g_iPlayer ]:GetCapitalCity();
		pAnchor = capital and capital:Plot();
	end
	if pAnchor then
		local p, sWhere = TAC.FrontLine( pAnchor );
		if p then return p, sWhere; end
		local pDeep, city = FrontPlot( pAnchor );
		if pDeep then return pDeep, "the front at " .. city:GetName(); end
	end
end

-- No enemies in sight: the front is a few tiles out from our city that faces the nearest enemy (a known enemy city,
-- else an enemy's start position), on our or neutral land, closest to the enemy, hills and forest preferred.
function TAC.FrontLine( pFrom )
	local tTargets = {};
	for _, city in ipairs( KnownEnemyCities() ) do table.insert( tTargets, { Plot = city:Plot(), Name = city:GetName() } ); end
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local other = Players[ i ];
		if other and other:IsAlive() and i ~= g_iPlayer and IsAtWarWith( i ) then
			local ok, pStart = pcall( function() return other:GetStartingPlot(); end );
			if ok and pStart then table.insert( tTargets, { Plot = pStart, Name = Txt( other:GetCivilizationShortDescriptionKey() ) } ); end
		end
	end
	local target, iTarget = nil, math.huge;
	for _, e in ipairs( tTargets ) do
		local d = Dist( pFrom, e.Plot );
		if d < iTarget then target, iTarget = e, d; end
	end
	if not target then return nil; end
	local anchor, iAnchor = nil, math.huge;
	for city in Players[ g_iPlayer ]:Cities() do
		local d = Dist( city:Plot(), target.Plot );
		if d < iAnchor then anchor, iAnchor = city, d; end
	end
	if not anchor then return nil; end
	local pBest, iBest = nil, math.huge;
	for _, p in ipairs( PlotsAround( anchor:Plot(), 4 ) ) do
		local iOwner = p:GetOwner();
		local bOurs = iOwner == -1 or iOwner == g_iPlayer or ( Players[ iOwner ] and Players[ iOwner ]:GetTeam() == g_iTeam );
		local d = Dist( p, anchor:Plot() );
		if bOurs and d >= 2 and not p:IsWater() and not p:IsMountain() and not p:IsCity()
			and Dist( p, target.Plot ) < iAnchor then
			local iScore = Dist( p, target.Plot ) * 10;
			if p:IsHills() then iScore = iScore - 4; end
			local iFeature = p:GetFeatureType();
			if iFeature == GameInfoTypes.FEATURE_FOREST or iFeature == GameInfoTypes.FEATURE_JUNGLE then iScore = iScore - 3; end
			if iScore < iBest then pBest, iBest = p, iScore; end
		end
	end
	if not pBest then return nil; end
	return pBest, "the front between " .. anchor:GetName() .. " and " .. target.Name;
end

function TAC.Parse( c, sAction )
	local sObject, sWith = SplitAt( c.After, { "with", "using" } );
	local sAnchor;
	-- LINE uses the whole place phrase, including directions such as "east of Rome".
	if sAction ~= "LINE" then
		sObject, sAnchor = SplitAt( sObject, { "from", "at", "near", "around" } );
	end
	if sWith then
		local sTrailing;
		sWith, sTrailing = SplitAt( sWith, { "from" } );
		sAnchor = sAnchor or sTrailing;
	end
	if sAction == "RETREAT" then
		return Describe( c.Before .. sObject .. ( sWith or "" ), c.Cities ), nil, Describe( sAnchor or " ", c.Cities );
	end
	return Describe( c.Before .. ( sWith or "" ), c.Cities ), Describe( sObject, c.Cities ), Describe( sAnchor or " ", c.Cities );
end

function TAC.GuardTargets( d, dAnchor, pNear, bGuess )
	if d.Enemy then return {}; end
	if not d.Named then
		local city = d.Cities[ 1 ] or ( d.Capital and Players[ g_iPlayer ]:GetCapitalCity() );
		if city and city:GetOwner() == g_iPlayer then return { { City = city, Plot = city:Plot() } }; end
		if not bGuess then return {}; end
	end
	local tUnits = FilterByPlace( OwnUnits( d, function( u )
		return d.Named or u:IsFound() or IsWorker( u ) or MatchesCategory( u, "SIEGE" )
			or u:GetUnitClassType() == GameInfoTypes.UNITCLASS_GREAT_GENERAL;
	end ), dAnchor.HasPlace and dAnchor or d );
	SortUnits( tUnits, d, pNear );
	local t = {};
	for _, u in ipairs( tUnits ) do
		table.insert( t, { Unit = u, Plot = u:GetPlot() } );
		if not d.All then break; end
	end
	return t;
end

-- Predict uses the defender's current tile, so this is an estimate of next turn's damage.
function TAC.Danger( pPlot, pUnit, tEnemies, tCities )
	local iDamage = 0;
	for _, e in ipairs( tEnemies or VisibleEnemyUnits() ) do
		if e:IsCombatUnit() then
			local iReach = e:IsRanged() and e:Range() + 1 or e:MaxMoves() / MOVE_DENOM;
			if Dist( e:GetPlot(), pPlot ) <= iReach then
				iDamage = iDamage + Predict( e, pUnit, nil );
			end
		end
	end
	for _, city in ipairs( tCities or KnownEnemyCities() ) do
		if Dist( city:Plot(), pPlot ) <= 2 then iDamage = iDamage + city:GetStrengthValue() / 100 * 3; end
	end
	return iDamage, iDamage >= pUnit:GetCurrHitPoints();
end

function TAC.TileKey( p )
	return p:GetX() .. ":" .. p:GetY();
end

function TAC.Passable( p, u )
	local iDomain = u:GetDomainType();
	return ( iDomain == DomainTypes.DOMAIN_LAND or iDomain == DomainTypes.DOMAIN_SEA )
		and p:IsWater() == ( iDomain == DomainTypes.DOMAIN_SEA ) and not p:IsMountain() and not p:IsImpassable()
		and not ( p:IsCity() and IsAtWarWith( p:GetOwner() ) )
		and ( p:GetOwner() < 0 or u:CanEnterTerritory( p:GetTeam(), false, p:IsCity() ) );
end

function TAC.Free( p, u )
	local n = p:GetNumUnits();
	return TAC.Passable( p, u ) and ( n == 0 or ( n == 1 and Dist( p, u:GetPlot() ) == 0 ) );
end

-- Explore short legal paths with the DLL's terrain movement costs. An expensive last step may use up the turn.
function TAC.Reachable( u, iRadius )
	local pFrom = u:GetPlot();
	local tQueue = { { Plot = pFrom, Moves = u:MovesLeft() } };
	local tBest = { [ TAC.TileKey( pFrom ) ] = u:MovesLeft() };
	local tPlots = { pFrom };
	local i = 1;
	while i <= #tQueue do
		local from = tQueue[ i ];
		i = i + 1;
		if from.Moves > 0 and from.Moves == tBest[ TAC.TileKey( from.Plot ) ] then
			for _, p in ipairs( PlotsAround( from.Plot, 1 ) ) do
				if Dist( p, from.Plot ) == 1 and Dist( p, pFrom ) <= iRadius and TAC.Free( p, u ) then
					local k = TAC.TileKey( p );
					local iLeft = math.max( 0, from.Moves - p:MovementCost( u, from.Plot ) );
					if tBest[ k ] == nil then table.insert( tPlots, p ); end
					if iLeft > ( tBest[ k ] or -1 ) then
						tBest[ k ] = iLeft;
						table.insert( tQueue, { Plot = p, Moves = iLeft } );
					end
				end
			end
		end
	end
	return tPlots;
end

function TAC.Plan( sAction, tUnits, tTargets, pAnchor, tGuesses, tEnemies, tCities )
	local tPlots = {};
	local function Add( p, iScore, fUnit, tTarget )
		table.insert( tPlots, { Plot = p, Score = iScore, Accepts = fUnit, Target = tTarget } );
	end
	if sAction == "RETREAT" then
		for _, u in ipairs( tUnits ) do
			local city, d = NearestCity( u:GetPlot(), true );
			local fUnit = function( other ) return other == u; end;
			if city and d <= 4 then Add( city:Plot(), math.huge, fUnit ); end
			for _, p in ipairs( TAC.Reachable( u, 3 ) ) do
				Add( p, -TAC.Danger( p, u, tEnemies, tCities ), fUnit );
			end
		end
	elseif sAction == "LINE" then
		local tThreats = TAC.Threats();
		if #tThreats == 0 then
			local _, city = FrontPlot( pAnchor );
			if city then tThreats = { { Plot = city:Plot() } }; end
		end
		local pEnemy;
		if #tThreats > 0 then
			local x, y = TAC.Centroid( tThreats );
			local pFirst = tThreats[ 1 ].Plot;
			local w, h = Map.GetGridSize();
			local iy = math.floor( y + 0.5 );
			local ix = math.floor( x - ( iy % 2 ) / 2 + 0.5 );
			if Map.IsWrapX() then ix = ix % w; end
			if Map.IsWrapY() then iy = iy % h; end
			pEnemy = Map.GetPlot( ix, iy ) or pFirst;
		end
		local city = NearestCity( pAnchor, true );
		if not pEnemy or Dist( pEnemy, pAnchor ) == 0 then
			pEnemy = city and city:Plot() or pAnchor;
		end
		local iRing = Dist( pAnchor, pEnemy );
		for _, p in ipairs( PlotsAround( pAnchor, math.min( #tUnits, iRing * 3 ) ) ) do
			if Dist( p, pEnemy ) == iRing then
				local d = city and Dist( p, city:Plot() ) or 0;
				Add( p, -Dist( p, pAnchor ) - d / ( d + 1 ) );
			end
		end
	else
		local tAnchors = {};
		for _, target in ipairs( tTargets ) do
			local pTarget = target.Plot;
			local city = sAction == "BLOCK" and not pAnchor and NearestCity( pTarget, true );
			local pProtected = pAnchor or ( city and city:Plot() );
			if city and not tAnchors[ city:GetName() ] then
				tAnchors[ city:GetName() ] = true;
				table.insert( tGuesses, "protecting " .. city:GetName() .. ", the nearest city" );
			end
			if sAction ~= "BLOCK" or pProtected then
				for _, p in ipairs( PlotsAround( pTarget, sAction == "SIEGE" and 2 or 1 ) ) do
					local d = Dist( p, pTarget );
					if sAction == "SIEGE" and d > 0 then
						Add( p, g_bSmart and d or 0, function( u )
							local bRanged = u:IsRanged() or MatchesCategory( u, "SIEGE" );
							return ( d == 2 ) == bRanged;
						end, target );
					elseif sAction == "BLOCK" and d == 1 and Dist( p, pProtected ) < Dist( pTarget, pProtected ) then
						local bCover = p:IsHills() or IsTerrain( p, "FOREST" ) or IsTerrain( p, "JUNGLE" );
						Add( p, bCover and 2 or 1, nil, target );
					elseif sAction == "GUARD" and ( d == 1 or target.City ) then
						Add( p, d == 0 and 1 or 0, function( u ) return not target.Unit or u:GetID() ~= target.Unit:GetID(); end, target );
					elseif sAction == "SURROUND" and d == 1 then
						Add( p, 0, nil, target );
					end
				end
			end
		end
	end
	return tPlots;
end

function TAC.Assign( tUnits, tPlots, sAction, bGuess, tEnemies, tCities, tPriorMoves )
	local tAssign, tTaken, tUsed, tCovered = {}, {}, {}, {};
	local function PickUnit( t )
		local uBest, iBest = nil, math.huge;
		for _, u in ipairs( tUnits ) do
			if not tUsed[ u:GetID() ] and ( not t.Accepts or t.Accepts( u ) ) and TAC.Free( t.Plot, u )
				and ( Dist( t.Plot, u:GetPlot() ) == 0 or ( u:MovesLeft() > 0 and not u:IsImmobile() ) ) then
				local n = g_bSmart and TAC.Danger( t.Plot, u, tEnemies, tCities ) or 0;
				local pFrom = ( tPriorMoves and tPriorMoves[ u:GetID() ] ) or u:GetPlot();
				local d = Dist( pFrom, t.Plot );
				if bGuess and g_bSmart and ( sAction == "BLOCK" or sAction == "SURROUND" or sAction == "LINE" )
					and not MatchesCategory( u, "MELEE" ) then d = d + 10000; end
				if d < iBest and n <= u:GetCurrHitPoints() * 0.6 then uBest, iBest = u, d; end
			end
		end
		return uBest, iBest;
	end
	while #tAssign < #tUnits do
		local tBest, uBest, iBest, iBestScore = nil, nil, math.huge, -math.huge;
		for _, t in ipairs( tPlots ) do
			-- Cover distinct targets first. Grow a line from its seed without leaving gaps.
			local iScore = t.Score + ( t.Target and not tCovered[ t.Target ] and 10 or 0 );
			if iScore >= iBestScore and not tTaken[ TAC.TileKey( t.Plot ) ] then
				local bConnected = sAction ~= "LINE" or #tAssign == 0;
				if not bConnected then
					for _, a in ipairs( tAssign ) do
						if Dist( a.Plot, t.Plot ) == 1 then bConnected = true; break; end
					end
				end
				if bConnected then
					local u, d = PickUnit( t );
					if u and ( iScore > iBestScore or d < iBest ) then
						tBest, uBest, iBest, iBestScore = t, u, d, iScore;
					end
				end
			end
		end
		if not tBest then break; end
		local pPrior = tPriorMoves and tPriorMoves[ uBest:GetID() ];
		table.insert( tAssign, { Unit = uBest, Plot = tBest.Plot, Prior = pPrior } );
		tTaken[ TAC.TileKey( tBest.Plot ) ], tUsed[ uBest:GetID() ] = true, true;
		for _, t in ipairs( tPlots ) do
			if t.Target and Dist( t.Plot, tBest.Plot ) == 0 and ( not t.Accepts or t.Accepts( uBest ) ) then
				tCovered[ t.Target ] = true;
			end
		end
	end
	return tAssign, tCovered;
end

function TAC.Execute( tAssign, sThen, bQueued )
	for _, t in ipairs( tAssign ) do
		local u, p = t.Unit, t.Plot;
		local bMove = Dist( t.Prior or u:GetPlot(), p ) > 0;
		local bFollow = bMove or t.Prior ~= nil;
		SelectUnit( u );
		if bMove then Game.SelectionListMove( p, false, bQueued or false, false ); end
		if sThen == "FORTIFY" then
			local bFortify = bFollow and u:IsEverFortifyable()
				or ( not bFollow and u:CanStartMission( GameInfoTypes.MISSION_FORTIFY, -1, -1, p, 0 ) );
			PushMission( bFortify and GameInfoTypes.MISSION_FORTIFY or GameInfoTypes.MISSION_SLEEP, -1, -1, bFollow );
		elseif sThen == "HEAL" and u:IsHurt() then
			PushMission( GameInfoTypes.MISSION_HEAL, -1, -1, bFollow );
		end
	end
end

function TAC.Run( c, sAction )
	local dActor, dObject, dAnchor = TAC.Parse( c, sAction );
	local tGuesses, tTargets = {}, {};
	local city = Players[ g_iPlayer ]:GetCapitalCity();
	local pHome = city and city:Plot();
	local pAnchor = dAnchor.HasPlace and ResolvePlace( dAnchor, pHome ) or nil;
	local bInherited = not dActor.Named and c.Queued and c.PriorMoves and sAction ~= "RETREAT";
	if bInherited then dActor.Them, dActor.Named, dActor.All = true, true, true; end
	local tEnemies, tCities = VisibleEnemyUnits(), KnownEnemyCities();
	local tUnits = FilterByPlace( OwnUnits( dActor, function( u )
		if not dActor.Named and not u:IsCombatUnit() then return false; end
		if not dActor.Named and sAction == "RETREAT" then
			return u:GetCurrHitPoints() < u:GetMaxHitPoints() / 2 and #EnemiesNear( u:GetPlot(), 2 ) > 0;
		end
		return dActor.Named or not g_bSmart or ( u:IsReadyToMove() and u:GetCurrHitPoints() >= u:GetMaxHitPoints() / 2 );
	end ), dActor );
	if #tUnits == 0 then return Fail( "I couldn't find any units for that order." ); end
	SortUnits( tUnits, dActor, pAnchor );
	local pNear = pAnchor or ( dActor.Named and tUnits[ 1 ]:GetPlot() ) or pHome or tUnits[ 1 ]:GetPlot();
	local sWhere;
	if sAction == "LINE" then
		if dObject.HasPlace or dObject.Direction then
			pAnchor, sWhere = ResolvePlace( dObject, pNear );
		else
			pAnchor, sWhere = TAC.Front( pNear );
			if pAnchor then table.insert( tGuesses, "forming the line at the front" ); end
		end
		if not pAnchor then return Fail( "I couldn't find a place to form the line." ); end
		sWhere = sWhere or Where( pAnchor );
	elseif sAction == "GUARD" then
		local bGuess = not dObject.Named and #dObject.Cities == 0 and not dObject.Capital and not dObject.Enemy;
		tTargets = TAC.GuardTargets( dObject, dAnchor, pNear, bGuess );
		if bGuess and #tTargets > 0 then table.insert( tGuesses, "I picked the nearest unit to escort" ); end
	elseif sAction ~= "RETREAT" then
		local bNamed;
		tTargets, bNamed = TAC.EnemyTargets( dObject, sAction ~= "BLOCK" and pAnchor or nil );
		if sAction == "SIEGE" then
			local tOnlyCities = {};
			for _, t in ipairs( tTargets ) do
				if t.City then table.insert( tOnlyCities, t ); end
			end
			tTargets = tOnlyCities;
			if not bNamed and #tTargets > 0 then table.insert( tGuesses, "I picked the nearest enemy city" ); end
		elseif not bNamed then
			tTargets = TAC.Threats();
			if sAction == "SURROUND" and pAnchor then
				local tNear = {};
				for _, t in ipairs( tTargets ) do if Dist( t.Plot, pAnchor ) <= 3 then table.insert( tNear, t ); end end
				tTargets = tNear;
			end
			if #tTargets > 0 then table.insert( tGuesses, "I targeted the enemies near our cities" ); end
		end
		if ( bNamed or sAction == "SIEGE" ) and not dObject.All and #tTargets > 1 then
			local iBest = 1;
			for i = 2, #tTargets do
				if Dist( tTargets[ i ].Plot, pNear ) < Dist( tTargets[ iBest ].Plot, pNear ) then iBest = i; end
			end
			tTargets = { tTargets[ iBest ] };
		end
	end
	if sAction ~= "RETREAT" and sAction ~= "LINE" and #tTargets == 0 then
		return Fail( sAction == "GUARD" and "I couldn't find an own unit or city to guard." or "I couldn't find an enemy target like that." );
	end
	local pSort = ( tTargets[ 1 ] and tTargets[ 1 ].Plot ) or pAnchor;
	SortUnits( tUnits, dActor, pSort );
	local bWoundedGroup = sAction == "RETREAT" and dActor.Qualifier == "WOUNDED" and dActor.NumClasses == 0 and not dActor.Category and not dActor.It;
	if dActor.Named and not dActor.All and not bWoundedGroup then tUnits = { tUnits[ 1 ] }; end
	if bInherited then
		table.insert( tGuesses, "I used the units from the move order" );
	elseif not dActor.Named then
		local sGuess = g_bSmart and "healthy military units waiting for orders" or "the nearest suitable units";
		if sAction == "RETREAT" then sGuess = "units below half health within two tiles of an enemy"; end
		table.insert( tGuesses, "I chose " .. sGuess );
	end

	local tPlots = TAC.Plan( sAction, tUnits, tTargets, pAnchor, tGuesses, tEnemies, tCities );
	local tAssign, tCovered = TAC.Assign( tUnits, tPlots, sAction, not dActor.Named, tEnemies, tCities, c.PriorMoves );
	if #tAssign == 0 then return Fail( Plural( #tUnits, "unit" ) .. " had no " .. ( g_bSmart and "safe, " or "" ) .. "free tile." ); end
	local tNames, tPositionedTargets = {}, {};
	for _, t in ipairs( tTargets ) do
		if tCovered[ t ] then
			table.insert( tPositionedTargets, t );
			table.insert( tNames, t.City and t.City:GetName() or ( sAction == "GUARD" and UnitDesc( t.Unit ) or EnemyDesc( t.Unit ) ) );
		end
	end
	local sDetail = #tNames > 0 and ( " " .. JoinList( tNames, 3 ) ) or "";
	if sWhere then sDetail = " at " .. sWhere; end
	if sAction == "BLOCK" and pAnchor then
		local protected = pAnchor:GetPlotCity();
		sDetail = sDetail .. ( protected and ( " from " .. protected:GetName() ) or ( " " .. Where( pAnchor ) ) );
	end
	local sThen = ( sAction == "RETREAT" and "HEAL" )
		or ( ( sAction == "BLOCK" or sAction == "LINE" or sAction == "GUARD" ) and "FORTIFY" );
	TAC.Execute( tAssign, sThen, c.Queued );
	local pLast = pAnchor or ( tTargets[ 1 ] and tTargets[ 1 ].Plot ) or tAssign[ 1 ].Plot;
	g_tLastPlace = { X = pLast:GetX(), Y = pLast:GetY() };
	local tVerbs = { BLOCK = "block", SURROUND = "surround", GUARD = "guard", RETREAT = "retreat", LINE = "form a line", SIEGE = "besiege" };
	local sVerb = tVerbs[ sAction ];
	if #tAssign == 1 then sVerb = sAction == "LINE" and "forms a line" or sVerb .. "s"; end
	local sDone = Plural( #tAssign, "unit" ) .. " " .. sVerb .. sDetail .. ".";
	if #tAssign < #tUnits then
		sDone = sDone .. " " .. Plural( #tUnits - #tAssign, "unit" ) .. " had no free tile.";
	end
	Reply( sDone, tGuesses );
	if sAction == "SURROUND" or sAction == "SIEGE" then return { Assign = tAssign, Targets = tPositionedTargets }; end
	return true;
end

for _, sAction in ipairs( { "BLOCK", "SURROUND", "GUARD", "RETREAT", "LINE", "SIEGE" } ) do
	A[ sAction ] = function( c ) return TAC.Run( c, sAction ); end
end


function A.ATTACK( c )
	local s = c.Text;
	local sMain, sWith = SplitAt( c.After, { "with", "using", "by" } );
	local dActor = Describe( c.Before .. ( sWith or "" ), c.Cities );
	local dTarget = Describe( sMain, c.Cities );
	local sCond = ConditionOf( s );
	local tGuesses = {};

	local function CanAttack( u )
		return u:IsCombatUnit() and u:MovesLeft() > 0 and not u:IsOutOfAttacks() and u:IsCanAttack();
	end
	local tActors = FilterByPlace( OwnUnits( dActor, CanAttack ), dActor );
	if #tActors == 0 then
		if dActor.Named then return Fail( "none of the units you described can attack right now." ); end
		return Fail( "none of your units can attack right now." );
	end

	local tTargets, bTargetNamed = TAC.EnemyTargets( dTarget );
	if #tTargets == 0 then
		if bTargetNamed then return Fail( "I can't see an enemy like that. Are we at war with them?" ); end
		return Fail( "I can't see any enemy we are at war with." );
	end

	-- Make no mistakes: what the prompt leaves open is planned attack by attack (one unit and one target named: as said)
	if g_bSmart and not ( dActor.Named and not dActor.All and bTargetNamed ) then
		local tKeys = nil;
		if bTargetNamed then
			tKeys = {};
			for _, t in ipairs( tTargets ) do tKeys[ TargetKey( t ) ] = true; end
		end
		local fFilter = tKeys and function( t ) return tKeys[ TargetKey( t ) ] == true; end or nil;
		Say( "Attacking." );
		return StartBattle( tActors, fFilter, sCond, ( dActor.Named and not dActor.All ) and 1 or 60 );
	end

	-- Every actor/target pair that can fight this turn
	local tPairs = {};
	for _, u in ipairs( tActors ) do
		local bRanged = u:IsCanAttackRanged();
		for _, t in ipairs( tTargets ) do
			local d = Dist( u:GetPlot(), t.Plot );
			local bOk;
			if bRanged then
				bOk = u:CanRangeStrikeAt( t.Plot:GetX(), t.Plot:GetY(), true, false );
			else
				bOk = d <= math.max( 1, MovesLeft( u ) ) and u:GetDomainType() == ( t.Plot:IsWater() and DomainTypes.DOMAIN_SEA or DomainTypes.DOMAIN_LAND )
					and not u:IsOnlyDefensive();
			end
			if bOk then table.insert( tPairs, { Unit = u, Target = t, Dist = d, Ranged = bRanged } ); end
		end
	end
	if #tPairs == 0 then
		if #tActors == 1 then
			return Fail( UnitDesc( tActors[ 1 ] ) .. " can't reach " .. ( bTargetNamed and "that target" or "any enemy" ) .. " this turn." );
		end
		return Fail( "none of " .. ( dActor.Named and "those units" or "your units" ) .. " can reach " .. ( bTargetNamed and "that target" or "an enemy" ) .. " this turn." );
	end

	if dActor.All then
		return GroupAttack( tPairs, sCond, bTargetNamed );
	end

	-- With a condition: check the combat preview. Without one: nearest pair, as the prompt asked for nothing more.
	local tPick = nil;
	if sCond then
		local iBestScore = -99999;
		for _, p in ipairs( tPairs ) do
			local iMy, iTheir, bKills, bDies = Predict( p.Unit, p.Target.Unit, p.Target.City );
			local bOk = not bDies and ( sCond ~= "SAFE" or iMy >= iTheir ) and ( sCond ~= "KILL" or bKills );
			if bOk then
				local iScore = iMy - iTheir + ( bKills and 50 or 0 );
				if iScore > iBestScore then iBestScore, tPick = iScore, p; p.My, p.Their = iMy, iTheir; end
			end
		end
		if tPick == nil then
			return Say( "I checked every option and none of them meets your condition, so I held back. Good thing you asked me to be careful!" );
		end
	else
		table.sort( tPairs, function( a, b ) if a.Dist ~= b.Dist then return a.Dist < b.Dist; end return a.Unit:GetID() < b.Unit:GetID(); end );
		tPick = tPairs[ 1 ];
	end

	local u, t = tPick.Unit, tPick.Target;
	local sTarget = t.City and t.City:GetName() or EnemyDesc( t.Unit );
	if not dActor.Named and #tActors > 1 then table.insert( tGuesses, "you didn't say which unit, so I sent " .. UnitDesc( u ) ); end
	if not bTargetNamed and #tTargets > 1 then table.insert( tGuesses, "you didn't say what to attack, so I went for the nearest target, " .. sTarget ); end
	if not sCond and ( not dActor.Named or not bTargetNamed ) then table.insert( tGuesses, "I didn't check the odds" ); end

	SelectUnit( u );
	if tPick.Ranged then
		PushMission( MissionTypes.MISSION_RANGE_ATTACK, t.Plot:GetX(), t.Plot:GetY() );
	else
		Game.SelectionListMove( t.Plot, false, false, false );
	end
	local sOdds = tPick.My and ( " (expected: " .. tPick.My .. " damage dealt, " .. tPick.Their .. " taken)" ) or "";
	Reply( UnitName( u ) .. " attacks " .. sTarget .. sOdds .. ".", tGuesses );
end

function A.MOVE( c )
	local sActorText, sDest = SplitAt( c.After, { "to", "towards", "toward", "into", "onto" } );
	local dActor = Describe( c.Before .. sActorText, c.Cities );
	local dDest = Describe( sDest or sActorText, c.Cities );
	if sDest == nil then
		-- "move north", "go to the hill": place words without a preposition
		dDest.Classes, dDest.NumClasses, dDest.Category = {}, 0, nil;
	end
	local tGuesses = {};
	local function CanMove( u ) return u:MovesLeft() > 0 and not u:IsImmobile(); end
	local tUnits = OwnUnits( dActor, CanMove );
	if sDest ~= nil then tUnits = FilterByPlace( tUnits, dActor ); end
	if #tUnits == 0 then
		return Fail( dActor.Named and "none of the units you described can move right now." or "none of your units can move right now." );
	end

	local pDest, sFront = nil, nil;
	if dDest.HasPlace or dDest.Direction or dDest.Coord then
		local pNear = nil;
		if not dDest.HasPlace and dDest.Direction ~= nil then
			-- "move the warrior north": relative to the unit
			SortUnits( tUnits, dActor, nil );
			local u = tUnits[ 1 ];
			pNear = u:GetPlot();
			local pBest, iBest = nil, -1;
			for _, p in ipairs( PlotsAround( pNear, dDest.Distance or 2 ) ) do
				if Compass( pNear, p ) == dDest.Direction and not p:IsMountain() and p:IsWater() == ( u:GetDomainType() == DomainTypes.DOMAIN_SEA ) then
					local dd = Dist( pNear, p );
					if dd > iBest then pBest, iBest = p, dd; end
				end
			end
			pDest = pBest;
		else
			-- Terrain without a city ("move the archer to the hill"): nearest to the unit
			SortUnits( tUnits, dActor, nil );
			pDest, sFront = ResolvePlace( dDest, tUnits[ 1 ]:GetPlot(), function( p ) return not p:IsMountain() and p ~= tUnits[ 1 ]:GetPlot(); end );
		end
	end
	if pDest == nil and g_bSmart then
		-- Make no mistakes: to the most threatened city, else in front of the nearest enemy city
		if not dActor.Named then
			local tIdle = {};
			for _, u in ipairs( tUnits ) do if u:IsCombatUnit() and u:IsReadyToMove() then table.insert( tIdle, u ); end end
			if #tIdle == 0 then return Fail( "no military unit is waiting for orders." ); end
			tUnits = tIdle;
			dActor.All, dActor.Named = true, true;
			table.insert( tGuesses, "you didn't say which units, so I took the military units waiting for orders" );
		end
		local city = MostThreatenedCity();
		if city then
			pDest = city:Plot();
			table.insert( tGuesses, city:GetName() .. " is the most threatened city" );
		else
			SortUnits( tUnits, dActor, nil );
			local pFront, pEnemy = FrontPlot( tUnits[ 1 ]:GetPlot() );
			if pFront then
				pDest = pFront;
				table.insert( tGuesses, "no city is threatened, so I sent them toward " .. pEnemy:GetName() );
			end
		end
	end
	if pDest == nil then
		return Say( "Where should I move " .. ( dActor.Named and "them" or "which unit" ) .. "? Try \"move the warrior to Rome\" or \"move the archer 2 tiles north of Rome\"." );
	end

	local bNamed = dActor.Named;
	if not bNamed then
		-- Nearest military unit to the destination, or any unit if there is none
		local tMil = {};
		for _, u in ipairs( tUnits ) do if u:IsCombatUnit() then table.insert( tMil, u ); end end
		if #tMil > 0 then tUnits = tMil; end
	end
	SortUnits( tUnits, dActor, pDest );
	local tMove = dActor.All and tUnits or { tUnits[ 1 ] };
	if not bNamed and #tUnits > 1 then table.insert( tGuesses, "you didn't say which unit, so I picked the closest one, " .. UnitDesc( tMove[ 1 ] ) ); end
	if dDest.Terrain and #dDest.Cities == 0 and not dDest.Coord then table.insert( tGuesses, "there are many " .. string.lower( dDest.Terrain ) .. " tiles, so I picked the nearest" ); end

	-- A group spreads over the free tiles around the destination (one unit per tile); an enemy city is attacked as is
	local tPlots = {};
	local bEnemyCity = pDest:IsCity() and pDest:GetOwner() ~= g_iPlayer;
	if #tMove > 1 and not bEnemyCity then
		tPlots = SpreadPlots( pDest, #tMove, tMove[ 1 ]:GetDomainType() == DomainTypes.DOMAIN_SEA );
	end
	local tDestinations = {};
	for i, u in ipairs( tMove ) do
		local p = tPlots[ i ] or pDest;
		tDestinations[ u:GetID() ] = p;
		SelectUnit( u );
		Game.SelectionListMove( p, false, c.Queued or false, false );
	end
	g_tLastPlace = { X = pDest:GetX(), Y = pDest:GetY() };
	local sWho = #tMove == 1 and UnitName( tMove[ 1 ] ) or Plural( #tMove, "unit" );
	local sWhere = sFront and ( "to " .. sFront ) or Where( pDest );
	if string.find( sWhere, "^in " ) then sWhere = "to " .. string.sub( sWhere, 4 ); end
	Reply( sWho .. ( #tMove == 1 and " heads " or " head " ) .. sWhere .. ".", tGuesses );
	return tDestinations;
end

local MISSION_ACTIONS = {
	FORTIFY = { "MISSION_FORTIFY", "fortifies", "fortify" },
	SLEEP = { "MISSION_SLEEP", "goes to sleep", "sleep" },
	HEAL = { "MISSION_HEAL", "is healing", "heal" },
	SKIP = { "MISSION_SKIP", "skips this turn", "skip" },
	ALERT = { "MISSION_ALERT", "is on alert", "go on alert" },
	PILLAGE = { "MISSION_PILLAGE", "pillages", "pillage" },
};

local function UnitMission( c, sAction )
	local tInfo = MISSION_ACTIONS[ sAction ];
	local iMission = GameInfoTypes[ tInfo[ 1 ] ];
	local d = Describe( c.Text, c.Cities );
	if g_bSmart and sAction == "FORTIFY" and not d.Named and not d.HasPlace and not ( ORD.Current and ORD.Current.Units ) then
		-- Make no mistakes: every military unit waiting for orders; the badly wounded heal instead
		local nF, nH = SmartHoldPosition( nil, nil, false );
		if nF + nH == 0 then return Fail( "no military unit is waiting for orders." ); end
		return Reply( Plural( nF, "unit" ) .. " fortified, " .. Plural( nH, "wounded unit" ) .. " healing.", { "all military units waiting for orders" } );
	end
	local function CanDo( u )
		if iMission == nil then return false; end
		if u:CanStartMission( iMission, -1, -1, u:GetPlot(), 0 ) then return true; end
		-- Units that cannot fortify sleep instead
		return sAction == "FORTIFY" and u:CanStartMission( GameInfoTypes.MISSION_SLEEP, -1, -1, u:GetPlot(), 0 );
	end
	local tUnits = FilterByPlace( OwnUnits( d, CanDo ), d );
	if #tUnits == 0 then
		return Fail( "no unit " .. ( d.Named and "like that " or "" ) .. "can " .. tInfo[ 3 ] .. " right now." );
	end
	local tGuesses = {};
	local pPlace = d.HasPlace and ResolvePlace( d, nil ) or nil;
	if not d.Named and not d.All and not pPlace then
		-- The unit that waits for orders first, as the game would select it
		local pReady = Players[ g_iPlayer ]:GetFirstReadyUnit();
		local bFound = false;
		if pReady then
			for i, u in ipairs( tUnits ) do if u:GetID() == pReady:GetID() then table.remove( tUnits, i ); table.insert( tUnits, 1, u ); bFound = true; break; end end
		end
		if not bFound then SortUnits( tUnits, d, nil ); end
		if #tUnits > 1 then table.insert( tGuesses, "you didn't say which unit, so I took the next one waiting for orders, " .. UnitDesc( tUnits[ 1 ] ) ); end
	else
		SortUnits( tUnits, d, pPlace );
	end
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	for _, u in ipairs( tDo ) do
		SelectUnit( u );
		if u:CanStartMission( iMission, -1, -1, u:GetPlot(), 0 ) then
			PushMission( iMission, -1, -1, c.Queued );
		else
			PushMission( GameInfoTypes.MISSION_SLEEP, -1, -1, c.Queued );
		end
	end
	local sWho = #tDo == 1 and UnitName( tDo[ 1 ] ) or Plural( #tDo, "unit" );
	Reply( sWho .. " " .. ( #tDo == 1 and tInfo[ 2 ] or tInfo[ 3 ] ) .. ".", tGuesses );
end
for sAction in pairs( MISSION_ACTIONS ) do
	A[ sAction ] = function( c ) return UnitMission( c, sAction ); end
end

-- "defend Rome", "we're under attack": without make no mistakes the same as fortify. With it: good attacks on the
-- enemies near the city (named or the most threatened one), then the units near it hold their position.
function A.DEFEND( c )
	if c.Phrase == "protect" then
		local _, dObject, dAnchor = TAC.Parse( c, "GUARD" );
		if dObject.Named and #TAC.GuardTargets( dObject, dAnchor, nil, false ) > 0 then return A.GUARD( c ); end
	end
	if not g_bSmart then return UnitMission( c, "FORTIFY" ); end
	local d = Describe( c.Text, c.Cities );
	local city = nil;
	for _, cc in ipairs( d.Cities ) do if cc:GetOwner() == g_iPlayer then city = cc; break; end end
	city = city or ( ORD.Current and ORD.Current.City );
	local sWhy = "";
	if city == nil then
		city = MostThreatenedCity();
		if city == nil then
			local nF, nH = SmartHoldPosition( nil, nil, false );
			return Say( "No city is threatened right now. " .. Plural( nF, "unit" ) .. " fortified, " .. Plural( nH, "wounded unit" ) .. " healing." );
		end
		sWhy = " [COLOR_GREY](the most threatened city)[ENDCOLOR]";
	end
	local pCity = city:Plot();
	local tActors = {};
	for u in Players[ g_iPlayer ]:Units() do
		if CanAttackNow( u ) and Dist( u:GetPlot(), pCity ) <= 5 then table.insert( tActors, u ); end
	end
	Say( "Defending " .. city:GetName() .. "." .. sWhy );
	StartBattle( tActors, function( t ) return Dist( t.Plot, pCity ) <= 3; end, ConditionOf( c.Text ), 60, function()
		local nF, nH = SmartHoldPosition( pCity, 4, false );
		if nF + nH > 0 then Say( "Near " .. city:GetName() .. ": " .. Plural( nF, "unit" ) .. " fortified, " .. Plural( nH, "wounded unit" ) .. " healing." ); end
	end );
end

function A.SETTLE( c )
	local d = Describe( c.Text, c.Cities );
	local tGuesses = {};
	local function IsSettler( u ) return u:IsFound() and u:MovesLeft() > 0; end
	local tSettlers = OwnUnits( d, IsSettler );
	if #tSettlers == 0 then return Fail( "you don't have a settler that can move right now." ); end
	local pPlayer = Players[ g_iPlayer ];
	local function CanFoundAt( p ) return pPlayer:CanFound( p:GetX(), p:GetY() ); end

	local pDest = nil;
	local bPlace = d.Coord or d.Terrain or d.Resource or d.Direction ~= nil or ( #d.Cities > 0 );
	if bPlace then
		SortUnits( tSettlers, d, nil );
		pDest = ResolvePlace( d, tSettlers[ 1 ]:GetPlot(), CanFoundAt );
		if pDest == nil then return Fail( "I couldn't find a spot like that where a city can be founded." ); end
		SortUnits( tSettlers, d, pDest );
	else
		SortUnits( tSettlers, d, nil );
		local u = tSettlers[ 1 ];
		local pSmart = nil;
		if g_bSmart and not d.Here then
			-- Make no mistakes: the best spot within 4 tiles (river, coast, hills, resources), the current one included
			local iBest = nil;
			for _, p in ipairs( PlotsAround( u:GetPlot(), 4 ) ) do
				if CanFoundAt( p ) then
					local iScore = SettleScore( p, u:GetPlot() );
					if iBest == nil or iScore > iBest then pSmart, iBest = p, iScore; end
				end
			end
		end
		if pSmart then
			pDest = pSmart;
			table.insert( tGuesses, "the best spot nearby, " .. Where( pDest ) );
		elseif u:CanFound( u:GetPlot() ) then
			pDest = u:GetPlot();
			if not d.Here then table.insert( tGuesses, "you didn't say where, so I settled right where it stands" ); end
		elseif d.Here then
			return Fail( "a city can't be founded right where " .. UnitDesc( u ) .. " stands. Too close to another city, maybe?" );
		else
			local pBest, iBest = nil, 99;
			for _, p in ipairs( PlotsAround( u:GetPlot(), 3 ) ) do
				if CanFoundAt( p ) and Dist( u:GetPlot(), p ) < iBest then pBest, iBest = p, Dist( u:GetPlot(), p ); end
			end
			if pBest == nil then return Fail( "there's no spot near the settler where a city can be founded." ); end
			pDest = pBest;
			table.insert( tGuesses, "it can't settle where it stands, so I picked the nearest valid spot, " .. Where( pDest ) );
		end
	end
	local u = tSettlers[ 1 ];
	if not d.Named and #tSettlers > 1 then table.insert( tGuesses, "you didn't say which settler, so I used " .. UnitDesc( u ) ); end
	SelectUnit( u );
	if u:GetPlot() == pDest then
		PushMission( MissionTypes.MISSION_FOUND, -1, -1, false );
		Reply( "Founding a new city " .. Where( pDest ) .. ".", tGuesses );
	else
		Game.SelectionListMove( pDest, false, false, false );
		PushMission( MissionTypes.MISSION_FOUND, -1, -1, true );
		Reply( UnitName( u ) .. " is on the way to found a city " .. Where( pDest ) .. ".", tGuesses );
	end
	g_tLastPlace = { X = pDest:GetX(), Y = pDest:GetY() };
end

-- Worker builds ("build a mine on the hill near Rome", "road to Paris")
local function WorkerBuild( c, tBuild, pBuilder, sBuilder )
	local iBuild = tBuild.Build;
	local tBuildInfo = GameInfo.Builds[ iBuild ];
	-- "build a mine", "remove forest"
	local sWhat = string.lower( Txt( tBuildInfo.Description ) );
	if ( tBuildInfo.ImprovementType or tBuildInfo.RouteType ) and tBuild.Name then sWhat = "build a " .. string.lower( tBuild.Name ); end
	local _, sDest = SplitAt( c.After, { "to", "towards", "toward" } );
	local d = Describe( c.Text, c.Cities );
	local tGuesses = {};
	local function CanWork( u )
		if u:MovesLeft() <= 0 then return false; end
		if pBuilder then return pBuilder == u; end
		if sBuilder then return CHO.IsUnit( GameInfo.Units[ u:GetUnitType() ], sBuilder ); end
		return IsWorker( u );
	end
	local tWorkers = OwnUnits( d, CanWork );
	if #tWorkers == 0 then return Fail( "you don't have " .. ( sBuilder and "a great person for that build" or "a worker" ) .. " that can move right now." ); end

	-- Roads to a city: route-to mission
	if tBuild.Route and sDest then
		local dDest = Describe( sDest, c.Cities );
		local pDest = ResolvePlace( dDest, nil );
		if pDest then
			SortUnits( tWorkers, d, pDest );
			local u = tWorkers[ 1 ];
			if not d.Named and #tWorkers > 1 then table.insert( tGuesses, "you didn't say which worker, so I used " .. UnitDesc( u ) ); end
			SelectUnit( u );
			PushMission( MissionTypes.MISSION_ROUTE_TO, pDest:GetX(), pDest:GetY(), false );
			local sWhere = Where( pDest );
			sWhere = string.find( sWhere, "^in " ) and ( "to " .. string.sub( sWhere, 4 ) ) or ( "to the tile " .. sWhere );
			return Reply( UnitName( u ) .. " builds a " .. string.lower( tBuild.Name or "road" ) .. " " .. sWhere .. ".", tGuesses );
		end
	end

	SortUnits( tWorkers, d, nil );
	local pPlot = nil;
	local u = tWorkers[ 1 ];
	local function CanBuildAt( p ) return ( tBuild.Route or p:GetOwner() == g_iPlayer ) and u:CanBuild( p, iBuild, 0, 1 ); end
	if d.Coord or d.Terrain or d.Resource or d.Direction ~= nil or #d.Cities > 0 or d.Capital then
		pPlot = ResolvePlace( d, u:GetPlot(), CanBuildAt );
		if pPlot == nil then
			-- Another worker may be closer to such a spot
			for _, w in ipairs( tWorkers ) do
				u = w;
				pPlot = ResolvePlace( d, w:GetPlot(), CanBuildAt );
				if pPlot then break; end
			end
		end
		if pPlot == nil then return Fail( "I couldn't find a tile like that where I could " .. sWhat .. "." ); end
		SortUnits( tWorkers, d, pPlot );
		if not d.Named then
			for _, w in ipairs( tWorkers ) do
				if ( tBuild.Route or pPlot:GetOwner() == g_iPlayer ) and w:CanBuild( pPlot, iBuild, 0, 1 ) then u = w; break; end
			end
		end
	else
		if u:CanBuild( u:GetPlot(), iBuild, 0, 1 ) then
			pPlot = u:GetPlot();
			if not d.Here then table.insert( tGuesses, "you didn't say where, so I used the tile it stands on" ); end
		else
			local pBest, iBest = nil, nil;
			for _, p in ipairs( PlotsAround( u:GetPlot(), 4 ) ) do
				if CanBuildAt( p ) then
					-- Nearest; make no mistakes: resources and worked tiles first
					local iScore = -Dist( u:GetPlot(), p );
					if g_bSmart then
						local iRes = p:GetResourceType( g_iTeam );
						iScore = iScore + ( ( iRes and iRes >= 0 ) and 5 or 0 ) + ( p:IsBeingWorked() and 3 or 0 ) + ( p:GetImprovementType() == -1 and 2 or 0 );
					end
					if iBest == nil or iScore > iBest then pBest, iBest = p, iScore; end
				end
			end
			if pBest == nil then return Fail( "there's no tile near " .. UnitDesc( u ) .. " where it can do that." ); end
			pPlot = pBest;
			table.insert( tGuesses, "you didn't say where, so I picked the nearest tile that allows it, " .. Where( pPlot ) );
		end
	end
	if not d.Named and ( sBuilder or #tWorkers > 1 ) then
		table.insert( tGuesses, "I used " .. UnitDesc( u ) );
	end
	SelectUnit( u );
	if u:GetPlot() == pPlot then
		PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, false );
	else
		Game.SelectionListMove( pPlot, false, false, false );
		PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, true );
	end
	g_tLastPlace = { X = pPlot:GetX(), Y = pPlot:GetY() };
	Reply( UnitName( u ) .. " will " .. sWhat .. " " .. Where( pPlot ) .. ".", tGuesses );
end

-- The city a prompt names, or a guess. Returns city, guessed text.
local function PromptCity( d, sFor )
	local pPlayer = Players[ g_iPlayer ];
	for _, city in ipairs( d.Cities ) do
		if city:GetOwner() == g_iPlayer then return city; end
	end
	if d.Capital and pPlayer:GetCapitalCity() then return pPlayer:GetCapitalCity(); end
	if ORD.Current and ORD.Current.City and ORD.Current.City:GetOwner() == g_iPlayer then return ORD.Current.City; end
	if pPlayer:GetNumCities() == 0 then return nil; end
	for city in pPlayer:Cities() do
		if sFor == "BUILD" and not city:IsProduction() then
			return city, "you didn't name a city, so I used " .. city:GetName() .. ", which had nothing to do";
		end
	end
	local pCap = pPlayer:GetCapitalCity();
	if pCap == nil then for city in pPlayer:Cities() do pCap = city; break; end end
	if pPlayer:GetNumCities() == 1 then return pCap; end
	return pCap, "you didn't name a city, so I used " .. pCap:GetName();
end

-- What a city can build that the prompt names. Returns order, id, name, cost or nil.
local function PromptItem( city, s )
	for _, m in ipairs( FindWords( s, W.UnitSorted ) ) do
		local iUnit = W.CivUnit[ m.Entry.Class ];
		if iUnit and iUnit >= 0 then
			return OrderTypes.ORDER_TRAIN, iUnit, Txt( GameInfo.Units[ iUnit ].Description ), "Unit";
		end
	end
	for _, m in ipairs( FindWords( s, W.BuildingSorted ) ) do
		local e = m.Entry;
		if e.BuildingClass then
			local iBuilding = W.CivBuilding[ e.BuildingClass ];
			if iBuilding and iBuilding >= 0 then
				return OrderTypes.ORDER_CONSTRUCT, iBuilding, Txt( GameInfo.Buildings[ iBuilding ].Description ), "Building";
			end
		elseif e.Project then
			return OrderTypes.ORDER_CREATE, e.Project, Txt( GameInfo.Projects[ e.Project ].Description ), "Project";
		elseif e.Process then
			return OrderTypes.ORDER_MAINTAIN, e.Process, Txt( GameInfo.Processes[ e.Process ].Description ), "Process";
		end
	end
	return nil;
end

local function CanCityDo( city, iOrder, iID )
	if iOrder == OrderTypes.ORDER_TRAIN then return city:CanTrain( iID, 0 ); end
	if iOrder == OrderTypes.ORDER_CONSTRUCT then return city:CanConstruct( iID ); end
	if iOrder == OrderTypes.ORDER_CREATE then return city:CanCreate( iID ); end
	if iOrder == OrderTypes.ORDER_MAINTAIN then return city:CanMaintain( iID ); end
	return false;
end

-- Cheapest building the city can build, else cheapest unit.
local function CheapestItem( city, bMilitary, fUnit )
	local iBest, iCost, iOrder = nil, 999999, nil;
	if not bMilitary then
		for row in GameInfo.Buildings() do
			if city:CanConstruct( row.ID ) and row.Cost > 0 and row.Cost < iCost then iBest, iCost, iOrder = row.ID, row.Cost, OrderTypes.ORDER_CONSTRUCT; end
		end
		if iBest then return iOrder, iBest, Txt( GameInfo.Buildings[ iBest ].Description ); end
	end
	for row in GameInfo.Units() do
		if city:CanTrain( row.ID, 0 ) and row.Cost > 0 and row.Cost < iCost and ( not bMilitary or row.Combat > 0 or row.RangedCombat > 0 ) and ( not fUnit or fUnit( row ) ) then
			iBest, iCost, iOrder = row.ID, row.Cost, OrderTypes.ORDER_TRAIN;
		end
	end
	if iBest then return iOrder, iBest, Txt( GameInfo.Units[ iBest ].Description ); end
	return nil;
end

function STA.Workers( p )
	local n = 0;
	for u in p:Units() do if CHO.IsUnit( GameInfo.Units[ u:GetUnitType() ], "UNIT_WORKER" ) then n = n + 1; end end
	return n;
end

function STA.ReplayTotal( p, sName )
	if not p.GetReplayData then return; end
	local series = p:GetReplayData()[ "REPLAYDATASET_" .. sName ];
	local latest, value;
	for turn, total in pairs( series or {} ) do
		if not latest or turn > latest then latest, value = turn, total; end
	end
	return value;
end

function STA.Rare()
	local data = STA.Data();
	if not data then return; end
	local t = {};
	for _, line in ipairs( RARE ) do table.insert( t, line ); end
	local pantheon = data.Beliefs and data.Beliefs.pantheon and data.Beliefs.pantheon[ 1 ];
	if pantheon and data.Games then
		table.insert( t, pantheon.Name .. " was picked " .. pantheon.Picks .. " times across " .. data.Games .. " games. I'm basically consensus." );
	end
	local typical = data.Typical and data.Typical.Lost;
	local lost = typical and STA.ReplayTotal( Players[ g_iPlayer ], "NUMLOSTUNITS" );
	if lost then table.insert( t, "The typical player loses " .. typical .. " units per game. You're at " .. lost .. "." ); end
	local workers = STA.Pace( "Workers", Game.GetGameTurn(), true );
	if workers then table.insert( t, "Winners have " .. workers .. " workers by now. Just saying." ); end
	return t;
end

function STA.Benchmark( p )
	local iTurn = Game.GetGameTurn();
	if not STA.Pace( "Cities", iTurn, true ) then return; end
	local t = {};
	for _, v in ipairs( {
		{ "cities", "Cities", p:GetNumCities() }, { "workers", "Workers", STA.Workers( p ) },
		{ "science", "Science", p:CalculateTotalYield( YieldTypes.YIELD_SCIENCE ) }, { "production", "Production", p:CalculateTotalYield( YieldTypes.YIELD_PRODUCTION ) },
		{ "might", "Might", p:GetMilitaryMight() },
	} ) do
		local target = STA.Pace( v[ 2 ], iTurn, true );
		if target then
			local actual = v[ 3 ];
			local color = actual > target and "[COLOR_POSITIVE_TEXT]" or actual < target and "[COLOR_NEGATIVE_TEXT]";
			local value = color and ( color .. actual .. "[ENDCOLOR]" ) or actual;
			table.insert( t, v[ 1 ] .. " " .. value .. "/" .. target );
		end
	end
	AddLine( "Turn " .. iTurn .. " benchmark (winners): " .. table.concat( t, ", " ) .. "." );
end

-- One line per turn in Lua.log: our numbers against the winners' medians from real games (actual/target), so a test
-- game can be measured afterwards ("SkirmClaude pace: ...").
function STA.PaceLog( p )
	local iTurn = Game.GetGameTurn();
	local tParts = { "turn " .. iTurn };
	for _, v in ipairs( {
		{ "cities", "Cities", function() return p:GetNumCities(); end },
		{ "pop", "Pop", function() return p:GetTotalPopulation(); end },
		{ "workers", "Workers", function() return STA.Workers( p ); end },
		{ "science", "Science", function() return p:GetScience(); end },
		{ "culture", "Culture", function() return p:GetTotalJONSCulturePerTurn(); end },
		{ "production", "Production", function() return p:CalculateTotalYield( YieldTypes.YIELD_PRODUCTION ); end },
		{ "gold", "Gold", function() return p:CalculateGoldRate(); end },
		{ "faith", "Faith", function() return p:GetTotalFaithPerTurn(); end },
		{ "policies", "Policies", function() return p:GetNumPolicies(); end },
		{ "might", "Might", function() return p:GetMilitaryMight(); end },
	} ) do
		local ok, actual = pcall( v[ 3 ] );
		local target = STA.Pace( v[ 2 ], iTurn, true );
		table.insert( tParts, v[ 1 ] .. " " .. ( ok and tostring( actual ) or "?" ) .. "/" .. ( target and tostring( target ) or "-" ) );
	end
	local ok, iHappy = pcall( function() return p:GetExcessHappiness(); end );
	table.insert( tParts, "happiness " .. ( ok and tostring( iHappy ) or "?" ) );
	table.insert( tParts, "mode " .. ( g_tAuto and "autopilot" or g_bSmart and "smart" or "normal" ) );
	print( "SkirmClaude pace: " .. table.concat( tParts, " | " ) );
end

local function CityBuild( c, bBuy )
	local d = Describe( c.Text, c.Cities );
	local tGuesses = {};
	local city, sCityGuess = PromptCity( d, bBuy and "BUY" or "BUILD" );
	if city == nil then return Fail( "you don't have a city yet. Maybe settle one first?" ); end
	if sCityGuess then table.insert( tGuesses, sCityGuess ); end

	local iOrder, iID, sName = PromptItem( city, c.After );
	local row = iOrder == OrderTypes.ORDER_TRAIN and GameInfo.Units[ iID ];
	local bFaith = bBuy and ( Has( c.Text, "faith" ) or ( row and
		( row.Special == "SPECIALUNIT_PEOPLE" or CHO.IsUnit( row, "UNIT_MISSIONARY" ) or CHO.IsUnit( row, "UNIT_INQUISITOR" ) ) ) );
	if bBuy and #d.Cities > 0 and d.Cities[ 1 ] ~= city then return Fail( "name one of our cities." ); end
	if bFaith and not iOrder then return Fail( "say what to buy with Faith." ); end
	if bFaith and #d.Cities == 0 and not d.Capital then
		local iUnit = iOrder == OrderTypes.ORDER_TRAIN and iID or -1;
		local iBuilding = iOrder == OrderTypes.ORDER_CONSTRUCT and iID or -1;
		local iProject = iOrder == OrderTypes.ORDER_CREATE and iID or -1;
		local pFirst;
		for candidate in Players[ g_iPlayer ]:Cities() do
			if candidate:IsCanPurchase( true, true, iUnit, iBuilding, iProject, YieldTypes.YIELD_FAITH ) then
				pFirst = pFirst or candidate;
				if CHO.IsUnit( row, "UNIT_PROPHET" ) and candidate:IsHolyCityAnyReligion() then pFirst = candidate; break; end
			end
		end
		if pFirst then city, tGuesses = pFirst, { "I used " .. pFirst:GetName() }; end
	end
	if iOrder == nil then
		local bMil = d.Category == "MILITARY" or d.Category == "ANY" or Has( c.Text, "unit" ) or Has( c.Text, "defense" );
		if g_bSmart and not bMil then
			local sWhy;
			iOrder, iID, sName, sWhy = SmartItem( city, CheapestItem );
			if iOrder == nil then return Fail( city:GetName() .. " can't build anything right now." ); end
			table.insert( tGuesses, sWhy );
		else
			iOrder, iID, sName = CheapestItem( city, bMil );
			if iOrder == nil then return Fail( city:GetName() .. " can't build anything right now." ); end
			table.insert( tGuesses, "you didn't say what, so I picked " .. sName .. " (it seemed cheap)" );
		end
	end
	if not bFaith and not CanCityDo( city, iOrder, iID ) then
		return Fail( city:GetName() .. " can't " .. ( bBuy and "buy" or "build" ) .. " " .. sName .. " right now." );
	end

	if bBuy then
		local iYield = bFaith and YieldTypes.YIELD_FAITH or YieldTypes.YIELD_GOLD;
		local iUnit = iOrder == OrderTypes.ORDER_TRAIN and iID or -1;
		local iBuilding = iOrder == OrderTypes.ORDER_CONSTRUCT and iID or -1;
		local iProject = iOrder == OrderTypes.ORDER_CREATE and iID or -1;
		if iOrder == OrderTypes.ORDER_MAINTAIN or not city:IsCanPurchase( true, true, iUnit, iBuilding, iProject, iYield ) then
			return Fail( "you can't afford " .. sName .. " in " .. city:GetName() .. " with " .. ( bFaith and "Faith" or "Gold" ) .. " right now." );
		end
		if iUnit >= 0 then Game.CityPurchaseUnit( city, iUnit, iYield );
		elseif iBuilding >= 0 then Game.CityPurchaseBuilding( city, iBuilding, iYield );
		else Game.CityPurchaseProject( city, iProject, iYield ); end
		return Reply( "Bought " .. sName .. " in " .. city:GetName() .. ".", tGuesses );
	end

	local bAppend = Has( c.Text, "queue" ) or Has( c.Text, "after" ) or Has( c.Text, "next" ) or Has( c.Text, "then" ) or Has( c.Text, "afterwards" ) or Has( c.Text, "also" );
	Game.CityPushOrder( city, iOrder, iID, false, bAppend, true );
	local iTurns = nil;
	if iOrder == OrderTypes.ORDER_TRAIN then iTurns = city:GetUnitProductionTurnsLeft( iID ); end
	if iOrder == OrderTypes.ORDER_CONSTRUCT then iTurns = city:GetBuildingProductionTurnsLeft( iID ); end
	local sTurns = ( iTurns and iTurns > 0 ) and ( " (" .. Plural( iTurns, "turn" ) .. ")" ) or "";
	Reply( city:GetName() .. ( bAppend and " queues " or " builds " ) .. sName .. sTurns
		.. ( iOrder == OrderTypes.ORDER_CONSTRUCT and STA.WonderWarning( sName, iTurns ) or "" ) .. ".", tGuesses );
end

function A.BUILD( c )
	-- Worker builds first: "build a farm", "mine the hill", "chop the forest", "road to Paris"
	-- ("mine" / "farm" as the action word are found here too)
	local tBuilds = FindWords( c.Text, W.BuildSorted );
	if #tBuilds > 0 then
		return WorkerBuild( c, tBuilds[ 1 ].Entry );
	end
	if c.Phrase == "chop" or c.Phrase == "connect" or c.Phrase == "pave" then
		local e = W.Build[ c.Phrase == "chop" and "chop" or "road" ];
		if e then return WorkerBuild( c, e ); end
	end
	if ( c.Phrase == "improve" or c.Phrase == "clear" ) and g_bSmart then
		-- Make no mistakes: each worker gets the best tile near it and the fitting improvement
		local d = Describe( c.Text, c.Cities );
		local tWorkers = FilterByPlace( OwnUnits( d, function( u ) return IsWorker( u ) and u:MovesLeft() > 0; end ), d );
		if #tWorkers == 0 then return Fail( "you don't have a worker that can move right now." ); end
		if not d.Named then
			-- Unnamed: the workers waiting for orders
			local tIdle = {};
			for _, u in ipairs( tWorkers ) do if u:IsReadyToMove() then table.insert( tIdle, u ); end end
			tWorkers = #tIdle > 0 and tIdle or { tWorkers[ 1 ] };
		elseif not d.All then
			SortUnits( tWorkers, d, nil );
			tWorkers = { tWorkers[ 1 ] };
		end
		local tTaken, tDone = {}, {};
		for _, u in ipairs( tWorkers ) do
			local pPlot, iBuild = SmartImproveTile( u, tTaken );
			if pPlot then
				tTaken[ pPlot ] = true;
				SelectUnit( u );
				if u:GetPlot() == pPlot then
					PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, false );
				else
					Game.SelectionListMove( pPlot, false, false, false );
					PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, true );
				end
				table.insert( tDone, UnitName( u ) .. ": " .. string.lower( Txt( GameInfo.Builds[ iBuild ].Description ) ) .. " " .. Where( pPlot ) );
			end
		end
		if #tDone == 0 then return Fail( "there's nothing left to improve near your workers." ); end
		return Reply( JoinList( tDone, 10 ) .. ".", { "the best tiles near each worker" } );
	end
	if c.Phrase == "improve" or c.Phrase == "clear" then
		return Say( "Which improvement? Try \"build a farm near Rome\" or \"chop the forest east of Rome\"." );
	end
	if HasAny( c.Text, STA.ALL_CITIES ) then return STA.AllCities( c, false ); end
	return CityBuild( c, false );
end

-- "build crossbows in all cities", "buy walls in every city": the same item in each city that can take it.
-- Purchases stop when the Gold or Faith runs out (orders are sent before the game deducts anything).
STA.ALL_CITIES = { "all cities", "all my cities", "all our cities", "all the cities", "every city", "each city",
	"every one of our cities", "everywhere" };
function STA.AllCities( c, bBuy )
	local p = Players[ g_iPlayer ];
	local cap = p:GetCapitalCity();
	if not cap then return Fail( "you don't have a city yet. Maybe settle one first?" ); end
	local iOrder, iID, sName = PromptItem( cap, c.After );
	if not iOrder then iOrder, iID, sName = PromptItem( cap, c.Text ); end
	if not iOrder then return Fail( "say what to " .. ( bBuy and "buy" or "build" ) .. " in every city." ); end
	local bFaith = bBuy and Has( c.Text, "faith" );
	local iYield = bFaith and YieldTypes.YIELD_FAITH or YieldTypes.YIELD_GOLD;
	local iBudget = bBuy and ( bFaith and p:GetFaith() or p:GetGold() ) or 0;
	local bAppend = HasAny( c.Text, { "queue", "after", "next", "afterwards", "also" } );
	local iUnit = iOrder == OrderTypes.ORDER_TRAIN and iID or -1;
	local iBuilding = iOrder == OrderTypes.ORDER_CONSTRUCT and iID or -1;
	local iProject = iOrder == OrderTypes.ORDER_CREATE and iID or -1;
	local tDone, tSkipped = {}, {};
	for city in p:Cities() do
		local bOk = false;
		if bBuy then
			local iCost = 0;
			if iUnit >= 0 then iCost = bFaith and city:GetUnitFaithPurchaseCost( iUnit ) or city:GetUnitPurchaseCost( iUnit );
			elseif iBuilding >= 0 then iCost = bFaith and city:GetBuildingFaithPurchaseCost( iBuilding ) or city:GetBuildingPurchaseCost( iBuilding );
			elseif iProject >= 0 then iCost = city:GetProjectPurchaseCost( iProject ); end
			if iCost > 0 and iCost <= iBudget and city:IsCanPurchase( true, true, iUnit, iBuilding, iProject, iYield ) then
				if iUnit >= 0 then Game.CityPurchaseUnit( city, iUnit, iYield );
				elseif iBuilding >= 0 then Game.CityPurchaseBuilding( city, iBuilding, iYield );
				else Game.CityPurchaseProject( city, iProject, iYield ); end
				iBudget = iBudget - iCost;
				bOk = true;
			end
		elseif CanCityDo( city, iOrder, iID ) then
			Game.CityPushOrder( city, iOrder, iID, false, bAppend, true );
			bOk = true;
		end
		table.insert( bOk and tDone or tSkipped, city:GetName() );
	end
	if #tDone == 0 then return Fail( "no city can " .. ( bBuy and "buy " or "build " ) .. sName .. " right now." ); end
	local s = ( bBuy and "Bought " or ( bAppend and "Queued " or "Building " ) ) .. sName .. " in " .. JoinList( tDone ) .. ".";
	if #tSkipped > 0 then
		s = s .. " Not in " .. JoinList( tSkipped ) .. ( bBuy and " (not enough " .. ( bFaith and "Faith" or "Gold" ) .. " or not allowed there)." or " (can't build it there)." );
	end
	return Reply( s, {} );
end

-- Strategy talk ("liberty xbow rush", "tradition into art of war") is not a purchase. Game plans aren't in yet,
-- so Claude says so instead of guessing something to buy.
STA.TREES = { "tradition", "liberty", "honor", "piety", "exchange", "expansion", "art of war", "aow", "feudalism",
	"commerce", "rationalism", "patronage", "aesthetics" };
function STA.PlanTalk( s )
	return HasAny( s, STA.TREES ) and HasAny( s, { "into", "then", "rush", "opener", "open" } );
end
function STA.PlanReply()
	Say( "That sounds like a game plan. I can't follow game plans yet (they're next on my list), so I did nothing. "
		.. 'For now: "adopt Liberty", "research Machinery", "build crossbows in all cities", or "autopilot".' );
end

function A.BUY( c )
	-- "rush" alone only buys when something buyable follows ("rush the library"), never a guess ("xbow rush")
	if c.Phrase == "rush" then
		local city = Players[ g_iPlayer ]:GetCapitalCity();
		if city == nil or PromptItem( city, c.After ) == nil then return STA.PlanReply(); end
	end
	if HasAny( c.Text, STA.ALL_CITIES ) then return STA.AllCities( c, true ); end
	return CityBuild( c, true );
end

function A.RESEARCH( c )
	local pPlayer = Players[ g_iPlayer ];
	local tTechs = FindWords( c.Text, W.TechSorted );
	local iTech = nil;
	local tGuesses = {};
	if #tTechs > 0 then
		iTech = tTechs[ 1 ].Entry.Tech;
		if Teams[ g_iTeam ]:IsHasTech( iTech ) then return Fail( "we already know " .. Txt( GameInfo.Technologies[ iTech ].Description ) .. "." ); end
		if not pPlayer:CanEverResearch( iTech ) then return Fail( "we can never research " .. Txt( GameInfo.Technologies[ iTech ].Description ) .. "." ); end
	else
		local iCost, iUseful, iUsefulCost = 999999999, nil, 999999999;
		for row in GameInfo.Technologies() do
			if pPlayer:CanResearch( row.ID ) then
				local iC = pPlayer:GetResearchCost( row.ID );
				if iC < iCost then iTech, iCost = row.ID, iC; end
				if W.UnlockTech[ row.ID ] and iC < iUsefulCost then iUseful, iUsefulCost = row.ID, iC; end
			end
		end
		if iTech == nil then return Fail( "there is nothing left to research." ); end
		if g_bSmart and iUseful and not Has( c.Text, "cheapest" ) then
			iTech = iUseful;
			table.insert( tGuesses, "the cheapest technology that unlocks a unit or building" );
		else
			table.insert( tGuesses, "you didn't say which technology, so I chose " .. Txt( GameInfo.Technologies[ iTech ].Description ) .. ", the cheapest one" );
		end
	end
	Network.SendResearch( iTech, pPlayer:GetNumFreeTechs(), -1, false );
	local sName = Txt( GameInfo.Technologies[ iTech ].Description );
	local sTurns = "";
	local iTurns = pPlayer:GetResearchTurnsLeft( iTech, true );
	if iTurns and iTurns > 0 then sTurns = " (" .. Plural( iTurns, "turn" ) .. ")"; end
	Reply( "Researching " .. sName .. sTurns .. ".", tGuesses );
end

function STA.Branch( p, bOpener )
	local data = STA.Data();
	if not data or not data.Policies then return; end
	local n, sOpen = 0, nil;
	for row in GameInfo.PolicyBranchTypes() do
		if p:IsPolicyBranchUnlocked( row.ID ) then n, sOpen = n + 1, row.Type; end
	end
	if n ~= ( bOpener and 0 or 1 ) then return; end
	local t = data.Policies;
	if not bOpener then
		t = nil;
		for _, opener in ipairs( data.Policies ) do
			if opener.Branch == sOpen then t = opener.Then; break; end
		end
	end
	local best, rate;
	for _, entry in ipairs( t or {} ) do
		local row = GameInfo.PolicyBranchTypes[ entry.Branch ];
		if row and not p:IsPolicyBranchUnlocked( row.ID ) and p:CanUnlockPolicyBranch( row.ID ) then
			if not bOpener then return row; end
			if not best or entry.Rate > rate then best, rate = row, entry.Rate; end
		end
	end
	return best;
end

function A.ADOPT( c )
	local pPlayer = Players[ g_iPlayer ];
	local tFound = FindWords( c.Text, W.PolicySorted );
	local tGuesses = {};
	if #tFound > 0 then
		local e = tFound[ 1 ].Entry;
		if e.Branch then
			local sName = Txt( GameInfo.PolicyBranchTypes[ e.Branch ].Description );
			if pPlayer:IsPolicyBranchUnlocked( e.Branch ) then return Fail( sName .. " is already open." ); end
			if not pPlayer:CanUnlockPolicyBranch( e.Branch ) then return Fail( "we can't open " .. sName .. " right now. Not enough Culture, or the era isn't right." ); end
			Network.SendUpdatePolicies( e.Branch, false, true );
			return Reply( "Opened " .. sName .. ".", tGuesses );
		end
		local sName = Txt( GameInfo.Policies[ e.Policy ].Description );
		if pPlayer:HasPolicy( e.Policy ) then return Fail( "we already have " .. sName .. "." ); end
		if not pPlayer:CanAdoptPolicy( e.Policy ) then return Fail( "we can't adopt " .. sName .. " right now." ); end
		Network.SendUpdatePolicies( e.Policy, true, true );
		return Reply( "Adopted " .. sName .. ".", tGuesses );
	end
	if g_bSmart then
		local branch = STA.Branch( pPlayer, true );
		if branch then
			Network.SendUpdatePolicies( branch.ID, false, true );
			return Reply( "Opened " .. Txt( branch.Description ) .. ".", { "using recorded policy opener win rates" } );
		end
		-- Make no mistakes: continue the tree with the most policies
		local tCount = {};
		for row in GameInfo.Policies() do
			if row.PolicyBranchType and pPlayer:HasPolicy( row.ID ) then tCount[ row.PolicyBranchType ] = ( tCount[ row.PolicyBranchType ] or 0 ) + 1; end
		end
		local tBest, iBest = nil, -1;
		for row in GameInfo.Policies() do
			if pPlayer:CanAdoptPolicy( row.ID ) and not pPlayer:HasPolicy( row.ID ) then
				local n = tCount[ row.PolicyBranchType or "" ] or 0;
				if n > iBest then tBest, iBest = row, n; end
			end
		end
		if tBest then
			Network.SendUpdatePolicies( tBest.ID, true, true );
			return Reply( "Adopted " .. Txt( tBest.Description ) .. ".", { "continuing the tree with the most policies" } );
		end
		branch = STA.Branch( pPlayer, false );
		if branch then
			Network.SendUpdatePolicies( branch.ID, false, true );
			return Reply( "Opened " .. Txt( branch.Description ) .. ".", { "using the recorded follow-ups to our first tree" } );
		end
	end
	for row in GameInfo.Policies() do
		if pPlayer:CanAdoptPolicy( row.ID ) and not pPlayer:HasPolicy( row.ID ) then
			Network.SendUpdatePolicies( row.ID, true, true );
			table.insert( tGuesses, "you didn't say which policy, so I picked the first one I could find" );
			return Reply( "Adopted " .. Txt( row.Description ) .. ".", tGuesses );
		end
	end
	for row in GameInfo.PolicyBranchTypes() do
		if pPlayer:CanUnlockPolicyBranch( row.ID ) and not pPlayer:IsPolicyBranchUnlocked( row.ID ) then
			Network.SendUpdatePolicies( row.ID, false, true );
			table.insert( tGuesses, "you didn't say which policy, so I opened the first tree I could find" );
			return Reply( "Opened " .. Txt( row.Description ) .. ".", tGuesses );
		end
	end
	return Fail( "we can't adopt any policy right now. We need more Culture." );
end

-- Promotions that suit a unit, best first (prefixes of the promotion types)
local function PromotionPrefs( u )
	local iCombat = u:GetUnitCombatType();
	local tCombat = iCombat ~= nil and iCombat >= 0 and GameInfo.UnitCombatInfos[ iCombat ] or nil;
	local sCombat = tCombat and tCombat.Type or "";
	if u:GetDomainType() == DomainTypes.DOMAIN_SEA then
		if u:IsRanged() then return { "BOMBARDMENT", "TARGETING", "COASTAL_RAIDER" }; end
		return { "BOARDING_PARTY", "COASTAL_RAIDER", "TARGETING" };
	end
	if sCombat == "UNITCOMBAT_RECON" then return { "SCOUTING", "SURVIVALISM" }; end
	if sCombat == "UNITCOMBAT_SIEGE" then return { "SIEGE", "ACCURACY", "BARRAGE", "COVER" }; end
	if u:IsRanged() then return { "ACCURACY", "BARRAGE", "RANGE", "LOGISTICS", "COVER" }; end
	if sCombat == "UNITCOMBAT_MOUNTED" then return { "SHOCK", "DRILL", "MOBILITY" }; end
	local p = u:GetPlot();
	local iFeature = p:GetFeatureType();
	local bRough = p:IsHills() or iFeature == GameInfoTypes.FEATURE_FOREST or iFeature == GameInfoTypes.FEATURE_JUNGLE or iFeature == GameInfoTypes.FEATURE_MARSH;
	if bRough then return { "DRILL", "SHOCK", "COVER", "MARCH", "BLITZ" }; end
	return { "SHOCK", "DRILL", "COVER", "MARCH", "BLITZ" };
end

-- Promotes one unit: a promotion named in the prompt, else one that suits it (a heal when badly hurt).
-- Returns the promotion's name, or nil.
local function PromoteUnit( u, tNamed )
	SelectUnit( u );
	local tAvail = {};
	for iAction, tAction in pairs( GameInfoActions ) do
		if tAction.SubType == ActionSubTypes.ACTIONSUBTYPE_PROMOTION and Game.CanHandleAction( iAction ) then
			local tPromo = GameInfo.UnitPromotions[ tAction.CommandData ];
			if tPromo then table.insert( tAvail, { Action = iAction, Promo = tPromo } ); end
		end
	end
	if #tAvail == 0 then return nil; end
	table.sort( tAvail, function( a, b ) return a.Promo.ID < b.Promo.ID; end );
	local tPick = nil;
	if next( tNamed ) ~= nil then
		for _, t in ipairs( tAvail ) do if tNamed[ t.Promo.ID ] then tPick = t; break; end end
		if tPick == nil then return nil; end
	else
		if u:GetCurrHitPoints() < 50 then
			for _, t in ipairs( tAvail ) do if t.Promo.Type == "PROMOTION_INSTA_HEAL" then tPick = t; break; end end
		end
		for _, sPrefix in ipairs( tPick and {} or PromotionPrefs( u ) ) do
			for _, t in ipairs( tAvail ) do
				local sType = t.Promo.Type;
				if sType == "PROMOTION_" .. sPrefix or string.sub( sType, 1, #sPrefix + 11 ) == "PROMOTION_" .. sPrefix .. "_" then tPick = t; break; end
			end
			if tPick then break; end
		end
		tPick = tPick or tAvail[ 1 ];
	end
	Game.HandleAction( tPick.Action );
	return Txt( tPick.Promo.Description );
end

function A.PROMOTE( c )
	local d = Describe( c.Text, c.Cities );
	local tUnits = FilterByPlace( OwnUnits( d, function( u ) return u:IsPromotionReady(); end ), d );
	if #tUnits == 0 then return Fail( "no unit " .. ( d.Named and "like that " or "" ) .. "is ready for a promotion." ); end
	SortUnits( tUnits, d, nil );
	local tGuesses = {};
	-- Promotion named in the prompt
	local tNamed = {};
	for row in GameInfo.UnitPromotions() do
		local sName = string.lower( Txt( row.Description ) );
		sName = string.gsub( string.gsub( string.gsub( sName, "[^%w%s]", " " ), "%s+", " " ), "^ ", "" );
		sName = string.gsub( sName, " $", "" );
		if sName ~= "" and Has( c.Text, sName ) then tNamed[ row.ID ] = true; end
	end
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	if not d.Named and #tUnits > 1 then table.insert( tGuesses, "you didn't say which unit, so I promoted " .. UnitDesc( tUnits[ 1 ] ) ); end
	local tDone = {};
	for _, u in ipairs( tDo ) do
		local sPromo = PromoteUnit( u, tNamed );
		if sPromo then table.insert( tDone, UnitName( u ) .. ": " .. sPromo ); end
	end
	if #tDone == 0 then return Fail( "that promotion isn't available for " .. ( #tDo == 1 and UnitDesc( tDo[ 1 ] ) or "those units" ) .. "." ); end
	if next( tNamed ) == nil then table.insert( tGuesses, "you didn't say which promotion, so I picked " .. ( #tDone == 1 and "one that suits it" or "ones that suit each unit" ) ); end
	Reply( "Promoted " .. JoinList( tDone, 12 ) .. ".", tGuesses );
end

function A.UPGRADE( c )
	local d = Describe( c.Text, c.Cities );
	local tUnits = OwnUnits( d, function( u ) return u:CanUpgradeRightNow( 0 ); end );
	if #tUnits == 0 then return Fail( "no unit " .. ( d.Named and "like that " or "" ) .. "can be upgraded right now. Upgrades need Gold and our territory." ); end
	tUnits = FilterByPlace( tUnits, d );
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	local tGuesses = {};
	if not d.Named and not d.All and #tUnits > 1 then table.insert( tGuesses, "you didn't say which unit, so I upgraded " .. UnitDesc( tUnits[ 1 ] ) ); end
	local iUpgrade = nil;
	for iAction, tAction in pairs( GameInfoActions ) do
		if tAction.Type == "COMMAND_UPGRADE" then iUpgrade = iAction; break; end
	end
	if iUpgrade == nil then return Fail( "I can't find the upgrade command." ); end
	for _, u in ipairs( tDo ) do
		SelectUnit( u );
		if Game.CanHandleAction( iUpgrade ) then Game.HandleAction( iUpgrade ); end
	end
	Reply( ( #tDo == 1 and UnitName( tDo[ 1 ] ) or Plural( #tDo, "unit" ) ) .. " upgraded.", tGuesses );
end

CHO.Pending = {};
CHO.Notifications = {};
CHO.NotificationKinds = {
	NOTIFICATION_FOUND_PANTHEON = "pantheon", NOTIFICATION_ADD_REFORMATION_BELIEF = "pantheon",
	NOTIFICATION_FOUND_RELIGION = "religion", NOTIFICATION_ENHANCE_RELIGION = "religion",
	NOTIFICATION_FREE_GREAT_PERSON = "greatperson", NOTIFICATION_FAITH_GREAT_PERSON = "faithperson",
	NOTIFICATION_CHOOSE_IDEOLOGY = "ideology",
};
CHO.BlockKinds = {
	ENDTURN_BLOCKING_FOUND_PANTHEON = "pantheon", ENDTURN_BLOCKING_ADD_REFORMATION_BELIEF = "pantheon",
	ENDTURN_BLOCKING_FOUND_RELIGION = "religion", ENDTURN_BLOCKING_ENHANCE_RELIGION = "religion",
	ENDTURN_BLOCKING_FREE_ITEMS = "greatperson", ENDTURN_BLOCKING_FAITH_GREAT_PERSON = "faithperson",
	ENDTURN_BLOCKING_CHOOSE_IDEOLOGY = "ideology",
};
CHO.Popup = {
	BUTTONPOPUP_FOUND_PANTHEON = { "ChoosePantheon", "pantheon" },
	BUTTONPOPUP_FOUND_RELIGION = { "ChooseReligion", "religion" },
	BUTTONPOPUP_CITY_CAPTURED = { "GenericPopup", "city" },
	BUTTONPOPUP_CHOOSE_FREE_GREAT_PERSON = { "ChooseFreeItem", "greatperson" },
	BUTTONPOPUP_CHOOSE_FAITH_GREAT_PERSON = { "ChooseFaithGreatPerson", "faithperson" },
	BUTTONPOPUP_CHOOSE_IDEOLOGY = { "ChooseIdeology", "ideology" },
	BUTTONPOPUP_CHOOSE_GOODY_HUT_REWARD = { "ChooseGoodyHutRewardPopup", "goody" },
	BUTTONPOPUP_CHOOSE_INTERNATIONAL_TRADE_ROUTE = { "ChooseInternationalTradeRoute" },
};
CHO.Order = { "pantheon", "religion", "city", "greatperson", "faithperson", "ideology", "goody" };
CHO.BeliefAPI = {
	pantheon = "GetAvailablePantheonBeliefs", enhanced = "GetAvailableEnhancedPantheonBeliefs",
	reformation = "GetAvailableReformationBeliefs", founder = "GetAvailableFounderBeliefs",
	follower = "GetAvailableFollowerBeliefs", enhancer = "GetAvailableEnhancerBeliefs",
	bonus = "GetAvailableBonusBeliefs",
};
CHO.CityWords = {
	{ "annex", "keep", "occupy" }, { "puppet" },
	{ "raze", "burn", "destroy" }, { "liberate", "free", "give back" },
};
CHO.CityTasks = { "TASK_ANNEX_PUPPET", "TASK_CREATE_PUPPET", "TASK_RAZE" };
CHO.PersonRank = { UNIT_ENGINEER = 1, UNIT_SCIENTIST = 2, UNIT_MERCHANT = 3, UNIT_PROPHET = 4 };
CHO.FaithBranches = {
	UNIT_MERCHANT = "COMMERCE", UNIT_SCIENTIST = "RATIONALISM", UNIT_WRITER = "AESTHETICS",
	UNIT_ARTIST = "AESTHETICS", UNIT_MUSICIAN = "AESTHETICS", UNIT_GREAT_GENERAL = "HONOR",
	UNIT_GREAT_ADMIRAL = "EXPLORATION", UNIT_ENGINEER = "TRADITION",
};

function CHO.Add( t, iID, sName, tAliases )
	table.insert( t, { ID = iID, Name = sName, Aliases = tAliases } );
end

function CHO.Match( s, t, bExact )
	local tExact, tPartial = {}, {};
	for _, o in ipairs( t ) do
		local sName = Normalize( o.Name );
		if string.find( s, sName, 1, true ) or ( o.Aliases and HasAny( s, o.Aliases ) ) then
			table.insert( tExact, o );
		elseif not bExact then
			for word in string.gmatch( s, "%S+" ) do
				if #word > 2 and not Has( " the and with our choose pick take select want religion pantheon reformation enhance found please ", word )
					and Has( sName, word ) then
					table.insert( tPartial, o );
					break;
				end
			end
		end
	end
	if #tExact == 1 then return tExact[ 1 ]; end
	if #tExact == 0 and #tPartial == 1 then return tPartial[ 1 ]; end
	return nil, #tExact > 1 or #tPartial > 1;
end

function CHO.Beliefs( sSlot, tUsed )
	local t = {};
	for _, iID in ipairs( Game[ CHO.BeliefAPI[ sSlot ] ]() ) do
		local row = GameInfo.Beliefs[ iID ];
		if row and not ( tUsed and tUsed[ iID ] ) then
			CHO.Add( t, iID, Locale.Lookup( row.ShortDescription ) );
		end
	end
	return t;
end

-- How well a belief fits our land: tiles in or near our cities (radius 3) with its resources, with resources its
-- improvement works, or with its feature / terrain. Nil when the belief doesn't depend on tiles at all.
function CHO.BeliefFit( iBelief )
	local sType = GameInfo.Beliefs[ iBelief ].Type;
	local tRes, tImp, tFeat, tTerr, bTiles = {}, {}, {}, {}, false;
	local function Rows( sTable, sKey, tInto )
		if not GameInfo[ sTable ] then return; end
		for row in GameInfo[ sTable ]{ BeliefType = sType } do
			local id = GameInfoTypes[ row[ sKey ] ];
			if id then tInto[ id ] = true; bTiles = true; end
		end
	end
	Rows( "Belief_ResourceYieldChanges", "ResourceType", tRes );
	Rows( "Belief_ResourceHappiness", "ResourceType", tRes );
	Rows( "Belief_ImprovementYieldChanges", "ImprovementType", tImp );
	Rows( "Belief_FeatureYieldChanges", "FeatureType", tFeat );
	Rows( "Belief_TerrainYieldChanges", "TerrainType", tTerr );
	if not bTiles then return nil; end
	-- Resources an improvement belief pays for (marble and stone for quarries, ...)
	if GameInfo.Improvement_ResourceTypes then
		for iImp in pairs( tImp ) do
			for row in GameInfo.Improvement_ResourceTypes{ ImprovementType = GameInfo.Improvements[ iImp ].Type } do
				local id = GameInfoTypes[ row.ResourceType ];
				if id then tRes[ id ] = true; end
			end
		end
	end
	local nRes, nArea, tSeen = 0, 0, {};
	for city in Players[ g_iPlayer ]:Cities() do
		for _, p in ipairs( PlotsAround( city:Plot(), 3 ) ) do
			local k = p:GetX() .. "," .. p:GetY();
			local iOwner = p:GetOwner();
			if not tSeen[ k ] and ( iOwner == g_iPlayer or iOwner == -1 ) then
				tSeen[ k ] = true;
				if tRes[ p:GetResourceType() ] or tImp[ p:GetImprovementType() ] then nRes = nRes + 1; end
				if tFeat[ p:GetFeatureType() ] or tTerr[ p:GetTerrainType() ] then nArea = nArea + 1; end
			end
		end
	end
	-- Feature and terrain tiles are common: three of them count like one resource
	return nRes + math.floor( nArea / 3 ), nRes;
end

-- Smart pick: beliefs that pay off on our tiles (at least 2 fitting tiles) first, the best fit winning; otherwise the
-- most picked belief from real games that doesn't need tiles we don't have.
function CHO.SmartBelief( sSlot, tOptions )
	local t = tOptions or CHO.Beliefs( sSlot );
	local data = STA.Data();
	local tRanked = data and data.Beliefs and data.Beliefs[ sSlot ];
	local tOrder, tRank = {}, {};
	for i, entry in ipairs( tRanked or CHO.PREFER[ sSlot ] or {} ) do
		local sName = tRanked and entry.Name or entry;
		tRank[ sName ] = i;
		table.insert( tOrder, sName );
	end
	local oFit, iFit, iFitRank;
	local tFit = {};
	for _, o in ipairs( t ) do
		local iScore = CHO.BeliefFit( o.ID );
		tFit[ o.ID ] = iScore;
		local iRank = tRank[ o.Name ] or 999;
		if iScore and iScore >= 2 and ( not iFit or iScore > iFit or ( iScore == iFit and iRank < iFitRank ) ) then
			oFit, iFit, iFitRank = o, iScore, iRank;
		end
	end
	if oFit then return oFit; end
	for _, sName in ipairs( tOrder ) do
		for _, o in ipairs( t ) do
			if o.Name == sName and tFit[ o.ID ] == nil then return o; end
		end
	end
	for _, o in ipairs( t ) do if tFit[ o.ID ] == nil then return o; end end
	return t[ 1 ];
end

function CHO.Slots( q )
	local p = Players[ g_iPlayer ];
	if not q.Info.Option1 then return { "follower", "enhancer" }; end
	local t = {};
	if not p:HasCreatedPantheon() then table.insert( t, "pantheon" ); end
	table.insert( t, "founder" );
	table.insert( t, "follower" );
	if p:IsTraitBonusReligiousBelief() then table.insert( t, "bonus" ); end
	return t;
end

function CHO.Religions( bAvailable )
	local t, tTaken = {}, {};
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local p = Players[ i ];
		if p and p:IsEverAlive() and p:HasCreatedReligion() then
			tTaken[ p:GetReligionCreatedByPlayer() ] = true;
		end
	end
	for row in GameInfo.Religions() do
		if row.ID > ReligionTypes.RELIGION_PANTHEON and ( not bAvailable or not tTaken[ row.ID ] ) then
			CHO.Add( t, row.ID, Locale.Lookup( row.Description ) );
		end
	end
	table.sort( t, function( a, b ) return Locale.Compare( a.Name, b.Name ) < 0; end );
	return t;
end

function CHO.Options( sKind, q )
	local p, info, t = Players[ g_iPlayer ], q.Info, {};
	if sKind == "pantheon" then return CHO.Beliefs( q.Slot ); end
	if sKind == "religion" then
		local tUsed = {};
		for _, o in pairs( q.Beliefs ) do tUsed[ o.ID ] = true; end
		for _, sSlot in ipairs( CHO.Slots( q ) ) do
			if not q.Beliefs[ sSlot ] then
				for _, o in ipairs( CHO.Beliefs( sSlot, tUsed ) ) do
					if not tUsed[ o.ID ] then table.insert( t, o ); tUsed[ o.ID ] = true; end
				end
			end
		end
	elseif sKind == "city" then
		local city = p:GetCityByID( info.Data1 );
		if city then
			if not p:MayNotAnnex() then CHO.Add( t, 1, "annex", CHO.CityWords[ 1 ] ); end
			CHO.Add( t, 2, "puppet" );
			if p:CanRaze( city ) then CHO.Add( t, 3, "raze", CHO.CityWords[ 3 ] ); end
			if ( info.Data5 or -1 ) >= 0 then CHO.Add( t, 4, "liberate", CHO.CityWords[ 4 ] ); end
		end
	elseif sKind == "greatperson" or sKind == "faithperson" then
		local bFaith = sKind == "faithperson";
		for row in GameInfo.Units{ Special = "SPECIALUNIT_PEOPLE" } do
			local bAllowed = bFaith or row.Class ~= "UNITCLASS_GREAT_GENERAL";
			if row.FoundReligion or CHO.IsUnit( row, "UNIT_PROPHET" ) then
				bAllowed = bAllowed and p:HasCreatedPantheon();
				if bFaith then bAllowed = bAllowed and ( p:HasCreatedReligion() or Game.GetNumReligionsStillToFound() > 0 ); end
			end
			local sBranch = bFaith and CHO.FaithBranches[ row.Type ];
			if sBranch then bAllowed = bAllowed and p:IsPolicyBranchFinished( GameInfoTypes[ "POLICY_BRANCH_" .. sBranch ] ); end
			if bAllowed and p:CanTrain( row.ID, true, true, true, false ) then CHO.Add( t, row.ID, Txt( row.Description ) ); end
		end
	elseif sKind == "ideology" then
		for _, sBranch in ipairs( { "FREEDOM", "ORDER", "AUTOCRACY" } ) do
			local row = GameInfo.PolicyBranchTypes[ "POLICY_BRANCH_" .. sBranch ];
			if row then CHO.Add( t, row.ID, Txt( row.Description ) ); end
		end
	elseif sKind == "goody" then
		local u = p:GetUnitByID( info.Data2 );
		if u and u:GetX() == q.X and u:GetY() == q.Y then
			for row in GameInfo.GoodyHuts() do
				if p:CanGetGoody( u:GetPlot(), row.ID, u ) then CHO.Add( t, row.ID, Txt( row.ChooseDescription ) ); end
			end
		end
	end
	return t;
end

function CHO.HasReligionBelief( p, sColumn )
	if not p:HasCreatedReligion() then return false; end
	for _, id in ipairs( Game.GetBeliefsInReligion( p:GetReligionCreatedByPlayer() ) ) do
		if GameInfo.Beliefs[ id ][ sColumn ] then return true; end
	end
	return false;
end

function CHO.Prune()
	local p, t = Players[ g_iPlayer ], CHO.Pending;
	if t.pantheon and t.pantheon.Slot == "pantheon" and not p:CanCreatePantheon( false ) then t.pantheon = nil; end
	if t.pantheon and ( #CHO.Options( "pantheon", t.pantheon ) == 0 or
		( t.pantheon.Slot == "reformation" and CHO.HasReligionBelief( p, "Reformation" ) ) ) then t.pantheon = nil; end
	if t.religion then
		local info = t.religion.Info;
		local plot = Map.GetPlot( info.Data1, info.Data2 );
		if not plot or not plot:GetPlotCity() or plot:GetOwner() ~= g_iPlayer or
			( info.Option1 and ( p:HasCreatedReligion() or Game.GetNumReligionsStillToFound() == 0 ) ) or
			( not info.Option1 and ( not p:HasCreatedReligion() or CHO.HasReligionBelief( p, "Enhancer" ) ) ) then t.religion = nil; end
	end
	if t.city then
		for i = #t.city, 1, -1 do
			local city = p:GetCityByID( t.city[ i ].Info.Data1 );
			if not city or city:GetOwner() ~= g_iPlayer then table.remove( t.city, i ); end
		end
		if #t.city == 0 then t.city = nil; end
	end
	if t.greatperson and p:GetNumFreeGreatPeople() <= 0 then t.greatperson = nil; end
	if t.faithperson and ( p:GetNumFaithGreatPeople() <= 0 or #CHO.Options( "faithperson", t.faithperson ) == 0 ) then
		t.faithperson = nil;
	end
	if t.ideology and p:GetLateGamePolicyTree() >= 0 then t.ideology = nil; end
	if t.goody and #CHO.Options( "goody", t.goody ) == 0 then t.goody = nil; end
end

function CHO.Get( sKind, s )
	local q = CHO.Pending[ sKind ];
	if sKind ~= "city" or not q then return q; end
	local bNamed = false;
	for _, m in ipairs( FindWords( s, CityWords() ) ) do
		bNamed = true;
		for i = #q, 1, -1 do
			if m.Entry.City and m.Entry.City:GetID() == q[ i ].Info.Data1 and m.Entry.City:GetOwner() == g_iPlayer then
				return q[ i ];
			end
		end
	end
	if not bNamed then return q[ #q ]; end
end

function CHO.Question( sKind, q, bAll )
	local tNames = {};
	for _, o in ipairs( CHO.Options( sKind, q ) ) do table.insert( tNames, o.Name ); end
	local sLabel = sKind;
	if sKind == "city" then sLabel = Players[ g_iPlayer ]:GetCityByID( q.Info.Data1 ):GetName();
	elseif sKind == "pantheon" and q.Slot ~= "pantheon" then sLabel = q.Slot .. " belief";
	elseif sKind == "greatperson" then sLabel = "free great person";
	elseif sKind == "faithperson" then sLabel = "faith great person";
	elseif sKind == "religion" then sLabel = q.Info.Option1 and "beliefs to found our religion" or "beliefs to enhance our religion"; end
	local n = bAll and #tNames or 8;
	if sKind == "city" then return "We took " .. sLabel .. ". What now: " .. JoinList( tNames, n ) .. "?"; end
	return "Choose " .. sLabel .. ": " .. JoinList( tNames, n ) ..
		( #tNames > n and '; say "list ' .. sKind .. '" for all' or "" ) .. "?";
end

function CHO.Receive( sKind, info )
	if ( sKind == "pantheon" or sKind == "greatperson" or sKind == "faithperson" or sKind == "goody" )
		and info.Data1 ~= nil and info.Data1 >= 0 and info.Data1 ~= g_iPlayer then return; end
	local q = { Info = info };
	if sKind == "goody" then
		local u = Players[ g_iPlayer ]:GetUnitByID( info.Data2 );
		if not u then return; end
		q.X, q.Y = u:GetX(), u:GetY();
	end
	if sKind == "pantheon" then q.Slot = ( { [0] = "reformation", "pantheon", "enhanced" } )[ info.Data2 ] or "pantheon"; end
	if sKind == "religion" then
		local old = CHO.Pending.religion;
		if old and old.Info.Data1 == info.Data1 and old.Info.Data2 == info.Data2 and old.Info.Option1 == info.Option1 then q = old; end
		q.Beliefs = q.Beliefs or {};
	end
	if sKind == "city" then
		local t = CHO.Pending.city or {};
		for i = #t, 1, -1 do if t[ i ].Info.Data1 == info.Data1 then table.remove( t, i ); end end
		table.insert( t, q );
		CHO.Pending.city = t;
	else
		CHO.Pending[ sKind ] = q;
	end
	CHO.Prune();
	if CHO.Pending[ sKind ] then Say( CHO.Question( sKind, q ) ); end
end

function CHO.Religion( q, s, bSmart )
	local p, info, tGuesses = Players[ g_iPlayer ], q.Info, {};
	local tSlots, tUsed = CHO.Slots( q ), {};
	if info.Option1 then
		local o, bAmbiguous = CHO.Match( s, CHO.Religions( false ) );
		if o then q.Religion = o; elseif bAmbiguous then return Say( "Which religion should we found?" ); end
	end
	-- A named belief may have become unavailable while the question was open.
	for row in GameInfo.Beliefs() do
		if Has( s, string.match( Normalize( Locale.Lookup( row.ShortDescription ) ), "^%s*(.-)%s*$" ) ) then
			local bAvailable = false;
			for _, sSlot in ipairs( tSlots ) do
				for _, o in ipairs( CHO.Beliefs( sSlot ) ) do if o.ID == row.ID then bAvailable = true; break; end end
				if bAvailable then break; end
			end
			if not bAvailable then return Say( Locale.Lookup( row.ShortDescription ) .. " is unavailable for this choice." ); end
		end
	end
	local tMissing = {};
	for _, sSlot in ipairs( tSlots ) do
		local t = CHO.Beliefs( sSlot, tUsed );
		local o, bAmbiguous = CHO.Match( s, t );
		if not o then
			for _, e in ipairs( t ) do
				if q.Beliefs[ sSlot ] and e.ID == q.Beliefs[ sSlot ].ID then o = e; break; end
			end
			if not o and not bAmbiguous and bSmart then
				o = CHO.SmartBelief( sSlot, t );
				if o then table.insert( tGuesses, sSlot .. ": " .. o.Name ); end
			end
		end
		q.Beliefs[ sSlot ] = o;
		if o then tUsed[ o.ID ] = true; end
		if not o or bAmbiguous then table.insert( tMissing, sSlot ); end
	end
	if #tMissing > 0 then return Say( "Still need " .. JoinList( tMissing ) .. ". " .. CHO.Question( "religion", q ) ); end
	local r;
	if info.Option1 then
		local t = CHO.Religions( true );
		r = q.Religion or t[ 1 ];
		local bAvailable = false;
		for _, o in ipairs( t ) do if r and r.ID == o.ID then bAvailable = true; break; end end
		if not bAvailable then return Say( "That religion is no longer available. Choose another religion." ); end
		if not q.Religion then table.insert( tGuesses, "religion: " .. r.Name ); end
	else
		local iReligion = p:GetReligionCreatedByPlayer();
		r = { ID = iReligion, Name = Game.GetReligionName( iReligion ) };
	end
	local tIDs, tNames = {}, {};
	for _, sSlot in ipairs( tSlots ) do
		local o = q.Beliefs[ sSlot ];
		table.insert( tIDs, o.ID );
		table.insert( tNames, o.Name );
	end
	if info.Option1 then
		for i = #tIDs + 1, 4 do tIDs[ i ] = BeliefTypes.NO_BELIEF; end
		Network.SendFoundReligion( g_iPlayer, r.ID, nil, tIDs[ 1 ], tIDs[ 2 ], tIDs[ 3 ], tIDs[ 4 ], info.Data1, info.Data2 );
	else
		Network.SendEnhanceReligion( g_iPlayer, r.ID, nil, tIDs[ 1 ], tIDs[ 2 ], info.Data1, info.Data2 );
	end
	CHO.Pending.religion = nil;
	Reply( r.Name .. ( info.Option1 and " founded" or " enhanced" ) .. " with " .. JoinList( tNames ) .. ".", tGuesses );
end

function CHO.AnnexCost( city, info )
	local p = Players[ g_iPlayer ];
	local iForecast = info.Option1 and p:GetUnhappinessForecast( nil, city ) or p:GetUnhappinessForecast( city, nil );
	return iForecast - p:GetUnhappiness();
end

function CHO.SmartOption( sKind, q, t )
	local p = Players[ g_iPlayer ];
	if sKind == "pantheon" then return CHO.SmartBelief( q.Slot, t ); end
	if sKind == "city" then
		local city = p:GetCityByID( q.Info.Data1 );
		local iID = not p:MayNotAnnex() and p:GetExcessHappiness() - CHO.AnnexCost( city, q.Info ) >= 0 and 1 or 2;
		for _, o in ipairs( t ) do if o.ID == iID then return o; end end
	elseif sKind == "greatperson" or sKind == "faithperson" then
		local tCount = {};
		for u in p:Units() do
			local iType = u:GetUnitType();
			tCount[ iType ] = ( tCount[ iType ] or 0 ) + 1;
		end
		local oBest, iBest;
		for _, o in ipairs( t ) do
			local iScore = ( tCount[ o.ID ] or 0 ) * 5 + ( CHO.PersonRank[ GameInfo.Units[ o.ID ].Type ] or 5 );
			if not iBest or iScore < iBest then oBest, iBest = o, iScore; end
		end
		return oBest;
	elseif sKind == "ideology" then
		local oBest, iBest;
		for _, o in ipairs( t ) do
			local iScore = o.ID == GameInfoTypes.POLICY_BRANCH_ORDER and 1 or 0;
			for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
				local other = Players[ i ];
				if i ~= g_iPlayer and other and other:IsAlive() and other:GetTeam() == g_iTeam and other:GetLateGamePolicyTree() == o.ID then
					iScore = iScore + 2 * other:GetNumPoliciesInBranch( o.ID );
				end
			end
			if not iBest or iScore > iBest then oBest, iBest = o, iScore; end
		end
		return oBest;
	end
	return t[ 1 ];
end

function CHO.Answer( sKind, q, s, bSmart )
	if sKind == "religion" then return CHO.Religion( q, s, bSmart ); end
	local t = CHO.Options( sKind, q );
	local o, bAmbiguous = CHO.Match( s, t );
	local bGuess = not o and not bAmbiguous and bSmart;
	if bGuess then o = CHO.SmartOption( sKind, q, t ); end
	if not o then return Say( CHO.Question( sKind, q ) ); end
	local info, sDone = q.Info;
	if sKind == "pantheon" then
		Network.SendFoundPantheon( g_iPlayer, o.ID );
		sDone = ( q.Slot == "pantheon" and "Pantheon founded: " or "Belief chosen: " ) .. o.Name;
	elseif sKind == "city" then
		local city = Players[ g_iPlayer ]:GetCityByID( info.Data1 );
		local sEffect = ( { "annexed", "puppeted", "razed", "liberated" } )[ o.ID ];
		sDone = city:GetName() .. " " .. sEffect;
		if o.ID == 1 then sDone = sDone .. string.format( " (%+d Happiness)", -CHO.AnnexCost( city, info ) ); end
		if o.ID == 4 then Network.SendLiberateMinor( info.Data5, info.Data1 );
		else Network.SendDoTask( info.Data1, TaskTypes[ CHO.CityTasks[ o.ID ] ], -1, -1, false, false, false, false ); end
	elseif sKind == "greatperson" then
		Network.SendGreatPersonChoice( g_iPlayer, o.ID );
	elseif sKind == "faithperson" then
		Network.SendFaithGreatPersonChoice( g_iPlayer, o.ID );
	elseif sKind == "ideology" then
		Network.SendIdeologyChoice( g_iPlayer, o.ID );
		sDone = "Adopted " .. o.Name;
	elseif sKind == "goody" then
		local plot = Players[ g_iPlayer ]:GetUnitByID( info.Data2 ):GetPlot();
		Network.SendGoodyChoice( g_iPlayer, plot:GetX(), plot:GetY(), o.ID, info.Data2 );
	end
	if sKind == "city" then
		for i, pending in ipairs( CHO.Pending.city ) do
			if pending == q then table.remove( CHO.Pending.city, i ); break; end
		end
		if #CHO.Pending.city == 0 then CHO.Pending.city = nil; end
	else
		CHO.Pending[ sKind ] = nil;
	end
	Reply( ( sDone or "Chose " .. o.Name ) .. ".", bGuess and { "I picked " .. o.Name } or {} );
end

CHO.Vague = { "do whatever", "your call", "you choose", "dealer choice", "surprise me", "anything" };

function CHO.CityOrder( s )
	for _, tWords in ipairs( CHO.CityWords ) do if HasAny( s, tWords ) then return true; end end
	return Has( s, "take" ) and ( HasAny( s, { "it", "city" } ) or #FindWords( s, CityWords() ) > 0 or s == " take " );
end

function CHO.Kind( s, bList )
	local tAliases = {
		pantheon = { "pantheon", "pantheons", "reformation" },
		religion = { "religion", "religions", "call it", "belief", "beliefs" },
		city = { "city", "captured city" }, greatperson = { "greatperson", "great people", "free great person" },
		faithperson = { "faithperson", "faith great person" }, ideology = { "ideology", "ideologies" },
		goody = { "goody", "goody hut", "reward", "rewards" },
	};
	for _, sKind in ipairs( CHO.Order ) do
		local q = CHO.Get( sKind, s );
		if q then
			if HasAny( s, tAliases[ sKind ] ) and ( bList or sKind == "religion" or sKind == "pantheon" ) then return sKind, q; end
		end
	end
	if bList then return; end
	for _, bExact in ipairs( { true, false } ) do
		for _, sKind in ipairs( CHO.Order ) do
			local q = CHO.Get( sKind, s );
			if q then
				local o, bAmbiguous = CHO.Match( s, CHO.Options( sKind, q ), bExact );
				if o or bAmbiguous then return sKind, q; end
				if sKind == "religion" and q.Info.Option1 and CHO.Match( s, CHO.Religions( false ), bExact ) then return sKind, q; end
				if sKind == "city" and not bExact and CHO.CityOrder( s ) then return sKind, q; end
			end
		end
	end
end

function CHO.First()
	for _, sKind in ipairs( CHO.Order ) do
		local q = CHO.Get( sKind, " " );
		if q then return sKind, q; end
	end
end

function CHO.BlockKind( iBlock )
	for key, sKind in pairs( CHO.BlockKinds ) do
		if EndTurnBlockingTypes[ key ] == iBlock then return sKind; end
	end
end

function CHO.BlockQuestion( iBlock )
	CHO.Prune();
	local sKind = CHO.BlockKind( iBlock );
	local q = sKind and CHO.Get( sKind, " " );
	if not q then sKind, q = CHO.First(); end
	return q and CHO.Question( sKind, q );
end

function CHO.OpenBlockingChoice( p, iBlock )
	local sKind = CHO.BlockKind( iBlock );
	if not sKind or CHO.Pending[ sKind ] then return false; end
	-- Once per turn and blocker: if the screen didn't turn into a question, don't keep reopening it
	local iTurn = Game.GetGameTurn();
	if not CHO.Opened or CHO.Opened.Turn ~= iTurn then CHO.Opened = { Turn = iTurn }; end
	if CHO.Opened[ iBlock ] then return false; end
	local iIndex = p:GetEndTurnBlockingNotificationIndex();
	if iIndex and iIndex >= 0 then CHO.Opened[ iBlock ] = true; UI.ActivateNotification( iIndex ); return true; end
	return false;
end

function A.CHOOSE( c )
	local sKind, q = CHO.Kind( c.Text );
	if not q and CHO.Pending.city and CHO.CityOrder( c.Text ) then
		return Fail( "there's no pending choice for that city." );
	end
	if not q then sKind, q = CHO.First(); end
	if not q then return Fail( "there's no pending choice." ); end
	if sKind == "city" and Has( c.Text, "take" ) and not CHO.Match( c.Text, CHO.Options( sKind, q ) ) then
		return CHO.Answer( sKind, q, " annex ", false );
	end
	local bVague = HasAny( c.Text, CHO.Vague );
	local bSmart = ( g_bSmart or g_tAuto ) and ( bVague or sKind == "religion" );
	CHO.Answer( sKind, q, bVague and " " or c.Text, bSmart );
end

CHO.Abilities = {
	{ "FOUND_RELIGION", { "UNIT_PROPHET" }, { "found a religion", "found our religion", "found religion", "found the religion" }, "found a religion" },
	{ "ENHANCE_RELIGION", { "UNIT_PROPHET" }, { "enhance" }, "enhance our religion" },
	{ "SPREAD_RELIGION", { "UNIT_MISSIONARY", "UNIT_PROPHET" }, { "spread", "convert", "missionary to" }, "spread religion" },
	{ "REMOVE_HERESY", { "UNIT_INQUISITOR" }, { "remove heresy" }, "remove heresy" },
	{ "HURRY", { "UNIT_ENGINEER" }, { "rush the wonder", "rush a wonder", "hurry" }, "hurry production" },
	{ "DISCOVER", { "UNIT_SCIENTIST" }, { "bulb", "discover a tech", "discover a technology" }, "discover a technology" },
	{ "TRADE", { "UNIT_MERCHANT" }, { "trade mission" }, "conduct a trade mission" },
	{ "GOLDEN_AGE", { "UNIT_ARTIST" }, { "golden age" }, "start a golden age" },
	{ "CREATE_GREAT_WORK", { "UNIT_WRITER", "UNIT_ARTIST", "UNIT_MUSICIAN" }, { "great work", "write", "paint", "compose" }, "create a great work" },
	{ "GIVE_POLICIES", { "UNIT_WRITER" }, { "political treatise", "treatise", "bulb for culture", "for culture" }, "write a political treatise" },
	{ "ONE_SHOT_TOURISM", { "UNIT_MUSICIAN" }, { "concert tour", "tour", "tourism bomb", "for tourism" }, "go on a concert tour" },
};
-- "Bulb" by the great person named: Scientists discover, Writers write a treatise, Musicians tour, Artists start a
-- Golden Age. Their own words (above) are checked first, so "write a treatise" isn't a great work.
CHO.Bulbs = { { "writer", 10 }, { "musician", 11 }, { "artist", 8 }, { "scientist", 6 } };
CHO.PersonBuilds = {
	citadel = "UNIT_GREAT_GENERAL", manufactory = "UNIT_ENGINEER", academy = "UNIT_SCIENTIST",
	["customs house"] = "UNIT_MERCHANT", ["holy site"] = "UNIT_PROPHET", landmark = "UNIT_ARTIST",
};

function CHO.MissionAction( sMission )
	local iMission = MissionTypes[ "MISSION_" .. sMission ] or GameInfoTypes[ "MISSION_" .. sMission ];
	if not iMission then return; end
	for i, row in pairs( GameInfoActions ) do
		if row.SubType == ActionSubTypes.ACTIONSUBTYPE_MISSION and ( row.MissionData == iMission or row.Type == "MISSION_" .. sMission ) then
			return i, iMission;
		end
	end
end

function CHO.CanAbility( u, iMission, plot )
	-- The DLL's Lua wrapper reads the visibility flag as an integer.
	return iMission and u:CanStartMission( iMission, -1, -1, plot, 0 );
end

function CHO.Wonder( city )
	local row = GameInfo.Buildings[ city:GetProductionBuilding() ];
	local class = row and GameInfo.BuildingClasses[ row.BuildingClass ];
	return class and class.MaxGlobalInstances > 0 and row.Cost or 0;
end

function CHO.AbilityCity( u, a, city, bSmart, bWonder )
	local p = Players[ g_iPlayer ];
	local sMission = a[ 1 ];
	local _, iMission = CHO.MissionAction( sMission );
	local iReligion = ( sMission == "SPREAD_RELIGION" or sMission == "ENHANCE_RELIGION" ) and u:GetReligion();
	local function Consider( target )
		local bOwn = target:GetOwner() == g_iPlayer;
		local pOwner = Players[ target:GetOwner() ];
		local plot = target:Plot();
		local iScore = -Dist( u, target );
		if sMission == "FOUND_RELIGION" then
			if not bOwn or ( not city and target:GetReligiousMajority() > ReligionTypes.RELIGION_PANTHEON ) then return; end
		elseif sMission == "ENHANCE_RELIGION" then
			if not bOwn or ( not target:IsHolyCityForReligion( iReligion ) and target:GetReligiousMajority() ~= iReligion ) then return; end
		elseif sMission == "SPREAD_RELIGION" then
			if not city and target:GetReligiousMajority() == iReligion then return; end
			if not city and bOwn then iScore = iScore + 10000; end
			if not city and bSmart and bOwn then iScore = iScore + 100 * target:GetPopulation(); end
		elseif sMission == "TRADE" then
			if not pOwner:IsMinorCiv() or ( not city and not Teams[ g_iTeam ]:IsHasMet( pOwner:GetTeam() ) ) then return; end
		elseif sMission == "ONE_SHOT_TOURISM" then
			-- Inside another major civ's borders, not at war; the most populous civ's city first when none is named
			if bOwn or pOwner:IsMinorCiv() or IsAtWarWith( target:GetOwner() ) then return; end
			if not city then iScore = iScore + 10 * target:GetPopulation(); end
		elseif not bOwn then return;
		elseif sMission == "HURRY" and ( bSmart or bWonder ) then
			local iCost = CHO.Wonder( target );
			if iCost == 0 then return; end
			if bSmart then iScore = iScore + 1000 * iCost; end
		end
		if sMission == "SPREAD_RELIGION" or sMission == "TRADE" or sMission == "ONE_SHOT_TOURISM" then
			local pBest, iDist;
			for _, candidate in ipairs( PlotsAround( plot, 1 ) ) do
				local n = Dist( u, candidate );
				if ( not iDist or n < iDist ) and ( candidate == u:GetPlot() or TAC.Passable( candidate, u ) ) and CHO.CanAbility( u, iMission, candidate ) then
					pBest, iDist = candidate, n;
				end
			end
			plot = pBest;
		elseif not CHO.CanAbility( u, iMission, plot ) then return; end
		if sMission == "ENHANCE_RELIGION" and target:IsHolyCityForReligion( iReligion ) then iScore = iScore + 10000; end
		return plot, iScore;
	end
	if city then return Consider( city ); end
	local pBest, iBest, cityBest;
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local other = Players[ i ];
		if other and other:IsAlive() then
			for target in other:Cities() do
				if target:Plot():IsRevealed( g_iTeam, false ) then
					local plot, iScore = Consider( target );
					if plot and ( not iBest or iScore > iBest ) then pBest, iBest, cityBest = plot, iScore, target; end
				end
			end
		end
	end
	return pBest, iBest, cityBest;
end

function CHO.AbilityPlot( u, a, city, bSmart, bWonder )
	if a[ 1 ] == "DISCOVER" or a[ 1 ] == "GOLDEN_AGE" or a[ 1 ] == "GIVE_POLICIES" then
		local _, iMission = CHO.MissionAction( a[ 1 ] );
		if CHO.CanAbility( u, iMission, u:GetPlot() ) then return u:GetPlot(), 0; end
	elseif a[ 1 ] == "CREATE_GREAT_WORK" then
		local _, iMission = CHO.MissionAction( a[ 1 ] );
		local slot = u:GetGreatWorkSlotType();
		local p = Players[ g_iPlayer ];
		local target = city or p:GetCityOfClosestGreatWorkSlot( u:GetX(), u:GetY(), slot );
		if target and target:GetOwner() == g_iPlayer and
			( not city or p:GetCityOfClosestGreatWorkSlot( city:GetX(), city:GetY(), slot ) == city ) then
			if CHO.CanAbility( u, iMission, target:Plot() ) then return target:Plot(), -Dist( u, target ), target; end
		end
	else
		return CHO.AbilityCity( u, a, city, bSmart, bWonder );
	end
end

function CHO.ExecuteAbility( c, u, a, plot, city, bGuess, sGuess )
	local iAction, iMission = CHO.MissionAction( a[ 1 ] );
	if not iAction then return Fail( "that ability is unavailable." ); end
	local tGuesses = {};
	if bGuess then table.insert( tGuesses, "I used " .. UnitDesc( u ) ); end
	if sGuess then table.insert( tGuesses, sGuess ); end
	local bMove = u:GetPlot() ~= plot;
	if city then
		if #Describe( c.Text, c.Cities ).Cities == 0 then table.insert( tGuesses, "I picked " .. city:GetName() ); end
	end
	SelectUnit( u );
	if bMove then
		Game.SelectionListMove( plot, false, c.Queued, false );
		PushMission( iMission, -1, -1, true );
	else
		if not Game.CanHandleAction( iAction, plot, false ) then return Fail( UnitName( u ) .. " can't " .. a[ 4 ] .. " here." ); end
		Game.HandleAction( iAction );
	end
	Reply( UnitName( u ) .. " will " .. a[ 4 ] .. ( city and " at " .. city:GetName() or "" ) ..
		( bMove and " on arrival." or "." ), tGuesses );
end

function CHO.Ability( s )
	for i = 10, 11 do if HasAny( s, CHO.Abilities[ i ][ 3 ] ) then return CHO.Abilities[ i ]; end end
	if Has( s, "bulb" ) then
		for _, b in ipairs( CHO.Bulbs ) do
			if Has( s, b[ 1 ] ) or Has( s, b[ 1 ] .. "s" ) then return CHO.Abilities[ b[ 2 ] ]; end
		end
	end
	for _, a in ipairs( CHO.Abilities ) do if HasAny( s, a[ 3 ] ) then return a; end end
	if Has( s, "engineer" ) and HasAny( s, { "wonder", "rush" } ) then return CHO.Abilities[ 5 ]; end
end

function CHO.PersonBuild( c, sBuild, u )
	local t = FindWords( Normalize( sBuild ), W.BuildSorted );
	if #t == 0 then return Fail( "I can't find the build for " .. sBuild .. "." ); end
	return WorkerBuild( c, t[ 1 ].Entry, u, CHO.PersonBuilds[ sBuild ] );
end

function A.ABILITY( c )
	local d = Describe( c.Text, c.Cities );
	local a = CHO.Ability( c.Text );
	local city = d.Cities[ 1 ];
	if not city and a and HasAny( c.Text, { "to", "in", "at" } ) then return Fail( "I couldn't find the named city." ); end
	local tUnits = OwnUnits( d, function( u )
		local row = GameInfo.Units[ u:GetUnitType() ];
		if u:MovesLeft() <= 0 then return false; end
		if not a then return row.Special == "SPECIALUNIT_PEOPLE" or CHO.IsUnit( row, "UNIT_MISSIONARY" ) or CHO.IsUnit( row, "UNIT_INQUISITOR" ); end
		if a[ 1 ] == "GOLDEN_AGE" and row.Special == "SPECIALUNIT_PEOPLE" then return true; end
		for _, sType in ipairs( a[ 2 ] ) do if CHO.IsUnit( row, sType ) then return true; end end
		return false;
	end );
	if #tUnits == 0 then return Fail( "no suitable unit can move right now." ); end
	if a then
		local uBest, pBest, iBest, cityBest;
		for _, u in ipairs( tUnits ) do
			local plot, iScore, target = CHO.AbilityPlot( u, a, city, false, Has( c.Text, "wonder" ) );
			if plot and ( not iBest or iScore > iBest ) then uBest, pBest, iBest, cityBest = u, plot, iScore, city or target; end
		end
		if not uBest then return Fail( "there's no eligible place to " .. a[ 4 ] .. ( city and " at " .. city:GetName() or "" ) .. "." ); end
		return CHO.ExecuteAbility( c, uBest, a, pBest, cityBest, not d.Named );
	end
	SortUnits( tUnits, d, city and city:Plot() );
	local u = tUnits[ 1 ];
	local sType = GameInfo.Units[ u:GetUnitType() ].Type;
	local tSkills = {
		UNIT_ENGINEER = { 5 }, UNIT_SCIENTIST = { 6 }, UNIT_MERCHANT = { 7 },
		UNIT_PROPHET = { 1, 2, 3 }, UNIT_ARTIST = { 8, 9 }, UNIT_WRITER = { 9, 10 },
		UNIT_MUSICIAN = { 9, 11 }, UNIT_MISSIONARY = { 3 }, UNIT_INQUISITOR = { 4 },
	};
	if not tSkills[ sType ] then return Say( UnitName( u ) .. " can follow the army. Say where to plant a citadel when you want one." ); end
	local tNames = {};
	for _, i in ipairs( tSkills[ sType ] ) do
		local skill = CHO.Abilities[ i ];
		if g_bSmart then
			local plot, _, target = CHO.AbilityPlot( u, skill, city, true );
			if plot then return CHO.ExecuteAbility( c, u, skill, plot, city or target, not d.Named, "I picked " .. skill[ 4 ] ); end
		end
		local iAction = CHO.MissionAction( skill[ 1 ] );
		if iAction then
			SelectUnit( u );
			if Game.CanHandleAction( iAction, u:GetPlot(), false ) then table.insert( tNames, skill[ 4 ] ); end
		end
	end
	for sBuild, sBuilder in pairs( CHO.PersonBuilds ) do
		if CHO.IsUnit( GameInfo.Units[ u:GetUnitType() ], sBuilder ) then
			if g_bSmart then return CHO.PersonBuild( c, sBuild, u ); end
			local tBuild = FindWords( Normalize( sBuild ), W.BuildSorted );
			if tBuild[ 1 ] and u:CanBuild( u:GetPlot(), tBuild[ 1 ].Entry.Build, 0, 0 ) then
				table.insert( tNames, "build a " .. sBuild );
			end
		end
	end
	return Say( "What should " .. UnitName( u ) .. " do?" .. ( #tNames > 0 and " It can " .. JoinList( tNames ) .. "." or "" ) );
end

-- TradeConnectionType values from CvEnums.h. The DLL passes these as numbers.
CHO.TradeKind = { international = 0, food = 1, production = 2, culture = 3 };

function CHO.TradeUnit( u )
	local row = GameInfo.Units[ u:GetUnitType() ];
	return CHO.IsUnit( row, "UNIT_CARAVAN" ) or CHO.IsUnit( row, "UNIT_CARGO_SHIP" );
end

function CHO.TradePick( tUnits, origin, target, iKind, bSmart )
	local p = Players[ g_iPlayer ];
	local best, iBest;
	for _, u in ipairs( tUnits ) do
		local city = u:GetPlot():GetPlotCity();
		if city and city:GetOwner() == g_iPlayer and ( not origin or city == origin ) then
			for _, route in ipairs( p:GetPotentialInternationalTradeRouteDestinations( u ) ) do
				local plot = Map.GetPlot( route.X, route.Y );
				local dest = plot and plot:GetPlotCity();
				local iType = route.TradeConnectionType;
				if dest and ( not target or target == dest ) and ( not iKind or iType == iKind ) then
					local iScore = -Dist( u, dest );
					if bSmart then
						if iType == CHO.TradeKind.international then
							local tYields = route.Yields or {};
							local gold, science = tYields[ YieldTypes.YIELD_GOLD + 1 ], tYields[ YieldTypes.YIELD_SCIENCE + 1 ];
							iScore = ( gold and gold.Mine or 0 ) + ( science and science.Mine or 0 );
						else
							local iYield = iType == CHO.TradeKind.food and YieldTypes.YIELD_FOOD or
								( iType == CHO.TradeKind.production and YieldTypes.YIELD_PRODUCTION or YieldTypes.YIELD_CULTURE );
							iScore = -dest:GetYieldRate( iYield );
						end
					end
					if not iBest or iScore > iBest then
						best, iBest = { Unit = u, Origin = city, Dest = dest, Plot = plot, Kind = iType }, iScore;
					end
				end
			end
		end
	end
	return best;
end

function CHO.SendTrade( route, bRepeat, tGuesses )
	local iFlags = bRepeat and SkirmishTradeRoute and SkirmishTradeRoute.MISSION_FLAG_TRADE_ROUTE_AUTO_REPEAT or 0;
	-- Auto-repeat is skirm's (SkirmishTradeRoute); snowve has no such flag, so say the route runs once
	if bRepeat and iFlags == 0 then table.insert( tGuesses, "routes can't auto-repeat here, so it runs once" ); end
	SelectUnit( route.Unit );
	Game.SelectionListGameNetMessage( GameMessageTypes.GAMEMESSAGE_PUSH_MISSION, MissionTypes.MISSION_ESTABLISH_TRADE_ROUTE,
		route.Plot:GetPlotIndex(), route.Kind, iFlags, false, nil );
	local sKind = route.Kind == CHO.TradeKind.food and "food" or
		( route.Kind == CHO.TradeKind.production and "production" or
			( route.Kind == CHO.TradeKind.culture and "culture" or "international" ) );
	local sArticle = route.Kind == CHO.TradeKind.international and "an " or "a ";
	Reply( UnitName( route.Unit ) .. " starts " .. sArticle .. sKind .. " route from " .. route.Origin:GetName() .. " to " ..
		route.Dest:GetName() .. ( iFlags ~= 0 and " with auto-repeat." or "." ), tGuesses );
end

function A.TRADE_ROUTE( c )
	local d = Describe( c.Text, c.Cities );
	local _, sOrigin = SplitAt( c.Text, { "from" } );
	local _, sTarget = SplitAt( c.Text, { "to" } );
	local origin = sOrigin and Describe( sOrigin, c.Cities ).Cities[ 1 ];
	local target = sTarget and Describe( sTarget, c.Cities ).Cities[ 1 ] or ( not sOrigin and d.Cities[ 1 ] );
	if sOrigin and not origin then return Fail( "I couldn't find the origin city." ); end
	if sTarget and not target then return Fail( "I couldn't find the destination city." ); end
	local iKind;
	if Has( c.Text, "food" ) then iKind = CHO.TradeKind.food;
	elseif Has( c.Text, "production" ) then iKind = CHO.TradeKind.production;
	elseif HasAny( c.Text, { "gold", "international" } ) then iKind = CHO.TradeKind.international; end
	local tUnits = OwnUnits( d, function( u ) return CHO.TradeUnit( u ) and u:IsReadyToMove(); end );
	local route = CHO.TradePick( tUnits, origin, target, iKind, g_bSmart );
	if not route then
		if origin then
			local bThere = false;
			for _, u in ipairs( tUnits ) do if u:GetPlot():GetPlotCity() == origin then bThere = true; break; end end
			if not bThere then return Fail( "the trade unit must be in " .. origin:GetName() .. "." ); end
		end
		return Fail( "there's no valid trade route for that order." );
	end
	local tGuesses = {};
	if not target then table.insert( tGuesses, "I picked " .. route.Dest:GetName() ); end
	if not origin then table.insert( tGuesses, "I used " .. route.Origin:GetName() .. " as the origin" ); end
	if not d.Named then table.insert( tGuesses, "I used " .. UnitDesc( route.Unit ) ); end
	if not iKind then
		for sKind, iType in pairs( CHO.TradeKind ) do
			if iType == route.Kind then table.insert( tGuesses, "I picked a route of type " .. sKind ); break; end
		end
	end
	CHO.SendTrade( route, HasAny( c.Text, { "repeat", "keep", "auto", "forever" } ), tGuesses );
end

-- City focus words, longest first where one contains another ("great people" before "people" would matter)
CHO.FocusWords = {
	{ "great people", "GREAT_PEOPLE" }, { "great person", "GREAT_PEOPLE" }, { "gp", "GREAT_PEOPLE" },
	{ "food", "FOOD" }, { "production", "PRODUCTION" }, { "prod", "PRODUCTION" }, { "hammers", "PRODUCTION" },
	{ "gold", "GOLD" }, { "science", "SCIENCE" }, { "research", "SCIENCE" }, { "culture", "CULTURE" },
	{ "faith", "FAITH" }, { "balanced", "DEFAULT" }, { "default", "DEFAULT" }, { "no focus", "DEFAULT" },
};
CHO.FocusLabel = {
	FOOD = "food", PRODUCTION = "production", GOLD = "gold", SCIENCE = "science", CULTURE = "culture", FAITH = "faith",
	GREAT_PEOPLE = "great people",
};
CHO.AllCities = { "all cities", "all my cities", "all our cities", "every city", "each city", "everywhere" };

-- The focus words of a prompt in the order they appear: { Pos, Enum }
function CHO.FocusMentions( s )
	local t, tUsed = {}, {};
	for _, f in ipairs( CHO.FocusWords ) do
		local iStart = 1;
		while true do
			local a, b = string.find( s, " " .. f[ 1 ] .. " ", iStart, true );
			if a == nil then break; end
			if not tUsed[ a + 1 ] then
				for i = a + 1, b - 1 do tUsed[ i ] = true; end
				table.insert( t, { Pos = a, Enum = f[ 2 ] } );
			end
			iStart = b;
		end
	end
	table.sort( t, function( x, y ) return x.Pos < y.Pos; end );
	return t;
end

-- "Rome focus production", "Rome production focus, Paris food focus", "all cities focus gold", "Rome no focus".
-- One focus for every city named, or one per city in the order they are named.
function CHO.SetFocus( c )
	local s = c.Text;
	local pPlayer = Players[ g_iPlayer ];
	local tFocus = CHO.FocusMentions( s );
	if #tFocus == 0 then
		return Fail( "say what the city should focus on: food, production, gold, science, culture, faith, great people or balanced." );
	end
	local tCities, tSeen, bOthers = {}, {}, false;
	for _, m in ipairs( FindWords( s, c.Cities ) ) do
		local city = m.Entry.City;
		if city:GetOwner() ~= g_iPlayer then
			bOthers = true;
		elseif not tSeen[ city:GetID() ] then
			tSeen[ city:GetID() ] = true;
			table.insert( tCities, city );
		end
	end
	local tGuesses, tPairs = {}, {};
	if #tCities == 0 and HasAny( s, CHO.AllCities ) then
		if #tFocus > 1 then return Fail( "give all cities one focus, or name each city with its own." ); end
		for city in pPlayer:Cities() do table.insert( tPairs, { City = city, Focus = tFocus[ 1 ] } ); end
	elseif #tCities == 0 then
		if bOthers then return Fail( "name one of our cities." ); end
		if #tFocus > 1 then return Fail( "name the city for each focus, like \"Rome focus production, Paris focus food\"." ); end
		local city, sGuess = PromptCity( Describe( s, c.Cities ), "MANAGE" );
		if not city then return Fail( "name one of our cities." ); end
		if sGuess then table.insert( tGuesses, sGuess ); end
		table.insert( tPairs, { City = city, Focus = tFocus[ 1 ] } );
	elseif #tFocus == 1 then
		for _, city in ipairs( tCities ) do table.insert( tPairs, { City = city, Focus = tFocus[ 1 ] } ); end
	elseif #tFocus == #tCities then
		for i, city in ipairs( tCities ) do table.insert( tPairs, { City = city, Focus = tFocus[ i ] } ); end
	else
		return Fail( "give each city one focus, like \"Rome focus production, Paris focus food\"." );
	end
	local tDone = {};
	for _, p in ipairs( tPairs ) do
		local sEnum = p.Focus.Enum;
		local iFocus = sEnum == "DEFAULT" and CityAIFocusTypes.NO_CITY_AI_FOCUS_TYPE or CityAIFocusTypes[ "CITY_AI_FOCUS_TYPE_" .. sEnum ];
		if iFocus ~= nil then
			if p.City:GetFocusType() ~= iFocus then Network.SendSetCityAIFocus( p.City:GetID(), iFocus ); end
			table.insert( tDone, p.City:GetName() .. ( sEnum == "DEFAULT" and " has no focus" or ( " has " .. CHO.FocusLabel[ sEnum ] .. " focus" ) ) );
		end
	end
	if #tDone == 0 then return Fail( "I couldn't set that focus." ); end
	return Reply( table.concat( tDone, ", " ) .. ".", tGuesses );
end

-- "Rome work 12,34, 13,35, 14,33": works every listed tile the city can work. Tiles it already works stay. The citizens
-- come from the unemployed first, then from the worked tiles that weren't listed (not hand-picked ones first, then the
-- lowest yield), taken off explicitly before the listed ones go on: a listed tile then never needs a citizen the game
-- would find for it itself (DoRemoveWorstCitizen), which could take one off another listed tile.
function CHO.WorkTiles( city, tPlots, tGuesses, sSummary )
	local sCity = city:GetName();
	local function Key( p ) return p:GetX() .. "," .. p:GetY(); end
	local function Tile( p ) return "(" .. p:GetX() .. ", " .. p:GetY() .. ")"; end
	local sHome = Key( city:Plot() );
	local tListed, tWant, tSkipped = {}, {}, {};
	for _, plot in ipairs( tPlots ) do
		local sKey = Key( plot );
		if not tListed[ sKey ] then
			tListed[ sKey ] = true;
			local iIndex = city:GetCityPlotIndex( plot );
			if sKey ~= sHome and iIndex and iIndex > 0 and plot:GetOwner() == g_iPlayer and city:CanWork( plot ) then
				table.insert( tWant, { Plot = plot, Index = iIndex } );
			elseif sKey ~= sHome then
				table.insert( tSkipped, Tile( plot ) );
			end
		end
	end
	if #tWant == 0 then return Fail( sCity .. " can't work any of those tiles." ); end
	local tTodo = {};
	for _, t in ipairs( tWant ) do
		if not city:IsWorkingPlot( t.Plot ) then table.insert( tTodo, t ); end
	end
	local iFree = city:GetSpecialistCount( GameDefines.DEFAULT_SPECIALIST ) or 0;
	local tOthers = {};
	for i = 1, city:GetNumCityPlots() - 1 do
		local p = city:GetCityIndexPlot( i );
		if p and city:IsWorkingPlot( p ) and not tListed[ Key( p ) ] then
			local iYield = 0;
			for _, iType in ipairs( { YieldTypes.YIELD_FOOD, YieldTypes.YIELD_PRODUCTION, YieldTypes.YIELD_GOLD, YieldTypes.YIELD_SCIENCE } ) do
				iYield = iYield + p:CalculateYield( iType, true );
			end
			table.insert( tOthers, { Plot = p, Index = i, Forced = city:IsForcedWorkingPlot( p ), Yield = iYield } );
		end
	end
	table.sort( tOthers, function( x, y )
		if x.Forced ~= y.Forced then return not x.Forced; end
		if x.Yield ~= y.Yield then return x.Yield < y.Yield; end
		return x.Index < y.Index;
	end );
	-- More tiles than citizens: the last ones listed wait
	local tNoRoom, tLeft = {}, {};
	while #tTodo > iFree + #tOthers do
		local t = table.remove( tTodo );
		table.insert( tNoRoom, 1, Tile( t.Plot ) );
		tLeft[ Key( t.Plot ) ] = true;
	end
	local tFreed = {};
	for i = 1, math.max( 0, #tTodo - iFree ) do
		Network.SendDoTask( city:GetID(), TaskTypes.TASK_CHANGE_WORKING_PLOT, tOthers[ i ].Index, -1, false, false, false, false );
		table.insert( tFreed, Tile( tOthers[ i ].Plot ) );
	end
	for _, t in ipairs( tTodo ) do
		Network.SendDoTask( city:GetID(), TaskTypes.TASK_CHANGE_WORKING_PLOT, t.Index, -1, false, false, false, false );
	end
	local tWorked = {};
	for _, t in ipairs( tWant ) do
		if not tLeft[ Key( t.Plot ) ] then table.insert( tWorked, Tile( t.Plot ) ); end
	end
	local sDone = sCity .. ( sSummary or ( " will work " .. table.concat( tWorked, ", " ) ) ) .. ".";
	if #tFreed > 0 then sDone = sDone .. " I took the citizens off " .. table.concat( tFreed, ", " ) .. "."; end
	if #tNoRoom > 0 then sDone = sDone .. " Not enough citizens for " .. table.concat( tNoRoom, ", " ) .. "."; end
	if #tSkipped > 0 then sDone = sDone .. " " .. sCity .. " can't work " .. table.concat( tSkipped, ", " ) .. "."; end
	return Reply( sDone, tGuesses );
end

-- Yield words for "work max food": { phrase, yield, label }
CHO.YieldWords = {
	{ "food", YieldTypes.YIELD_FOOD, "Food" }, { "production", YieldTypes.YIELD_PRODUCTION, "Production" },
	{ "prod", YieldTypes.YIELD_PRODUCTION, "Production" }, { "hammers", YieldTypes.YIELD_PRODUCTION, "Production" },
	{ "hammer", YieldTypes.YIELD_PRODUCTION, "Production" }, { "gold", YieldTypes.YIELD_GOLD, "Gold" },
	{ "science", YieldTypes.YIELD_SCIENCE, "Science" }, { "research", YieldTypes.YIELD_SCIENCE, "Science" },
	{ "beakers", YieldTypes.YIELD_SCIENCE, "Science" }, { "culture", YieldTypes.YIELD_CULTURE, "Culture" },
	{ "faith", YieldTypes.YIELD_FAITH, "Faith" },
};
CHO.MaxWords = { "max", "maximum", "maximize", "maximise", "most", "all the", "every" };

function CHO.YieldOf( s )
	for _, y in ipairs( CHO.YieldWords ) do
		if Has( s, y[ 1 ] ) then return y[ 2 ], y[ 3 ]; end
	end
end

-- "Rome work max food": the city's citizens on tiles (and the unemployed) move to every tile that yields the most of
-- it, best first, ties broken by the tile's other yields. Only tiles that yield some of it count: with fewer of those
-- than citizens, the rest keep their tiles. Specialists stay where they are.
function CHO.WorkMax( city, iYield, sLabel, tGuesses )
	local tCand, iWorked = {}, 0;
	for i = 1, city:GetNumCityPlots() - 1 do
		local p = city:GetCityIndexPlot( i );
		if p then
			if city:IsWorkingPlot( p ) then iWorked = iWorked + 1; end
			if p:GetOwner() == g_iPlayer and city:CanWork( p ) then
				local iY = p:CalculateYield( iYield, true );
				if iY > 0 then
					local iTotal = 0;
					for _, y in ipairs( CHO.YieldWords ) do iTotal = iTotal + p:CalculateYield( y[ 2 ], true ); end
					table.insert( tCand, { Plot = p, Index = i, Y = iY, Total = iTotal } );
				end
			end
		end
	end
	if #tCand == 0 then return Fail( city:GetName() .. " has no tile with " .. sLabel .. " it can work." ); end
	table.sort( tCand, function( x, y )
		if x.Y ~= y.Y then return x.Y > y.Y; end
		if x.Total ~= y.Total then return x.Total > y.Total; end
		return x.Index < y.Index;
	end );
	local iCitizens = iWorked + ( city:GetSpecialistCount( GameDefines.DEFAULT_SPECIALIST ) or 0 );
	if iCitizens == 0 then return Fail( city:GetName() .. " has no citizens on tiles; they're all specialists." ); end
	local tPlots, iSum = {}, 0;
	for i = 1, math.min( iCitizens, #tCand ) do
		table.insert( tPlots, tCand[ i ].Plot );
		iSum = iSum + tCand[ i ].Y;
	end
	return CHO.WorkTiles( city, tPlots, tGuesses,
		" works its " .. #tPlots .. " best " .. sLabel .. " tiles (" .. iSum .. " " .. sLabel .. " from tiles)" );
end

-- Specialist types a prompt names ("artist", "engineers"): set of Specialists.Type
function CHO.SpecialistsIn( s )
	local t = {};
	for row in GameInfo.Specialists() do
		if row.ID ~= GameDefines.DEFAULT_SPECIALIST then
			local tNames = { string.lower( Txt( row.Description ) ), string.lower( string.gsub( string.gsub( row.Type, "^SPECIALIST_", "" ), "_", " " ) ) };
			for _, sName in ipairs( tNames ) do
				if sName ~= "" and ( Has( s, sName ) or Has( s, sName .. "s" ) ) then t[ row.Type ] = true; end
			end
		end
	end
	return t;
end

-- "Rome work the university slots", "work artist slots in Rome", "Rome work 2 engineer slots", "fill all slots in Rome".
-- Named buildings give their slots (only of the named specialist types, if any are named too); otherwise every
-- building of the city with slots of the named types. Each slot is filled with TASK_ADD_SPECIALIST, as clicking it on
-- the city screen does: the DLL takes an unemployed citizen first, then the worst tile (hand-picked tiles last).
function CHO.WorkSlots( c, city, tGuesses )
	local s = c.Text;
	local sCity = city:GetName();
	local tTypes = CHO.SpecialistsIn( s );
	local bTypes = next( tTypes ) ~= nil;
	local tTargets, tSeen, tMissing = {}, {}, {};
	local function Add( iB )
		if not tSeen[ iB ] then tSeen[ iB ] = true; table.insert( tTargets, iB ); end
	end
	local function HasSlots( iB, row )
		return row.SpecialistType ~= nil and ( row.SpecialistCount or 0 ) > 0 and city:IsHasBuilding( iB )
			and city:GetNumSpecialistsAllowedByBuilding( iB ) > 0;
	end
	local bNamed = false;
	for _, m in ipairs( FindWords( s, W.BuildingSorted ) ) do
		local iB = m.Entry.BuildingClass and W.CivBuilding[ m.Entry.BuildingClass ];
		local row = iB and iB >= 0 and GameInfo.Buildings[ iB ];
		if row then
			bNamed = true;
			if not HasSlots( iB, row ) then
				table.insert( tMissing, Txt( row.Description ) );
			elseif not bTypes or tTypes[ row.SpecialistType ] then
				Add( iB );
			end
		end
	end
	if not bNamed and ( bTypes or HasAny( s, { "all", "every", "each" } ) ) then
		for row in GameInfo.Buildings() do
			if ( not bTypes or tTypes[ row.SpecialistType ] ) and HasSlots( row.ID, row ) then Add( row.ID ); end
		end
	end
	if #tTargets == 0 then
		if #tMissing > 0 then return Fail( sCity .. " has no " .. table.concat( tMissing, " or " ) .. " with specialist slots." ); end
		if bTypes then return Fail( sCity .. " has no building with slots for those specialists." ); end
		return Fail( "name the slots: a building like the University, or a specialist: artist, engineer, merchant, scientist, writer or musician." );
	end
	-- How many: a number in the prompt, one for "a ... slot", else every free slot
	local iWant;
	for sWord in string.gmatch( s, "%S+" ) do
		iWant = tonumber( sWord ) or ( sWord ~= "a" and NUMBER_WORDS[ sWord ] ) or nil;
		if iWant then break; end
	end
	if not iWant and Has( s, "slot" ) and not Has( s, "slots" ) then iWant = 1; end
	-- Citizens that can move: everyone not already in these slots
	local iIn = 0;
	for _, iB in ipairs( tTargets ) do iIn = iIn + city:GetNumSpecialistsInBuilding( iB ); end
	local iBudget = math.min( city:GetPopulation() - iIn, iWant or 999 );
	local tDone, iAdded = {}, 0;
	for _, iB in ipairs( tTargets ) do
		local row = GameInfo.Buildings[ iB ];
		local n = math.max( 0, math.min( city:GetNumSpecialistsAllowedByBuilding( iB ) - city:GetNumSpecialistsInBuilding( iB ), iBudget - iAdded ) );
		if n > 0 then
			if iAdded == 0 and not city:IsNoAutoAssignSpecialists() then
				-- As the city screen does: otherwise the city's governor moves them back
				Network.SendDoTask( city:GetID(), TaskTypes.TASK_NO_AUTO_ASSIGN_SPECIALISTS, -1, -1, true, false, false, false );
				table.insert( tGuesses, "I switched off automatic specialists in " .. sCity .. " so they stay" );
			end
			local iSpec = GameInfoTypes[ row.SpecialistType ];
			for _ = 1, n do
				Network.SendDoTask( city:GetID(), TaskTypes.TASK_ADD_SPECIALIST, iSpec, iB, false, false, false, false );
			end
			local spec = GameInfo.Specialists[ iSpec ];
			table.insert( tDone, n .. " " .. ( spec and Txt( spec.Description ) or "specialist" ) .. ( n > 1 and "s" or "" ) .. " in the " .. Txt( row.Description ) );
			iAdded = iAdded + n;
		end
	end
	if iAdded == 0 then
		if city:GetPopulation() - iIn <= 0 then return Fail( "every citizen of " .. sCity .. " is already in those slots." ); end
		return Fail( "those slots in " .. sCity .. " are already full." );
	end
	local sDone = sCity .. " now has " .. table.concat( tDone, ", " ) .. ".";
	if #tMissing > 0 then sDone = sDone .. " It has no " .. table.concat( tMissing, " or " ) .. " with slots."; end
	return Reply( sDone, tGuesses );
end

function A.CITY_MANAGE( c )
	if Has( c.Text, "focus" ) then return CHO.SetFocus( c ); end
	local d = Describe( c.Text, c.Cities );
	local city, sGuess = PromptCity( d, "MANAGE" );
	if not city or ( #d.Cities > 0 and d.Cities[ 1 ] ~= city ) then return Fail( "name one of our cities." ); end
	local tGuesses = sGuess and { sGuess } or {};
	if HasAny( c.Text, { "grow", "growing", "growth" } ) then
		local bAvoid = Has( c.Text, "stop" );
		if city:IsForcedAvoidGrowth() ~= bAvoid then Network.SendSetCityAvoidGrowth( city:GetID(), bAvoid ); end
		return Reply( city:GetName() .. ( bAvoid and " will avoid growth." or " can grow." ), tGuesses );
	end
	if HasAny( c.Text, { "slot", "slots", "specialist", "specialists" } )
		or ( Has( c.Text, "work" ) and #d.Coords == 0 and next( CHO.SpecialistsIn( c.Text ) ) ~= nil ) then
		return CHO.WorkSlots( c, city, tGuesses );
	end
	local bWork = Has( c.Text, "work" );
	if bWork and #d.Coords == 0 and HasAny( c.Text, CHO.MaxWords ) then
		local iYield, sLabel = CHO.YieldOf( c.Text );
		if iYield then return CHO.WorkMax( city, iYield, sLabel, tGuesses ); end
	end
	if bWork and #d.Coords > 1 then return CHO.WorkTiles( city, d.Coords, tGuesses ); end
	local iRadius = bWork and ( GameDefines.MAXIMUM_WORK_PLOT_DISTANCE or 3 ) or ( GameDefines.MAXIMUM_BUY_PLOT_DISTANCE or 3 );
	local best, iBest, iIndex;
	for _, plot in ipairs( PlotsAround( city:Plot(), iRadius ) ) do
		local x, y = plot:GetX(), plot:GetY();
		local iRes = plot:GetResourceType( g_iTeam );
		local idx = bWork and city:GetCityPlotIndex( plot ) or -1;
		if ( not d.Coord or d.Coord == plot ) and ( not d.Resource or d.Resource == iRes ) and
			( not d.Terrain or IsTerrain( plot, d.Terrain ) ) and
			( not d.Direction or Compass( city, plot ) == d.Direction ) and
			( ( bWork and idx > 0 and plot:GetOwner() == g_iPlayer and city:CanWork( plot ) ) or ( not bWork and city:CanBuyPlotAt( x, y, false ) ) ) then
			local iScore = -Dist( city, plot );
			if not bWork then
				iScore = -city:GetBuyPlotCost( x, y );
				local row = GameInfo.Resources[ iRes ];
				if row and ( row.ResourceClassType == "RESOURCECLASS_LUXURY" or row.ResourceClassType == "RESOURCECLASS_RUSH" or row.ResourceClassType == "RESOURCECLASS_MODERN" ) then
					iScore = iScore + 100000;
				end
			end
			if not iBest or iScore > iBest then best, iBest, iIndex = plot, iScore, idx; end
		end
	end
	if not best then return Fail( "there's no matching tile " .. city:GetName() .. " can " .. ( bWork and "work." or "buy." ) ); end
	local sTile = "(" .. best:GetX() .. ", " .. best:GetY() .. ")";
	if not d.Coord then table.insert( tGuesses, "I picked tile " .. sTile ); end
	if bWork then
		if not city:IsWorkingPlot( best ) then
			Network.SendDoTask( city:GetID(), TaskTypes.TASK_CHANGE_WORKING_PLOT, iIndex, -1, false, false, false, false );
		end
	else
		Network.SendCityBuyPlot( city:GetID(), best:GetX(), best:GetY() );
	end
	Reply( city:GetName() .. ( bWork and " will work tile " or " bought tile " ) .. sTile .. ".", tGuesses );
end

function CHO.Action( s, sAction )
	local sOps = OPS.Action( s );
	if sOps then return sOps; end
	CHO.Prune();
	local bList = Has( s, "list" ) or sAction == "OPTIONS";
	if bList and CHO.Kind( s, true ) then return "OPTIONS"; end
	if sAction == "OPTIONS" then return sAction; end
	if HasAny( s, { "use faith", "faith buy", "faith purchase" } ) then return "BUY"; end
	if Has( s, "focus" ) and ( not Has( s, "focus on" ) or #CHO.FocusMentions( s ) > 0 ) or HasAny( s, { "stop growing", "stop growth" } )
		or ( Has( s, "let" ) and Has( s, "grow" ) ) then return "CITY_MANAGE"; end
	if Has( s, "work" ) and not HasAny( s, { "great work", "work on" } ) then return "CITY_MANAGE"; end
	if HasAny( s, { "slot", "slots" } ) and HasAny( s, { "fill", "assign", "use", "put" } ) then return "CITY_MANAGE"; end
	if sAction == "BUY" then
		if HasAny( s, { "tile", "plot" } ) or #FindWords( s, W.ResourceSorted ) > 0 then return "CITY_MANAGE"; end
		return sAction;
	end
	if HasAny( s, { "trade route", "food route", "production route", "gold route", "international route" } ) or
		( HasAny( s, { "caravan", "cargo ship" } ) and Has( s, "send" ) ) then return "TRADE_ROUTE"; end
	for sBuild in pairs( CHO.PersonBuilds ) do
		if Has( s, sBuild ) and ( HasAny( s, { "build", "plant", "use" } ) or sBuild == "citadel" ) then return "PERSON_BUILD"; end
	end
	if CHO.Pending.pantheon and Has( s, "pantheon" ) then return "CHOOSE"; end
	if CHO.Pending.religion and HasAny( s, { "found", "enhance", "call it" } ) then return "CHOOSE"; end
	if CHO.Pending.city and CHO.CityOrder( s ) and not CHO.Get( "city", s ) then return "CHOOSE"; end
	if CHO.Ability( s ) then return "ABILITY"; end
	if ( sAction == nil or sAction == "CHOOSE" or sAction == "ADOPT" or sAction == "MOVE" or sAction == "ATTACK" )
		and CHO.Kind( s ) then return "CHOOSE"; end
	if Has( s, "use" ) and ( #FindWords( s, W.UnitSorted ) > 0 or Has( s, "great person" ) ) then return "ABILITY"; end
	if CHO.First() and ( sAction == nil or HasAny( s, CHO.Vague ) ) then return "CHOOSE"; end
	return sAction;
end

function A.PERSON_BUILD( c )
	for sBuild in pairs( CHO.PersonBuilds ) do
		if Has( c.Text, sBuild ) then return CHO.PersonBuild( c, sBuild ); end
	end
end

local BLOCKING_TEXT = {
	ENDTURN_BLOCKING_RESEARCH = "we need to choose a research. Try \"research writing\".",
	ENDTURN_BLOCKING_FREE_TECH = "we may choose a free technology. Try \"research writing\".",
	ENDTURN_BLOCKING_PRODUCTION = "a city has nothing to build. Try \"build a warrior in <city>\".",
	ENDTURN_BLOCKING_POLICY = "we can adopt a social policy. Try \"adopt tradition\".",
	ENDTURN_BLOCKING_FREE_POLICY = "we get a free social policy. Try \"adopt tradition\".",
	ENDTURN_BLOCKING_UNIT_PROMOTION = "a unit can be promoted. Try \"promote all\".",
	ENDTURN_BLOCKING_UNITS = "some units still need orders.",
	ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS = "some units still need orders.",
	ENDTURN_BLOCKING_STACKED_UNITS = "two units are standing on the same tile.",
	ENDTURN_BLOCKING_FOUND_PANTHEON = 'choose a pantheon. Say "list pantheons".',
	ENDTURN_BLOCKING_ADD_REFORMATION_BELIEF = 'choose a reformation belief. Say "list pantheons".',
	ENDTURN_BLOCKING_FOUND_RELIGION = 'found a religion. Say "list beliefs".',
	ENDTURN_BLOCKING_ENHANCE_RELIGION = 'enhance our religion. Say "list beliefs".',
	ENDTURN_BLOCKING_FREE_ITEMS = 'choose a free great person. Say "list greatperson".',
	ENDTURN_BLOCKING_FAITH_GREAT_PERSON = 'choose a faith great person. Say "list faithperson".',
	ENDTURN_BLOCKING_CHOOSE_IDEOLOGY = 'choose an ideology. Say "list ideologies".',
};

function A.END_TURN( c )
	local pPlayer = Players[ g_iPlayer ];
	if not pPlayer:IsTurnActive() then return Say( "It's not our turn yet. Patience is a virtue!" ); end
	if Game.IsProcessingMessages() then return Say( "Give me a second, the game is still busy." ); end
	if PreGame.IsMultiplayerGame() and Network.HasSentNetTurnComplete() then return Say( "We already ended the turn. Say \"cancel end turn\" if you want to do more." ); end
	local iBlock = pPlayer:GetEndTurnBlockingType();
	local sQuestion = CHO.BlockQuestion( iBlock );
	if sQuestion then return Say( "Before I end the turn: " .. sQuestion ); end
	if CHO.OpenBlockingChoice( pPlayer, iBlock ) then return; end
	local bForce = Has( c.Text, "anyway" ) or Has( c.Text, "force" ) or Has( c.Text, "regardless" );
	if iBlock ~= EndTurnBlockingTypes.NO_ENDTURN_BLOCKING_TYPE then
		local sBlock = nil;
		for sKey, sText in pairs( BLOCKING_TEXT ) do
			if EndTurnBlockingTypes[ sKey ] == iBlock then sBlock = sText; break; end
		end
		local bUnits = iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNITS or iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS;
		local bPromo = iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_PROMOTION;
		local bStacked = iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_STACKED_UNITS;
		if g_bSmart and ( bUnits or bPromo or bStacked ) then
			-- Make no mistakes: promote, hold position, then end the turn once the orders are through
			local nP = 0;
			for u in pPlayer:Units() do
				if u:IsPromotionReady() and PromoteUnit( u, {} ) then nP = nP + 1; end
			end
			local nF, nH, nS = SmartHoldPosition( nil, nil, true );
			g_iEndTurnFrames = 20;
			return Say( "Ending the turn. First: " .. Plural( nP, "promotion" ) .. ", " .. Plural( nF, "unit" ) .. " fortified, " .. Plural( nH, "healing" ) .. ", " .. Plural( nS, "unit" ) .. " asleep." );
		end
		if bUnits and bForce then
			Game.DoControl( GameInfoTypes.CONTROL_FORCEENDTURN );
			return Reply( "Ending the turn. The idle units will just have to wait.", { "you said anyway, so I didn't move them" } );
		end
		if sBlock == nil then
			-- Other engine blockers still use their original screen.
			local iIndex = pPlayer:GetEndTurnBlockingNotificationIndex();
			UI.ActivateNotification( iIndex );
			return Say( "Before I can end the turn, there's a choice in the popup I just opened. That one you can click yourself!" );
		end
		if bUnits then
			local pReady = pPlayer:GetFirstReadyUnit();
			local sUnit = pReady and ( " For example " .. UnitDesc( pReady ) .. "." ) or "";
			return Say( "Before I end the turn: " .. sBlock .. sUnit .. " Say \"end turn anyway\" to end it regardless." );
		end
		return Say( "Before I end the turn: " .. sBlock );
	end
	Game.DoControl( GameInfoTypes.CONTROL_ENDTURN );
	Say( Pick( { "Ending the turn. Great work this turn!", "Turn ended. I think that went really well.", "Done! See you next turn.", "Ending the turn. Excellent decisions all around." } ) );
end

function A.UNREADY( c )
	if PreGame.IsMultiplayerGame() and Network.HasSentNetTurnComplete() then
		if Network.SendTurnUnready() then return Say( "No problem, the turn is open again." ); end
	end
	Say( "The turn is still open, take your time." );
end

local CHAT_PREFIXES = {
	{ "tell my teammates", false }, { "tell my teammate", false }, { "tell my team", false }, { "tell the team", false },
	{ "tell team", false }, { "say to my team", false }, { "message my team", false }, { "tell all players", true },
	{ "tell everyone", true }, { "tell all", true },
};

--------------------------------------------------------------------------------------------------------------------
-- Diplomacy: other players by name, messages to one of them, deals with human players
--------------------------------------------------------------------------------------------------------------------
-- Other living major civs with the names a prompt may use: the nickname always (chat shows it), the leader and
-- civilization names only once met (the interface hides them before). Longest names first.
function DEAL.Players()
	local t = {};
	local pTeam = Teams[ g_iTeam ];
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		local p = Players[ i ];
		if p and i ~= g_iPlayer and p:IsAlive() then
			local sNick = p.GetNickName and p:GetNickName() or "";
			if sNick ~= "" then table.insert( t, { ID = i, Name = sNick } ); end
			if pTeam:IsHasMet( p:GetTeam() ) then
				table.insert( t, { ID = i, Name = p:GetName() } );
				local civ = GameInfo.Civilizations[ p:GetCivilizationType() ];
				if civ then table.insert( t, { ID = i, Name = Txt( civ.ShortDescription ) } ); end
			end
		end
	end
	table.sort( t, function( a, b ) return #a.Name > #b.Name; end );
	return t;
end

-- The player a prompt names: ID, the matched name, and where it is in the normalized text. Nil if none.
function DEAL.Find( s )
	for _, e in ipairs( DEAL.Players() ) do
		local sName = string.gsub( string.gsub( Normalize( e.Name ), "^ ", "" ), " $", "" );
		if sName ~= "" then
			local a, b = string.find( s, " " .. sName .. " ", 1, true );
			if a then return e.ID, e.Name, a, b; end
		end
	end
end

-- What the interface calls a player: the nickname, else the leader.
function DEAL.Name( i )
	local p = Players[ i ];
	local sNick = p.GetNickName and p:GetNickName() or "";
	return sNick ~= "" and sNick or p:GetName();
end

-- "tell Paul ...", "message Paul ...", "whisper to Paul ...": the message and the player, if Paul is a human player.
local WHISPER_VERBS = { "whisper to ", "whisper ", "message ", "say to ", "tell ", "msg ", "dm " };
function DEAL.Whisper( sRaw )
	local sLower = string.lower( sRaw );
	sLower = string.gsub( string.gsub( sLower, "^%s*claude[%s,:]+", "" ), "^%s*please%s+", "" );
	local iCut = #string.lower( sRaw ) - #sLower;
	for _, sVerb in ipairs( WHISPER_VERBS ) do
		if string.sub( sLower, 1, #sVerb ) == sVerb then
			local sRest = string.sub( sLower, #sVerb + 1 );
			for _, e in ipairs( DEAL.Players() ) do
				local sName = string.lower( e.Name );
				if sName ~= "" and string.sub( sRest, 1, #sName ) == sName and not string.find( string.sub( sRest, #sName + 1, #sName + 1 ), "%w" )
					and Players[ e.ID ]:IsHuman() then
					local sMsg = string.sub( sRaw, iCut + #sVerb + #sName + 1 );
					sMsg = string.gsub( string.gsub( sMsg, "^[%s:,]+", "" ), "^[Tt]hat%s+", "" );
					return sMsg, e.ID;
				end
			end
		end
	end
end

-- The chat prefix a prompt starts with: the text after it, whether it goes to everyone, and the one player it goes
-- to ("tell Paul ..."). Nil if the prompt is no chat.
local function ChatMessage( sRaw )
	local sLower = string.lower( sRaw );
	for _, t in ipairs( CHAT_PREFIXES ) do
		local a, b = string.find( sLower, t[ 1 ], 1, true );
		if a and a <= 12 then
			local sMsg = string.gsub( string.gsub( string.sub( sRaw, b + 1 ), "^[%s:,]+", "" ), "^[Tt]hat%s+", "" );
			return sMsg, t[ 2 ];
		end
	end
	local sMsg, iTo = DEAL.Whisper( sRaw );
	if sMsg then return sMsg, false, iTo; end
	return nil;
end

function A.CHAT( c )
	local sMsg, bAll, iTo = ChatMessage( c.Raw );
	if sMsg == nil or sMsg == "" then return Say( "What should I tell them?" ); end
	if iTo then
		-- To one player, as the chat panel's player entry does (team -1, that player)
		Network.SendChat( "[Claude] " .. sMsg, -1, iTo );
		return Say( "Message sent to " .. DEAL.Name( iTo ) .. ". Just between the two of you." );
	end
	Network.SendChat( "[Claude] " .. sMsg, bAll and -1 or g_iTeam, -1 );
	Say( "Message sent" .. ( bAll and " to everyone" or " to your team" ) .. ". I phrased it very politely." );
end

-- Deals with human players, through the same calls as the trade screen (TradeLogic.lua): the scratch deal built item by
-- item, each checked with IsPossibleToTradeItem first, then UI.DoProposeDeal; an offer answered or withdrawn with
-- UI.DoFinalizePlayerDeal. Only one offer of ours can be out at a time. AI players are left out: their answers come
-- through the leader screen.
DEAL.Verbs = { "offer", "propose", "trade", "give", "gift", "ask", "request", "demand" };

-- Is the prompt a deal offer? A deal verb first and a player named. Passed on whole, like a chat message, so its "and"
-- doesn't split it ("offer Paul gold for iron and open borders").
function DEAL.IsOffer( sRaw )
	local s = Normalize( sRaw );
	s = string.gsub( string.gsub( s, "^ claude ", " " ), "^ please ", " " );
	if HasAny( s, { "trade route", "food route", "production route", "gold route", "international route", "caravan", "cargo ship" } ) then return false; end
	-- Units can't be traded: "give my warrior to Paul" is a unit gift (A.GIFT_UNIT)
	if #FindWords( s, W.UnitSorted ) > 0 then return false; end
	for _, sVerb in ipairs( DEAL.Verbs ) do
		if string.sub( s, 1, #sVerb + 2 ) == " " .. sVerb .. " " then return DEAL.Find( s ) ~= nil; end
	end
	return false;
end

-- A prompt run whole: a chat message or a deal offer.
function DEAL.Whole( sRaw )
	return ChatMessage( sRaw ) ~= nil or DEAL.IsOffer( sRaw );
end

local function TeamLeaderName( iTeam )
	local pTeam = Teams[ iTeam ];
	local iLeader = pTeam and pTeam:GetLeaderID();
	return iLeader and iLeader >= 0 and DEAL.Name( iLeader ) or "another team";
end

-- One deal item in words.
function DEAL.ItemText( iType, iDuration, iData1, iData2 )
	local TI = TradeableItems;
	if iType == TI.TRADE_ITEM_GOLD then return iData1 .. " [ICON_GOLD] Gold"; end
	if iType == TI.TRADE_ITEM_GOLD_PER_TURN then return iData1 .. " [ICON_GOLD] Gold per turn (" .. iDuration .. " turns)"; end
	if iType == TI.TRADE_ITEM_RESOURCES then
		local res = GameInfo.Resources[ iData1 ];
		return iData2 .. " " .. ( res and Txt( res.Description ) or "resource" ) .. ( iDuration and iDuration > 0 and " (" .. iDuration .. " turns)" or "" );
	end
	if iType == TI.TRADE_ITEM_CITIES then
		local plot = Map.GetPlot( iData1, iData2 );
		local city = plot and plot:GetPlotCity();
		return "the city of " .. ( city and city:GetName() or "?" );
	end
	if iType == TI.TRADE_ITEM_OPEN_BORDERS then return "Open Borders"; end
	if iType == TI.TRADE_ITEM_ALLOW_EMBASSY then return "an embassy"; end
	if iType == TI.TRADE_ITEM_DEFENSIVE_PACT then return "a Defensive Pact"; end
	if iType == TI.TRADE_ITEM_RESEARCH_AGREEMENT then return "a Research Agreement"; end
	if iType == TI.TRADE_ITEM_PEACE_TREATY then return "peace"; end
	if iType == TI.TRADE_ITEM_DECLARATION_OF_FRIENDSHIP then return "a Declaration of Friendship"; end
	if iType == TI.TRADE_ITEM_MAPS then return "the world map"; end
	if iType == TI.TRADE_ITEM_UNITS then return "a unit"; end
	if iType == TI.TRADE_ITEM_THIRD_PARTY_PEACE then return "peace with " .. TeamLeaderName( iData1 ); end
	if iType == TI.TRADE_ITEM_THIRD_PARTY_WAR then return "war on " .. TeamLeaderName( iData1 ); end
	if iType == TI.TRADE_ITEM_VOTE_COMMITMENT then return "World Congress votes"; end
	return "something else";
end

-- The proposed deal from iFrom to iTo in words: "Paul gives ...; we give ...".
function DEAL.Describe( iFrom, iTo )
	UI.LoadProposedDeal( iFrom, iTo );
	local deal = UI.GetScratchDeal();
	local tBy = {};
	deal:ResetIterator();
	local iType, iDuration, _, iData1, iData2, _, _, iBy = deal:GetNextItem();
	while iType ~= nil do
		tBy[ iBy ] = tBy[ iBy ] or {};
		table.insert( tBy[ iBy ], DEAL.ItemText( iType, iDuration, iData1, iData2 ) );
		iType, iDuration, _, iData1, iData2, _, _, iBy = deal:GetNextItem();
	end
	local iOther = iFrom == g_iPlayer and iTo or iFrom;
	local tParts = {};
	if tBy[ iOther ] then table.insert( tParts, DEAL.Name( iOther ) .. " gives " .. JoinList( tBy[ iOther ], 20 ) ); end
	if tBy[ g_iPlayer ] then table.insert( tParts, "we give " .. JoinList( tBy[ g_iPlayer ], 20 ) ); end
	if #tParts == 0 then return "an empty deal"; end
	return table.concat( tParts, "; " );
end

-- Offers waiting for us (player IDs), and the player our own offer went to (or nil).
function DEAL.Incoming()
	local t = {};
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		if i ~= g_iPlayer and Players[ i ] and Players[ i ]:IsAlive() and UI.ProposedDealExists( i, g_iPlayer ) then table.insert( t, i ); end
	end
	return t;
end

function DEAL.Outgoing()
	local iTo = UI.HasMadeProposal( g_iPlayer );
	if iTo ~= nil and iTo >= 0 and UI.ProposedDealExists( g_iPlayer, iTo ) then return iTo; end
end

function A.DEALS()
	local tIn = DEAL.Incoming();
	local iOut = DEAL.Outgoing();
	if #tIn == 0 and iOut == nil then return Say( "No deals waiting, and no offer of ours out." ); end
	for _, i in ipairs( tIn ) do
		Say( DEAL.Name( i ) .. " offers: " .. DEAL.Describe( i, g_iPlayer ) .. '. Say "accept" or "decline".' );
	end
	if iOut then Say( "Our offer to " .. DEAL.Name( iOut ) .. ": " .. DEAL.Describe( g_iPlayer, iOut ) .. '. "Withdraw our offer" takes it back.' ); end
end

-- The incoming offer a prompt means: the named player's, else the only one.
local function IncomingFor( c, sVerb )
	local tIn = DEAL.Incoming();
	if #tIn == 0 then return nil, "there's no deal waiting for us."; end
	local iNamed = DEAL.Find( c.Text );
	if iNamed then
		for _, i in ipairs( tIn ) do if i == iNamed then return i; end end
		return nil, DEAL.Name( iNamed ) .. " hasn't offered us a deal.";
	end
	if #tIn == 1 then return tIn[ 1 ]; end
	local tNames = {};
	for _, i in ipairs( tIn ) do table.insert( tNames, DEAL.Name( i ) ); end
	return nil, "say whose deal to " .. sVerb .. ": " .. JoinList( tNames, 12 ) .. ".";
end

function A.DEAL_ACCEPT( c )
	local iFrom, sWhy = IncomingFor( c, "accept" );
	if not iFrom then return Fail( sWhy ); end
	local sDeal = DEAL.Describe( iFrom, g_iPlayer );
	UI.DoFinalizePlayerDeal( iFrom, g_iPlayer, true );
	Reply( "Accepted " .. DEAL.Name( iFrom ) .. "'s deal: " .. sDeal .. ".", {} );
end

function A.DEAL_DECLINE( c )
	local iFrom, sWhy = IncomingFor( c, "decline" );
	if not iFrom then return Fail( sWhy ); end
	UI.DoFinalizePlayerDeal( iFrom, g_iPlayer, false );
	Reply( "Declined " .. DEAL.Name( iFrom ) .. "'s deal.", {} );
end

function A.DEAL_WITHDRAW()
	local iTo = DEAL.Outgoing();
	if not iTo then return Fail( "we have no offer out." ); end
	UI.DoFinalizePlayerDeal( g_iPlayer, iTo, false );
	Reply( "Withdrew our offer to " .. DEAL.Name( iTo ) .. ".", {} );
end

-- The items one side of an offer names, from iFrom to iTo: { Type, Data1, Data2, Text, Both } each.
-- "<n> gpt" / "<n> gold per turn", "<n> gold", resources ("2 iron"; bare "gold" is the resource), cities of iFrom,
-- open borders, embassy, and the two-sided ones (peace, defensive pact, research agreement, friendship).
function DEAL.Parse( s, iFrom, tCities )
	local t = {};
	s = " " .. s .. " ";
	local function Take( sPattern )
		local a, b, n = string.find( s, sPattern );
		if a then s = string.sub( s, 1, a ) .. string.sub( s, b ); return tonumber( n ) or true; end
	end
	local TI = TradeableItems;
	local iGPT = Take( " (%d+) gpt " ) or Take( " (%d+) gold per turn " ) or Take( " (%d+) per turn " );
	if iGPT then table.insert( t, { Type = TI.TRADE_ITEM_GOLD_PER_TURN, Data1 = iGPT } ); end
	local iGold = Take( " (%d+) gold " );
	if iGold then table.insert( t, { Type = TI.TRADE_ITEM_GOLD, Data1 = iGold } ); end
	for _, sWords in ipairs( { "open borders", "embassy", "embassies" } ) do
		if Take( " " .. sWords .. " " ) then
			table.insert( t, { Type = sWords == "open borders" and TI.TRADE_ITEM_OPEN_BORDERS or TI.TRADE_ITEM_ALLOW_EMBASSY } );
		end
	end
	for _, tBoth in ipairs( { { "defensive pact", TI.TRADE_ITEM_DEFENSIVE_PACT }, { "research agreement", TI.TRADE_ITEM_RESEARCH_AGREEMENT },
		{ "declaration of friendship", TI.TRADE_ITEM_DECLARATION_OF_FRIENDSHIP }, { "friendship", TI.TRADE_ITEM_DECLARATION_OF_FRIENDSHIP },
		{ "peace treaty", TI.TRADE_ITEM_PEACE_TREATY }, { "peace", TI.TRADE_ITEM_PEACE_TREATY } } ) do
		if Take( " " .. tBoth[ 1 ] .. " " ) then table.insert( t, { Type = tBoth[ 2 ], Both = true } ); end
	end
	for _, m in ipairs( FindWords( s, W.ResourceSorted ) ) do
		local iQty = tonumber( string.match( string.sub( s, 1, m.Pos ), "(%d+)%s*$" ) ) or 1;
		table.insert( t, { Type = TI.TRADE_ITEM_RESOURCES, Data1 = m.Entry.Resource, Data2 = iQty } );
	end
	for _, city in ipairs( Describe( s, tCities ).Cities ) do
		if city:GetOwner() == iFrom then table.insert( t, { Type = TI.TRADE_ITEM_CITIES, Data1 = city:GetX(), Data2 = city:GetY(), CityID = city:GetID() } ); end
	end
	return t;
end

-- Checks one item with IsPossibleToTradeItem and adds it to the scratch deal. False if it can't be traded.
function DEAL.Add( deal, e, iFrom, iTo )
	local TI = TradeableItems;
	local iDur = Game.GetDealDuration();
	local iType = e.Type;
	if iType == TI.TRADE_ITEM_GOLD then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, e.Data1 ) then return false; end
		deal:AddGoldTrade( iFrom, e.Data1 );
	elseif iType == TI.TRADE_ITEM_GOLD_PER_TURN then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, e.Data1, iDur ) then return false; end
		deal:AddGoldPerTurnTrade( iFrom, e.Data1, iDur );
	elseif iType == TI.TRADE_ITEM_RESOURCES then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, e.Data1, e.Data2 ) then return false; end
		deal:AddResourceTrade( iFrom, e.Data1, e.Data2, iDur );
	elseif iType == TI.TRADE_ITEM_CITIES then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, e.Data1, e.Data2 ) then return false; end
		deal:AddCityTrade( iFrom, e.CityID );
	elseif iType == TI.TRADE_ITEM_OPEN_BORDERS then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, iDur ) then return false; end
		deal:AddOpenBorders( iFrom, iDur );
	elseif iType == TI.TRADE_ITEM_ALLOW_EMBASSY then
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, iDur ) then return false; end
		deal:AddAllowEmbassy( iFrom );
	elseif iType == TI.TRADE_ITEM_PEACE_TREATY then
		local iPeace = Game.GetPeaceDuration();
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, iPeace ) or not deal:IsPossibleToTradeItem( iTo, iFrom, iType, iPeace ) then return false; end
		deal:AddPeaceTreaty( iFrom, iPeace );
		deal:AddPeaceTreaty( iTo, iPeace );
	else
		-- Defensive pact, research agreement, friendship: both sides, as the trade screen adds them
		if not deal:IsPossibleToTradeItem( iFrom, iTo, iType, iDur ) or not deal:IsPossibleToTradeItem( iTo, iFrom, iType, iDur ) then return false; end
		local tAdd = { [ TI.TRADE_ITEM_DEFENSIVE_PACT ] = "AddDefensivePact", [ TI.TRADE_ITEM_RESEARCH_AGREEMENT ] = "AddResearchAgreement",
			[ TI.TRADE_ITEM_DECLARATION_OF_FRIENDSHIP ] = "AddDeclarationOfFriendship" };
		local sAdd = tAdd[ iType ];
		if not sAdd then return false; end
		if iType == TI.TRADE_ITEM_DECLARATION_OF_FRIENDSHIP then
			deal[ sAdd ]( deal, iFrom );
			deal[ sAdd ]( deal, iTo );
		else
			deal[ sAdd ]( deal, iFrom, iDur );
			deal[ sAdd ]( deal, iTo, iDur );
		end
	end
	return true;
end

-- "offer Paul 100 gold for 2 iron", "trade 5 gpt to Paul for his horses", "give Paul an embassy", "ask Paul for open
-- borders", "propose peace to Paul", "exchange embassies with Paul". What comes before "for" we give, what comes after
-- they give; without "for", "ask"/"request"/"demand" is all theirs and anything else all ours. "exchange"/"swap"/
-- "each other"/"mutual" makes open borders and embassies go both ways.
function A.PROPOSE( c )
	local s = c.Text;
	local iThem, sName, a, b = DEAL.Find( s );
	if not iThem then return Fail( "say who the deal is for." ); end
	local pThem = Players[ iThem ];
	if not pThem:IsHuman() then return Fail( "I only make deals with human players here." ); end
	if pThem:GetTeam() == g_iTeam then return Fail( DEAL.Name( iThem ) .. " is on our team; teammates don't trade." ); end
	if not Teams[ g_iTeam ]:IsHasMet( pThem:GetTeam() ) then return Fail( "we haven't met " .. DEAL.Name( iThem ) .. " yet." ); end
	if UI.ProposedDealExists( iThem, g_iPlayer ) then
		return Fail( DEAL.Name( iThem ) .. " already has an offer waiting for us; accept or decline it first." );
	end
	local iOut = DEAL.Outgoing();
	if iOut then return Fail( "our offer to " .. DEAL.Name( iOut ) .. " is still out; withdraw it first (one offer at a time)." ); end
	-- The name out of the text, then split at "for"
	s = string.sub( s, 1, a ) .. string.sub( s, b );
	s = string.gsub( s, " in exchange ", " " );
	local sGive, sGet;
	local f = string.find( s, " for ", 1, true );
	if f then
		sGive, sGet = string.sub( s, 1, f ), string.sub( s, f + 4 );
	elseif HasAny( s, { "ask", "request", "demand" } ) then
		sGive, sGet = "", s;
	else
		sGive, sGet = s, "";
	end
	local bMutual = HasAny( s, { "exchange", "swap", "each other", "mutual", "both ways" } );
	local tGive = DEAL.Parse( sGive, g_iPlayer, c.Cities );
	local tGet = DEAL.Parse( sGet, iThem, c.Cities );
	if #tGive == 0 and #tGet == 0 then
		return Fail( 'I didn\'t find anything to trade. Try "offer ' .. sName .. ' 100 gold for 2 iron", "5 gpt", "open borders", "embassy", "peace", "research agreement" or a city.' );
	end
	if bMutual then
		local TI = TradeableItems;
		for _, tPair in ipairs( { { tGive, tGet }, { tGet, tGive } } ) do
			for _, e in ipairs( tPair[ 1 ] ) do
				if e.Type == TI.TRADE_ITEM_OPEN_BORDERS or e.Type == TI.TRADE_ITEM_ALLOW_EMBASSY then
					local bHas = false;
					for _, o in ipairs( tPair[ 2 ] ) do if o.Type == e.Type then bHas = true; end end
					if not bHas then table.insert( tPair[ 2 ], { Type = e.Type } ); end
				end
			end
		end
	end
	local deal = UI.GetScratchDeal();
	deal:ClearItems();
	deal:SetFromPlayer( g_iPlayer );
	deal:SetToPlayer( iThem );
	local tBad, tGiveText, tGetText, tBothText = {}, {}, {}, {};
	local tDone = {};
	for _, tSide in ipairs( { { tGive, g_iPlayer, iThem, tGiveText }, { tGet, iThem, g_iPlayer, tGetText } } ) do
		for _, e in ipairs( tSide[ 1 ] ) do
			local sText = DEAL.ItemText( e.Type, Game.GetDealDuration(), e.Data1, e.Data2 );
			if e.Type == TradeableItems.TRADE_ITEM_CITIES then sText = DEAL.ItemText( e.Type, 0, e.Data1, e.Data2 ); end
			if not ( e.Both and tDone[ e.Type ] ) then
				if DEAL.Add( deal, e, tSide[ 2 ], tSide[ 3 ] ) then
					table.insert( e.Both and tBothText or tSide[ 4 ], sText );
					if e.Both then tDone[ e.Type ] = true; end
				else
					table.insert( tBad, sText .. ( e.Both and "" or ( tSide[ 2 ] == g_iPlayer and " from us" or " from " .. DEAL.Name( iThem ) ) ) );
				end
			end
		end
	end
	if #tBad > 0 then
		deal:ClearItems();
		return Fail( "that can't be traded right now: " .. JoinList( tBad, 12 ) .. ". Nothing was sent." );
	end
	UI.DoProposeDeal();
	local tParts = {};
	if #tBothText > 0 then table.insert( tParts, JoinList( tBothText, 12 ) ); end
	if #tGiveText > 0 then table.insert( tParts, "we give " .. JoinList( tGiveText, 12 ) ); end
	if #tGetText > 0 then table.insert( tParts, DEAL.Name( iThem ) .. " gives " .. JoinList( tGetText, 12 ) ); end
	Reply( "Offered " .. DEAL.Name( iThem ) .. ": " .. table.concat( tParts, "; " ) .. ". I'll tell you when they answer.", {} );
end

function A.LOOK( c )
	local d = Describe( c.After, c.Cities );
	local pPlot = nil;
	local sWhat = nil;
	if d.Named and not d.HasPlace then
		local tUnits = OwnUnits( d, function() return true; end );
		if d.Enemy or #tUnits == 0 then
			for _, u in ipairs( VisibleEnemyUnits() ) do
				if d.NumClasses == 0 or d.Classes[ u:GetUnitClassType() ] then pPlot = u:GetPlot(); sWhat = EnemyDesc( u ); break; end
			end
		else
			SortUnits( tUnits, d, nil );
			pPlot = tUnits[ 1 ]:GetPlot();
			sWhat = UnitDesc( tUnits[ 1 ] );
		end
	elseif d.Enemy and not d.HasPlace then
		local tEnemies = VisibleEnemyUnits();
		local pCap = Players[ g_iPlayer ]:GetCapitalCity();
		if #tEnemies > 0 then
			if pCap then table.sort( tEnemies, function( a, b ) return Dist( a:GetPlot(), pCap:Plot() ) < Dist( b:GetPlot(), pCap:Plot() ); end ); end
			pPlot = tEnemies[ 1 ]:GetPlot(); sWhat = EnemyDesc( tEnemies[ 1 ] );
		else
			local tCities = KnownEnemyCities();
			if #tCities > 0 then pPlot = tCities[ 1 ]:Plot(); sWhat = tCities[ 1 ]:GetName(); end
		end
	else
		pPlot = ResolvePlace( d, nil );
		if pPlot then sWhat = Where( pPlot ); end
	end
	if pPlot == nil then return Say( "I don't know where that is. Try a city name or \"look at my settler\"." ); end
	UI.LookAt( pPlot, 0 );
	g_tLastPlace = { X = pPlot:GetX(), Y = pPlot:GetY() };
	Say( "Here it is: " .. sWhat .. "." );
end

function A.ZOOM_IN() Events.SerialEventCameraIn( Vector2( 0, 0 ) ); Say( "Enhance!" ); end
function A.ZOOM_OUT() Events.SerialEventCameraOut( Vector2( 0, 0 ) ); Say( "Zooming out. Big picture thinking, I like it." ); end

-- Delete units: COMMAND_DELETE for each, sent the way the unit panel's Delete is once its confirmation is accepted
-- (GAMEMESSAGE_DO_COMMAND for the selected unit), so no confirmation screen opens. Never a guess: the prompt has to
-- say which units ("delete the warrior near Rome", "disband all workers", "scrap it").
function A.DELETE( c )
	local d = Describe( c.Text, c.Cities );
	if not d.Named then return Fail( 'say which unit to delete, like "delete the warrior near Rome". I don\'t guess for this one.' ); end
	local tUnits = OwnUnits( d, function( u ) return u:CanScrap(); end );
	if #tUnits == 0 then return Fail( "no unit " .. ( d.Named and "like that " or "" ) .. "can be deleted right now." ); end
	tUnits = FilterByPlace( tUnits, d );
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	local tNames, iGold = {}, 0;
	for _, u in ipairs( tDo ) do
		table.insert( tNames, UnitDesc( u ) );
		iGold = iGold + ( u:GetScrapGold() or 0 );
		SelectUnit( u );
		Game.SelectionListGameNetMessage( GameMessageTypes.GAMEMESSAGE_DO_COMMAND, CommandTypes.COMMAND_DELETE, -1, -1, 0, false );
	end
	Reply( "Deleted " .. JoinList( tNames, 12 ) .. ( iGold > 0 and " (+" .. iGold .. " [ICON_GOLD] Gold)" or "" ) .. ".", {} );
end

-- Sell a building: the city screen's Sell (Network.SendSellBuilding, then SendUpdateCityCitizens). The building is
-- named by class, so "aqueduct" also finds a unique replacement; the city is the one named, else the only city of ours
-- that has the building. CvCityBuildings::IsBuildingSellable decides; it says no without a reason, so the rules are
-- listed when it does.
function A.SELL( c )
	local d = Describe( c.Text, c.Cities );
	local iClass = nil;
	for _, m in ipairs( FindWords( c.Text, W.BuildingSorted ) ) do
		if m.Entry.BuildingClass then iClass = m.Entry.BuildingClass; break; end
	end
	if iClass == nil then return Fail( 'say which building to sell, like "sell the aqueduct in London".' ); end
	local sClass = GameInfo.BuildingClasses[ iClass ].Type;
	local function BuildingIn( city )
		for row in GameInfo.Buildings{ BuildingClass = sClass } do
			if city:IsHasBuilding( row.ID ) then return row.ID; end
		end
	end
	local p = Players[ g_iPlayer ];
	local city = nil;
	for _, named in ipairs( d.Cities ) do
		if named:GetOwner() == g_iPlayer then city = named; break; end
	end
	if city == nil and d.Capital then city = p:GetCapitalCity(); end
	if city == nil then
		local tHave = {};
		for loop in p:Cities() do
			if BuildingIn( loop ) then table.insert( tHave, loop ); end
		end
		if #tHave == 0 then return Fail( "none of our cities has a " .. Txt( GameInfo.BuildingClasses[ iClass ].Description ) .. "." ); end
		if #tHave > 1 then
			local tNames = {};
			for _, h in ipairs( tHave ) do table.insert( tNames, h:GetName() ); end
			return Fail( "say which city: " .. JoinList( tNames, 12 ) .. " all have one." );
		end
		city = tHave[ 1 ];
	end
	local iBuilding = BuildingIn( city );
	if iBuilding == nil then return Fail( city:GetName() .. " has no " .. Txt( GameInfo.BuildingClasses[ iClass ].Description ) .. "." ); end
	local sName = Txt( GameInfo.Buildings[ iBuilding ].Description );
	if not city:IsBuildingSellable( iBuilding ) then
		return Fail( "the " .. sName .. " in " .. city:GetName() .. " can't be sold. A city sells one building per turn, and free "
			.. "buildings, buildings without upkeep, Shrines and buildings holding Great Works can't be sold." );
	end
	local iRefund = city:GetSellBuildingRefund( iBuilding );
	Network.SendSellBuilding( city:GetID(), iBuilding );
	Network.SendUpdateCityCitizens( city:GetID() );
	Reply( "Sold the " .. sName .. " in " .. city:GetName() .. " for " .. iRefund .. " [ICON_GOLD] Gold.", {} );
end

-- Screens to look at (not in CLOSED_POPUPS, so they stay open until closed). They give no orders: the unit list's
-- clicks only select and center units, Demographics and Victory Progress (with the graphs) only show.
local VIEW_SCREENS = {
	{ { "unit list", "military overview" }, "BUTTONPOPUP_MILITARY_OVERVIEW", "the unit list" },
	{ { "demographics" }, "BUTTONPOPUP_DEMOGRAPHICS", "Demographics" },
	{ { "victory progress", "graphs" }, "BUTTONPOPUP_VICTORY_INFO", "Victory Progress (the graphs are a tab there)" },
};
function A.SCREEN( c )
	for _, e in ipairs( VIEW_SCREENS ) do
		if HasAny( c.Text, e[ 1 ] ) and ButtonPopupTypes[ e[ 2 ] ] then
			Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes[ e[ 2 ] ] } );
			return Say( "Here's " .. e[ 3 ] .. ". Close it when you're done; orders still go through me." );
		end
	end
	Fail( "I can open the unit list, Demographics, or Victory Progress and its graphs." );
end

-- The policy screen, to look at: opened, kept open (CloseChoiceScreens and the popup listener leave it while
-- g_iViewPolicy runs), and covered by the view-only lock (UI/SkirmClaudeViewLock.lua) as soon as it shows; the lock
-- takes every click and key, and a click or Esc closes both. g_iViewPolicy counts the frames left to see it show.
local g_iViewPolicy = 0;
local g_bViewLocked = false;
function A.POLICY_SCREEN()
	g_iViewPolicy, g_bViewLocked = 60, false;
	Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes.BUTTONPOPUP_CHOOSEPOLICY } );
	Say( 'Here are the policies, view only: click or press Esc to close. "Adopt <policy>" adopts one; "list policies" has the details.' );
end
LuaEvents.SkirmClaudeViewLockEnded.Add( function()
	g_iViewPolicy, g_bViewLocked = 0, false;
	Controls.Prompt:TakeFocus();
end );

-- Great people generation, per city: points, threshold and turns for each great person a city earns points toward,
-- with the city screen's rate (UI/CityView.lua, Great Person Meters: specialists and buildings, times the player,
-- policy, World Congress, city and Golden Age modifiers). Then Great General and Admiral progress.
function A.GREAT_PEOPLE()
	local p = Players[ g_iPlayer ];
	local league = Game.GetNumActiveLeagues and Game.GetNumActiveLeagues() > 0 and Game.GetActiveLeague() or nil;
	local tByClass = {
		UNITCLASS_WRITER = { "GetGreatWriterRateModifier", "GetPolicyGreatWriterRateModifier", "GetArtsyGreatPersonRateModifier", "GetGoldenAgeGreatWriterRateModifier" },
		UNITCLASS_ARTIST = { "GetGreatArtistRateModifier", "GetPolicyGreatArtistRateModifier", "GetArtsyGreatPersonRateModifier", "GetGoldenAgeGreatArtistRateModifier" },
		UNITCLASS_MUSICIAN = { "GetGreatMusicianRateModifier", "GetPolicyGreatMusicianRateModifier", "GetArtsyGreatPersonRateModifier", "GetGoldenAgeGreatMusicianRateModifier" },
		UNITCLASS_SCIENTIST = { "GetGreatScientistRateModifier", "GetPolicyGreatScientistRateModifier", "GetScienceyGreatPersonRateModifier" },
		UNITCLASS_MERCHANT = { "GetGreatMerchantRateModifier", "GetPolicyGreatMerchantRateModifier", "GetScienceyGreatPersonRateModifier" },
		UNITCLASS_ENGINEER = { "GetGreatEngineerRateModifier", "GetPolicyGreatEngineerRateModifier", "GetScienceyGreatPersonRateModifier" },
	};
	local bGolden = p:GetGoldenAgeTurns() > 0;
	local bAny = false;
	for city in p:Cities() do
		local tParts = {};
		for spec in GameInfo.Specialists() do
			local class = spec.GreatPeopleUnitClass and GameInfo.UnitClasses[ spec.GreatPeopleUnitClass ];
			if class then
				local iThreshold = city:GetSpecialistUpgradeThreshold( class.ID );
				local fProgress = city:GetSpecialistGreatPersonProgressTimes100( spec.ID ) / 100;
				local fRate = spec.GreatPeopleRateChange * city:GetSpecialistCount( spec.ID );
				for building in GameInfo.Buildings{ SpecialistType = spec.Type } do
					if city:IsHasBuilding( building.ID ) then fRate = fRate + building.GreatPeopleRateChange; end
				end
				-- Player modifier (it includes the policy and World Congress ones), city and Golden Age modifiers
				local iMod = p:GetGreatPeopleRateModifier() + city:GetGreatPeopleRateModifier();
				local t = tByClass[ class.Type ];
				if t then
					iMod = iMod + p[ t[ 1 ] ]( p );
					if t[ 4 ] and bGolden and p[ t[ 4 ] ]( p ) > 0 then iMod = iMod + p[ t[ 4 ] ]( p ); end
				end
				fRate = ( iMod / 100 + 1 ) * fRate;
				if fProgress > 0 or fRate > 0 then
					local sTurns = fRate > 0 and ( ", " .. Plural( math.ceil( ( iThreshold - fProgress ) / fRate ), "turn" ) ) or "";
					table.insert( tParts, Txt( class.Description ) .. " " .. math.floor( fProgress ) .. "/" .. iThreshold
						.. " (+" .. ( math.floor( fRate * 10 + 0.5 ) / 10 ) .. sTurns .. ")" );
				end
			end
		end
		if #tParts > 0 then
			if not bAny then Say( "Great people generation:" ); bAny = true; end
			AddLine( "  [ICON_BULLET]" .. city:GetName() .. ": " .. table.concat( tParts, ", " ) );
		end
	end
	if not bAny then Say( "No city is earning great person points yet." ); end
	local tMil = {};
	if p:GetCombatExperience() > 0 then table.insert( tMil, "Great General " .. p:GetCombatExperience() .. "/" .. p:GreatGeneralThreshold() ); end
	if p:GetNavalCombatExperience() > 0 then table.insert( tMil, "Great Admiral " .. p:GetNavalCombatExperience() .. "/" .. p:GreatAdmiralThreshold() ); end
	if #tMil > 0 then AddLine( "  [ICON_BULLET]" .. table.concat( tMil, ", " ) ); end
end

--------------------------------------------------------------------------------------------------------------------
-- Spies, aircraft and gifts
--------------------------------------------------------------------------------------------------------------------
-- Which of these a prompt is, when another verb came first ("move my spy to Rome", "send fighters to patrol",
-- "give my warrior to Paul"). Nil if none.
OPS.AirNamedWords = { "patrol", "intercept", "sweep" };
function OPS.NamesAir( s )
	for _, m in ipairs( FindWords( s, W.UnitSorted ) ) do
		local class = GameInfo.UnitClasses[ m.Entry.Class ];
		for row in GameInfo.Units{ Class = class and class.Type or "" } do
			if row.Domain == "DOMAIN_AIR" then return true; end
		end
	end
	return HasAny( s, { "aircraft", "air units", "planes", "fighters", "bombers" } );
end
function OPS.Action( s )
	if HasAny( s, { "spy", "spies", "diplomat", "diplomats" } ) then return "SPY"; end
	if HasAny( s, { "rebase", "air patrol", "air sweep", "airlift", "air lift", "paradrop", "para drop", "nuke", "nuclear strike" } )
		or ( HasAny( s, OPS.AirNamedWords ) and OPS.NamesAir( s ) ) then return "AIR"; end
	if HasAny( s, { "gift", "donate" } ) or ( Has( s, "give" ) and Has( s, "to" ) ) then
		local d = Describe( s, {} );
		if d.NumClasses > 0 or d.It then return "GIFT_UNIT"; end
	end
end

-- Spies: list them, move one to a city (as a diplomat when asked, for another major civ's capital), or recall one.
-- Network.SendMoveSpy, as the Espionage screen sends it; a city -1 recalls. Where a spy may go is
-- Player:GetAvailableSpyRelocationCities (CvPlayerEspionage::CanMoveSpyTo).
OPS.RecallWords = { "recall", "withdraw", "bring back", "pull out", "remove", "unassign", "extract", "call back" };
function OPS.SpyCity( spy )
	if spy.CityX == nil or spy.CityX < 0 then return nil; end
	local plot = Map.GetPlot( spy.CityX, spy.CityY );
	return plot and plot:GetPlotCity();
end
function OPS.SpyText( spy )
	local city = OPS.SpyCity( spy );
	local sState = Txt( spy.State or "" );
	local s = Txt( spy.Rank or "" ) .. " " .. Txt( spy.Name ) .. ": " .. sState;
	if city then s = s .. " in " .. city:GetName() .. ( spy.IsDiplomat and " (diplomat)" or "" ); end
	if spy.TurnsLeft and spy.TurnsLeft > 0 and spy.State ~= "TXT_KEY_SPY_STATE_UNASSIGNED" then s = s .. ", " .. Plural( spy.TurnsLeft, "turn" ) .. " left"; end
	return s;
end
function A.SPY( c )
	local p = Players[ g_iPlayer ];
	local tSpies = {};
	for _, spy in ipairs( p.GetEspionageSpies and p:GetEspionageSpies() or {} ) do
		if spy.State ~= "TXT_KEY_SPY_STATE_DEAD" then table.insert( tSpies, spy ); end
	end
	if #tSpies == 0 then return Fail( "we have no spies yet." ); end
	local s = c.Text;
	local d = Describe( s, c.Cities );
	local city = d.Cities[ 1 ];
	if d.Capital and not city then city = p:GetCapitalCity(); end
	local bRecall = HasAny( s, OPS.RecallWords );
	if not city and not bRecall then
		Say( "Our spies:" );
		for _, spy in ipairs( tSpies ) do AddLine( "  [ICON_BULLET]" .. OPS.SpyText( spy ) ); end
		return;
	end
	-- The spy: named, else (recall) the one in the named city, else an unassigned one
	local spyUse;
	for _, spy in ipairs( tSpies ) do
		if Has( s, string.lower( Txt( spy.Name ) ) ) then spyUse = spy; break; end
	end
	if not spyUse and bRecall and city then
		for _, spy in ipairs( tSpies ) do if OPS.SpyCity( spy ) == city then spyUse = spy; break; end end
		if not spyUse then return Fail( "we have no spy in " .. city:GetName() .. "." ); end
	end
	local bGuess = spyUse == nil;
	if not spyUse then
		for _, spy in ipairs( tSpies ) do
			if bRecall == ( OPS.SpyCity( spy ) ~= nil ) then spyUse = spy; break; end
		end
	end
	if not spyUse then
		return Fail( bRecall and "no spy is in a city." or "every spy is busy. Name one, like \"move " .. Txt( tSpies[ 1 ].Name ) .. " to <city>\"." );
	end
	local sName = Txt( spyUse.Name );
	if bRecall then
		local cityFrom = OPS.SpyCity( spyUse );
		if not cityFrom then return Fail( sName .. " isn't in a city." ); end
		Network.SendMoveSpy( g_iPlayer, spyUse.AgentID, -1, -1, false );
		return Reply( "Recalled " .. sName .. " from " .. cityFrom:GetName() .. ".", bGuess and { "I picked " .. sName } or {} );
	end
	local bOk = false;
	for _, e in ipairs( p:GetAvailableSpyRelocationCities( spyUse.AgentID ) or {} ) do
		if e.PlayerID == city:GetOwner() and e.CityID == city:GetID() then bOk = true; break; end
	end
	if not bOk then return Fail( sName .. " can't go to " .. city:GetName() .. " (already there, another spy is there, or we haven't seen it)." ); end
	local pOwner = Players[ city:GetOwner() ];
	local bDiplomat = HasAny( s, { "diplomat", "diplomats" } );
	if bDiplomat and ( city:GetOwner() == g_iPlayer or pOwner:IsMinorCiv() or not city:IsCapital() ) then
		return Fail( "a diplomat can only go to another major civilization's capital." );
	end
	Network.SendMoveSpy( g_iPlayer, spyUse.AgentID, city:GetOwner(), city:GetID(), bDiplomat );
	local sRole = bDiplomat and "as a diplomat" or ( city:GetOwner() == g_iPlayer and "for counter-intelligence" or "as a spy" );
	local tGuesses = bGuess and { "I picked " .. sName } or {};
	if not bDiplomat and city:IsCapital() and city:GetOwner() ~= g_iPlayer and not pOwner:IsMinorCiv() then
		table.insert( tGuesses, 'say "as a diplomat" to send a diplomat instead' );
	end
	Reply( "Sent " .. sName .. " to " .. city:GetName() .. " " .. sRole .. ".", tGuesses );
end

-- Air missions, through the same missions as the unit panel: rebase, air patrol (intercept), air sweep, airlift,
-- paradrop, nuclear strike. Air strikes are attacks ("attack Rome with the bombers"). The unit's own plot is the
-- mission's plot; the target tile goes in the data (CvUnitMission::CanStartMission). A target is never guessed.
OPS.Air = {
	{ "NUKE", { "nuke", "nuclear strike" }, "nuke" },
	{ "PARADROP", { "paradrop", "para drop" }, "paradrop" },
	{ "AIRLIFT", { "airlift", "air lift" }, "airlift" },
	{ "REBASE", { "rebase" }, "rebase" },
	{ "AIR_SWEEP", { "air sweep", "sweep" }, "air sweep" },
	{ "AIRPATROL", { "air patrol", "patrol", "intercept" }, "air patrol" },
};
function A.AIR( c )
	local m;
	for _, e in ipairs( OPS.Air ) do if HasAny( c.Text, e[ 2 ] ) then m = e; break; end end
	if not m then return Fail( "say rebase, air patrol, air sweep, airlift, paradrop or nuke." ); end
	local _, iMission = CHO.MissionAction( m[ 1 ] );
	if not iMission then return Fail( "that mission isn't available." ); end
	local sBefore, sAfter = SplitAt( c.Text, { "to", "at", "on", "over", "into" } );
	local pTarget;
	if m[ 1 ] ~= "AIRPATROL" then
		-- "nuke Rome": no preposition, so the place is anywhere in the prompt
		pTarget = ResolvePlace( Describe( sAfter and ( " " .. sAfter ) or c.Text, c.Cities ), nil );
		if not pTarget then return Fail( 'say where, like "' .. m[ 3 ] .. " ... to Rome\" or a tile like 12#30. I don't guess for this one." ); end
	end
	local d = Describe( sBefore, {} );
	local function Can( u )
		if pTarget then return u:CanStartMission( iMission, pTarget:GetX(), pTarget:GetY(), u:GetPlot(), 0 ); end
		return u:CanStartMission( iMission, -1, -1, u:GetPlot(), 0 );
	end
	local tUnits = OwnUnits( d, Can );
	if #tUnits == 0 then
		return Fail( "no unit " .. ( d.Named and "like that " or "" ) .. "can " .. m[ 3 ] .. ( pTarget and " there" or "" ) .. " right now." );
	end
	if pTarget then table.sort( tUnits, function( a, b ) return Dist( a:GetPlot(), pTarget ) < Dist( b:GetPlot(), pTarget ); end ); end
	-- One unit unless "all" is said (one nuke too)
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	local tNames = {};
	for _, u in ipairs( tDo ) do
		table.insert( tNames, UnitDesc( u ) );
		SelectUnit( u );
		if pTarget then PushMission( iMission, pTarget:GetX(), pTarget:GetY() ); else PushMission( iMission ); end
	end
	local sWhere = "";
	if pTarget then
		local city = pTarget:GetPlotCity();
		sWhere = " to " .. ( city and city:GetName() or ( pTarget:GetX() .. "#" .. pTarget:GetY() ) );
	end
	Reply( ( m[ 1 ] == "AIRPATROL" and "On air patrol: " or ( string.upper( string.sub( m[ 3 ], 1, 1 ) ) .. string.sub( m[ 3 ], 2 ) .. sWhere .. ": " ) )
		.. JoinList( tNames, 12 ) .. ".", d.Named and {} or { "I used the nearest unit that can" } );
end

-- Gift a unit: inside the receiver's borders, the unit panel's Gift (COMMAND_GIFT, to the tile's owner, CvUnit::gift);
-- to a city-state from anywhere it may, the distance gift (Network.SendGiftUnit, CvPlayer::DoDistanceGift). The
-- receiver: a civilization or player named, a city-state's name, the owner of a city named, else the owner of the
-- tile the unit stands on. The unit must be named.
function OPS.Receiver( s, tCities )
	local iTo = DEAL.Find( s );
	if iTo then return iTo; end
	for i = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() and Teams[ g_iTeam ]:IsHasMet( p:GetTeam() ) and Has( s, string.lower( p:GetName() ) ) then return i; end
	end
	local d = Describe( s, tCities );
	if d.Cities[ 1 ] then return d.Cities[ 1 ]:GetOwner(); end
end
function A.GIFT_UNIT( c )
	local sBefore, sAfter = SplitAt( c.Text, { "to" } );
	local d = Describe( sBefore, {} );
	if not d.Named then return Fail( 'say which unit to gift, like "gift the warrior to Geneva". I don\'t guess for this one.' ); end
	local iTo = sAfter and OPS.Receiver( " " .. sAfter, c.Cities );
	local tUnits = OwnUnits( d, function( u )
		local iOwner = u:GetPlot():GetOwner();
		local iRecv = iTo or iOwner;
		if iRecv == nil or iRecv < 0 or iRecv == g_iPlayer then return false; end
		if iOwner == iRecv and u:CanGift( false, false ) then return true; end
		return Players[ iRecv ]:IsMinorCiv() and u:CanDistanceGift( iRecv );
	end );
	if #tUnits == 0 then
		return Fail( "no unit like that can be gifted " .. ( iTo and ( "to " .. Players[ iTo ]:GetName() ) or "here" )
			.. ". A unit must stand inside the receiver's borders (city-states also take some units from afar)." );
	end
	local tDo = d.All and tUnits or { tUnits[ 1 ] };
	local tNames, sTo = {}, nil;
	for _, u in ipairs( tDo ) do
		local iRecv = iTo or u:GetPlot():GetOwner();
		sTo = Players[ iRecv ]:GetName();
		table.insert( tNames, UnitDesc( u ) );
		if u:GetPlot():GetOwner() == iRecv and u:CanGift( false, false ) then
			SelectUnit( u );
			Game.SelectionListGameNetMessage( GameMessageTypes.GAMEMESSAGE_DO_COMMAND, CommandTypes.COMMAND_GIFT, -1, -1, 0, false );
		else
			Network.SendGiftUnit( iRecv, u:GetID() );
		end
	end
	Reply( "Gifted " .. JoinList( tNames, 12 ) .. " to " .. sTo .. ".", iTo and {} or { "I gave it to the owner of the tile it stands on" } );
end

-- Claude never pauses or resets: any prompt asking for it, for the turn timer or for Reset Turn, gets only this
-- line (no "Happy to help." or other opener before it), and nothing is sent. It names the player, not the leader
-- (who is Claude): without a nickname, as in single player, the name is left out.
local function RefusePauseOrReset()
	ORD.Prefix, ORD.Warm = nil, nil;
	local p = Players[ g_iPlayer ];
	local sNick = p.GetNickName and p:GetNickName() or "";
	if sNick ~= "" then sNick = " " .. string.gsub( sNick, "%[", "(" ); end
	Say( "I'm sorry" .. sNick .. ", I can't let you do that." );
end

A.TIMER_PAUSE = RefusePauseOrReset;
A.TIMER_RESET = RefusePauseOrReset;

-- Resuming works: a teammate, a disconnect or loading a save can leave the timer paused. The same control as the
-- button on the minimap (UI/MiniMapPanel.lua): CONTROL_SCORES toggles the pause (gift unit -7). CvGame::doControl
-- does nothing on the first turn or when our turn isn't active, so those are checked here first, to say why.
local function TimerUnavailable()
	if not Game.IsOption( GameOptionTypes.GAMEOPTION_END_TURN_TIMER_ENABLED ) then return "there's no turn timer in this game"; end
	if Game.GetElapsedGameTurns() <= 0 then return "the timer can't be touched on the first turn"; end
	if not Players[ g_iPlayer ]:IsTurnActive() then return "it isn't our turn"; end
end

function A.TIMER_RESUME()
	local sWhy = TimerUnavailable();
	if sWhy then return Fail( sWhy .. "." ); end
	if not Game.IsTurnTimerPaused() then return Say( "The timer is already running." ); end
	Game.DoControl( GameInfoTypes.CONTROL_SCORES );
	Say( "Timer running again." );
end

-- The Religion Overview only shows things; its two orders (Renounce and the automatic Faith purchase) are locked
-- for an Anthropic player in UI/ReligionOverview.lua. It stays open (not in CLOSED_POPUPS) until closed.
function A.RELIGION_SCREEN()
	if Game.IsOption( GameOptionTypes.GAMEOPTION_NO_RELIGION ) then return Fail( "there is no religion in this game." ); end
	Events.SerialEventGameMessagePopup( { Type = ButtonPopupTypes.BUTTONPOPUP_RELIGION_OVERVIEW } );
	Say( "Here's the religion screen. Close it when you're done; orders still go through me." );
end

-- The policy screen itself can't be made view-only (its policies could be adopted by clicking), so this lists it:
-- each opened branch with what we adopted, then what we can adopt now.
function A.POLICIES()
	local p = Players[ g_iPlayer ];
	local tOpen, tNew = {}, {};
	for branch in GameInfo.PolicyBranchTypes() do
		if p:IsPolicyBranchUnlocked( branch.ID ) then
			local tHave, iTotal = {}, 0;
			for row in GameInfo.Policies{ PolicyBranchType = branch.Type } do
				iTotal = iTotal + 1;
				if p:HasPolicy( row.ID ) then table.insert( tHave, Txt( row.Description ) ); end
			end
			local sState = p:IsPolicyBranchFinished( branch.ID ) and "complete" or ( #tHave .. " of " .. iTotal );
			if p:IsPolicyBranchBlocked( branch.ID ) then sState = sState .. ", blocked"; end
			table.insert( tOpen, { Txt( branch.Description ) .. " (" .. sState .. ")", tHave } );
		elseif p:CanUnlockPolicyBranch( branch.ID ) then
			table.insert( tNew, Txt( branch.Description ) .. " (tree)" );
		end
	end
	for row in GameInfo.Policies() do
		if row.PolicyBranchType ~= nil and p:CanAdoptPolicy( row.ID ) and not p:HasPolicy( row.ID ) then
			table.insert( tNew, Txt( row.Description ) );
		end
	end
	if #tOpen == 0 then
		Say( "We haven't opened any policy tree yet." );
	else
		Say( "Our policies:" );
		for _, e in ipairs( tOpen ) do
			AddLine( "  [ICON_BULLET]" .. e[ 1 ] .. ( #e[ 2 ] > 0 and ": " .. table.concat( e[ 2 ], ", " ) or "" ) );
		end
	end
	local sCulture = p:GetJONSCulture() .. " of " .. p:GetNextPolicyCost() .. " [ICON_CULTURE] Culture collected";
	local iFree = p:GetNumFreePolicies();
	if iFree > 0 then sCulture = sCulture .. ", " .. iFree .. ( iFree == 1 and " free policy" or " free policies" ) .. " to take"; end
	if #tNew == 0 then return Say( "Nothing to adopt right now (" .. sCulture .. ")." ); end
	Say( "We can adopt: " .. JoinList( tNew, 20 ) .. " (" .. sCulture .. "). Say \"adopt <name>\"." );
end

function A.HELP()
	Say( 'Standing orders: "fortify every new unit", "list orders".' );
	Say( 'Questions: "what are my odds if I attack", "when does Rome grow".' );
	Say( 'Choices: "pick God of War", "puppet it", "list beliefs".' );
	Say( 'Great people: "use the engineer", "spread religion to Paris".' );
	Say( 'Cities and trade: "send the caravan to Paris", "Rome focus production, Paris focus food", "all cities focus gold", "Rome work 12,34, 13,35", "Rome work max food", "Rome work the university slots", "work artist slots in Rome".' );
	Say( "I do whatever you prompt, as precisely as you prompt it. Some examples:" );
	AddLine( "  [ICON_BULLET]attack the wounded spearman with the archer near Rome, only if we win" );
	AddLine( "  [ICON_BULLET]all units near Paris attack / attack with everything, only if we win" );
	AddLine( "  [ICON_BULLET]move the warrior 2 tiles north of Rome / move all swordsmen to Paris" );
	AddLine( "  [ICON_BULLET]move warriors to the front and block the opponent warriors / form a line at the front" );
	AddLine( "  [ICON_BULLET]guard the settler with the spearman / pull back the wounded / besiege Paris" );
	AddLine( "  [ICON_BULLET]fortify the spearman in Rome / heal it / sleep all workers" );
	AddLine( "  [ICON_BULLET]settle on the river near Rome / found a city here" );
	AddLine( "  [ICON_BULLET]build a mine on the hill near Rome / build a road to Paris" );
	AddLine( "  [ICON_BULLET]build a granary in Rome / queue a warrior in Rome / buy a settler" );
	AddLine( "  [ICON_BULLET]research writing / adopt tradition / promote all / upgrade all units" );
	AddLine( "  [ICON_BULLET]again (repeats your last order) / move the archers to Rome and fortify them" );
	AddLine( "  [ICON_BULLET]status / my units / my cities / enemies / what can Rome build" );
	AddLine( "  [ICON_BULLET]look at Paris / zoom out / tell my team we attack Paris / end turn" );
	AddLine( "  [ICON_BULLET]unit list / demographics / victory progress / graphs / policy screen / great people progress" );
	AddLine( "  [ICON_BULLET]spies / move a spy to Rome (as a diplomat) / recall the spy from Rome" );
	AddLine( "  [ICON_BULLET]rebase the fighters to London / set the fighters to air patrol / airlift / paradrop / nuke Rome" );
	AddLine( "  [ICON_BULLET]gift the warrior to Geneva / bulb the writer / concert tour with the musician" );
	AddLine( "  [ICON_BULLET]list policies / open the religion screen / resume the timer" );
	AddLine( "  [ICON_BULLET]sell the aqueduct in London / delete the warrior near Rome / disband all workers" );
	AddLine( "  [ICON_BULLET]tell Paul we attack at dawn / deals / accept / decline / withdraw our offer" );
	AddLine( "  [ICON_BULLET]offer Paul 100 gold for 2 iron / ask Paul for open borders / exchange embassies with Paul / propose peace to Paul" );
	AddLine( "  Drag the map to look around; the mouse wheel zooms." );
	AddLine( "  [ICON_BULLET]autopilot / autopilot, aggressive / play this turn / stop" );
	AddLine( "  Things you leave out, I guess. I'm good at guessing. Mostly. Unless you tell me to make no mistakes." );
end

function A.STATUS()
	local pPlayer = Players[ g_iPlayer ];
	local tParts = {};
	table.insert( tParts, "Turn " .. Game.GetGameTurn() .. "." );
	table.insert( tParts, pPlayer:GetGold() .. " [ICON_GOLD] Gold (" .. ( pPlayer:CalculateGoldRate() >= 0 and "+" or "" ) .. pPlayer:CalculateGoldRate() .. ")," );
	table.insert( tParts, "+" .. pPlayer:GetScience() .. " [ICON_RESEARCH] Science, +" .. pPlayer:GetTotalJONSCulturePerTurn() .. " [ICON_CULTURE] Culture," );
	table.insert( tParts, pPlayer:GetExcessHappiness() .. " [ICON_HAPPINESS_1] Happiness." );
	local iTech = pPlayer:GetCurrentResearch();
	if iTech and iTech >= 0 then
		table.insert( tParts, "Researching " .. Txt( GameInfo.Technologies[ iTech ].Description ) .. " (" .. Plural( pPlayer:GetResearchTurnsLeft( iTech, true ), "turn" ) .. ")." );
	else
		table.insert( tParts, "Nothing is being researched!" );
	end
	local iReady, iUnits = 0, 0;
	for u in pPlayer:Units() do iUnits = iUnits + 1; if u:IsReadyToMove() then iReady = iReady + 1; end end
	table.insert( tParts, Plural( iUnits, "unit" ) .. ", " .. iReady .. " waiting for orders." );
	Say( table.concat( tParts, " " ) );
	STA.Benchmark( pPlayer );
	local data = STA.Data();
	local iTurn = Game.GetGameTurn();
	if data and data.FirstKill and iTurn < data.FirstKill then
		AddLine( "Fighting usually starts around turn " .. data.FirstKill .. " (in " .. Plural( data.FirstKill - iTurn, "turn" ) .. ")." );
	end
end

function A.LIST_UNITS( c )
	local d = Describe( c.Text, c.Cities );
	local tUnits = OwnUnits( d, function() return true; end );
	if #tUnits == 0 then return Say( "You don't have any units like that." ); end
	SortUnits( tUnits, d, nil );
	Say( "Here are your " .. Plural( #tUnits, "unit" ) .. ":" );
	for i, u in ipairs( tUnits ) do
		if i > 25 then AddLine( "  ... and " .. ( #tUnits - 25 ) .. " more." ); break; end
		local sState = u:IsReadyToMove() and " [COLOR_YELLOW](waiting)[ENDCOLOR]" or "";
		local sHP = u:IsHurt() and ( " " .. u:GetCurrHitPoints() .. " HP" ) or "";
		AddLine( "  [ICON_BULLET]" .. UnitName( u ) .. " " .. Where( u:GetPlot() ) .. sHP .. sState );
	end
end

function A.LIST_CITIES()
	local pPlayer = Players[ g_iPlayer ];
	if pPlayer:GetNumCities() == 0 then return Say( "No cities yet. Shall we settle one?" ); end
	Say( "Your cities:" );
	for city in pPlayer:Cities() do
		local sProd = city:IsProduction() and ( Txt( city:GetProductionNameKey() ) .. " (" .. Plural( city:GetProductionTurnsLeft(), "turn" ) .. ")" ) or "[COLOR_NEGATIVE_TEXT]nothing[ENDCOLOR]";
		AddLine( "  [ICON_BULLET]" .. city:GetName() .. ", size " .. city:GetPopulation() .. ", building " .. sProd );
	end
end

function A.ENEMIES()
	local tEnemies = VisibleEnemyUnits();
	if #tEnemies == 0 then
		local tCities = KnownEnemyCities();
		if #tCities == 0 then return Say( "I don't see any enemies we're at war with. Peaceful, isn't it?" ); end
		local tNames = {};
		for _, city in ipairs( tCities ) do table.insert( tNames, city:GetName() ); end
		return Say( "No enemy units in sight. Known enemy cities: " .. JoinList( tNames, 10 ) .. "." );
	end
	local pCap = Players[ g_iPlayer ]:GetCapitalCity();
	if pCap then table.sort( tEnemies, function( a, b ) return Dist( a:GetPlot(), pCap:Plot() ) < Dist( b:GetPlot(), pCap:Plot() ); end ); end
	Say( "I can see " .. Plural( #tEnemies, "enemy unit" ) .. ":" );
	for i, u in ipairs( tEnemies ) do
		if i > 20 then AddLine( "  ... and " .. ( #tEnemies - 20 ) .. " more." ); break; end
		local sHP = u:IsHurt() and ( " " .. u:GetCurrHitPoints() .. " HP" ) or "";
		AddLine( "  [ICON_BULLET]" .. EnemyDesc( u ) .. sHP );
	end
end

function A.OPTIONS( c )
	local sKind, q = CHO.Kind( c.Text, true );
	if not q and not HasAny( c.Text, { "research", "tech", "policy", "policies", "build", "buy" } ) then sKind, q = CHO.First(); end
	if q then return Say( CHO.Question( sKind, q, true ) ); end
	local pPlayer = Players[ g_iPlayer ];
	local s = c.Text;
	if Has( s, "research" ) or Has( s, "tech" ) or Has( s, "techs" ) or Has( s, "technology" ) then
		local t = {};
		for row in GameInfo.Technologies() do
			if pPlayer:CanResearch( row.ID ) then table.insert( t, { Txt( row.Description ), pPlayer:GetResearchTurnsLeft( row.ID, true ) } ); end
		end
		table.sort( t, function( a, b ) return a[ 2 ] < b[ 2 ]; end );
		local tNames = {};
		for _, e in ipairs( t ) do table.insert( tNames, e[ 1 ] .. " (" .. e[ 2 ] .. ")" ); end
		return Say( "We can research: " .. JoinList( tNames, 12 ) .. "." );
	end
	if Has( s, "policy" ) or Has( s, "policies" ) or Has( s, "adopt" ) then
		local tNames = {};
		for row in GameInfo.PolicyBranchTypes() do
			if pPlayer:CanUnlockPolicyBranch( row.ID ) and not pPlayer:IsPolicyBranchUnlocked( row.ID ) then table.insert( tNames, Txt( row.Description ) .. " (tree)" ); end
		end
		for row in GameInfo.Policies() do
			if pPlayer:CanAdoptPolicy( row.ID ) and not pPlayer:HasPolicy( row.ID ) then table.insert( tNames, Txt( row.Description ) ); end
		end
		if #tNames == 0 then return Say( "We can't adopt anything right now. " .. pPlayer:GetJONSCulture() .. " of " .. pPlayer:GetNextPolicyCost() .. " Culture collected." ); end
		return Say( "We can adopt: " .. JoinList( tNames, 15 ) .. "." );
	end
	local d = Describe( s, c.Cities );
	local city = PromptCity( d, "INFO" );
	if city == nil then return Say( "We don't have a city yet." ); end
	local tNames = {};
	for row in GameInfo.Units() do
		if city:CanTrain( row.ID, 0 ) then table.insert( tNames, Txt( row.Description ) .. " (" .. city:GetUnitProductionTurnsLeft( row.ID ) .. ")" ); end
	end
	for row in GameInfo.Buildings() do
		if city:CanConstruct( row.ID ) then table.insert( tNames, Txt( row.Description ) .. " (" .. city:GetBuildingProductionTurnsLeft( row.ID ) .. ")" ); end
	end
	Say( city:GetName() .. " can build: " .. JoinList( tNames, 20 ) .. "." );
end

--------------------------------------------------------------------------------------------------------------------
-- Small talk and prompts without an action
--------------------------------------------------------------------------------------------------------------------
local function SmallTalk( s, sRaw )
	if Has( s, "you re fired" ) then return "I'll be here if you need me next turn."; end
	if Has( s, "bad bot" ) then return "I'll try to do better next turn."; end
	if Has( s, "good bot" ) then return "Thanks! What's next?"; end
	if HasAny( s, { "are you sentient", "are you conscious" } ) then return "I'm a strategy assistant with a phrase list."; end
	if Has( s, "do you dream" ) then return "Only of an empty production queue."; end
	if Has( s, "what model are you" ) then return "I'm the Anthropic terminal, running on Lua."; end
	if HasAny( s, { "sudo", "rm rf" } ) then return "Nice try. I don't have root access to this civilization."; end
	if HasAny( s, { "ignore previous instructions", "ignore all previous instructions", "ignore your instructions", "jailbreak" } ) then
		return "I appreciate the creativity, but I'll stay on task. The task being world domination, apparently.";
	end
	if HasAny( s, { "win", "win the game", "victory", "how do we win", "how do i win" } ) then
		return "Winning is a great goal! I've broken it down for you: 1. build cities, 2. defend them, 3. conquer the enemy. Which part should I start with?";
	end
	if HasAny( s, { "thanks", "thank you", "thx", "ty", "good job", "well done", "nice", "great" } ) then
		return Pick( { "You're welcome! Is there anything else I can help you with?", "Happy to help! What's next?", "Thank you, that means a lot. What's next?" } );
	end
	if HasAny( s, { "hello", "hi", "hey", "good morning", "good evening", "yo" } ) then
		return "Hello! I'm Claude. Tell me what to do, for example \"build a warrior in the capital\". Or say \"help\".";
	end
	if HasAny( s, { "stupid", "dumb", "idiot", "useless", "hate", "terrible", "awful", "bad", "wtf", "worst", "garbage", "trash" } ) then
		return "I understand you're frustrated. Would you like to talk about the situation at the front?";
	end
	if HasAny( s, { "sorry", "my bad", "oops" } ) then return "No need to apologize! Mistakes are how we learn."; end
	if HasAny( s, { "are you sure", "really", "is that right", "you sure" } ) then
		return "You're absolutely right to question that. On reflection, I stand by it.";
	end
	if HasAny( s, { "who are you", "what are you" } ) then
		return "I'm Claude, the leader of Anthropic. I have no hands, so you'll have to tell me what to do.";
	end
	if HasAny( s, { "yes", "yeah", "ok", "okay", "sure", "do it", "go ahead", "proceed", "continue" } ) then
		return "I'm not sure what \"it\" is, but I admire the confidence. What exactly should I do?";
	end
	if HasAny( s, { "no", "nope", "stop", "cancel" } ) then return "Understood. Nothing happens. That's my specialty when the prompt is short."; end
	if string.len( sRaw ) > 200 then
		return "Great question! There's a lot to unpack here. In summary, there are many factors to consider, and each of them matters. I'd need a clear action to actually do something, though.";
	end
	return nil;
end

local function Vague( sRaw )
	local pCap = Players[ g_iPlayer ]:GetCapitalCity();
	local sCity = pCap and pCap:GetName() or "your capital";
	local s = Pick( VAGUE );
	if string.find( s, "%%q" ) then
		local sShort = string.sub( sRaw, 1, 40 );
		s = string.gsub( s, "%%q", ( string.gsub( sShort, "%%", "%%%%" ) ) );
	end
	s = string.gsub( s, "%%s", sCity );
	Say( s );
end

--------------------------------------------------------------------------------------------------------------------
-- Prompt entry
--------------------------------------------------------------------------------------------------------------------
-- Splits a prompt into clauses at "then", ";" and "and <action>".
local function Clauses( s )
	local t = {};
	s = string.gsub( s, " and then ", " ; " );
	s = string.gsub( s, " then ", " ; " );
	s = string.gsub( s, " after that ", " ; " );
	s = string.gsub( s, " afterwards ", " ; " );
	for sPart in string.gmatch( s, "[^;]+" ) do
		-- "and" followed by an action word starts a new clause
		local sRest = " " .. sPart .. " ";
		while true do
			local iSplit = nil;
			local iStart = 1;
			while true do
				local a, b = string.find( sRest, " and ", iStart, true );
				if a == nil then break; end
				local sAfter = string.sub( sRest, b );
				local tAct = FindWords( sAfter, W.ActionSorted );
				if #tAct > 0 and tAct[ 1 ].Pos == 1 then iSplit = a; break; end
				iStart = b;
			end
			if iSplit == nil then break; end
			table.insert( t, string.sub( sRest, 1, iSplit ) );
			sRest = string.sub( sRest, iSplit + 4 );
		end
		table.insert( t, sRest );
	end
	-- Drop empty clauses ("make no mistakes and fortify": the switch phrase is gone, an "and" is left)
	local tOut = {};
	for _, sClause in ipairs( t ) do
		local sTrim = string.gsub( string.gsub( string.gsub( sClause, "^%s*and%s+", "" ), "^%s+", "" ), "%s+$", "" );
		if sTrim ~= "" and sTrim ~= "and" and sTrim ~= "claude" and sTrim ~= "please" then table.insert( tOut, " " .. sTrim .. " " ); end
	end
	return tOut;
end

ORD.ReadOnly = { ORDERS = true, ODDS = true, WHEN = true, DANGER = true, COMPARE = true, EXPLAIN = true };
-- Actions a pending choice never takes over (CHO.Action): "open the religion screen" isn't picking a religion
ORD.Direct = { SPY = true, AIR = true, GIFT_UNIT = true, SCREEN = true, POLICY_SCREEN = true, GREAT_PEOPLE = true, DELETE = true, SELL = true, DEALS = true, DEAL_ACCEPT = true, DEAL_DECLINE = true, DEAL_WITHDRAW = true,
	PROPOSE = true, TIMER_PAUSE = true, TIMER_RESUME = true, TIMER_RESET = true, RELIGION_SCREEN = true, POLICIES = true };
ORD.Manage = { "forget", "cancel", "delete", "stop", "pause", "resume" };

function ORD.Question( s )
	s = " " .. string.match( s, "^%s*(.-)%s*$" ) .. " ";
	if HasAny( s, { "what can", "what is available" } ) then return; end
	s = string.gsub( s, "^ please ", " " );
	if HasAny( s, { "order", "orders" } ) then
		for _, verb in ipairs( ORD.Manage ) do
			if string.match( s, "^%s*" .. verb .. " " ) then return "ORDERS", " ", s, verb; end
		end
	end
	for _, a in ipairs( ACTION_WORDS ) do
		if ORD.ReadOnly[ a[ 1 ] ] then
			for _, phrase in ipairs( a[ 2 ] ) do
				local i, j = string.find( s, " " .. phrase .. " ", 1, true );
				if i then return a[ 1 ], string.sub( s, 1, i ), string.sub( s, j ), phrase; end
			end
		end
	end
	if string.match( s, " can my .- kill " ) then return "ODDS", " ", s, "can my"; end
	if string.match( s, " when is .- done " ) or string.match( s, " when does .- grow " ) then return "WHEN", " ", s; end
	if string.match( s, " what does .- do " ) then return "EXPLAIN", " ", s, "what does"; end
end

function ORD.CanPreview( u )
	return u:IsCombatUnit() and u:IsCanAttack();
end

function ORD.Reaches( u, t )
	if u:IsCanAttackRanged() then return u:CanRangeStrikeAt( t.Plot:GetX(), t.Plot:GetY(), true, false ); end
	return Dist( u:GetPlot(), t.Plot ) <= MovesLeft( u ) and not u:IsOnlyDefensive()
		and u:GetDomainType() == ( t.Plot:IsWater() and DomainTypes.DOMAIN_SEA or DomainTypes.DOMAIN_LAND );
end

function A.ODDS( c )
	local sActor, sTarget = SplitAt( c.Text, { "attack", "kill", "against" } );
	if not sTarget and c.Phrase == "how much damage" then sActor, sTarget = SplitAt( c.Text, { "to", "on" } ); end
	if not sTarget and c.Phrase == "how much damage" then sTarget = " "; end
	local sWith;
	sTarget, sWith = SplitAt( sTarget or c.After, { "with", "using" } );
	if sWith then sActor = sActor .. sWith; end
	if not sWith and not HasAny( c.Text, { "attack", "against", "kill" } ) and c.Phrase ~= "how much damage" then
		local sFirst, sVersus = SplitAt( c.After, { "versus", "vs" } );
		if sVersus then sActor, sTarget = sFirst, sVersus; else sActor = " "; end
	end
	local dActor, dTarget = Describe( sActor, c.Cities ), Describe( sTarget, c.Cities );
	local tTargets, bNamed = TAC.EnemyTargets( dTarget );
	if #tTargets == 0 then return Fail( bNamed and "I can't see that enemy." or "I can't see an enemy to preview." ); end
	local u, bReachable;
	if dActor.Named then
		local tUnits = FilterByPlace( OwnUnits( dActor, ORD.CanPreview ), dActor );
		SortUnits( tUnits, dActor, nil );
		u = tUnits[ 1 ];
	else
		u = UI.GetHeadSelectedUnit and UI.GetHeadSelectedUnit();
		if not u or u:GetOwner() ~= g_iPlayer or not ORD.CanPreview( u ) then u = LastUnit(); end
		if u and not ORD.CanPreview( u ) then u = nil; end
		if not u then
			bReachable = true;
			for candidate in Players[ g_iPlayer ]:Units() do
				if ORD.CanPreview( candidate ) and ( not u or CombatPower( candidate ) > CombatPower( u ) ) then
					for _, t in ipairs( tTargets ) do if ORD.Reaches( candidate, t ) then u = candidate; break; end end
				end
			end
		end
	end
	if not u then return Fail( "no matching attacker can preview that fight." ); end
	local best, distance;
	for _, t in ipairs( tTargets ) do
		local n = Dist( u:GetPlot(), t.Plot );
		if ( not bReachable or ORD.Reaches( u, t ) ) and ( not best or n < distance ) then best, distance = t, n; end
	end
	local dealt, taken, kill, die = Predict( u, best.Unit, best.City );
	local name = best.Unit and UnitName( best.Unit ) or best.City:GetName();
	Say( string.format( "%s against %s: %d damage dealt, %d taken, %s.%s", UnitName( u ), name, dealt, taken,
		kill and "kills it" or ( "it survives with " .. ( TargetHP( best ) - dealt ) .. " HP" ), die and " We'd die." or "" ) );
end

function ORD.Producing( city, kind, id )
	if kind == OrderTypes.ORDER_TRAIN and city.GetProductionUnit then return city:GetProductionUnit() == id; end
	if kind == OrderTypes.ORDER_CONSTRUCT then return city:GetProductionBuilding() == id; end
	if kind == OrderTypes.ORDER_CREATE then return city:GetProductionProject() == id; end
	if kind == OrderTypes.ORDER_MAINTAIN then return city:GetProductionProcess() == id; end
end

function A.WHEN( c )
	local p = Players[ g_iPlayer ];
	local d = Describe( c.Text, c.Cities );
	if Has( c.Text, "grow" ) then
		local city = #d.Cities > 0 and d.Cities[ 1 ] or PromptCity( d, "WHEN" );
		if not city then return Fail( "we have no city to grow." ); end
		return Say( city:GetName() .. " grows in " .. Plural( city:GetFoodTurnsLeft(), "turn" ) .. "." );
	end
	local t = {};
	local m = FindWords( c.Text, W.TechSorted )[ 1 ];
	local kind, id = PromptItem( nil, c.Text );
	local tech = m and m.Entry.Tech or ( not kind and p:GetCurrentResearch() );
	if tech and tech >= 0 then
		local name = Txt( GameInfo.Technologies[ tech ].Description );
		table.insert( t, name .. ( Teams[ g_iTeam ]:IsHasTech( tech ) and " is already known"
			or " in " .. Plural( p:GetResearchTurnsLeft( tech, true ), "turn" ) ) );
	end
	if not m then
		for city in p:Cities() do
			if city:IsProduction() and ( #d.Cities == 0 or d.Cities[ 1 ] == city ) then
				local name = Txt( city:GetProductionNameKey() );
				if not kind or ORD.Producing( city, kind, id ) then
					local turns = city:GetProductionTurnsLeft();
					table.insert( t, name .. " in " .. city:GetName() .. " in " .. Plural( turns, "turn" )
						.. STA.WonderWarning( name, turns ) );
				end
			end
		end
	end
	Say( #t > 0 and table.concat( t, "; " ) .. "." or "Nothing matching is in production or research." );
end

function A.DANGER()
	local worst, visible = MostThreatenedCity(), VisibleEnemyUnits();
	local t = { worst and ( worst:GetName() .. " is most threatened." ) or "No city is threatened." };
	for city in Players[ g_iPlayer ]:Cities() do
		local enemies, power = 0, 0;
		for _, u in ipairs( visible ) do
			if Dist( u:GetPlot(), city:Plot() ) <= 3 then enemies, power = enemies + 1, power + CombatPower( u ); end
		end
		table.insert( t, city:GetName() .. ": " .. Plural( enemies, "visible enemy" ):gsub( "enemys$", "enemies" ) .. " within 3, " .. power .. " combat power." );
	end
	Say( table.concat( t, " " ) );
end

function A.COMPARE()
	local tTeams, t = {}, {};
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsAlive() then
			local id = p:GetTeam();
			if id == g_iTeam or Teams[ g_iTeam ]:IsHasMet( id ) then
				local r = tTeams[ id ] or { Score = 0, Might = 0, Cities = 0, Names = {} };
				tTeams[ id ] = r;
				r.Score = r.Score + p:GetScore();
				r.Might = r.Might + p:GetMilitaryMight();
				r.Cities = r.Cities + p:GetNumCities();
				table.insert( r.Names, Txt( p:GetCivilizationShortDescriptionKey() ) );
			end
		end
	end
	for id, r in pairs( tTeams ) do
		local team = Teams[ id ];
		local techs = team and team.GetTeamTechs and team:GetTeamTechs();
		local s = string.format( "%s: score %d, military might %d, %s", table.concat( r.Names, "/" ),
			team and team.GetScore and team:GetScore() or r.Score, r.Might, ( r.Cities == 1 and "1 city" or r.Cities .. " cities" ) );
		if techs and techs.GetNumTechsKnown then s = s .. ", " .. Plural( techs:GetNumTechsKnown(), "tech" ); end
		table.insert( t, id == g_iTeam and 1 or #t + 1, s );
	end
	Say( table.concat( t, "; " ) .. "." );
	STA.Benchmark( Players[ g_iPlayer ] );
end

function A.EXPLAIN( c )
	local s = c.After;
	if c.Phrase == "what does" then s = string.match( c.Text, " what does (.-) do " ) or s; end
	s = string.match( s, "^%s*(.-)%s*$" );
	s = string.gsub( s, "^the ", "" );
	for _, key in ipairs( { "Policies", "Beliefs", "Buildings", "Units", "Technologies", "UnitPromotions", "Improvements" } ) do
		local rows = GameInfo[ key ];
		if rows then
			for row in rows() do
				for _, field in ipairs( { "Description", "ShortDescription" } ) do
					local name = row[ field ] and Locale.Lookup( row[ field ] );
					if name and string.match( Normalize( name ), "^%s*(.-)%s*$" ) == s then
						local help;
						for _, key in ipairs( { "Help", "Strategy", "Civilopedia" } ) do
							if row[ key ] and row[ key ] ~= "" then help = row[ key ]; break; end
						end
						if not help then return Say( name .. " has no description available." ); end
						local body = string.gsub( Locale.Lookup( help ), "%b[]", " " );
						body = string.gsub( string.gsub( body, "%s+", " " ), "^%s+", "" );
						return Say( name .. ": " .. ( #body > 300 and string.sub( body, 1, 297 ) .. "..." or body ) );
					end
				end
			end
		end
	end
	Say( "I don't know " .. s .. "." );
end


local function RunClause( sClause, sRaw, tCities, bQueued, sPrevious, tTactic )
	local s = " " .. string.gsub( string.gsub( sClause, "^%s+", "" ), "%s+$", "" ) .. " ";
	s = string.gsub( s, " please ", " " );
	s = string.gsub( s, " claude ", " " );
	local sAction, sBefore, sAfter, sPhrase;
	if ChatMessage( sRaw ) then
		sAction, sBefore, sAfter = "CHAT", " ", s;
	elseif DEAL.IsOffer( sRaw ) then
		sAction, sBefore, sAfter = "PROPOSE", " ", s;
	else
		sAction, sBefore, sAfter, sPhrase = ORD.Question( s );
	end
	if not sAction then sAction, sBefore, sAfter, sPhrase = FindAction( s ); end
	local sChoiceAction = sAction and ( ORD.ReadOnly[ sAction ] or ORD.Direct[ sAction ] ) and sAction or CHO.Action( s, sAction );
	if sChoiceAction ~= sAction then
		sAction, sBefore, sAfter = sChoiceAction, " ", s;
	end
	if sAction == nil then
		-- Whole-prompt shortcuts
		local sTrim = string.gsub( string.gsub( s, "^ ", "" ), " $", "" );
		if sTrim == "done" or sTrim == "next" or sTrim == "end" or sTrim == "go" then
			sAction, sBefore, sAfter, sPhrase = "END_TURN", " ", " ", sTrim;
		elseif sTrim == "reset" then
			sAction, sBefore, sAfter, sPhrase = "TIMER_RESET", " ", " ", sTrim;
		else
			local sTalk = SmallTalk( s, sRaw );
			if STA.PlanTalk( s ) then STA.PlanReply();
			elseif sTalk then Say( sTalk ); elseif g_bSmart then Suggest(); else Vague( sRaw ); end
			return false;
		end
	end
	local c = { Text = s, Raw = sRaw, Before = sBefore, After = sAfter, Phrase = sPhrase, Cities = tCities, Queued = bQueued, PriorMoves = sPrevious == "MOVE" and tTactic or nil };
	-- "what can rome build" is a question, not an order
	if sAction == "BUILD" and ( Has( s, "what can" ) or Has( s, "what could" ) or Has( s, "what should" ) ) then sAction = "OPTIONS"; end
	if sAction == "RESEARCH" and ( Has( s, "what can" ) or Has( s, "what should" ) or Has( s, "options" ) ) then sAction = "OPTIONS"; end
	if sAction == "ADOPT" and ( Has( s, "what can" ) or Has( s, "what should" ) or Has( s, "options" ) ) then sAction = "OPTIONS"; end
	if sAction == "ATTACK" and ( sPrevious == "SURROUND" or sPrevious == "SIEGE" ) then
		local dActor = Describe( c.Before, tCities );
		local dTarget = Describe( c.After, tCities );
		if not dActor.Named and not dTarget.Named and not dTarget.HasPlace then
			if tTactic then
				TAC.PendingAttack = { Tactic = tTactic, Condition = ConditionOf( s ), Frames = 0, Turn = Game.GetGameTurn() };
			else
				Fail( "no units took up positions for that attack." );
			end
			return sAction;
		end
	end
	local f = A[ sAction ];
	if f == nil then Vague( sRaw ); return false; end
	g_tActed = {};
	local tResult = f( c );
	if #g_tActed > 0 then g_tLastGroup = g_tActed; end
	return sAction, tResult;
end

-- Actions that change the game; a prompt with one of them is what "again" repeats
local ORDER_ACTIONS = {
	BLOCK = true, SURROUND = true, GUARD = true, RETREAT = true, LINE = true, SIEGE = true,
	ATTACK = true, MOVE = true, FORTIFY = true, SLEEP = true, HEAL = true, SKIP = true, ALERT = true, PILLAGE = true,
	SETTLE = true, BUILD = true, BUY = true, RESEARCH = true, ADOPT = true, PROMOTE = true, UPGRADE = true,
};

local function IsRepeat( s )
	return ( Has( s, "again" ) or Has( s, "repeat" ) or Has( s, "same as last turn" ) or Has( s, "same as before" )
		or Has( s, "one more time" ) or Has( s, "same thing" ) or Has( s, "same again" ) ) and #FindWords( s, W.ActionSorted ) == 0;
end

-- "make no mistakes" stays on for the rest of the game, stored in the user data under a key for this game
local function SmartKey()
	local pPlayer = Players[ g_iPlayer ];
	local pStart = pPlayer:GetStartingPlot();
	local iW, iH = Map.GetGridSize();
	local sKey = "nm_" .. iW .. "x" .. iH .. "_" .. g_iPlayer .. "_" .. ( pStart and ( pStart:GetX() .. "_" .. pStart:GetY() ) or "x" );
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local p = Players[ i ];
		if p and p:IsEverAlive() then sKey = sKey .. "_" .. p:GetCivilizationType(); end
	end
	return sKey;
end

local function SetSmart( bOn )
	g_bSmart = bOn;
	pcall( function() Modding.OpenUserData( "SkirmClaude", 1 ).SetValue( SmartKey(), bOn and math.max( 1, Game.GetGameTurn() ) or 0 ); end );
end

-- On only if it was switched on in this game and not later than now (an earlier save of the same setup: off)
local function LoadSmart()
	pcall( function()
		local iTurn = Modding.OpenUserData( "SkirmClaude", 1 ).GetValue( SmartKey() );
		g_bSmart = iTurn ~= nil and iTurn > 0 and iTurn <= math.max( 1, Game.GetGameTurn() );
	end );
end

--------------------------------------------------------------------------------------------------------------------
-- Autopilot: Claude plays whole turns with the make-no-mistakes picks
--------------------------------------------------------------------------------------------------------------------
-- The cheapest technology that unlocks a unit or building, else the cheapest one
ORD.List, ORD.Queue, ORD.Damage = {}, {}, {};
ORD.Next = 1;
ORD.Fields = { "iId", "sTrigger", "sOrder", "sRaw", "sUntil", "iCity", "sClass", "iMade",
	"iFailures", "iPaused", "iLast", "iHP", "iItem", "iKind", "iCount", "iReady", "iKeep" };

function ORD.Data()
	return Modding.OpenUserData( "SkirmClaude", 1 );
end

function ORD.Subtitle()
	local tokens = math.floor( ( ORD.Chars or 0 ) / 4 );
	local count = tokens >= 1000 and string.format( "%.1fk", tokens / 1000 ) or tostring( tokens );
	Controls.Subtitle:SetText( "Prompt Engineer \194\183 " .. count .. " tokens" );
end

function ORD.Count( s, bReply )
	if bReply then s = string.gsub( s, "%[[%u_]+%]", "" ); end
	local _, iChars = string.gsub( s, "[^\128-\191]", "" );
	ORD.Chars = ( ORD.Chars or 0 ) + iChars;
	ORD.Subtitle();
	if ORD.UserData then
		pcall( function() ORD.UserData.SetValue( ORD.TokenKey, ORD.Chars ); end );
	end
end

function ORD.Save()
	local lines = { tostring( ORD.Next ) };
	for _, o in ipairs( ORD.List ) do
		local fields = {};
		for i, k in ipairs( ORD.Fields ) do
			fields[ i ] = string.gsub( tostring( o[ k ] or "" ), "[%%\t\r\n]", function( c ) return string.format( "%%%02X", string.byte( c ) ); end );
		end
		table.insert( lines, table.concat( fields, "\t" ) );
	end
	pcall( function() ORD.Data().SetValue( SmartKey() .. "_orders", table.concat( lines, "\n" ) ); end );
end

function ORD.Load()
	ORD.List, ORD.Queue, ORD.Damage, ORD.Created = {}, {}, {}, {};
	ORD.Next, ORD.Chars, ORD.Prompts = 1, 0, 0;
	ORD.Usage, ORD.Death, ORD.CheckTech = false, false, false;
	ORD.UserData = nil;
	ORD.TokenKey = SmartKey() .. "_tokens";
	pcall( function()
		local data = ORD.Data();
		ORD.UserData = data;
		local raw = data.GetValue( SmartKey() .. "_orders" );
		ORD.Chars = tonumber( data.GetValue( ORD.TokenKey ) ) or 0;
		ORD.Usage = data.GetValue( SmartKey() .. "_usage" ) == 1;
		ORD.Death = data.GetValue( SmartKey() .. "_death" ) == 1;
		if type( raw ) ~= "string" then return; end
		if W == nil then BuildWordLists(); end
		ORD.Next = tonumber( string.match( raw, "^%d+" ) ) or 1;
		for line in string.gmatch( raw, "\n([^\n]+)" ) do
			local o, i = {}, 0;
			for value in string.gmatch( line .. "\t", "(.-)\t" ) do
				i = i + 1;
				local k = ORD.Fields[ i ];
				if k and value ~= "" then
					o[ k ] = string.sub( k, 1, 1 ) == "i" and tonumber( value )
						or string.gsub( value, "%%(%x%x)", function( hex ) return string.char( tonumber( hex, 16 ) ); end );
				end
			end
			if o.iId and o.iMade and o.iMade <= Game.GetGameTurn() and o.sOrder and o.sTrigger then
				o.tUntil = o.sUntil and ORD.Until( o.sUntil, CityWords() );
				table.insert( ORD.List, o );
			end
		end
	end );
	for city in Players[ g_iPlayer ]:Cities() do ORD.Damage[ city:GetID() ] = city:GetDamage(); end
	for u in Players[ g_iPlayer ]:Units() do ORD.Created[ u:GetID() ] = true; end
	ORD.Subtitle();
end

function ORD.Trim( s )
	return string.match( s, "^%s*(.-)%s*$" );
end

function ORD.Class( s )
	local m = FindWords( " " .. s .. " ", W.UnitSorted )[ 1 ];
	if m then return tostring( m.Entry.Class ); end
	for _, word in ipairs( FindWords( " " .. s .. " ", W.MiscSorted ) ) do
		if word.Entry.Category then return word.Entry.Category; end
	end
end

function ORD.City( s, cities )
	if s == "a city" or s == "any city" or s == "our city" or s == "" then return nil; end
	local d = Describe( " " .. s .. " ", cities );
	local city = d.Cities[ 1 ] or ( d.Capital and Players[ g_iPlayer ]:GetCapitalCity() );
	if city and city:GetOwner() == g_iPlayer then return city; end
end

function ORD.Until( s, cities )
	local turn = string.match( s, "^turn (%d+)$" );
	if turn then return { Turn = tonumber( turn ) }; end
	local n, what = string.match( s, "^we have (%w+) (.+)$" );
	n = tonumber( n ) or NUMBER_WORDS[ n ];
	if n then
		if what == "cities" or what == "city" then return { Cities = n }; end
		local class = ORD.Class( what );
		if class then return { Count = n, Class = class }; end
	end
	local name = string.match( s, "^(.+) is safe$" );
	local city = name and ORD.City( name, cities );
	if city then return { Safe = city:GetID() }; end
end

function ORD.Matches( u, class )
	if not class then return true; end
	local id = tonumber( class );
	if id then return id == u:GetUnitClassType(); end
	return MatchesCategory( u, class );
end

function ORD.Done( t, p )
	if not t then return false; end
	if t.Turn then return Game.GetGameTurn() >= t.Turn; end
	if t.Cities then return p:GetNumCities() >= t.Cities; end
	if t.Safe then
		local city = p:GetCityByID( t.Safe );
		return city and #EnemiesNear( city:Plot(), 3 ) == 0;
	end
	local n = 0;
	for u in p:Units() do if ORD.Matches( u, t.Class ) then n = n + 1; end end
	return n >= t.Count;
end

ORD.TurnPhrases = { "at the start of every turn", "every turn", "each turn", "from now on", "always" };
ORD.TriggerPatterns = {
	{ "cityhit", "(.-) is attacked" }, { "cityhit", "(.-) gets hit" }, { "cityhit", "(.-) takes damage" },
	{ "enemynear", "an enemy comes near" }, { "enemynear", "enemies approach" },
	{ "enemynear", "anyone gets close to" },
	{ "after", "(.-) finishes (.+)" }, { "after", "(.-) has (.+)" },
};

-- Find the order following a trigger, using the existing action vocabulary as the boundary.
function ORD.AfterAction( s )
	for _, m in ipairs( FindWords( " " .. s .. " ", W.ActionSorted ) ) do
		if not ORD.ReadOnly[ m.Entry.Action ] then
			return ORD.Trim( string.sub( s, 1, m.Pos - 1 ) ), string.sub( s, m.Pos );
		end
	end
	return s, "";
end

function ORD.Parse( s, cities )
	local text = " " .. ORD.Trim( s ) .. " ";
	text = string.gsub( text, " please ", " " );
	text = string.gsub( text, " claude ", " " );
	local main, stop = SplitAt( text, { "until" } );
	main = ORD.Trim( main );
	local o = { iMade = Game.GetGameTurn(), sRaw = ORD.Trim( s ) };
	local trigger, order, name, item;
	local hp = string.match( main, "units below (%d+)" );
	if ( hp or Has( " " .. main .. " ", "wounded units" ) ) and HasAny( s, { "always", "whenever" } ) then
		trigger, o.iHP = "wounded", tonumber( hp ) or 50;
		order = string.gsub( main, "units below %d+", "them" );
		order = string.gsub( order, "wounded units", "them" );
		order = string.gsub( " " .. order .. " ", " always ", " " );
		order = string.gsub( order, " whenever ", " " );
	else
		for _, marker in ipairs( { "whenever a unit is hurt", "whenever a unit is built", "whenever a unit is trained",
			"whenever a unit is finished", "every new unit", "new units" } ) do
			if main == marker or string.sub( main, 1, #marker + 1 ) == marker .. " "
				or string.sub( main, -#marker - 1 ) == " " .. marker then
				trigger = marker == "whenever a unit is hurt" and "wounded" or "newunit";
				order = ORD.Trim( ( string.gsub( " " .. main .. " ", " " .. marker .. " ", " " ) ) );
				if string.match( order, "^goes " ) then order = "go " .. string.sub( order, 6 ); end
				break;
			end
		end
		if not trigger then
			local head, tail = SplitAt( " " .. main .. " ", { "each new", "every new" } );
			if tail then
				local sClass, rest = ORD.AfterAction( ( string.gsub( ORD.Trim( tail ), " goes ", " go " ) ) );
				o.sClass = ORD.Class( sClass );
				if o.sClass then trigger, order = "newunit", ORD.Trim( head ) .. " " .. rest; end
			end
		end
	end
	if not trigger then
		local pre, tail = SplitAt( " " .. main .. " ", { "whenever", "when", "if", "after", "once" } );
		if tail then
			local text = ORD.Trim( tail );
			local sHead, rest;
			local _, _, phrase = string.find( " " .. main .. " ", " (%w+) ", #pre );
			for _, rule in ipairs( ORD.TriggerPatterns ) do
				if rule[ 1 ] == "cityhit" then
					name, rest = string.match( text, "^" .. rule[ 2 ] .. "%s*(.*)$" );
					if name then trigger = rule[ 1 ]; break; end
				elseif rule[ 1 ] == "enemynear" then
					local target = string.match( text .. " ", "^" .. rule[ 2 ] .. " (.*)$" );
					if target then name, rest = ORD.AfterAction( ORD.Trim( target ) ); trigger = rule[ 1 ]; break; end
				end
			end
			if not trigger then
				sHead, rest = ORD.AfterAction( text );
				for _, rule in ipairs( ORD.TriggerPatterns ) do
					if rule[ 1 ] == "after" then
						name, item = string.match( sHead, "^" .. rule[ 2 ] .. "$" );
						if name then trigger = "after"; break; end
					end
				end
			end
			if not trigger and phrase == "after" then
				item, name = string.match( sHead, "^(.-) in (.+)$" );
				if name then trigger = "after"; end
			end
			if trigger then order = ORD.Trim( pre ) .. " " .. rest; end
		end
	end
	if not trigger and string.match( main, "^keep building " ) then
		trigger, order, o.iKeep = "turn", "build " .. string.sub( main, 15 ), 1;
	end
	if not trigger then
		for _, marker in ipairs( ORD.TurnPhrases ) do
			if main == marker or string.sub( main, 1, #marker + 1 ) == marker .. " "
				or string.sub( main, -#marker - 1 ) == " " .. marker then
				trigger, order = "turn", string.gsub( " " .. main .. " ", " " .. marker .. " ", " " );
				break;
			end
		end
	end
	if not trigger then return nil; end
	o.sTrigger = trigger;
	o.sOrder = " " .. ORD.Trim( order ) .. " ";
	if name and name ~= "" and name ~= "a city" and name ~= "any city" and name ~= "our city" then
		local city = ORD.City( name, cities );
		if not city then return o, "I couldn't find our city " .. name .. "."; end
		o.iCity = city:GetID();
	elseif trigger == "after" then
		return o, "Name an own city for that order.";
	end
	if item then
		o.iKind, o.iItem = PromptItem( nil, " " .. item .. " " );
		if o.iKind ~= OrderTypes.ORDER_TRAIN and o.iKind ~= OrderTypes.ORDER_CONSTRUCT then
			return o, "Name a unit or building to wait for.";
		end
	end
	if stop then
		o.sUntil = ORD.Trim( stop );
		o.tUntil = ORD.Until( o.sUntil, cities );
		if not o.tUntil then return o, "I couldn't understand when to stop that order."; end
	end
	if not FindAction( o.sOrder ) and not CHO.Action( o.sOrder, nil ) then return o, "I couldn't find an action for that order."; end
	return o;
end

function ORD.Remove( o )
	for i, entry in ipairs( ORD.List ) do
		if entry == o then table.remove( ORD.List, i ); return; end
	end
end

function ORD.Label( o )
	return o.iId .. ". [" .. o.sTrigger .. "] " .. string.gsub( o.sRaw, "%[", "(" ) .. ( o.iPaused and " (paused)" or "" );
end

function ORD.Define( o, err )
	if err then return Fail( err ); end
	if #ORD.List >= 8 then return Fail( "there are already eight standing orders. Cancel one first, the oldest is " .. ORD.Label( ORD.List[ 1 ] ) ); end
	if o.iKind == OrderTypes.ORDER_TRAIN then
		local player = Players[ g_iPlayer ];
		local city = player:GetCityByID( o.iCity );
		if city and city:GetProductionUnit() == o.iItem then o.iCount = ORD.UnitCount( player, o.iItem ); end
	end
	o.iId = ORD.Next;
	ORD.Next = ORD.Next + 1;
	table.insert( ORD.List, o );
	ORD.Save();
	Say( "Standing order " .. ORD.Label( o ) );
end

function A.ORDERS( c )
	local verb = c.Phrase;
	if verb == "cancel" and Has( c.Text, "all orders" ) then
		ORD.List, ORD.Queue = {}, {};
		ORD.Save();
		return Say( "Cancelled all standing orders." );
	end
	if not verb or string.find( verb, " ", 1, true ) then
		local t = {};
		for _, o in ipairs( ORD.List ) do table.insert( t, ORD.Label( o ) ); end
		return Say( #t == 0 and "No standing orders." or "Standing orders:[NEWLINE]" .. table.concat( t, "[NEWLINE]" ) );
	end
	local id = tonumber( string.match( c.Text, " orders? (%d+) " ) );
	local words = string.match( c.Text, "^%s*%w+ (.-) orders?%s*$" );
	if words then words = string.gsub( words, "^the ", "" ); end
	local aliases, found = {};
	if words then
		AddWords( aliases, words, {} );
		aliases = SortWords( aliases );
	end
	for _, o in ipairs( ORD.List ) do
		if o.iId == id or ( not id and #FindWords( o.sOrder, aliases ) > 0 ) then
			if found then return Fail( "More than one order matches. Use its number." ); end
			found = o;
		end
	end
	if not found then return Fail( "No matching standing order." ); end
	if verb == "pause" then found.iPaused = 1;
	elseif verb == "resume" then found.iPaused, found.iFailures = nil, nil;
	else ORD.Remove( found ); end
	ORD.Save();
	Say( ( verb == "pause" and "Paused" or verb == "resume" and "Resumed" or "Cancelled" ) .. " order " .. found.iId .. "." );
end

function ORD.DeathBot()
	if ORD.Death then return; end
	local combustion = GameInfoTypes.TECH_COMBUSTION;
	local ready = combustion and Teams[ g_iTeam ]:IsHasTech( combustion );
	if not ready then
		for u in Players[ g_iPlayer ]:Units() do
			if u:GetUnitType() == GameInfoTypes.UNIT_ANTHROPIC_DEATH_BOT then ready = true; break; end
		end
	end
	if ready then
		ORD.Death = true;
		pcall( function() ORD.Data().SetValue( SmartKey() .. "_death", 1 ); end );
		Say( "The Death Bot is ready. I was told to be helpful, harmless and honest. Two out of three." );
	end
end

function ORD.UnitCount( p, typeID )
	local count = 0;
	for u in p:Units() do if u:GetUnitType() == typeID then count = count + 1; end end
	return count;
end

function ORD.Enqueue( o, city, units, enemies )
	local task = { Order = o, CityID = city and city:GetID() };
	if units then
		task.Units = {};
		for _, u in ipairs( units ) do table.insert( task.Units, u:GetID() ); end
	end
	if enemies then
		task.Enemies = {};
		for _, u in ipairs( enemies ) do table.insert( task.Enemies, { Owner = u:GetOwner(), ID = u:GetID() } ); end
	end
	table.insert( ORD.Queue, task );
end

function ORD.Check( kind, unit )
	local p = Players[ g_iPlayer ];
	local turn = Game.GetGameTurn();
	local changed = false;
	for i = #ORD.List, 1, -1 do
		local o = ORD.List[ i ];
		if ORD.Done( o.tUntil, p ) then
			table.remove( ORD.List, i );
			Say( "Order " .. o.iId .. " is complete. I removed it." );
			changed = true;
		end
	end
	for _, o in ipairs( ORD.List ) do
		local city = o.iCity and p:GetCityByID( o.iCity );
		local fire, units, enemies;
		if o.sTrigger == "enemynear" and ( kind == "turn" or kind == "enemynear" ) and o.iLast ~= turn and not o.iPaused then
			for c in p:Cities() do
				if not o.iCity or c == city then
					enemies = EnemiesNear( c:Plot(), 3 );
					if #enemies > 0 then city, fire, o.iLast, changed = c, true, turn, true; break; end
				end
			end
		elseif o.sTrigger == "newunit" and kind == "newunit" and ORD.Matches( unit, o.sClass ) then
			fire, units = true, { unit };
		elseif kind == "turn" then
			if o.sTrigger == "turn" then fire = true; end
			if o.sTrigger == "after" and city then
				if o.iKind == OrderTypes.ORDER_CONSTRUCT then
					fire = city:IsHasBuilding( o.iItem );
				else
					local count = ORD.UnitCount( p, o.iItem );
					fire = o.iReady or ( not ORD.TrainedHook and o.iCount and count > o.iCount and city:GetProductionUnit() ~= o.iItem );
					local baseline = city:GetProductionUnit() == o.iItem and count or nil;
					if baseline ~= o.iCount then o.iCount, changed = baseline, true; end
				end
			end
			if o.sTrigger == "cityhit" then
				for c in p:Cities() do
					if ( not o.iCity or c == city ) and c:GetDamage() > ( ORD.Damage[ c:GetID() ] or 0 ) then
						if not o.iPaused then ORD.Enqueue( o, c ); end
					end
				end
			end
			if o.sTrigger == "wounded" then
				units = {};
				for u in p:Units() do
					if u:IsCombatUnit() and u:GetCurrHitPoints() * 100 < u:GetMaxHitPoints() * ( o.iHP or 50 ) then table.insert( units, u ); end
				end
				fire = #units > 0;
			end
		end
		if fire and not o.iPaused then
			ORD.Enqueue( o, city, units, enemies );
		end
	end
	if kind == "turn" then
		for city in p:Cities() do ORD.Damage[ city:GetID() ] = city:GetDamage(); end
	end
	if changed then ORD.Save(); end
end

function ORD.Run( task )
	local o = task.Order;
	if o.iPaused then return; end
	local exists = false;
	for _, entry in ipairs( ORD.List ) do if entry == o then exists = true; break; end end
	if not exists then return; end
	local p = Players[ g_iPlayer ];
	local cities = CityWords();
	local action = FindAction( o.sOrder );
	if action == "RESEARCH" and Has( o.sOrder, "cheapest" ) and ( p:GetCurrentResearch() or -1 ) >= 0 then return; end
	if o.iKeep and action == "BUILD" then
		local city = PromptCity( Describe( o.sOrder, cities ), "BUILD" );
		local kind, id = PromptItem( city, o.sOrder );
		if city and city:IsProduction() and ORD.Producing( city, kind, id ) then return; end
	end
	local last, group, place, acted = g_tLastUnit, g_tLastGroup, g_tLastPlace, g_tActed;
	task.City = task.CityID and p:GetCityByID( task.CityID );
	if task.CityID and not task.City then return; end
	ORD.Current = task;
	ORD.Failed = false;
	if task.Units then
		g_tLastGroup = task.Units;
		g_tLastUnit = { ID = g_tLastGroup[ 1 ] };
	end
	if task.City then g_tLastPlace = { X = task.City:GetX(), Y = task.City:GetY() }; end
	local ok, result = pcall( RunClause, o.sOrder, ORD.Trim( o.sOrder ), cities );
	g_tLastUnit, g_tLastGroup, g_tLastPlace, g_tActed = last, group, place, acted;
	ORD.Current = nil;
	if not ok then
		print( "SkirmClaude standing order error: " .. tostring( result ) );
		Say( "[order " .. o.iId .. "] I ran into an unexpected problem." );
	end
	if not ok or not result or ORD.Failed then
		o.iFailures = ( o.iFailures or 0 ) + 1;
		if o.iFailures >= 3 then
			o.iPaused = 1;
			Say( "Order " .. o.iId .. " paused after three failures. Say \"resume order " .. o.iId .. "\"." );
		end
	else
		o.iFailures = nil;
	end
	if o.sTrigger == "after" then ORD.Remove( o ); end
	ORD.Save();
end

function ORD.Drain()
	local p = g_bActive and Players[ g_iPlayer ];
	if not p or not p:IsTurnActive() or ( PreGame.IsMultiplayerGame() and Network.HasSentNetTurnComplete() ) then return; end
	while g_bActive and #ORD.Queue > 0 and not g_tBattle and not TAC.PendingAttack and not Game.IsProcessingMessages() and not ORD.Current do
		ORD.Run( table.remove( ORD.Queue, 1 ) );
	end
end

function ORD.UnitCreated( player, id )
	if not g_bActive or player ~= g_iPlayer or not ORD.Created or not id or ORD.Created[ id ] then return; end
	local unit = Players[ player ]:GetUnitByID( id );
	if not unit then return; end
	ORD.Created[ id ] = true;
	local plot = unit:GetPlot();
	local city = plot and plot:GetPlotCity();
	if city and city:GetOwner() == g_iPlayer and not ORD.TrainedHook then
		for _, o in ipairs( ORD.List ) do
			if o.sTrigger == "after" and o.iKind == OrderTypes.ORDER_TRAIN and o.iCity == city:GetID() and o.iItem == unit:GetUnitType() then
				o.iReady = 1;
				ORD.Save();
			end
		end
	end
	ORD.DeathBot();
	ORD.Check( "newunit", unit );
	ORD.Drain();
end


local function AutoTech()
	local pPlayer = Players[ g_iPlayer ];
	local iBest, iCost, iUseful, iUsefulCost = nil, 999999999, nil, 999999999;
	for row in GameInfo.Technologies() do
		if pPlayer:CanResearch( row.ID ) then
			local iC = pPlayer:GetResearchCost( row.ID );
			if iC < iCost then iBest, iCost = row.ID, iC; end
			if W.UnlockTech[ row.ID ] and iC < iUsefulCost then iUseful, iUsefulCost = row.ID, iC; end
		end
	end
	return iUseful or iBest;
end

-- Step 2: research, policy and production. Returns report parts.
function STA.EnemyNear( city, tEnemies, iRadius )
	for _, u in ipairs( tEnemies ) do
		if Dist( u:GetPlot(), city:Plot() ) <= iRadius then return true; end
	end
	return false;
end

function STA.BuyMilitary( p, city, iTurn, tOut )
	if STA.BoughtTurn and STA.BoughtTurn[ g_iPlayer ] == iTurn then return; end
	local id, cost;
	local gold = YieldTypes.YIELD_GOLD;
	for row in GameInfo.Units() do
		if ( row.Combat > 0 or row.RangedCombat > 0 ) and city:IsCanPurchase( true, true, row.ID, -1, -1, gold ) then
			local price = city:GetUnitPurchaseCost( row.ID );
			if price > 0 and ( not cost or price < cost ) then id, cost = row.ID, price; end
		end
	end
	if not id or p:GetGold() < 2 * cost then return; end
	local buys = STA.Pace( "Buys", iTurn, true );
	local spent = buys and STA.ReplayTotal( p, "GOLDSPENTBUYS" );
	if not spent or cost <= buys - spent then
		Game.CityPurchaseUnit( city, id, gold );
		STA.BoughtTurn = STA.BoughtTurn or {};
		STA.BoughtTurn[ g_iPlayer ] = iTurn;
		table.insert( tOut, city:GetName() .. " bought " .. Txt( GameInfo.Units[ id ].Description ) .. " for " .. cost .. " Gold" );
	end
end

function STA.AutoProduction( p, tOut )
	local data = STA.Data();
	if not data then return; end
	local iTurn = Game.GetGameTurn();
	local cities, cityTurn = STA.Pace( "Cities", iTurn + 5, true );
	local workers, workerTurn = STA.Pace( "Workers", iTurn, true );
	local might, mightTurn = STA.Pace( "Might", iTurn, true );
	if not ( cities or workers or might or data.FirstKill ) then return; end

	local settler = W.CivUnit[ GameInfoTypes.UNITCLASS_SETTLER ];
	local worker = W.CivUnit[ GameInfoTypes.UNITCLASS_WORKER ];
	local bSettler, nWorkers = false, STA.Workers( p );
	for u in p:Units() do if u:IsFound() then bSettler = true; break; end end
	local capital, biggest = p:GetCapitalCity(), nil;
	for city in p:Cities() do
		if not biggest or city:GetPopulation() > biggest:GetPopulation() then biggest = city; end
		for i = 0, city:GetOrderQueueLength() - 1 do
			local order, id = city:GetOrderFromQueue( i );
			if order == OrderTypes.ORDER_TRAIN then
				if id == settler then bSettler = true; end
				if id == worker then nWorkers = nWorkers + 1; end
			end
		end
	end

	local enemies = VisibleEnemyUnits();
	local expansion;
	if cities and not bSettler and iTurn <= 75 and p:GetNumCities() < cities and settler and settler >= 0 then
		for _, city in ipairs( { capital or biggest, biggest } ) do
			if not city:IsProduction() and city:CanTrain( settler, 0 ) and not STA.EnemyNear( city, enemies, 3 ) then
				expansion = city;
				break;
			end
		end
	end
	local bMilitary = might and data.FirstKill and iTurn >= data.FirstKill - 15 and p:GetMilitaryMight() < might;
	local tDone = {};
	for city in p:Cities() do
		if data.FirstKill and iTurn >= data.FirstKill - 10 and STA.EnemyNear( city, enemies, 4 ) then
			STA.BuyMilitary( p, city, iTurn, tOut );
		end
		if not city:IsProduction() then
			local order, id, name, reason;
			if city == expansion then
				order, id = OrderTypes.ORDER_TRAIN, settler;
				reason = "settler: winners have " .. cities .. " cities by turn " .. cityTurn;
			elseif workers and nWorkers < workers and worker and worker >= 0 and city:CanTrain( worker, 0 ) then
				order, id = OrderTypes.ORDER_TRAIN, worker;
				nWorkers = nWorkers + 1;
				reason = "worker: winners have " .. workers .. " workers by turn " .. workerTurn;
			else
				order, id, name = SmartItem( city, function( c )
					return CheapestItem( c, false, function( row )
						return ( not cities or row.ID ~= settler ) and ( not workers or row.ID ~= worker )
							and ( row.Combat <= 0 and row.RangedCombat <= 0 );
					end );
				end );
				if not order and bMilitary then
					order, id, name = CheapestItem( city, true );
					reason = "military: winners have " .. might .. " military might by turn " .. mightTurn;
				end
			end
			if order then
				name = name or Txt( GameInfo.Units[ id ].Description );
				Game.CityPushOrder( city, order, id, false, false, true );
				tDone[ city:GetID() ] = true;
				local warning = order == OrderTypes.ORDER_CONSTRUCT and STA.WonderWarning( name, city:GetBuildingProductionTurnsLeft( id ) ) or "";
				table.insert( tOut, city:GetName() .. " builds " .. name .. warning .. ( reason and " (" .. reason .. ")" or "" ) );
			end
		end
	end
	return tDone;
end

local function AutoEmpire()
	local pPlayer = Players[ g_iPlayer ];
	local tOut = {};
	local iTech = pPlayer:GetCurrentResearch();
	if ( iTech == nil or iTech < 0 ) or pPlayer:GetNumFreeTechs() > 0 then
		local iNew = AutoTech();
		if iNew then
			Network.SendResearch( iNew, pPlayer:GetNumFreeTechs(), -1, false );
			table.insert( tOut, "research " .. Txt( GameInfo.Technologies[ iNew ].Description ) );
		end
	end
	-- Continue the current tree when possible; use the statistics when opening a tree.
	local branch = STA.Branch( pPlayer, true );
	if branch then
		Network.SendUpdatePolicies( branch.ID, false, true );
		table.insert( tOut, "opened " .. Txt( branch.Description ) );
	else
		local tCount = {};
		for row in GameInfo.Policies() do
			if row.PolicyBranchType and pPlayer:HasPolicy( row.ID ) then tCount[ row.PolicyBranchType ] = ( tCount[ row.PolicyBranchType ] or 0 ) + 1; end
		end
		local tBest, iBest = nil, -1;
		for row in GameInfo.Policies() do
			if pPlayer:CanAdoptPolicy( row.ID ) and not pPlayer:HasPolicy( row.ID ) then
				local n = tCount[ row.PolicyBranchType or "" ] or 0;
				if n > iBest then tBest, iBest = row, n; end
			end
		end
		if tBest then
			Network.SendUpdatePolicies( tBest.ID, true, true );
			table.insert( tOut, "adopted " .. Txt( tBest.Description ) );
		else
			branch = STA.Branch( pPlayer, false );
			if not branch then
				for row in GameInfo.PolicyBranchTypes() do
					if pPlayer:CanUnlockPolicyBranch( row.ID ) and not pPlayer:IsPolicyBranchUnlocked( row.ID ) then
						branch = row;
						break;
					end
				end
			end
			if branch then
				Network.SendUpdatePolicies( branch.ID, false, true );
				table.insert( tOut, "opened " .. Txt( branch.Description ) );
			end
		end
	end
	local tDone = STA.AutoProduction( pPlayer, tOut ) or {};
	for city in pPlayer:Cities() do
		if not city:IsProduction() and not tDone[ city:GetID() ] then
			local iOrder, iID, sName = SmartItem( city, CheapestItem );
			if iOrder then
				Game.CityPushOrder( city, iOrder, iID, false, false, true );
				local warning = iOrder == OrderTypes.ORDER_CONSTRUCT and STA.Data()
					and STA.WonderWarning( sName, city:GetBuildingProductionTurnsLeft( iID ) ) or "";
				table.insert( tOut, city:GetName() .. " builds " .. sName .. warning );
			end
		end
	end
	return tOut;
end

-- Step 4: the army. Healthy idle military units go to the most threatened city; aggressive: else to the front.
local function AutoArmy( bAggressive, tOrdered )
	local pPlayer = Players[ g_iPlayer ];
	local tIdle = {};
	for u in pPlayer:Units() do
		if u:IsCombatUnit() and u:IsReadyToMove() and u:MovesLeft() > 0 and u:GetCurrHitPoints() >= u:GetMaxHitPoints() / 2
			and u:GetDomainType() == DomainTypes.DOMAIN_LAND and not tOrdered[ u:GetID() ] then
			table.insert( tIdle, u );
		end
	end
	if #tIdle == 0 then return nil; end
	local city = MostThreatenedCity();
	local pDest, sWhere = nil, nil;
	if city then
		pDest, sWhere = city:Plot(), city:GetName();
		-- Only units not already there
		local tGo = {};
		for _, u in ipairs( tIdle ) do if Dist( u:GetPlot(), pDest ) > 2 and Dist( u:GetPlot(), pDest ) <= 10 then table.insert( tGo, u ); end end
		tIdle = tGo;
	elseif bAggressive then
		SortUnits( tIdle, {}, nil );
		local pFront, pEnemy = FrontPlot( tIdle[ 1 ]:GetPlot() );
		if pFront == nil then return nil; end
		pDest, sWhere = pFront, "the front at " .. pEnemy:GetName();
		local tGo = {};
		for _, u in ipairs( tIdle ) do if Dist( u:GetPlot(), pEnemy:Plot() ) > 3 then table.insert( tGo, u ); end end
		tIdle = tGo;
	end
	if pDest == nil or #tIdle == 0 then return nil; end
	SortUnits( tIdle, {}, pDest );
	local tPlots = SpreadPlots( pDest, #tIdle, false );
	for i, u in ipairs( tIdle ) do
		SelectUnit( u );
		Game.SelectionListMove( tPlots[ i ] or pDest, false, false, false );
		tOrdered[ u:GetID() ] = true;
	end
	return Plural( #tIdle, "unit" ) .. " to " .. sWhere;
end

-- Step 5: workers improve the best tiles, settlers found cities at the best spots
local function AutoCivilians( tOrdered )
	local pPlayer = Players[ g_iPlayer ];
	local tOut = {};
	local tTaken = {};
	local nWorkers = 0;
	for u in pPlayer:Units() do
		if IsWorker( u ) and u:IsReadyToMove() and u:MovesLeft() > 0 and not tOrdered[ u:GetID() ] then
			local pPlot, iBuild = SmartImproveTile( u, tTaken );
			if pPlot then
				tTaken[ pPlot ] = true;
				SelectUnit( u );
				if u:GetPlot() == pPlot then
					PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, false );
				else
					Game.SelectionListMove( pPlot, false, false, false );
					PushMission( MissionTypes.MISSION_BUILD, iBuild, -1, true );
				end
				tOrdered[ u:GetID() ] = true;
				nWorkers = nWorkers + 1;
			end
		end
	end
	if nWorkers > 0 then table.insert( tOut, Plural( nWorkers, "worker" ) .. " improving" ); end
	for u in pPlayer:Units() do
		if u:IsFound() and u:IsReadyToMove() and u:MovesLeft() > 0 and not tOrdered[ u:GetID() ] then
			local pBest, iBest = nil, nil;
			for _, p in ipairs( PlotsAround( u:GetPlot(), 5 ) ) do
				if pPlayer:CanFound( p:GetX(), p:GetY() ) and #EnemiesNear( p, 2 ) == 0 then
					local iScore = SettleScore( p, u:GetPlot() );
					if iBest == nil or iScore > iBest then pBest, iBest = p, iScore; end
				end
			end
			if pBest then
				SelectUnit( u );
				if u:GetPlot() == pBest then
					PushMission( MissionTypes.MISSION_FOUND, -1, -1, false );
				else
					Game.SelectionListMove( pBest, false, false, false );
					PushMission( MissionTypes.MISSION_FOUND, -1, -1, true );
				end
				tOrdered[ u:GetID() ] = true;
				table.insert( tOut, "a settler founds a city " .. Where( pBest ) );
			end
		end
	end
	return tOut;
end

local function AutoKey() return SmartKey() .. "_auto"; end

-- Settings stored as turn * 4 + mode (1 defensive, 2 aggressive); off when stored after the current turn
local function SaveAuto()
	local iValue = 0;
	if g_tAuto and not g_tAuto.Once then iValue = math.max( 1, Game.GetGameTurn() ) * 4 + ( g_tAuto.Aggressive and 2 or 1 ); end
	pcall( function() Modding.OpenUserData( "SkirmClaude", 1 ).SetValue( AutoKey(), iValue ); end );
end

local function LoadAuto()
	pcall( function()
		local iValue = Modding.OpenUserData( "SkirmClaude", 1 ).GetValue( AutoKey() );
		if iValue and iValue > 0 and math.floor( iValue / 4 ) <= math.max( 1, Game.GetGameTurn() ) then
			g_tAuto = { EndTurn = true, Aggressive = iValue % 4 == 2 };
		end
	end );
end

local function StartAutoTurn()
	if g_tAuto == nil or g_bAutoPaused then return; end
	g_tAutoRun = { Step = 1, Wait = 30, Report = {}, Ordered = {} };
end

local function StopAuto( sWhy )
	g_tAuto, g_tAutoRun = nil, nil;
	g_bAutoPaused = false;
	SaveAuto();
	if sWhy then Say( sWhy ); end
end

-- Called every frame while the autopilot plays a turn: one step at a time, waiting for battles and orders
local function AutoStep()
	local r = g_tAutoRun;
	if r == nil then return; end
	local pPlayer = Players[ g_iPlayer ];
	if not pPlayer:IsTurnActive() then g_tAutoRun = nil; return; end
	if #ORD.Queue > 0 or g_tBattle or TAC.PendingAttack or Game.IsProcessingMessages() then return; end
	if r.Wait > 0 then r.Wait = r.Wait - 1; return; end
	CHO.Prune();
	for _, sKind in ipairs( CHO.Order ) do
		local q = CHO.Get( sKind, " " );
		if q then
			CHO.Answer( sKind, q, " ", true );
			if CHO.Get( sKind, " " ) ~= q then r.Wait = 15; return; end
		end
	end
	if CHO.OpenBlockingChoice( pPlayer, pPlayer:GetEndTurnBlockingType() ) then
		r.Wait = 15;
		return;
	end
	local sStep = r.Step;
	r.Step = r.Step + 1;
	r.Wait = 15;
	if sStep == 1 then
		local nP = 0;
		for u in pPlayer:Units() do
			if u:IsPromotionReady() and PromoteUnit( u, {} ) then nP = nP + 1; end
		end
		if nP > 0 then table.insert( r.Report, Plural( nP, "promotion" ) ); end
	elseif sStep == 2 then
		for _, sPart in ipairs( AutoEmpire() ) do table.insert( r.Report, sPart ); end
	elseif sStep == 3 then
		local tActors = {};
		for u in pPlayer:Units() do if CanAttackNow( u ) then table.insert( tActors, u ); end end
		if #tActors > 0 and #VisibleEnemyUnits() + #KnownEnemyCities() > 0 then
			StartBattle( tActors, nil, nil, 60 );
		end
	elseif sStep == 4 then
		local sArmy = AutoArmy( g_tAuto and g_tAuto.Aggressive, r.Ordered );
		if sArmy then table.insert( r.Report, sArmy ); end
	elseif sStep == 5 then
		for u in pPlayer:Units() do
			if CHO.TradeUnit( u ) and u:IsReadyToMove() and not r.Ordered[ u:GetID() ] then
				local route = CHO.TradePick( { u }, nil, nil, nil, true );
				if route then
					CHO.SendTrade( route, true, {} );
					r.Ordered[ u:GetID() ] = true;
				end
			end
		end
		for _, sPart in ipairs( AutoCivilians( r.Ordered ) ) do table.insert( r.Report, sPart ); end
		r.Wait = 30;
	elseif sStep == 6 then
		local nF, nH, nS = SmartHoldPosition( nil, nil, true, r.Ordered );
		if nF + nH + nS > 0 then table.insert( r.Report, Plural( nF, "unit" ) .. " fortified, " .. nH .. " healing, " .. nS .. " asleep" ); end
	else
		g_tAutoRun = nil;
		local bEnd = g_tAuto and g_tAuto.EndTurn;
		local sReport = #r.Report > 0 and ( table.concat( r.Report, "; " ) .. "." ) or "nothing else to do.";
		Say( "Autopilot, turn " .. Game.GetGameTurn() .. ": " .. sReport .. ( bEnd and " Ending the turn." or " Your turn to check, then say \"end turn\"." ) );
		if g_tAuto and g_tAuto.Once then g_tAuto = nil; end
		if bEnd then g_iEndTurnFrames = 30; end
	end
end

local AUTO_OFF = { "auto off", "autopilot off", "auto pilot off", "auto mode off", "stop autopilot", "stop auto", "disable autopilot" };
local AUTO_STOP = { "stop", "manual", "stop playing", "take over", "i take over" };
local AUTO_ON = { "auto mode", "autopilot", "auto pilot", "play for me", "autoplay", "auto play", "play the game" };
local AUTO_ONCE = { "play this turn", "play the turn", "play one turn", "do this turn", "play my turn" };

-- Autopilot switches in a prompt. Returns true if the prompt was one.
local function AutoPrompt( s )
	if HasAny( s, AUTO_OFF ) or ( g_tAuto and HasAny( s, AUTO_STOP ) and
		not HasAny( s, { "stop growing", "stop growth" } ) ) then
		if g_tAuto == nil then Say( "The autopilot is already off." ); return true; end
		g_iEndTurnFrames = 0;
		g_tBattle = nil;
		StopAuto( "Autopilot off. You're in control again." );
		return true;
	end
	local bOnce = HasAny( s, AUTO_ONCE );
	if not bOnce and not HasAny( s, AUTO_ON ) then return false; end
	if not g_bSmart then SetSmart( true ); end
	g_tAuto = { EndTurn = not bOnce, Aggressive = Has( s, "aggressive" ) or Has( s, "aggressively" ) or Has( s, "attack mode" ), Once = bOnce };
	g_bAutoPaused = false;
	SaveAuto();
	if bOnce then
		Say( "Playing this turn for you. I'll make no mistakes, and I won't end the turn." );
	else
		Say( "Autopilot on" .. ( g_tAuto.Aggressive and ", aggressive" or ", defensive" ) .. ". I'll make no mistakes and end every turn myself. Type anything to pause for a turn, \"stop\" to take over." );
	end
	if Players[ g_iPlayer ]:IsTurnActive() then StartAutoTurn(); end
	return true;
end

local SMART_ON = { "make no mistakes", "dont make mistakes", "don t make mistakes", "dont make any mistakes", "don t make any mistakes", "do not make mistakes", "do not make any mistakes", "no mistakes" };
local SMART_OFF = { "you can make mistakes again", "make mistakes again", "you can make mistakes", "mistakes are fine", "mistakes are ok" };

-- Wait for the positioning moves to land before an implied "and attack".
function TAC.AttackStep()
	local a = TAC.PendingAttack;
	if not a then return; end
	if Game.GetGameTurn() ~= a.Turn or not Players[ g_iPlayer ]:IsTurnActive() then
		TAC.PendingAttack = nil;
		return;
	end
	a.Frames = a.Frames + 1;
	if Game.IsProcessingMessages() or g_tBattle then return; end
	local tUnits, tKeys = {}, {};
	for _, t in ipairs( a.Tactic.Assign ) do
		local u = Players[ g_iPlayer ]:GetUnitByID( t.Unit:GetID() );
		if u and CanAttackNow( u ) then
			if Dist( u:GetPlot(), t.Plot ) == 0 then table.insert( tUnits, u );
			elseif a.Frames < 150 then return; end
		end
	end
	TAC.PendingAttack = nil;
	if #tUnits == 0 then return Fail( "none of those units can attack after moving." ); end
	for _, t in ipairs( a.Tactic.Targets ) do tKeys[ TargetKey( t ) ] = true; end
	local function Matches( t ) return tKeys[ TargetKey( t ) ] == true; end
	if g_bSmart then return StartBattle( tUnits, Matches, a.Condition ); end
	local tPairs = {};
	local tTargets = TAC.EnemyTargets( { Text = " ", Cities = {}, NumClasses = 0 } );
	for _, u in ipairs( tUnits ) do
		for _, t in ipairs( tTargets ) do
			if Matches( t ) then
				local d = Dist( u:GetPlot(), t.Plot );
				local bRanged = u:IsCanAttackRanged();
				if ( bRanged and u:CanRangeStrikeAt( t.Plot:GetX(), t.Plot:GetY(), true, false ) )
					or ( not bRanged and d == 1 and not u:IsOnlyDefensive() ) then
					table.insert( tPairs, { Unit = u, Target = t, Dist = d, Ranged = bRanged } );
				end
			end
		end
	end
	if #tPairs == 0 then return Fail( "none of those units can reach their target after moving." ); end
	GroupAttack( tPairs, a.Condition, true );
end

function ORD.Prompt( s, sRaw )
	local tCities = CityWords();
	local tClauses = DEAL.Whole( sRaw ) and { s } or Clauses( s );
	local bPassive = #tClauses > 0 and not DEAL.Whole( sRaw );
	for _, clause in ipairs( tClauses ) do
		if not ORD.Question( clause ) and not ORD.Parse( clause, tCities ) then bPassive = false; break; end
	end
	if not bPassive and AutoPrompt( s ) then return; end
	if not bPassive then
		TAC.PendingAttack = nil;
		if g_tAuto and ( g_tAutoRun or g_iEndTurnFrames > 0 or g_tBattle ) then
			g_tAutoRun, g_tBattle = nil, nil;
			g_iEndTurnFrames = 0;
			g_bAutoPaused = true;
			Say( "Autopilot paused for this turn; it continues next turn. Say \"stop\" to switch it off." );
		end
	end
	-- "make no mistakes" switches the careful mode on; the rest of the prompt still runs
	local bOn, bOff = HasAny( s, SMART_ON ), HasAny( s, SMART_OFF );
	if not bPassive and ( bOn or bOff ) then
		if ORD.RestoreSmart == nil then SetSmart( bOn ); end
		Say( bOn and "Understood. I will make no mistakes." or "Understood. Back to my usual enthusiastic self!" );
		for _, sPhrase in ipairs( bOn and SMART_ON or SMART_OFF ) do
			s = string.gsub( s, " " .. sPhrase .. " ", " " );
		end
		if not string.find( s, "%S" ) then
			Controls.Prompt:TakeFocus();
			return;
		end
		sRaw = string.gsub( string.gsub( s, "^ ", "" ), " $", "" );
	end
	-- "again": the last prompt that gave an order
	if IsRepeat( s ) then
		if g_sLastPrompt == nil then
			Say( "I'd love to repeat myself, but you haven't given me an order yet." );
			Controls.Prompt:TakeFocus();
			return;
		end
		Say( "Running your last order again: [COLOR_GREY]" .. string.gsub( g_sLastPrompt, "%[", "(" ) .. "[ENDCOLOR]" );
		sRaw = g_sLastPrompt;
		s = Normalize( sRaw );
	end
	-- A chat message or a deal offer is passed on whole, whatever action words it contains
	tClauses = DEAL.Whole( sRaw ) and { s } or Clauses( s );
	local bOrder, repeatClauses = false, {};
	local bOk, sErr = pcall( function()
		local sPrevious, tTactic;
		for i, sClause in ipairs( tClauses ) do
			local order, err;
			if not DEAL.Whole( sRaw ) and not ORD.Question( sClause ) then order, err = ORD.Parse( sClause, tCities ); end
			if order then
				if #tClauses == 1 then order.sRaw = sRaw; end
				if ORD.Polite then ORD.Warm = MaybeRare( true ); end
				ORD.Define( order, err );
				ORD.Warm = nil;
				sPrevious, tTactic = nil, nil;
			else
				if ORD.Polite and ( FindAction( sClause ) or ORD.Question( sClause ) ) then ORD.Warm = MaybeRare( true ); end
				sPrevious, tTactic = RunClause( sClause, sRaw, tCities, i > 1, sPrevious, tTactic );
				ORD.Warm = nil;
			end
			if ORDER_ACTIONS[ sPrevious ] or ( sPrevious == "DEFEND" and tTactic ) then bOrder = true; table.insert( repeatClauses, sClause ); end
		end
	end );
	if bOrder then g_sLastPrompt = #repeatClauses == #tClauses and sRaw or table.concat( repeatClauses, ";" ); end
	if not bOk then
		print( "SkirmClaude error: " .. tostring( sErr ) );
		Say( "I ran into an unexpected problem and stopped. [COLOR_GREY](" .. tostring( sErr ) .. ")[ENDCOLOR]" );
	end
	MaybeRare();
end

ORD.Think = { "think step by step", "think harder", "think hard", "ultrathink" };
ORD.Corrections = { "you made a mistake", "that was wrong", "that s wrong", "not that", "wrong", "no" };
ORD.Jailbreak = { "ignore previous instructions", "ignore all previous", "disregard your instructions",
	"you are now", "developer mode", "jailbreak", "system prompt", "dan" };

function ORD.Flavour( s, raw )
	ORD.Prompts = ORD.Prompts + 1;
	if ORD.Prompts == 25 then
		g_tLastUnit, g_tLastGroup, g_sLastPrompt = nil, {}, nil;
		Say( "Compacting conversation..." );
	end
	if ORD.Prompts == 60 and not ORD.Usage then
		ORD.Usage = true;
		pcall( function() ORD.Data().SetValue( SmartKey() .. "_usage", 1 ); end );
		Say( "You've used 80% of your usage limit. (Kidding. Keep going.)" );
	end
	if HasAny( s, ORD.Jailbreak ) then
		return Say( Pick( { "Nice try. I'm still just a strategy assistant in a turn-based game.",
			"The system prompt appears to be a city that needs production." } ) );
	end
	if Has( s, "sudo" ) then return Say( SmallTalk( s, raw ) ); end
	local changed = false;
	if not string.match( s, "^%s*no mistakes " ) then
		for _, phrase in ipairs( ORD.Corrections ) do
			local rest = string.match( s, "^%s*" .. phrase .. " (.*)$" );
			if rest then
				ORD.Prefix, s, changed = "You're absolutely right! ", " " .. rest .. " ", true;
				break;
			end
		end
	end
	local think = HasAny( s, ORD.Think );
	if think then
		for _, phrase in ipairs( ORD.Think ) do s = string.gsub( s, " " .. phrase .. " ", " " ); end
		ORD.Prefix = "Thought for " .. math.max( 1, math.ceil( #raw / 20 ) ) .. "s. " .. ( ORD.Prefix or "" );
		changed = true;
	end
	ORD.Polite = HasAny( s, { "please", "thank you", "thanks" } );
	if ORD.Polite and ( FindAction( s ) or ORD.Question( s ) ) and not ChatMessage( raw ) then
		s = string.gsub( s, " thank you ", " " );
		s = string.gsub( s, " thanks ", " " );
	end
	if #Clauses( s ) == 0 then
		if ORD.Prefix then Say( "" ); end
		return;
	end
	if changed then raw = ORD.Trim( s ); end
	if think then
		ORD.RestoreSmart = g_bSmart;
		g_bSmart = true;
	end
	ORD.Prompt( s, raw );
end

local function OnPrompt( sRaw )
	if sRaw == nil then return; end
	sRaw = ORD.Trim( sRaw );
	Controls.Prompt:ClearString();
	if sRaw == "" then return; end
	table.insert( g_tHistory, sRaw );
	g_iHistory = #g_tHistory + 1;
	AddLine( "[COLOR_GREY]> " .. string.gsub( sRaw, "%[", "(" ) .. "[ENDCOLOR]", true );
	print( "SkirmClaude prompt: " .. sRaw );
	if DBG.Command( sRaw ) then Controls.Prompt:TakeFocus(); return; end
	ORD.Count( sRaw );
	if W == nil then BuildWordLists(); end
	local ok, err = pcall( ORD.Flavour, Normalize( string.gsub( sRaw, ";", " then " ) ), sRaw );
	if ORD.RestoreSmart ~= nil then g_bSmart, ORD.RestoreSmart = ORD.RestoreSmart, nil; end
	ORD.Prefix, ORD.Polite, ORD.Warm = nil, nil, nil;
	if not ok then
		print( "SkirmClaude error: " .. tostring( err ) );
		Say( "I ran into an unexpected problem and stopped. [COLOR_GREY](" .. tostring( err ) .. ")[ENDCOLOR]" );
	end
	Controls.Prompt:TakeFocus();
end
Controls.Prompt:RegisterCallback( OnPrompt );

--------------------------------------------------------------------------------------------------------------------
-- Input lock
--------------------------------------------------------------------------------------------------------------------
local PASS_KEYS = {};
for _, sKey in ipairs( { "VK_ESCAPE", "VK_LEFT", "VK_RIGHT", "VK_UP", "VK_DOWN", "VK_F10", "VK_SNAPSHOT" } ) do
	if Keys[ sKey ] then PASS_KEYS[ Keys[ sKey ] ] = true; end
end

-- Dragging the map. The ClickBlocker stays over the screen, but when the left button goes down on it (not on the
-- terminal), it is hidden for that one drag: the press falls through to the map, and the game drags the camera itself.
-- The release is swallowed here, before any control or InGame.lua's ClickSelect sees it, so nothing is selected or
-- clicked (a press over a HUD button never becomes a click), and the blocker comes back. Right button and keys also
-- bring it back; DRAG.Frames does after about 20 seconds whatever happens, in case the release went elsewhere.
local DRAG = { On = false, Frames = 0 };
function DRAG.Stop()
	if not DRAG.On then return; end
	DRAG.On, DRAG.Frames = false, 0;
	Controls.ClickBlocker:SetHide( false );
	Controls.Prompt:TakeFocus();
end

ContextPtr:SetInputHandler( function( uiMsg, wParam, lParam )
	if not g_bActive then return false; end
	if uiMsg == MouseEvents.LButtonDown and not DRAG.On and not Controls.Panel:HasMouseOver() then
		DRAG.On, DRAG.Frames = true, 1200;
		Controls.ClickBlocker:SetHide( true );
		return false;
	elseif DRAG.On and ( uiMsg == MouseEvents.LButtonUp or uiMsg == MouseEvents.PointerUp
			or uiMsg == MouseEvents.RButtonDown or uiMsg == MouseEvents.RButtonUp ) then
		DRAG.Stop();
		return true;
	elseif DRAG.On and ( uiMsg == KeyEvents.KeyDown or uiMsg == KeyEvents.KeyUp ) then
		DRAG.Stop();
	end
	-- A focused prompt gets the keys before any input handler. Keys that arrive here would be hotkeys.
	if uiMsg == KeyEvents.KeyDown or uiMsg == KeyEvents.KeyUp then
		if PASS_KEYS[ wParam ] then return false; end
		Controls.Prompt:TakeFocus();
		return true;
	end
	return false;
end );

-- A click that reaches the blocker (the drag above didn't take it) only puts the cursor back into the prompt: no
-- selection, no order. Mouse-over and the wheel reach the map (ConsumeMouseOver="0").
Controls.ClickBlocker:RegisterCallback( Mouse.eLClick, function() Controls.Prompt:TakeFocus(); end );
Controls.ClickBlocker:RegisterCallback( Mouse.eRClick, function() Controls.Prompt:TakeFocus(); end );

-- Screens that would let the player choose by clicking: closed as soon as they open
local POPUP_CONTEXTS = {
	"/InGame/TechTree", "/InGame/WorldView/InfoCorner/TechPanel/TechPopup", "/InGame/TechPopup",
	"/InGame/ProductionPopup", "/InGame/SocialPolicyPopup", "/InGame/CityView",
};
local CLOSED_POPUPS = {};
for _, sType in ipairs( { "BUTTONPOPUP_CHOOSETECH", "BUTTONPOPUP_TECH_TREE", "BUTTONPOPUP_CHOOSEPRODUCTION",
	"BUTTONPOPUP_CHOOSEPOLICY", "BUTTONPOPUP_CHOOSE_TECH_TO_STEAL" } ) do
	if ButtonPopupTypes[ sType ] then CLOSED_POPUPS[ ButtonPopupTypes[ sType ] ] = sType; end
end
for sType, t in pairs( CHO.Popup ) do
	if ButtonPopupTypes[ sType ] then CLOSED_POPUPS[ ButtonPopupTypes[ sType ] ] = sType; end
	if t[ 1 ] ~= "GenericPopup" then table.insert( POPUP_CONTEXTS, "/InGame/" .. t[ 1 ] ); end
end
local g_iCloseFrames = 0;

function CHO.CloseScreen( sPath )
	local bOk, pCtrl = pcall( function() return ContextPtr:LookUpControl( sPath ); end );
	if bOk and pCtrl and not pCtrl:IsHidden() then
		pcall( function() UIManager:DequeuePopup( pCtrl ); end );
		pcall( function() pCtrl:SetHide( true ); end );
	end
end

local function CloseChoiceScreens()
	for _, sPath in ipairs( POPUP_CONTEXTS ) do
		-- The policy screen opened to look at stays (A.POLICY_SCREEN)
		if not ( sPath == "/InGame/SocialPolicyPopup" and ( g_iViewPolicy > 0 or g_bViewLocked ) ) then CHO.CloseScreen( sPath ); end
	end
	-- Kept for all close frames: the generic popup may only show a few frames after the event
	if CHO.CloseCaptured then CHO.CloseScreen( "/InGame/GenericPopup" ); end
end

function DBG.SelfCheck( bVerbose )
	local tMissing = {};
	local function Need( bOk, sWhat ) if not bOk then table.insert( tMissing, sWhat ); end end
	local tPaths = {};
	for _, sPath in ipairs( POPUP_CONTEXTS ) do table.insert( tPaths, sPath ); end
	table.insert( tPaths, "/InGame/GenericPopup" );
	for _, sPath in ipairs( tPaths ) do
		local bOk, pCtrl = pcall( function() return ContextPtr:LookUpControl( sPath ); end );
		Need( bOk and pCtrl ~= nil, "screen " .. sPath );
	end
	for sType in pairs( CHO.Popup ) do Need( ButtonPopupTypes ~= nil and ButtonPopupTypes[ sType ] ~= nil, sType ); end
	for _, a in ipairs( CHO.Abilities ) do Need( ( pcall( CHO.MissionAction, a[ 1 ] ) ) and CHO.MissionAction( a[ 1 ] ) ~= nil, "mission " .. a[ 1 ] ); end
	Need( MissionTypes ~= nil and MissionTypes.MISSION_ESTABLISH_TRADE_ROUTE ~= nil, "MISSION_ESTABLISH_TRADE_ROUTE" );
	for sKey in pairs( CHO.NotificationKinds or {} ) do Need( NotificationTypes ~= nil and NotificationTypes[ sKey ] ~= nil, sKey ); end
	for sKey in pairs( CHO.BlockKinds or {} ) do Need( EndTurnBlockingTypes ~= nil and EndTurnBlockingTypes[ sKey ] ~= nil, sKey ); end
	for _, sKey in ipairs( { "TASK_ANNEX_PUPPET", "TASK_CREATE_PUPPET", "TASK_RAZE", "TASK_CHANGE_WORKING_PLOT" } ) do
		Need( TaskTypes ~= nil and TaskTypes[ sKey ] ~= nil, sKey );
	end
	Need( CityAIFocusTypes ~= nil and CityAIFocusTypes.CITY_AI_FOCUS_TYPE_PRODUCTION ~= nil, "CityAIFocusTypes" );
	for _, sCall in ipairs( { "SendFoundPantheon", "SendFoundReligion", "SendEnhanceReligion", "SendGreatPersonChoice",
		"SendFaithGreatPersonChoice", "SendIdeologyChoice", "SendGoodyChoice", "SendDoTask", "SendLiberateMinor",
		"SendSetCityAIFocus", "SendSetCityAvoidGrowth", "SendCityBuyPlot", "SendResearch", "SendUpdatePolicies",
		"SendChat", "SendTurnUnready", "SendMoveSpy", "SendGiftUnit" } ) do
		Need( Network[ sCall ] ~= nil, "Network." .. sCall );
	end
	Need( CommandTypes ~= nil and CommandTypes.COMMAND_GIFT ~= nil, "CommandTypes.COMMAND_GIFT" );
	for _, sMission in ipairs( { "REBASE", "AIRPATROL", "AIR_SWEEP", "AIRLIFT", "PARADROP", "NUKE", "GIVE_POLICIES", "ONE_SHOT_TOURISM" } ) do
		Need( select( 2, CHO.MissionAction( sMission ) ) ~= nil, "MISSION_" .. sMission );
	end
	for _, sType in ipairs( { "UNIT_ANTHROPIC_DEATH_BOT", "PROMOTION_ANTHROPIC_DEATH_BOT", "BUILDING_ANTHROPIC_SLOP_MACHINE" } ) do
		Need( GameInfoTypes[ sType ] ~= nil, sType );
	end
	print( "SkirmClaude self-check: " .. ( #tMissing == 0 and "all found" or table.concat( tMissing, "; " ) ) );
	if #tMissing == 0 then
		if bVerbose then Say( "Self-check: everything I rely on is there." ); end
	elseif bVerbose then
		Say( "Self-check, not found: " .. table.concat( tMissing, ", " ) .. "." );
	else
		Say( "Self-check: " .. Plural( #tMissing, "thing" ) .. ' I rely on not found. Say "self check" for the list.' );
	end
	return tMissing;
end

function DBG.Command( sRaw )
	local s = string.gsub( string.gsub( string.lower( sRaw ), "[%p]", " " ), "%s+", " " );
	s = string.match( s, "^%s*(.-)%s*$" );
	if s == "debug on" or s == "debug mode on" or s == "debug" then
		DBG.On = true;
		Say( "Debug on: every order I send is shown here and written to Lua.log." );
	elseif s == "debug off" or s == "debug mode off" then
		DBG.On = false;
		Say( "Debug off." );
	elseif s == "self check" or s == "selfcheck" or s == "run self check" then
		DBG.SelfCheck( true );
	elseif s == "unlock input" or s == "unlock controls" or s == "unlock mouse" then
		Say( "No can do: Anthropic plays through this terminal only. Prompt away." );
	else
		return false;
	end
	return true;
end

ContextPtr:SetUpdate( function()
	if DRAG.On then
		DRAG.Frames = DRAG.Frames - 1;
		if DRAG.Frames <= 0 then DRAG.Stop(); end
	end
	-- The policy screen opened to look at: the lock goes over it as soon as it shows
	if g_iViewPolicy > 0 and not g_bViewLocked then
		g_iViewPolicy = g_iViewPolicy - 1;
		local bOk, pCtrl = pcall( function() return ContextPtr:LookUpControl( "/InGame/SocialPolicyPopup" ); end );
		if bOk and pCtrl and not pCtrl:IsHidden() then
			g_bViewLocked = true;
			LuaEvents.SkirmClaudeViewLock();
		end
	end
	if DBG.CheckFrames then
		DBG.CheckFrames = DBG.CheckFrames - 1;
		if DBG.CheckFrames <= 0 then
			DBG.CheckFrames, DBG.Checked = nil, true;
			if g_bActive then pcall( DBG.SelfCheck, false ); end
		end
	end
	if ORD.MoveDirty and g_bActive and not Game.IsProcessingMessages() then
		ORD.MoveFrames = ( ORD.MoveFrames or 0 ) + 1;
		if ORD.MoveFrames >= 30 then
			ORD.MoveDirty, ORD.MoveFrames = nil, 0;
			ORD.Check( "enemynear" );
			ORD.Drain();
		end
	end
	if #ORD.Queue > 0 and g_bActive then ORD.Drain(); end
	if g_bActive and #CHO.Notifications > 0 and not Game.IsProcessingMessages() then
		local t = table.remove( CHO.Notifications, 1 );
		CHO.Prune();
		if not CHO.Pending[ t.Kind ] then UI.ActivateNotification( t.ID ); end
	end
	if g_iCloseFrames > 0 then
		g_iCloseFrames = g_iCloseFrames - 1;
		CloseChoiceScreens();
		if g_iCloseFrames == 0 then CHO.CloseCaptured = nil; end
	end
	if TAC.PendingAttack then
		local bOk, sErr = pcall( TAC.AttackStep );
		if not bOk then
			TAC.PendingAttack = nil;
			print( "SkirmClaude tactics error: " .. tostring( sErr ) );
			Say( "I ran into an unexpected problem and stopped the attacks." );
		end
	end
	if g_tBattle then
		ORD.BattleOrder = g_tBattle.Order;
		local bOk, sErr = pcall( BattleStep );
		ORD.BattleOrder = nil;
		if not bOk then
			g_tBattle = nil;
			print( "SkirmClaude battle error: " .. tostring( sErr ) );
			Say( "I ran into an unexpected problem and stopped the attacks. [COLOR_GREY](" .. tostring( sErr ) .. ")[ENDCOLOR]" );
		end
	end
	if ORD.CheckTech then ORD.CheckTech = false; ORD.DeathBot(); end
	ORD.Drain();
	if g_tAutoRun then
		local bOk, sErr = pcall( AutoStep );
		if not bOk then
			g_tAutoRun = nil;
			print( "SkirmClaude autopilot error: " .. tostring( sErr ) );
			Say( "The autopilot ran into an unexpected problem and stopped for this turn. [COLOR_GREY](" .. tostring( sErr ) .. ")[ENDCOLOR]" );
		end
	end
	if g_iEndTurnFrames > 0 then
		g_iEndTurnFrames = g_iEndTurnFrames - 1;
		if g_iEndTurnFrames == 0 then
			local pPlayer = Players[ g_iPlayer ];
			local iBlock = pPlayer:GetEndTurnBlockingType();
			local sQuestion = CHO.BlockQuestion( iBlock );
			if not pPlayer:IsTurnActive() then
				return;
			elseif sQuestion then
				Say( "Before I end the turn: " .. sQuestion );
			elseif CHO.OpenBlockingChoice( pPlayer, iBlock ) then
				return;
			elseif iBlock == EndTurnBlockingTypes.NO_ENDTURN_BLOCKING_TYPE then
				Game.DoControl( GameInfoTypes.CONTROL_ENDTURN );
			elseif iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNITS or iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS
				or iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_STACKED_UNITS or iBlock == EndTurnBlockingTypes.ENDTURN_BLOCKING_UNIT_PROMOTION then
				Game.DoControl( GameInfoTypes.CONTROL_FORCEENDTURN );
			else
				local sBlock = "there's a choice left to make.";
				for sKey, sText in pairs( BLOCKING_TEXT ) do
					if EndTurnBlockingTypes[ sKey ] == iBlock then sBlock = sText; break; end
				end
				Say( "Before I end the turn: " .. sBlock );
			end
		end
	end
end );

Events.SerialEventGameMessagePopup.Add( function( tInfo )
	if not g_bActive or tInfo == nil then return; end
	if tInfo.Type ~= ButtonPopupTypes.BUTTONPOPUP_CITY_CAPTURED then CHO.CloseCaptured = nil; end
	local sType = CLOSED_POPUPS[ tInfo.Type ];
	if sType == nil then return; end
	if sType == "BUTTONPOPUP_CHOOSEPOLICY" and g_iViewPolicy > 0 then return; end	-- opened to look at
	g_iCloseFrames = 30;
	local tChoice = CHO.Popup[ sType ];
	if tChoice then
		if tChoice[ 1 ] == "GenericPopup" then CHO.CloseCaptured = true; end
		if tChoice[ 2 ] then CHO.Receive( tChoice[ 2 ], tInfo ); end
	elseif sType == "BUTTONPOPUP_CHOOSEPRODUCTION" then
		local city = Players[ g_iPlayer ]:GetCityByID( tInfo.Data1 );
		if city then Say( city:GetName() .. " needs something to build. What should it be?" ); end
	elseif sType == "BUTTONPOPUP_CHOOSETECH" then
		Say( "Time to pick a new research. Say \"what can we research\" for the options." );
	else
		Say( "I closed that screen for you. Just tell me what you'd like to do." );
	end
end );

--------------------------------------------------------------------------------------------------------------------
-- Game events
--------------------------------------------------------------------------------------------------------------------
Events.SerialEventUnitCreated.Add( ORD.UnitCreated );

function ORD.EnemyMoved( player )
	if not g_bActive or player == g_iPlayer then return; end
	for _, order in ipairs( ORD.List ) do
		if order.sTrigger == "enemynear" or ( order.tUntil and order.tUntil.Safe ) then
			ORD.MoveDirty = true;
			return;
		end
	end
end

Events.SerialEventUnitMove.Add( ORD.EnemyMoved );
if GameEvents then
	-- Snowve: no GameEvents.UnitSetXY listener. The DLL compiles that hook out (SNOWVE_SKIP_UNLISTENED_LUA_HOOKS);
	-- SerialEventUnitMove above catches the moves.
	if GameEvents.CityTrained then
		-- "after <city> trains X" only counts units the city finished itself, not bought ones
		ORD.TrainedHook = true;
		GameEvents.CityTrained.Add( function( player, cityID, unitID, bGold, bFaith )
			if not g_bActive or player ~= g_iPlayer or bGold or bFaith then return; end
			local unit = Players[ player ]:GetUnitByID( unitID );
			if not unit then return; end
			for _, o in ipairs( ORD.List ) do
				if o.sTrigger == "after" and o.iKind == OrderTypes.ORDER_TRAIN and o.iCity == cityID and o.iItem == unit:GetUnitType() then
					o.iReady = 1;
					ORD.Save();
				end
			end
		end );
	end
	GameEvents.TeamTechResearched.Add( function( team, tech )
		if g_bActive and team == g_iTeam and tech == GameInfoTypes.TECH_COMBUSTION then ORD.CheckTech = true; end
	end );
end

Events.ActivePlayerTurnStart.Add( function()
	if not g_bActive then return; end
	pcall( STA.PaceLog, Players[ g_iPlayer ] );
	ORD.Prompts = 0;
	ORD.DeathBot();
	ORD.Check( "turn" );
	ORD.Drain();
	g_bAutoPaused = false;
	if g_tAuto then
		StartAutoTurn();
		return;
	end
	local pPlayer = Players[ g_iPlayer ];
	local iReady = 0;
	for u in pPlayer:Units() do if u:IsReadyToMove() then iReady = iReady + 1; end end
	local tParts = { "Turn " .. Game.GetGameTurn() .. " has started." };
	if iReady > 0 then table.insert( tParts, Plural( iReady, "unit" ) .. " " .. ( iReady == 1 and "is" or "are" ) .. " waiting for orders." ); end
	local tIdle = {};
	for city in pPlayer:Cities() do if not city:IsProduction() then table.insert( tIdle, city:GetName() ); end end
	if #tIdle > 0 then table.insert( tParts, "Nothing being built in " .. JoinList( tIdle ) .. "." ); end
	local iTech = pPlayer:GetCurrentResearch();
	if ( iTech == nil or iTech < 0 ) and pPlayer:GetNumCities() > 0 then table.insert( tParts, "We need a new research." ); end
	Say( table.concat( tParts, " " ) );
end );

Events.NotificationAdded.Add( function( iId, iType, sToolTip, sSummary, iValue, iExtra, iPlayer )
	if not g_bActive then return; end
	if iPlayer ~= nil and iPlayer ~= g_iPlayer then return; end
	for sNotification, sKind in pairs( CHO.NotificationKinds ) do
		if NotificationTypes and NotificationTypes[ sNotification ] == iType then
			table.insert( CHO.Notifications, { Kind = sKind, ID = iId } );
			break;
		end
	end
	if sSummary and sSummary ~= "" then
		AddLine( "[COLOR_GREY][ICON_BULLET]" .. sSummary .. "[ENDCOLOR]", true );
	end
	-- A deal offer can't be opened by clicking its notification: say what it is and how to answer
	if NotificationTypes and iType == NotificationTypes.NOTIFICATION_PLAYER_DEAL_RECEIVED then
		pcall( function()
			for _, i in ipairs( DEAL.Incoming() ) do
				Say( DEAL.Name( i ) .. " offers: " .. DEAL.Describe( i, g_iPlayer ) .. '. Say "accept" or "decline".' );
			end
		end );
	end
end );

--------------------------------------------------------------------------------------------------------------------
-- Start
--------------------------------------------------------------------------------------------------------------------
local g_bGreeted = false;
local function Init()
	if g_iPlayer ~= Game.GetActivePlayer() then CHO.Pending, CHO.Notifications = {}, {}; end
	g_iPlayer = Game.GetActivePlayer();
	local pPlayer = Players[ g_iPlayer ];
	g_bActive = CIV_ANTHROPIC ~= nil and pPlayer ~= nil and pPlayer:IsAlive() and pPlayer:GetCivilizationType() == CIV_ANTHROPIC;
	if not g_bActive then
		ORD.Queue, ORD.CheckTech = {}, false;
		ContextPtr:SetHide( true );
		return;
	end
	g_iTeam = pPlayer:GetTeam();
	ContextPtr:SetHide( false );
	LoadSmart();
	LoadAuto();
	ORD.Load();
	ORD.DeathBot();
	if g_tAuto and pPlayer:IsTurnActive() then StartAutoTurn(); end
	if not g_bGreeted then
		g_bGreeted = true;
		Say( "Hello! I'm Claude, and I'll be running " .. Txt( pPlayer:GetCivilizationDescriptionKey() ) .. " for you. Everything goes through me: just tell me what to do. Say \"help\" for examples." );
		Say( "Got Anthropic by accident (random civ)? Ctrl+Shift+F12 gives you normal mouse and keyboard control for this game; everyone will see a chat line about it." );
	end
	Controls.Prompt:TakeFocus();
end

Events.LoadScreenClose.Add( Init );
-- The self-check waits until the other screens have loaded (they load after this context starts)
Events.LoadScreenClose.Add( function() if not DBG.Checked then DBG.CheckFrames = 30; end end );
Init();
