-- "make no mistakes" prompts against the mock world of mock.lua; runs the terminal's update loop after every prompt
-- so the one-at-a-time attacks play out (the mock applies fixed damage: ranged 30, melee 45).
local fPrompt = Controls.Prompt.callback;
assert( fPrompt, "SkirmClaude.lua did not register the prompt callback" );

-- A bigger fight east of Rome: a wounded spearman, a fresh one and an archer
table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_SPEARMAN", 7, 6 ) );
table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_ARCHER", 8, 5 ) );
table.insert( MY_UNITS, MOCK_MAKE_UNIT( 0, "UNIT_ARCHER", 6, 6 ) );
table.insert( MY_UNITS, MOCK_MAKE_UNIT( 0, "UNIT_HORSEMAN", 6, 4, { moves = 4 } ) );

local function Run( s )
	print( "" );
	print( "> " .. s );
	fPrompt( s );
	for i = 1, 3000 do if UPDATE then UPDATE(); end end
end

Run( "blorp" );
Run( "claude make no mistakes" );
Run( "blorp" );
Run( "attack" );
Run( "fortify" );
Run( "build something" );
Run( "research" );
Run( "move the army" );
Run( "defend" );
Run( "settle" );
Run( "end turn" );
Run( "you can make mistakes again" );
Run( "blorp" );
Run( "make no mistakes and fortify the warriors" );
