-- Test aids: debug log of orders, unlocking input, self-check.
local replies = {};
local prompt = Controls.Prompt.callback;
MOCK_REPLY = function( s )
	assert( not string.find( s, "unexpected problem", 1, true ), s );
	table.insert( replies, s );
end;

local function Run( text, expected )
	local from = #replies;
	print( "> " .. text );
	prompt( text );
	if expected then
		local found = false;
		for i = from + 1, #replies do
			if string.find( replies[ i ], expected, 1, true ) then found = true; end
		end
		assert( found, text .. " needs reply " .. expected );
	end
end

Run( "self check", "Self-check" );
Run( "debug on", "Debug on" );
Run( "fortify", "[debug] Game.SelectionListGameNetMessage(" );
Run( "debug off", "Debug off" );
local before = #replies;
Run( "fortify" );
for i = before + 1, #replies do assert( not string.find( replies[ i ], "[debug]", 1, true ), "debug line after debug off" ); end
Run( "unlock input", "unlocked for testing" );
Run( "lock input", "Back to prompts only" );
print( "debug tests done" );
