-- Exercise pending choices, abilities and city orders through the actual prompt and popup callbacks.
MOCK_CHOICES();
local p = Players[ 0 ];
local fPrompt = Controls.Prompt.callback;
local sReply;
MOCK_REPLY = function( s )
	assert( not string.find( s, "unexpected problem", 1, true ), s );
	if string.find( s, "Claude:", 1, true ) then sReply = s; end
end;

local function Run( s, sOrder, sAnswer )
	local n = #LOG;
	fPrompt( s );
	for i = 1, 200 do UPDATE(); end
	if sOrder then
		local bFound = false;
		for i = n + 1, #LOG do if string.find( LOG[ i ], sOrder, 1, true ) then bFound = true; end end
		assert( bFound, s .. " did not send " .. sOrder );
	elseif sAnswer then
		assert( #LOG == n, s .. " sent an unexpected order" );
	end
	if sAnswer then assert( string.find( sReply, sAnswer, 1, true ), sReply ); end
end

local function Popup( sType, t )
	t.Type = ButtonPopupTypes[ "BUTTONPOPUP_" .. sType ];
	Events.SerialEventGameMessagePopup( t );
end

local function Pantheon()
	p.pantheon = false;
	Popup( "FOUND_PANTHEON", { Data2 = 1 } );
end

Pantheon();
Run( "list pantheons", nil, "God of Craftsmen" );
Run( "pick God of War", "SendFoundPantheon 0 0" );
Pantheon();
Run( "do whatever", nil, "Choose pantheon" );
Run( "end turn", nil, "Before I end the turn: Choose pantheon" );
Run( "make no mistakes" );
Run( "do whatever", "SendFoundPantheon 0 1" );
Run( "you can make mistakes again" );

local function Religion()
	p.religion = nil;
	Popup( "FOUND_RELIGION", { Data1 = 5, Data2 = 5, Option1 = true } );
end

Religion();
Run( "found a religion with Tithe", nil, "Still need follower" );
Run( "Feed the World", "SendFoundReligion 0 1 nil 2 3 -1 -1 5 5" );
Religion();
Run( "make no mistakes" );
Run( "found a religion with Tithe", "SendFoundReligion 0 1 nil 2 3 -1 -1 5 5" );

Popup( "FOUND_RELIGION", { Data1 = 5, Data2 = 5, Option1 = false } );
Run( "enhance our religion with Jizya and Cathedrals", "SendEnhanceReligion 0 1 nil 4 5 5 5" );
Popup( "CITY_CAPTURED", { Data1 = 2, Data5 = -1 } );
Run( "annex Paris", nil, "no pending choice for that city" );
Run( "puppet it", "SendDoTask 2 2 -1 -1 false false false false" );
Popup( "CITY_CAPTURED", { Data1 = 2, Data5 = -1 } );
Run( "your call", "SendDoTask 2 1 -1 -1 false false false false" );

p.freePeople = 1;
Popup( "CHOOSE_FREE_GREAT_PERSON", { Data1 = 0 } );
Run( "take a great engineer", "SendGreatPersonChoice 0 " .. GameInfoTypes.UNIT_ENGINEER );
Run( "you can make mistakes again" );
Run( "use the engineer", nil, "What should Great Engineer do?" );
Run( "make no mistakes" );
Run( "use the engineer", "HandleAction 21" );
Run( "spread religion to Paris", "Mission 22" );
Run( "you can make mistakes again" );
Run( "send the caravan to Paris", "TradeRoute 112 0 0" );
Run( "send the caravan to Berlin from Rome and repeat", "TradeRoute 131 0 16777216" );
Run( "trade route from Lyon to Paris", nil, "must be in Lyon" );
Run( "make no mistakes" );
Run( "send the caravan", "TradeRoute 112 0 0" );
Run( "buy a missionary with faith", "PurchaseUnit " .. GameInfoTypes.UNIT_MISSIONARY .. " yield 5" );
Run( "Rome focus production", "SendSetCityAIFocus 1 2" );
Run( "buy a tile in Rome", "SendCityBuyPlot 1 6 5" );
Run( "work the iron in Rome", "SendDoTask 1 4 3 -1 false false false false" );
Run( "stop growing Rome", "SendSetCityAvoidGrowth 1 true" );
Run( "stop growing Rome", nil, "will avoid growth" );
Run( "let Rome grow", "SendSetCityAvoidGrowth 1 false" );
p.faithPeople = 1;
Popup( "CHOOSE_FAITH_GREAT_PERSON", { Data1 = 0 } );
Run( "the prophet", "SendFaithGreatPersonChoice 0 " .. GameInfoTypes.UNIT_PROPHET );
local u = MY_UNITS[ 1 ];
Popup( "CHOOSE_GOODY_HUT_REWARD", { Data1 = 0, Data2 = u:GetID() } );
Run( "Gold", string.format( "SendGoodyChoice 0 %d %d 0 %d", u:GetX(), u:GetY(), u:GetID() ) );
Popup( "CHOOSE_IDEOLOGY", {} );
Run( "Order", "SendIdeologyChoice 0 " .. GameInfoTypes.POLICY_BRANCH_ORDER );
Pantheon();
Run( "play this turn", "SendFoundPantheon 0 1" );
