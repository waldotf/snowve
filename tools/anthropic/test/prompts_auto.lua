-- Autopilot against the mock world of mock.lua: runs the terminal's update loop after every prompt.
local fPrompt = Controls.Prompt.callback;
assert( fPrompt, "SkirmClaude.lua did not register the prompt callback" );

table.insert( ENEMY_UNITS, MOCK_MAKE_UNIT( 1, "UNIT_SPEARMAN", 7, 6 ) );
table.insert( MY_UNITS, MOCK_MAKE_UNIT( 0, "UNIT_ARCHER", 6, 6 ) );

local function Run( s, iFrames )
	print( "" );
	print( "> " .. s );
	fPrompt( s );
	for i = 1, iFrames or 3000 do if UPDATE then UPDATE(); end end
end

Run( "auto mode off" );
Run( "play this turn" );
Run( "autopilot, aggressive", 40 );
Run( "status" );
Run( "autopilot, aggressive" );
Run( "status" );
Run( "stop" );
Run( "stop" );
