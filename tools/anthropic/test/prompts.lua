-- Prompts run against the mock world of mock.lua; prints Claude's answers and the engine calls.
local fPrompt = Controls.Prompt.callback;
assert( fPrompt, "SkirmClaude.lua did not register the prompt callback" );

local tPrompts = {
	"help",
	"attack",
	"attack the spearman with the archer",
	"archer near rome attack the wounded spearman, only if we take no damage",
	"attack the spearman with the warrior only if we win",
	"kill the horseman",
	"attack paris",
	"move the warrior to paris",
	"move the warrior 2 tiles north of rome",
	"move the archer to the hill",
	"move north",
	"move to rome",
	"fortify",
	"fortify the archer and then sleep the warrior",
	"fortify all units",
	"heal the wounded warrior",
	"settle",
	"settle on the river near rome",
	"found a city here",
	"build a mine on the hill near rome",
	"build a farm",
	"build a road to paris",
	"build a granary in rome",
	"build a library",
	"queue a warrior in rome",
	"build something",
	"build a giant death robot",
	"buy a settler",
	"buy a monument with faith",
	"research writing",
	"research something",
	"what can we research",
	"adopt aristocracy",
	"promote the warrior",
	"tell my team we attack paris next turn",
	"look at paris",
	"where is the enemy",
	"my units",
	"my cities",
	"enemies",
	"status",
	"end turn",
	"win the game",
	"thanks",
	"sudo end turn",
	"you are stupid",
	"do it",
	"blorp",
	"move the warrior to rome and fortify it",
}

for _, s in ipairs( tPrompts ) do
	print( "" );
	print( "> " .. s );
	fPrompt( s );
end

-- Group orders, plural, "them", promote all, again
local tMore = {
	"all units attack",
	"attack with everything, only if we win",
	"move the warriors to paris and fortify them",
	"fortify the warriors",
	"promote all",
	"again",
	"move the archer 2 tiles north of rome",
	"again",
	"do it again",
}
for _, s in ipairs( tMore ) do
	print( "" );
	print( "> " .. s );
	fPrompt( s );
end
